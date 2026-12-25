.section .text.start, "ax"

.global _start

.option norvc
.option norelax

_start:

    # Initialize stack pointer
    la sp, _stack_top


    # Copy initialized data from ROM to RAM

    la t0, _data_load
    la t1, _data_start
    la t2, _data_end

copy_data:

    bgeu t1, t2, clear_bss_init

    lw t3, 0(t0)
    sw t3, 0(t1)

    addi t0, t0, 4
    addi t1, t1, 4

    j copy_data


clear_bss_init:

    la t0, _bss_start
    la t1, _bss_end


clear_bss:

    bgeu t0, t1, run_main

    sw zero, 0(t0)

    addi t0, t0, 4

    j clear_bss


run_main:

    call main


halt:

    j halt
