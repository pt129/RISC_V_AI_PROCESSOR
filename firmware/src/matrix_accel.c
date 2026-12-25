#include "matrix_accel.h"
#include "uart.h"

_Static_assert(sizeof(unsigned) == 4 && sizeof(int) == 4, "32-bit words required");
#define COMMAND 0x40000000u
#define STATUS  0x40000004u
#define BANK_A  0x40000100u
#define BANK_B  0x40000200u
#define RESULTS 0x40000300u
#define COUNTER 0x30000100u

#ifdef MATRIX_HOST_TEST
extern unsigned read_word(unsigned address);
extern void write_word(unsigned address, unsigned data);
#else
static inline unsigned read_word(unsigned address)
{
    return *(volatile const unsigned *)address;
}
static inline void write_word(unsigned address, unsigned data)
{
    *(volatile unsigned *)address = data;
}
#endif

// Preserve the low eight bits of negative values before shifting.
static inline unsigned pack4(unsigned char x0, unsigned char x1,
                             unsigned char x2, unsigned char x3)
{
    return (unsigned)x0 | ((unsigned)x1 << 8) |
           ((unsigned)x2 << 16) | ((unsigned)x3 << 24);
}

int matrix_run(const signed char *a, const signed char *b, unsigned k,
               int *c, struct matrix_cycles *cycles)
{
    if (!a || !b || !c || !cycles || k == 0 || k > 64)
        return MATRIX_ARGUMENT;
    if (read_word(STATUS) & 1u)
        return MATRIX_BUSY;

    unsigned t0 = read_word(COUNTER);
    for (unsigned i = 0; i < k; ++i) {
        // A column uses stride K. B row is contiguous.
        unsigned j = i << 2;
        unsigned aw = pack4(a[i], a[i+k], a[i+k+k], a[i+k+k+k]);
        unsigned bw = pack4(b[j], b[j+1], b[j+2], b[j+3]);
        write_word(BANK_A + j, aw);
        write_word(BANK_B + j, bw);
    }

    unsigned t1 = read_word(COUNTER);
    write_word(COMMAND, k);
    // A short job can finish before the first status read. No wait for BUSY.
    for (unsigned attempt = 0; attempt < 1024; ++attempt) {
        unsigned status = read_word(STATUS);
        if (status & 4u) return MATRIX_HW_ERROR;
        if (status & 2u) {
            unsigned t2 = read_word(COUNTER);
            for (unsigned p = 0; p < 16; ++p)
                c[p] = (int)read_word(RESULTS + (p << 2));
            unsigned t3 = read_word(COUNTER);
            cycles->command_poll = t2 - t1;
            cycles->total = t3 - t0;
            return MATRIX_OK;
        }
    }
    return MATRIX_TIMEOUT;
}

static void emit(const char *s)
{
    while (*s) uart_putc(*s++);
}

static void hex32(unsigned value)
{
    for (int shift = 28; shift >= 0; shift -= 4)
        uart_putc("0123456789ABCDEF"[(value >> shift) & 15u]);
}

void matrix_demo(void)
{
    // Read-only tables in ROM. The result uses 64 bytes of stack.
    static const signed char a[8] = {1,2, 3,4, -1,0, 0,1};
    static const signed char b[8] = {5,-6,1,0, 7,-8,0,1};
    static const int expected[16] = {
        19,-22,1,2, 43,-50,3,4, -5,6,-1,0, 7,-8,0,1
    };
    int c[16];
    struct matrix_cycles timing;
    emit("MATRIX START\r\n");
    int rc = matrix_run(a, b, 2, c, &timing);
    if (rc) {
        emit("MATRIX ERROR 0x");
        hex32((unsigned)rc);
        emit("\r\n");
        return;
    }
    unsigned mismatch = 0;
    for (unsigned i = 0; i < 16; ++i) {
        if (c[i] != expected[i]) mismatch = 1;
        hex32((unsigned)c[i]);
        if ((i & 3u) == 3u) emit("\r\n");
        else uart_putc(' ');
    }
    emit("CMD_POLL=0x");
    hex32(timing.command_poll);
    emit(" TOTAL=0x");
    hex32(timing.total);
    emit(mismatch ? "\r\nMATRIX FAIL\r\n" : "\r\nMATRIX PASS\r\n");
}
