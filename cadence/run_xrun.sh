#!/bin/bash
# ==============================================================================
# Cadence Xcelium Simulator (xrun) Run Script
# Compiles RTL and Testbench, runs simulation, and dumps waveforms (VCD).
# ==============================================================================

# Define directories
RTL_DIR="../rtl"
TB_DIR="../tb"

# Run Xcelium Simulation command
# Options:
# -sv: Enable SystemVerilog support
# -access +rwc: Enable read, write, and connectivity access for debug/VCD dumping
# -top: Define top level simulation module
# -timescale: Default simulation timescale
# -l: Name of the simulation log file
# +gui: (Optional, uncomment to run in GUI mode)

xrun -sv \
     -timescale 1ns/1ps \
     -access +rwc \
     $RTL_DIR/pe.v \
     $RTL_DIR/systolic_array.v \
     $RTL_DIR/weight_buffer.v \
     $RTL_DIR/activation_buffer.v \
     $RTL_DIR/output_buffer.v \
     $RTL_DIR/controller.v \
     $RTL_DIR/ai_accelerator_top.v \
     $TB_DIR/tb_ai_accelerator.sv \
     -top tb_ai_accelerator \
     -l simulation.log \
     "$@"

# Usage instructions:
# To run in command line:
#   chmod +x run_xrun.sh
#   ./run_xrun.sh
#
# To run in GUI (SimVision):
#   ./run_xrun.sh -gui
