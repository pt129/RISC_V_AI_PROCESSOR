OUTPUT_ARCH(riscv)
ENTRY(_start)

MEMORY
{
    ROM (rx) : ORIGIN = 0x00000000, LENGTH = 8K
    RAM (rw) : ORIGIN = 0x10000000, LENGTH = 1K
}

SECTIONS
{
    .text :
    {
        KEEP(*(.text.start))
        *(.text)
        *(.text.*)

        . = ALIGN(4);

    } > ROM


    .rodata :
    {
        *(.rodata)
        *(.rodata.*)
        *(.srodata)
        *(.srodata.*)

        . = ALIGN(4);

    } > ROM


    .data ALIGN(ORIGIN(RAM), 4) :
    {
        _data_start = .;

        *(.data)
        *(.data.*)
        *(.sdata)
        *(.sdata.*)

        . = ALIGN(4);

        _data_end = .;

    } > RAM AT > ROM

    _data_load = LOADADDR(.data);


    .bss (NOLOAD) :
    {
        . = ALIGN(4);

        _bss_start = .;

        *(.bss)
        *(.bss.*)
        *(.sbss)
        *(.sbss.*)
        *(COMMON)

        . = ALIGN(4);

        _bss_end = .;

    } > RAM


    _stack_top = ORIGIN(RAM) + LENGTH(RAM);

    _stack_bottom = _stack_top - 512;

    ASSERT(_bss_end <= _stack_bottom,
           "RAM overflow: insufficient stack space")
}
