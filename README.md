# Basys 3 FPGA Matrix Multiplier

A small, synthesizable 4×4 signed-int8 matrix-multiplication accelerator for the
Basys 3 (Artix-7). Sixteen processing elements compute one output element each,
so a matrix multiply takes four MAC rounds after launch. The accelerator
exposes its cycle count and result through a simple busy/done interface.

## Repository layout

- `rtl/matrix_multiplier.sv` — parameterized matrix-multiplier core (default 4×4).
- `rtl/basys3_top.sv` — Basys 3 demo using fixed example matrices; BTN_U starts
  a calculation, LED0 latches completion, LED1 indicates activity, LED[15:2]
  show the low 14 bits of the output-matrix XOR checksum, and the seven-segment
  display shows the cycle count in hexadecimal.
- `constraints/basys3.xdc` — Basys 3 clock, button, LED, and display pins.
- `tb/matrix_multiplier_tb.sv` — self-checking simulation, including signed
  edge cases.
- `tools/benchmark.py` — pure-Python reference benchmark with FPGA latency
  derived from the measured RTL cycle count and selected clock frequency.
- `scripts/build_vivado.tcl` — batch synthesis, implementation, bitstream, and
  vectorless power-estimate reports for Vivado.

## Simulate

With Icarus Verilog installed:

```sh
mkdir -p build
iverilog -g2012 -s matrix_multiplier_tb -o build/matrix_multiplier_tb.vvp \
  rtl/matrix_multiplier.sv tb/matrix_multiplier_tb.sv
vvp build/matrix_multiplier_tb.vvp
```

The testbench checks all 16 outputs against an independent reference and
asserts that the reported launch-to-completion latency is five clock cycles:
one launch cycle and four MAC cycles.
At the core interface, pulse `start` for one clock and keep both input matrices
stable until `done` is asserted.

## Build for Basys 3

With Vivado installed and available as `vivado` on `PATH`:

```sh
vivado -mode batch -source scripts/build_vivado.tcl
```

This targets the Basys 3 part `xc7a35tcpg236-1` and writes the bitstream plus
timing and vectorless power reports under `build/basys3/`. Program
`build/basys3/basys3_matrix_multiplier.bit` onto the board. Press BTN_U to
calculate the included example; BTN_C resets the design.

## Benchmark

Run the same fixed matrices through a standard-library Python implementation:

```sh
python3 tools/benchmark.py --iterations 20000 --clock-hz 100000000
```

The output reports Python CPU time, estimated FPGA latency from the RTL cycle
count, throughput, and the corresponding speedup. The FPGA latency is a
cycle-count calculation, not an on-board timing measurement; use Vivado timing
reports to confirm the implemented clock frequency.

For an energy-per-matrix comparison, supply measured average powers for the
host CPU and the FPGA board while running the workload:

```sh
python3 tools/benchmark.py --iterations 20000 --clock-hz 100000000 \
  --cpu-power-w 35 --fpga-power-mw 1800
```

Power values are user-supplied measurements (for example, from a USB power
meter); the script does not invent or infer actual board power. Vivado's
vectorless power report is an estimate and is not a substitute for a board
measurement. The values in the command above are examples, not measurements.