
# Single-Precision Floating-Point Multiply-Accumulators (MACs)
This repository contains hardware implementations of Multiply-Accumulator (MAC) units using the IEEE-754 32-bit Floating-Point number format.


### Overview
The repository provides two variations of the MAC unit. Both designs share the exact same architecture, with the only difference being the internal multiplier module:

- Exact MAC: Implements a precise floating-point multiplier for standard, high-accuracy computations.
- Approximate MAC: Implements an approximate floating-point multiplier, designed for applications where exact precision can be traded for reduced area usage [1].

They are using 32-bit Floating-Point number format.

Both MACs have a same architecture, the only difference is the multiplier.

### Tools
1. Icarus Verilog (iverilog)
2. GTKWave

### How to Run:
- Exact MAC simulation:
```bash
make all
```

- Approximate MAC simulation:
```bash
make all SIM_INSTANCE=fp_approximate_mac_sim
```

### Reference:

[1] Z. Niu, T. Zhang, H. Jiang, B. F. Cockburn, L. Liu and J. Han, "Hardware-Efficient Logarithmic Floating-Point Multipliers for Error-Tolerant Applications," in IEEE Transactions on Circuits and Systems I: Regular Papers, vol. 71, no. 1, pp. 209-222, Jan. 2024, doi: 10.1109/TCSI.2023.3326329.