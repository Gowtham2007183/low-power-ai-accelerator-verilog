# ==============================================================================
# Cadence Genus Logic Synthesis Script for AI Accelerator
# Optimizes for Performance, Area, and Low-Power (Clock Gating)
# ==============================================================================

# 1. Define Design and Library Paths
set DESIGN_NAME      "ai_accelerator_top"
set RTL_DIR          "../rtl"
set REPORTS_DIR      "./genus_reports"
set OUTPUTS_DIR      "./genus_outputs"

# Create directories if they do not exist
file mkdir $REPORTS_DIR
file mkdir $OUTPUTS_DIR

# ------------------------------------------------------------------------------
# Target Technology Library Selection (Placeholders for User Modification)
# Replace with actual paths to standard cell library (.lib) files.
# e.g., Nangate Open Cell Library 45nm or TSMC 65nm.
# ------------------------------------------------------------------------------
set_db init_lib_search_path  { . /path/to/cell/libraries }
set_db library               { NangateOpenCellLibrary_typical.lib } 

# 2. Read Verilog and SystemVerilog Files
set_db init_hdl_search_path { . $RTL_DIR }
read_hdl -language sv {
    pe.v
    systolic_array.v
    weight_buffer.v
    activation_buffer.v
    output_buffer.v
    controller.v
    ai_accelerator_top.v
}

# 3. Elaborate Design (Builds Gtech model)
elaborate $DESIGN_NAME
puts "--- Elaborate Completed Successfully ---"

# 4. Read Design Constraints (SDC)
read_sdc ./constraints.sdc
puts "--- SDC Constraints Applied ---"

# ------------------------------------------------------------------------------
# 5. Low-Power Optimization Settings (Genus Power Engine)
# ------------------------------------------------------------------------------
# Enable Integrated Clock Gating (ICG) cell insertion
set_db lp_insert_clock_gating true

# Configure Clock Gating Parameters
# Minimum width of register block to insert clock gating (e.g., 4 bits or greater)
set_db lp_clock_gating_min_flops 4

# Map to specific ICG cell from cell library (automatically selected if left blank)
# set_db lp_clock_gating_cell [get_lib_cells *CLKGAT*]

# Optimize for leakage and dynamic power concurrently
set_db lp_power_optimization_weight 1.0
set_db max_leakage_power 0.0

# 6. Perform Synthesis Flow
# Stage 1: Generic Synthesis (Translate to generic logic)
syn_generic
puts "--- Generic Synthesis Completed ---"

# Stage 2: Mapping (Map generic logic to target technology standard cells)
syn_map
puts "--- Technology Mapping Completed ---"

# Stage 3: Post-map Optimization (Timing/Area/Power optimization)
syn_opt
puts "--- Post-mapping Optimization Completed ---"

# ------------------------------------------------------------------------------
# 7. Generate Synthesis Reports
# ------------------------------------------------------------------------------
report_timing > $REPORTS_DIR/${DESIGN_NAME}_timing.rpt
report_area   > $REPORTS_DIR/${DESIGN_NAME}_area.rpt
report_gates  > $REPORTS_DIR/${DESIGN_NAME}_gates.rpt
report_power  > $REPORTS_DIR/${DESIGN_NAME}_power.rpt

# Report clock-gating insertion statistics
report_clock_gating > $REPORTS_DIR/${DESIGN_NAME}_clock_gating.rpt

# Check design warnings and errors
check_design > $REPORTS_DIR/${DESIGN_NAME}_check_design.rpt

# ------------------------------------------------------------------------------
# 8. Export Gate-Level Netlist and Constraints
# ------------------------------------------------------------------------------
# Gate-Level Netlist for Place & Route (Innovus) or gate-level simulation
write_hdl > $OUTPUTS_DIR/${DESIGN_NAME}_synth.v

# Output SDC file including synthesized clocks and constraints
write_sdc > $OUTPUTS_DIR/${DESIGN_NAME}_synth.sdc

# Export SDF (Standard Delay Format) for back-annotated timing simulation
write_sdf > $OUTPUTS_DIR/${DESIGN_NAME}_synth.sdf

puts "--- Genus Synthesis Script Completed Successfully! ---"
exit
