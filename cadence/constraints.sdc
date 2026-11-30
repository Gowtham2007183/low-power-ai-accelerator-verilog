# ==============================================================================
# Synopsys Design Constraints (SDC) for AI Accelerator
# Set up for Logic Synthesis (Genus) and Physical Design (Innovus)
# Target Clock: 200 MHz (5.0 ns period)
# ==============================================================================

# 1. Define Clock Constraints
create_clock -name clk -period 5.0 [get_ports clk]

# Clock Uncertainty (Jitter, Skew) - 150ps for setup, 50ps for hold
set_clock_uncertainty -setup 0.15 [get_clocks clk]
set_clock_uncertainty -hold  0.05 [get_clocks clk]

# Clock Transition (Rise/Fall times)
set_clock_transition 0.12 [get_clocks clk]

# 2. Input/Output Delays (Relative to clk)
# Assume inputs arrive 1.0 ns after clock edge
set_input_delay -clock clk -max 1.0 [remove_from_collection [all_inputs] [get_ports clk]]
set_input_delay -clock clk -min 0.1 [remove_from_collection [all_inputs] [get_ports clk]]

# Assume outputs require 1.0 ns setup time before clock edge
set_output_delay -clock clk -max 1.0 [all_outputs]
set_output_delay -clock clk -min 0.1 [all_outputs]

# 3. Environment Constraints (Load and Driving Cell)
# Assign output load capacity (e.g., 10fF)
set_load 0.010 [all_outputs]

# Set Max Transition & Fanout constraints for low-power and signal integrity
set_max_transition 0.5   [current_design]
set_max_fanout     20    [current_design]

# 4. Power Constraints
# Target leakage and dynamic power optimization (can be tuned in Genus)
set_max_area 0
