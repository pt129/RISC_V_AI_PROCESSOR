#include "uart.h"
#include "matrix_accel.h"

// One request at a time. Each input uses at most 128 bytes.
static signed char a[128], b[128];

static unsigned now(void)
{
    __asm__ volatile ("" ::: "memory");
#ifdef MATRIX_HOST_TEST
    extern unsigned read_word(unsigned);
    unsigned t = read_word(0x30000100u);
#else
    unsigned t = *(volatile const unsigned *)0x30000100u;
#endif
    __asm__ volatile ("" ::: "memory");
    return t;
}

static void send32(unsigned v)
{
    for (unsigned i = 0; i < 4; ++i) {
        uart_putc((char)(v & 255u));
        v >>= 8;
    }
}

// RV32I has no MUL. Widen before taking the magnitude of -128.
static int product(int x, int y)
{
    if (y < 0) { x = -x; y = -y; }
    int p = 0;
    while (y) {
        if (y & 1) p += x;
        x += x;
        y >>= 1;
    }
    return p;
}

static void software(unsigned k, int *out)
{
    const signed char *row = a;
    for (unsigned r = 0; r < 4; ++r, row += k) {
        for (unsigned j = 0; j < 4; ++j) {
            int sum = 0;
            for (unsigned i = 0; i < k; ++i)
                sum += product(row[i], b[(i << 2) + j]);
            *out++ = sum;
        }
    }
}

void matrix_benchmark(void)
{
    int out[16];
    struct matrix_cycles hw;
    uart_putc((char)0xA6);
    unsigned k = (unsigned char)uart_getc();
    if (!k || k > 32) { uart_putc((char)0xE1); return; }
    uart_putc(6);
    for (unsigned bank = 0; bank < 2; ++bank) {
        signed char *dst = bank ? b : a;
        for (unsigned i = 0; i < (k << 2); ++i) {
            dst[i] = (signed char)uart_getc();
            uart_putc(6);
        }
    }

    unsigned start = now();
    software(k, out);
    unsigned sw = now() - start;
    uart_putc(0x5B);
    send32(sw);
    for (unsigned i = 0; i < 16; ++i) send32((unsigned)out[i]);

    // Reuse the same output array. UART is outside both timed sections.
    int rc = matrix_run(a, b, k, out, &hw);
    uart_putc((char)rc);
    if (rc) return;
    send32(hw.command_poll);
    send32(hw.total);
    for (unsigned i = 0; i < 16; ++i) send32((unsigned)out[i]);
}
