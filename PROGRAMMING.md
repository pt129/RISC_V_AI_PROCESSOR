# Programming the processor and accelerator

Run commands from the repository root. Use Python 3.9+ and substitute `python` for `python3` on Windows if needed.

| Goal | What changes | Required tools |
|---|---|---|
| Check an expected product | Edit firmware/examples/input.json | Python |
| Try different matrices on hardware | Send new data to the installed firmware | Python, pySerial and a programmed board |
| Change what the CPU executes | Build C into a new ROM and regenerate the bitstream | RISC-V GCC, Make and Vivado |
| Change the accelerator | Edit the SystemVerilog and rebuild the FPGA design | Vivado |

## Run on the board

1. Connect the Urbana XC7S50 with a data-capable USB cable. In Vivado Hardware Manager, open the target and select **Program Device** for the XC7S50. Choose [firmware/prebuilt/top.bit](firmware/prebuilt/top.bit). This programs volatile FPGA memory.
2. Install the serial dependency and identify the port.

   ```sh
   python3 -m pip install -r firmware/requirements.txt
   python3 -m serial.tools.list_ports
   python3 firmware/tools/terminal.py COM6
   ```

3. Replace COM6 with your port. Press and release BTN0 when prompted. Look for `RISC-V SYSTEM READY`. Enter lowercase `g` and expect `MATRIX PASS`. Type `exit` to free the port.
4. Run a custom product. Only one application can use the serial port at a time.

   ```sh
   python3 firmware/tools/custom.py firmware/examples/input.json --port COM6
   ```

The archived files preserve the original build and its older boot menu. It accepts g and e even though they are absent from that menu. Rebuilding the included source gives the updated menu. UART uses **115200 baud, 8 data bits, no parity, 1 stop bit**, with no flow control. Reset BTN0 before retrying an interrupted transaction.

## Change the input matrices

Edit [input.json](firmware/examples/input.json). A must have four rows of K integers, and B must have K rows of four integers. Use signed values from −128 to 127. The example computes these four rows.

```text
19 -22 1 2
43 -50 3 4
-5 6 -1 0
7 -8 0 1
```

Omit `--port` to calculate the Python reference alone. To exercise the actual archived machine code with modeled peripherals, run the following command.

```sh
python3 firmware/tools/smoke_rom.py --input firmware/examples/input.json
```

The host client supports K from 1 through 64. Each serial request carries up to 32 inner entries per lane. The client splits a larger product and adds the partial results. The CPU's hardware driver supports K up to 64 in one call when operands are available locally.

## Run your own C program

Use Linux or WSL with Python 3, GNU Make and a bare-metal GCC toolchain providing riscv64-unknown-elf-gcc, objcopy, objdump and size. The Makefile targets RV32I with the ILP32 ABI. The prefix is configurable with `CROSS=`.

1. Open [product.c](firmware/examples/product.c). Its two constant input arrays are stored in ROM. Update them and the expected result, or use the output directly. The application calls the driver like this.

   ```c
   #include "matrix_accel.h"

   int multiply(const signed char *a, const signed char *b,
                unsigned k, int out[16])
   {
       struct matrix_cycles timing;
       return matrix_run(a, b, k, out, &timing);
   }
   ```

2. Compile the example and verify the ROM.

   ```sh
   make -C firmware EXAMPLE=1 verify
   python3 firmware/tools/smoke_rom.py --rom firmware/build/program.mem
   ```

   The smoke test exercises startup, g and e. The example enables the additional uppercase P command. Use the board to check P. To rebuild without that command, run `make -C firmware verify`.

3. Follow the Vivado instructions below using **build**. Program the newly generated bitstream. Reset the board, open the terminal and enter uppercase `P`. Expect `Y` if all 16 outputs matched or `N` on failure. Lowercase p reads the saved LED pattern.
4. For an independent application, edit [main.c](firmware/src/main.c). Add any new C files to SOURCES in [Makefile](firmware/Makefile) and headers to firmware/include. Preserve the UART dispatcher if you still want the Python clients. Removing it also changes which smoke tests apply.

