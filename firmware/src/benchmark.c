#include "benchmark.h"
#include "compute.h"
#include "timer.h"
#include "uart.h"


#define REPEAT_COUNT 100u


// ===================================
// Test operands
// ===================================

static const int8 vector_a[4] = {
    2, 3, -1, 4
};

static const int8 vector_b[4] = {
    5, -2, 3, 1
};


static const int8 matrix_a[2][2] = {
    {1, 2},
    {3, 4}
};

static const int8 matrix_b[2][2] = {
    {5, -6},
    {7, -8}
};

static int32 matrix_c[2][2];


// Prevent the compiler from discarding
// unused computation results.

static volatile int32 benchmark_sink;


// Existing function from main.c

extern void print_hex(unsigned int value);


// ===================================
// Print benchmark results
// ===================================

static void report(
    const char *name,
    uint32 cycles,
    int32 result
)
{
    uart_puts(name);

    uart_puts(" CYCLES=");

    print_hex(cycles);

    uart_puts(" RESULT=");

    print_hex((uint32)result);

    uart_puts("\r\n");
}


// ===================================
// Counter measurement overhead
// ===================================

static void benchmark_overhead(void)
{
    uint32 start;
    uint32 end;

    start = timer_read();

    end = timer_read();

    report("OVERHEAD", end - start, 0);
}


// ===================================
// Signed multiplication benchmark
// ===================================

static void benchmark_multiply(void)
{
    uint32 start;
    uint32 end;

    start = timer_read();

    for (uint32 i = 0; i < REPEAT_COUNT; i++) {

        benchmark_sink =
            multiply_int8(-13, 7);

    }

    end = timer_read();

    report(
        "MULTIPLY",
        end - start,
        benchmark_sink
    );
}


// ===================================
// MAC benchmark
// ===================================

static void benchmark_mac(void)
{
    uint32 start;
    uint32 end;

    start = timer_read();

    for (uint32 i = 0; i < REPEAT_COUNT; i++) {

        benchmark_sink =
            mac_int8(10, 3, 4);

    }

    end = timer_read();

    report(
        "MAC",
        end - start,
        benchmark_sink
    );
}


// ===================================
// Dot product benchmark
// ===================================

static void benchmark_dot(void)
{
    uint32 start;
    uint32 end;

    start = timer_read();

    for (uint32 i = 0; i < REPEAT_COUNT; i++) {

        benchmark_sink = dot_product(
            vector_a,
            vector_b,
            4
        );

    }

    end = timer_read();

    report(
        "DOT",
        end - start,
        benchmark_sink
    );
}


// ===================================
// Matrix multiplication benchmark
// ===================================

static void benchmark_matrix(void)
{
    uint32 start;
    uint32 end;

    start = timer_read();

    for (uint32 i = 0; i < REPEAT_COUNT; i++) {

        matrix_multiply_2x2(
            matrix_a,
            matrix_b,
            matrix_c
        );

        benchmark_sink = matrix_c[0][0];

    }

    end = timer_read();

    report(
        "MATRIX",
        end - start,
        benchmark_sink
    );
}


// ===================================
// Main benchmark interface
// ===================================

void benchmark_all(void)
{
    uart_puts("\r\nBENCHMARK START\r\n");

    uart_puts("REPEAT=");

    print_hex(REPEAT_COUNT);

    uart_puts("\r\n");

    benchmark_overhead();

    benchmark_multiply();

    benchmark_mac();

    benchmark_dot();

    benchmark_matrix();

    uart_puts("BENCHMARK END\r\n");
}
