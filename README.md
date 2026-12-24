# RISC-V processor with an INT8 matrix accelerator

A single-cycle RV32I processor runs bare-metal C on an Urbana Spartan-7 FPGA. The CPU controls the LEDs, switches and serial interface, and offloads signed matrix multiplication to 16 parallel multiply-accumulate units.

**Measured result** · A 4×32 by 32×4 multiplication took a median **1,116 cycles** through the accelerator driver versus **27,951 cycles** in RV32I software. The median paired speedup was **25.05×** over ten trials. Both measurements exclude UART transfers.

[Programming guide](PROGRAMMING.md) · [Firmware entry point](firmware/src/main.c) · [Accelerator API](firmware/include/matrix_accel.h) · [Raw measurements](firmware/results/matrix_cycles.csv)

## Try it in a minute

From the repository root, run these commands with Python 3.9 or newer. No FPGA or third-party Python packages are required.

```sh
python3 firmware/tools/smoke_rom.py
python3 firmware/tools/summarize.py
```

The first command boots the supplied ROM in a functional RV32I model, checks GPIO and the matrix demo, then sends [sample matrices](firmware/examples/input.json) through the emulated UART. The second command recomputes the recorded hardware results. The model does not measure FPGA timing.

With an Urbana XC7S50 board, program [top.bit](firmware/prebuilt/top.bit) over JTAG and follow the [board instructions](PROGRAMMING.md#run-on-the-board). To change the C code, start with [the custom program](PROGRAMMING.md#run-your-own-c-program).

## Repository layout

| Path | Purpose |
|---|---|
| [sources/top.sv](sources/top.sv) | Board I/O, Clock Wizard, reset synchronization and CPU instance |
| [sources/top's dependencies/](sources/top%27s%20dependencies/) | CPU datapath, control, memory, bus, peripherals, matrix engine and clock IP |
| [constraint/Urbana.xdc](constraint/Urbana.xdc) | Board pin assignments and voltage settings |
| [firmware/src/](firmware/src/) | Startup assembly, command loop, UART, compute routines, driver and benchmarks |
| [firmware/include/](firmware/include/) | Driver declarations, GPIO and cycle counter access |
| [firmware/Makefile](firmware/Makefile) and [linker.ld](firmware/linker.ld) | RV32I build and memory layout |
| [firmware/tools/](firmware/tools/) | ROM conversion, project setup, serial clients, emulator and tests |
| [firmware/examples/](firmware/examples/) | Editable matrix inputs and a C application |
| [firmware/tests/](firmware/tests/) | CPU UART testbench, host peripheral model and driver test harness |
| [firmware/prebuilt/](firmware/prebuilt/) | Archived bitstream, ROM, binary and checksums |
| [firmware/results/](firmware/results/) | Recorded benchmark trials |

## How a matrix request travels

```mermaid
flowchart TD
    Host[Python client] <-->|115200 baud| U[UART]
    U <--> L[Peripheral bus]
    L <--> B[SoC bus]
    CPU[RV32I CPU] <--> B
    CPU --> ROM[8 KiB ROM]
    L --> P[RAM, GPIO and cycle counter]
    B <--> M[Matrix registers]
    M --> A[Packed operand banks]
    A --> MAC[16 signed INT8 MACs]
    MAC --> C[16 INT32 results]
    C --> M
```

For each inner index, the accelerator broadcasts one column of A and one row of B. Each MAC accumulates one output element. The driver packs operands, writes the banks, starts the job, polls status and reads the 4×4 result.

## Measured performance

The archived Vivado 2022.2 implementation on XC7S50-CSGA324-1 used 4,075 LUTs, 1,751 registers and 16 DSPs. The 100 MHz board input drives a 50 MHz CPU clock. Post-route optimization left +0.162 ns setup slack and +0.045 ns hold slack on the specified constraints. External delays were unspecified for 18 inputs and 17 outputs.

| K | Tiles | RV32I cycles | Command + poll | Accelerator path cycles | Median speedup |
|--:|--:|--:|--:|--:|--:|
| 1 | 1 | 1,011 | 11 | 151 | 6.70× |
| 2 | 1 | 1,933 | 18 | 188 | 10.28× |
| 4 | 1 | 3,705 | 18 | 248 | 14.94× |
| 8 | 1 | 7,081 | 18 | 368 | 19.24× |
| 16 | 1 | 14,077 | 32 | 622 | 22.63× |
| 32 | 1 | 27,951 | 46 | 1,116 | 25.05× |
| 64 | 2 | 55,966 | 92 | 2,232 | 25.07× |

The software baseline uses signed shift-and-add multiplication. Each row summarizes ten trials with seed 13. Speedup is the median of individual software-to-accelerator ratios. At K=32, command and polling accounted for 46 cycles. The remaining 1,070 cycles include packing, transfers, result reads and timing overhead.

For K=64 the host combines two K=32 transactions. The table sums their cycle counts and excludes host addition. Use K≤32 for single-request comparisons.
