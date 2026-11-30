# ==============================================================================
# Cadence Innovus Place & Route Script for V2 AI Accelerator (8x8)
# ==============================================================================

set DESIGN_NAME "ai_accelerator_v2_top"
set SYNTH_DIR   "./genus_v2_outputs"
set NETLIST     "$SYNTH_DIR/${DESIGN_NAME}_synth.v"
set SDC_FILE    "$SYNTH_DIR/${DESIGN_NAME}_synth.sdc"
set UPF_FILE    "./upf_power_intent.upf"

# PDK paths placeholders
set TECH_LEF    "/path/to/pdk/tech.lef"
set CELL_LEF    "/path/to/pdk/cells.lef"
set MEM_LEF     "/path/to/mem/mem.lef"
set TYP_LIB     "/path/to/pdk/cells_typ.lib"

# Init Design
set_db init_technology_file ""
set_db init_tech_lef $TECH_LEF
set_db init_lef_file [list $CELL_LEF $MEM_LEF]
set_db init_verilog $NETLIST
set_db init_top_cell $DESIGN_NAME
set_db init_power_nets "VDD"
set_db init_ground_nets "VSS"
set_db init_upf_file $UPF_FILE

init_design
puts "--- Design Initialized ---"

# Load Constraints
read_sdc $SDC_FILE
puts "--- Constraints Loaded ---"

# Floorplan (Core utilization lowered slightly to 65% for routing density of 8x8 design)
floorPlan -r 1.0 0.65 10.0 10.0 10.0 10.0
puts "--- Floorplanning Complete ---"

# Power Grid (VDD/VSS Rings & Stripes)
connect_global_net VDD -type pg_pin -pin VDD -inst *
connect_global_net VSS -type pg_pin -pin VSS -inst *
addRing -type core_rings -nets {VDD VSS} -width 1.5 -spacing 0.5 -layer {top Metal5 bottom Metal6}
addStripe -nets {VDD VSS} -width 1.0 -spacing 10.0 -layer Metal5 -direction vertical
sroute -connect { blockPin padPin padRing corePin floatingStripe }
puts "--- Power Grid Route Complete ---"

# Placement
set_db place_global_timing_driven true
place_opt_design
puts "--- Placement Complete ---"

# Clock Tree Synthesis (CTS)
ccopt_design
puts "--- CTS Complete ---"

# Detailed Routing
routeDesign
optDesign -postRoute
puts "--- Routing Complete ---"

# DRC/LVS Verification
verify_drc -report drc_report_v2.rpt
verify_connectivity -report connectivity_report_v2.rpt

# Signoff Reports
report_power -outfile final_power_report_v2.rpt
report_timing -max_paths 10 -outfile final_timing_report_v2.rpt
report_area -outfile final_area_report_v2.rpt

# Export outputs
write_stream -map_file gds_out.map final_layout_v2.gds
write_netlist final_netlist_v2.v
write_parasitics -spef final_parasitics_v2.spef

puts "--- Innovus V2 Place & Route Script Complete ---"
exit
