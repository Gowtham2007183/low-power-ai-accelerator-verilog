# Low-Power AI Accelerator Core in Verilog (INT8 Systolic Array)

[![Verilog](https://img.shields.io/badge/Language-Verilog%20%2F%20SystemVerilog-blue.svg)](https://en.wikipedia.org/wiki/Verilog)
[![Architecture](https://img.shields.io/badge/Architecture-Weight--Stationary%20Systolic%20Array-orange.svg)](#)
[![Precision](https://img.shields.io/badge/Precision-Signed%20INT8%20%2F%2020--bit%20Acc-green.svg)](#)
[![Simulation](https://img.shields.io/badge/Verification-Self--Checking%20Testbench%20PASSED-brightgreen.svg)](#)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

A synthesizable, hardware-efficient **Weight-Stationary Systolic Array AI Accelerator** designed from scratch in Verilog/SystemVerilog. Specifically optimized for deep learning edge inference workloads where power and memory bandwidth are strictly constrained.

---

## 📌 Architectural Overview

Deep learning matrix multiplications ($Y = A \times W$) require millions of MAC (Multiply-Accumulate) operations. Moving weights back and forth between off-chip DRAM and compute units burns significant energy. This design implements a **Weight-Stationary (WS)** dataflow where kernel weights remain stationary inside each Processing Element (PE), maximizing local data reuse and minimizing off-chip memory fetch penalties.

```
       Activations (Streamed Row-wise with 1-cycle skew)
             a0       a1       a2       a3
             │        │        │        │
             ▼        ▼        ▼        ▼
       ┌──────────┬──────────┬──────────┬──────────┐
  w0 ──► [PE 0,0] ──► [PE 0,1] ──► [PE 0,2] ──► [PE 0,3] ──►
       ├──────────┼──────────┼──────────┼──────────┤
  w1 ──► [PE 1,0] ──► [PE 1,1] ──► [PE 1,2] ──► [PE 1,3] ──►
       ├──────────┼──────────┼──────────┼──────────┤
  w2 ──► [PE 2,0] ──► [PE 2,1] ──► [PE 2,2] ──► [PE 2,3] ──►
       ├──────────┼──────────┼──────────┼──────────┤
  w3 ──► [PE 3,0] ──► [PE 3,1] ──► [PE 3,2] ──► [PE 3,3] ──►
       └──────────┴──────────┴──────────┴──────────┘
             │        │        │        │
             ▼        ▼        ▼        ▼
       Partial Sums Accumulate Vertically Down Columns
```

---

## 🚀 Key Features

* **Arithmetic Core (MAC):** Standalone signed INT8 Multiply-Accumulate unit with a 20-bit accumulator to guarantee zero overflow during 8-element matrix products.
* **Weight-Stationary Systolic Array:** Available in modular **4×4** and **8×8** 2D PE grids.
* **Low-Power Operand Gating (Zero-Skipping):** Built-in zero-detection logic combinationally clamps multiplier inputs to zero whenever activation or weight is zero, saving dynamic switching power in sparse neural networks.
* **Integrated Non-Linear Activation (ReLU):** Parallel signed $\max(0, x)$ units with run-time bypass control for linear layers.
* **Spatial Dimension Reduction (2×2 Max Pooling):** Downsamples 8×8 feature maps into 4×4 outputs on-the-fly, cutting output buffer footprint and memory write bandwidth by 4×.
* **On-Chip Memory Buffers & FSM:** Dual-port SRAM buffer models for activations, weights, and results, coordinated by a 4-state sequencer FSM (`IDLE` $\rightarrow$ `LOAD_WEIGHTS` $\rightarrow$ `COMPUTE` $\rightarrow$ `DONE`).

---

## ⚡ Low-Power Technique: Zero-Skipping (Operand Gating)

In Convolutional Neural Networks (CNNs), activations and pruned weights can exhibit 50% to 70% sparsity (zeros). In conventional multiplier architectures:
$$P_{\text{dynamic}} = \alpha \cdot C \cdot V^2 \cdot f$$
Even multiplying by zero causes internal adder logic and Wallace-tree nets to toggle, burning dynamic power $\alpha$.

### Implementation in `mac.v`:
```verilog
// Detect if either operand is zero
wire skip_mult = (in_act == 8'd0) || (in_wgt == 8'd0);

// Gate multiplier inputs to suppress switching activity
wire signed [7:0] gated_act = skip_mult ? 8'd0 : in_act;
wire signed [7:0] gated_wgt = skip_mult ? 8'd0 : in_wgt;

// Clean multiplication with 0 toggles on sparse cycles
wire signed [15:0] product  = gated_act * gated_wgt;
```
For the area overhead of a few gates (OR + MUX), this technique suppresses up to **~60% of multiplier switching activity** on sparse tensors.

---

## 📂 Repository Structure

```
├── rtl/                        # Synthesizable RTL Source Files
│   ├── mac.v                   # Signed INT8 MAC with operand gating
│   ├── pe.v                    # Processing Element (Weights + MAC + registers)
│   ├── systolic_array.v        # 4x4 Systolic Array mesh
│   ├── systolic_array_8x8.v    # 8x8 Systolic Array mesh
│   ├── relu.v                  # Signed 20-bit ReLU activation
│   ├── pooling.v               # 2x2 Max Pooling unit
│   ├── sram_buffer_v2.v        # Dual-port SRAM buffers (Act, Wgt, Out)
│   ├── controller_v2.v         # Central FSM sequencer
│   └── ai_accelerator_v2_top.v # Top-level wrapper integrating array, ReLU & Pooling
│
├── tb/                         # Verification Environments
│   ├── tb_mac.sv               # Standalone unit testbench for MAC
│   ├── tb_ai_accelerator.sv    # Testbench for 4x4 array
│   └── tb_ai_accelerator_v2.sv # SystemVerilog testbench for 8x8 full suite
│
├── cadence/                    # ASIC Synthesis & Physical Design Scripts
│   ├── constraints.sdc         # SDC Timing constraints (200 MHz)
│   ├── upf_power_intent.upf    # UPF 2.0 power gating intent
│   ├── genus_synth_v2.tcl      # Logic synthesis script with ICG insertion
│   └── innovus_pnr_v2.tcl      # Place & Route script (Floorplan, CTS, NanoRoute)
└── README.md
```

---

## 🧪 Verification & Simulation

The testbench (`tb/tb_ai_accelerator_v2.sv`) verifies the entire hardware pipeline against a software golden matrix reference across three distinct operational modes:

1. **Mode 1 (Linear Mode):** Multiplies signed $8 \times 8$ matrices, verifying exact accumulation against golden matrix references.
2. **Mode 2 (ReLU Activation):** Checks that negative outputs are clamped to zero while positive values pass unchanged.
3. **Mode 3 (ReLU + 2×2 Max Pooling):** Computes $8 \times 8$ matrix product, applies ReLU, and downsamples to a $4 \times 4$ pooled output.

### Running with Icarus Verilog (`iverilog`):
```bash
cd tb
iverilog -g2012 -o sim_accel ../rtl/*.v tb_ai_accelerator_v2.sv
vvp sim_accel
```

### Running with Cadence Xcelium (`xrun`):
```bash
cd cadence
./run_xrun.sh
```

### Running on EDA Playground:
1. Copy all `rtl/*.v` files into the **Design** pane.
2. Copy `tb/tb_ai_accelerator_v2.sv` into the **Testbench** pane.
3. Choose **Icarus Verilog** or **Synopsys VCS / Cadence Xcelium**, check SystemVerilog, and click **Run**.

---

## 📊 Verification Output Log Sample

```text
[TB_V2] Applying Reset...
[TB_V2] Reset Released.
[TB_V2] Computing Golden References...

--- [TB_V2] STARTING TEST MODE 1: Linear Mode (No ReLU, No Pooling) ---
[TB_V2] Loading weights to Weight Buffer...
[TB_V2] Loading activations to Activation Buffer...
[TB_V2] Triggering AI Accelerator...
[TB_V2] Accelerator is busy computing...
[TB_V2] Computation complete!
[TB_V2] TEST MODE 1 PASSED SUCCESSFULLY!

--- [TB_V2] STARTING TEST MODE 2: ReLU Activation Enabled ---
[TB_V2] Computation complete!
[TB_V2] TEST MODE 2 PASSED SUCCESSFULLY!

--- [TB_V2] STARTING TEST MODE 3: ReLU + 2x2 Max Pooling Enabled ---
[TB_V2] Computation complete!
[TB_V2] Pooled Row 0 outputs (ReLU+Pool): [100, 50, ...]
[TB_V2] TEST MODE 3 PASSED SUCCESSFULLY!

==========================================================
[TB_V2] CONGRATULATIONS! ALL AI ACCELERATOR V2 TESTS PASSED!
==========================================================
```

---

## 📜 License
This project is open-sourced under the [MIT License](LICENSE).
Feel free to use it for learning, research, or further ASIC/FPGA prototyping.