[start.S](firmware/src/start.S) sets the stack pointer, copies initialized data to RAM, clears BSS and calls main. The [linker script](firmware/linker.ld) reserves 512 bytes of the 1 KiB RAM for the stack. The matrix benchmark uses 256 bytes of static input buffers. Keep large constants in ROM and check firmware/build/program.map for usage. The image holds 2,048 little-endian words with NOP padding. Never truncate an oversized binary.

## Create the Vivado project

Use Vivado 2022.2 with Spartan-7 device support. In a Vivado command shell choose **one** command.

```sh
vivado -mode batch -source firmware/tools/create_project.tcl -tclargs prebuilt
```

This creates `build/prebuilt/soc.xpr` using the archived ROM. For a newly compiled program use the following command instead.

```sh
vivado -mode batch -source firmware/tools/create_project.tcl -tclargs build
```

This creates `build/custom/soc.xpr` using firmware/build/program.mem. Reopen an existing project to reuse it. Verify the selected ROM in Sources before rebuilding.

For manual setup, select xc7s50csga324-1. Add sources/top.sv and the SystemVerilog modules in `sources/top's dependencies/` as design sources, excluding cpu_tb.sv. Add the XCI from its clock wizard subfolder, generate IP output products and add constraint/Urbana.xdc. Clock Wizard supplies the input clock constraint. Add exactly one program.mem as a **Memory Initialization File**. The ROM uses the basename with `$readmemh`. Keep the board top set to top.

Use firmware/tests/cpu_uart_tb.sv as a simulation source and choose cpu_uart_tb for behavioral simulation. Select Run All. The original cpu_tb.sv checks a short register program and is unsuitable for the UART firmware. The integrated test checks GPIO, arithmetic, timing, UART and matrix operations.

Run synthesis and implementation, including post-route physical optimization. Check clocks, routing, timing, unconstrained paths and DRC before generating the bitstream. Open Hardware Manager and program the resulting top.bit from the selected project's soc.runs/impl_1 directory. Repeat after every ROM change. The binary UART protocol transfers operands only.

## Commands and checks

| Command | Function |
|---|---|
| h | Help |
| 1, 0, s, p, c | LEDs on, LEDs off, switches, saved pattern, command count |
| m, a, d, M, t | Software multiply, MAC, dot product, matrix product, self-test |
| r, b | Read cycles or benchmark software |
| g | Hardware matrix demo |
| v, e | Binary vector or matrix transfer. Use the corresponding Python client |
| P | Optional C example |

```sh
make -C firmware test
python3 firmware/tools/matrix_test.py COM6
python3 firmware/tools/vector_test.py COM6
python3 firmware/tools/matrix_benchmark.py COM6 --runs 10 --seed 13
```

The first command runs offline with a native C11 compiler named cc. Synthetic model counters carry no performance meaning. The remaining commands require hardware. The benchmark writes a timestamped CSV in the current directory. To reanalyze the archived run use `python3 firmware/tools/summarize.py`.

## Memory map

| Address | Access | Purpose |
|---|---|---|
| 0x00000000–0x00001FFF | Read | Instructions and constants |
| 0x10000000–0x100003FF | Read/write | RAM and stack |
| 0x20000000, 0x20000004 | Write, read | LEDs and switches |
| 0x30000000, 0x30000004 | Read/write, read | UART data and status. Bit 0 is TX ready, bit 1 RX ready |
| 0x30000100 | Read | Cycle counter |
| 0x40000000 | Write | Start with K from 1 to 64 |
| 0x40000004 | Read | Busy, done and error in bits 0, 1 and 2 |
| 0x40000100 + 4i | Write | A column i packed with row 0 in the low byte |
| 0x40000200 + 4i | Write | B row i packed with column 0 in the low byte |
| 0x40000300 + 4(4r+c) | Read | Signed 32-bit result at row r and column c |

Use aligned 32-bit peripheral accesses. Load all operand pairs before starting. Poll done and error directly because short jobs can finish before the first status read. The [driver](firmware/src/matrix_accel.c) returns 0 on success, 1 for invalid arguments, 2 for busy, 3 for a device error and 4 for timeout.
