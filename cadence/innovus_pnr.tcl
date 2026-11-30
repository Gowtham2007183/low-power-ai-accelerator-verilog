# ==============================================================================
# Cadence Innovus Place & Route (Physical Design) Script
# Configured for AI Accelerator - Gate-level Netlist to Final Layout GDSII
# ==============================================================================

set DESIGN_NAME "ai_accelerator_top"
set SYNTH_DIR   "./genus_outputs"
set NETLIST     "$SYNTH_DIR/${DESIGN_NAME}_synth.v"
set SDC_FILE    "$SYNTH_DIR/${DESIGN_NAME}_synth.sdc"
set UPF_FILE    "./upf_power_intent.upf"

# Define library files (LEF for physical layout, LIB for timing)
# Replace placeholders with paths to your foundry design kit (PDK)
set TECH_LEF    "/path/to/pdk/tech.lef"
set CELL_LEF    "/path/to/pdk/cells.lef"
set MEM_LEF     "/path/to/mem/mem.lef"
set TYP_LIB     "/path/to/pdk/cells_typ.lib"

# 1. Initialize Design
set_db init_technology_file ""
set_db init_tech_lef $TECH_LEF
set_db init_lef_file [list $CELL_LEF $MEM_LEF]
set_db init_verilog $NETLIST
set_db init_top_cell $DESIGN_NAME
set_db init_power_nets "VDD"
set_db init_ground_nets "VSS"

# Read UPF Power Intent for multi-domain routing
set_db init_upf_file $UPF_FILE

# Initialize Design database
init_design
puts "--- Design Initialization Completed ---"

# Load timing constraints
read_sdc $SDC_FILE
puts "--- SDC constraints read ---"

# 2. Floorplanning
# Define aspect ratio (1.0 = square), core utilization (0.7 = 70% cell density)
# and distance between core boundary and I/O pads (10um margin on all sides)
floorPlan -r 1.0 0.70 10.0 10.0 10.0 10.0
puts "--- Floorplanning Completed ---"

# 3. Power Planning (VDD/VSS Power Grid)
# Establish global connections
connect_global_net VDD -type pg_pin -pin VDD -inst *
connect_global_net VSS -type pg_pin -pin VSS -inst *

# Add VDD/VSS Power Rings around core
addRing -type core_rings -nets {VDD VSS} -width 1.5 -spacing 0.5 -layer {top Metal5 bottom Metal6}

# Add Power Stripes (Vertical straps across the chip core to prevent voltage drop)
addStripe -nets {VDD VSS} -width 1.0 -spacing 10.0 -layer Metal5 -direction vertical

# Route standard cell power rails (FollowPins routes raw standard cell rows)
sroute -connect { blockPin padPin padRing corePin floatingStripe }
puts "--- Power Planning Grid Route Completed ---"

# 4. Cell Placement
# Perform timing-driven cell placement and optimization
set_db place_global_timing_driven true
place_opt_design
puts "--- Standard Cell Placement and Optimization Completed ---"

# 5. Clock Tree Synthesis (CTS)
# Synthesize clock trees to minimize clock skew and latency
# CTS builds clock buffer chains and balances the clock network
ccopt_design
puts "--- Clock Tree Synthesis (CTS) Completed ---"

# 6. Detailed Routing
# Route signals (data, control nets) using NanoRoute
routeDesign
puts "--- Signal Routing (NanoRoute) Completed ---"

# Post-routing optimization (fixes timing violations post-CTS and post-routing)
optDesign -postRoute
puts "--- Post-Route Timing Optimization Completed ---"

# 7. Physical Verification (DRC/LVS checks)
verify_drc -report drc_report.rpt
verify_connectivity -report connectivity_report.rpt
puts "--- Physical Design Verification Completed ---"

# 8. Power, Timing & Area Signoff Reports
report_power -outfile final_power_report.rpt
report_timing -max_paths 10 -outfile final_timing_report.rpt
report_area -outfile final_area_report.rpt

# 9. Export Final Design Data
# Export GDSII layout file
write_stream -map_file gds_out.map final_layout.gds

# Export physical Verilog netlist (with filler cells)
write_netlist final_netlist.v

# Export parasitic RC extraction (SPEF) for timing simulation signoff
write_parasitics -spef final_parasitics.spef

puts "--- Innovus Place & Route Script Completed Successfully! ---"
exit
