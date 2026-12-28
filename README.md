# Asynchronous FIFO (SystemVerilog)

An 8-bit, 8-deep FIFO that passes data safely between two unrelated clock domains.

## Features
- Parameterized data width (`DW`) and address width (`AW`)
- Gray-code read and write pointers
- Two flip-flop synchronizers for clock domain crossing
- Registered `full` and `empty` flags
- Self-checking testbench with fill, drain and random traffic
- Immediate assertions: one-bit Gray pointer changes, no overflow, no access when full or empty
- Functional coverage of six corner cases using counters

## Files
| File | Description |
|---|---|
| `design.sv` | FIFO RTL |
| `testbench.sv` | Testbench with scoreboard |
| `waveform.png` | Simulation waveform |
| `log.png` | Simulation log |

## Simulation
Tool: Icarus Verilog 12.0. Write clock 100 MHz, read clock 62.5 MHz.

```
iverilog -g2012 design.sv testbench.sv -o fifo.out
vvp fifo.out
```

Result: 76 writes, 76 reads, 0 errors.

![Waveform](waveform.png)

![Simulation log](log.png)

## EDA Playground
Link: https://edaplayground.com/x/dsp7

## Physical Design (RTL to GDSII)

- Tool: OpenLane 1.0.2, SkyWater 130 nm PDK
- Files: `config.json`, `async_fifo.sdc`
- Clocks: wclk 10 ns, rclk 14 ns (asynchronous)
- Die area: 200 x 200 µm
- Magic DRC violations: 0
- LVS: clean
- Setup/hold violations (typical corner): none
- Antenna violations: 1 (reduced from 4 using diode insertion)

Note: `design.sv` was saved as `src/async_fifo.v` for the OpenLane run.

![Layout](layout.png)
