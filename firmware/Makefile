CROSS = riscv64-unknown-elf-

CC      = $(CROSS)gcc
OBJCOPY = $(CROSS)objcopy
OBJDUMP = $(CROSS)objdump
SIZE    = $(CROSS)size

CFLAGS = -march=rv32i \
         -mabi=ilp32 \
         -mno-relax \
         -msmall-data-limit=0 \
         -Os \
         -g \
         -ffreestanding \
         -fno-builtin \
         -fno-stack-protector \
         -ffunction-sections \
         -fdata-sections \
         -nostdlib \
         -nostartfiles

LDFLAGS = -T linker.ld \
          -Wl,--no-relax \
          -Wl,--gc-sections \
          -Wl,-Map=build/program.map

PYTHON ?= python3
CFLAGS += -Iinclude
SOURCES = src/start.S src/main.c src/uart.c src/compute.c src/benchmark.c src/vector_uart.c
SOURCES += src/matrix_benchmark.c src/matrix_accel.c
ifeq ($(EXAMPLE),1)
SOURCES += examples/product.c
CFLAGS += -DPRODUCT_EXAMPLE
endif

.PHONY: all clean verify test FORCE
all: build/program.mem build/program.dump

# Always relink so switching EXAMPLE cannot reuse an incompatible image.
build/program.elf: $(SOURCES) $(wildcard include/*.h) linker.ld Makefile FORCE
	mkdir -p build
	$(CC) $(CFLAGS) $(LDFLAGS) $(SOURCES) -o $@
	$(SIZE) $@

build/program.bin: build/program.elf
	$(OBJCOPY) -O binary -j .text -j .rodata -j .data $< $@

build/program.mem: build/program.bin tools/bin_to_hex.py
	$(PYTHON) tools/bin_to_hex.py build

build/program.dump: build/program.elf
	$(OBJDUMP) -d -S $< > $@

verify: all
	$(PYTHON) tools/check_rom.py build

test:
	$(PYTHON) tools/check_rom.py
	$(PYTHON) tools/smoke_rom.py
	$(PYTHON) tools/test_host.py

clean:
	rm -f build/program.elf build/program.bin build/program.mem build/program.dump build/program.map
