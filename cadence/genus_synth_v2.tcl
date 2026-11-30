# ==============================================================================
# Cadence Genus Logic Synthesis Script for V2 AI Accelerator (8x8)
# ==============================================================================

set DESIGN_NAME      "ai_accelerator_v2_top"
set RTL_DIR          "../rtl"
set REPORTS_DIR      "./genus_v2_reports"
set OUTPUTS_DIR      "./genus_v2_outputs"

file mkdir $REPORTS_DIR
file mkdir $OUTPUTS_DIR

# PDK Library setup (Placeholders)
set_db init_lib_search_path  { . /path/to/cell/libraries }
set_db library               { NangateOpenCellLibrary_typical.lib } 

# Read RTL files
set_db init_hdl_search_path { . $RTL_DIR }
read_hdl -language sv {
    mac.v
    pe.v
    systolic_array_8x8.v
    sram_buffer_v2.v
    relu.v
    pooling.v
    controller_v2.v
    ai_accelerator_v2_top.v
}

# Elaborate
elaborate $DESIGN_NAME
puts "--- Elaborate Completed ---"

# Constraints
read_sdc ./constraints.sdc
puts "--- Constraints Applied ---"

# Low-Power Integrated Clock Gating (ICG) Insertion
set_db lp_insert_clock_gating true
set_db lp_clock_gating_min_flops 4
set_db lp_power_optimization_weight 1.0
set_db max_leakage_power 0.0

# Synthesis Flow
syn_generic
syn_map
syn_opt

# Write Reports
report_timing > $REPORTS_DIR/${DESIGN_NAME}_timing.rpt
report_area   > $REPORTS_DIR/${DESIGN_NAME}_area.rpt
report_gates  > $REPORTS_DIR/${DESIGN_NAME}_gates.rpt
report_power  > $REPORTS_DIR/${DESIGN_NAME}_power.rpt
report_clock_gating > $REPORTS_DIR/${DESIGN_NAME}_clock_gating.rpt
check_design  > $REPORTS_DIR/${DESIGN_NAME}_check_design.rpt

# Export outputs
write_hdl > $OUTPUTS_DIR/${DESIGN_NAME}_synth.v
write_sdc > $OUTPUTS_DIR/${DESIGN_NAME}_synth.sdc
write_sdf > $OUTPUTS_DIR/${DESIGN_NAME}_synth.sdf

puts "--- Genus V2 Synthesis Complete! ---"
exit
