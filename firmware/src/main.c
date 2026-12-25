#include "uart.h"
#include "gpio.h"
#include "compute.h"
#include "vector_uart.h"

// Timing and benchmark helpers
#include "timer.h"
#include "benchmark.h"

// Matrix accelerator interface
#include "matrix_accel.h"

// ===================================
// Global variables
// ===================================

volatile unsigned int led_pattern = 0x000F;

volatile unsigned int command_count;


// ===================================
// Test vectors and matrices
// ===================================

const int8 vector_a[4] = {2, 3, -1, 4};

const int8 vector_b[4] = {5, -2, 3, 1};


const int8 matrix_a[2][2] = {
    {1, 2},
    {3, 4}
};

const int8 matrix_b[2][2] = {
    {5, -6},
    {7, -8}
};

int32 matrix_c[2][2];


// ===================================
// Output functions
// ===================================

void newline(void)
{
    uart_putc('\r');
    uart_putc('\n');
}

void matrix_benchmark(void);
#ifdef PRODUCT_EXAMPLE
int product_example(void);
#endif

void print_hex(unsigned int value)
{
    const char *digits = "0123456789ABCDEF";

    uart_puts("0x");

    for (int shift = 28; shift >= 0; shift -= 4) {

        unsigned int digit =
            (value >> shift) & 0xF;

        uart_putc(digits[digit]);
    }
}


void print_result(const char *name, int32 result)
{
    uart_puts(name);

    print_hex((uint32)result);

    newline();
}


// ===================================
// Computation tests
// ===================================

void test_multiply(void)
{
    int32 result = multiply_int8(-13, 7);

    print_result("Multiply = ", result);
}


void test_mac(void)
{
    int32 result = mac_int8(10, 3, 4);

    print_result("MAC = ", result);
}


void test_dot_product(void)
{
    int32 result = dot_product(
        vector_a,
        vector_b,
        4
    );

    print_result("Dot product = ", result);
}


void test_matrix(void)
{
    matrix_multiply_2x2(
        matrix_a,
        matrix_b,
        matrix_c
    );

    uart_puts("Matrix result:\r\n");

    for (uint32 i = 0; i < 2; i++) {

        for (uint32 j = 0; j < 2; j++) {

            print_hex((uint32)matrix_c[i][j]);

            uart_putc(' ');
        }

        newline();
    }
}


// ===================================
// Automatic arithmetic self-test
// ===================================

void self_test(void)
{
    uint32 errors = 0;

    if (multiply_int8(13, 11) != 143)
        errors++;

    if (multiply_int8(-13, 7) != -91)
        errors++;

    if (multiply_int8(-13, -7) != 91)
        errors++;

    if (multiply_int8(0, -128) != 0)
        errors++;

    if (multiply_int8(-128, -128) != 16384)
        errors++;

    if (multiply_int8(-128, 127) != -16256)
        errors++;

    if (multiply_int8(127, 127) != 16129)
        errors++;

    if (mac_int8(10, 3, 4) != 22)
        errors++;

    if (mac_int8(10, -3, 4) != -2)
        errors++;

    if (dot_product(vector_a, vector_b, 4) != 5)
        errors++;

    if (dot_product(vector_a, vector_b, 0) != 0)
        errors++;

    matrix_multiply_2x2(
        matrix_a,
        matrix_b,
        matrix_c
    );

    if (matrix_c[0][0] != 19)
        errors++;

    if (matrix_c[0][1] != -22)
        errors++;

    if (matrix_c[1][0] != 43)
        errors++;

    if (matrix_c[1][1] != -50)
        errors++;


    if (errors == 0) {

        uart_puts("ALL COMPUTE TESTS PASSED\r\n");

    }

    else {

        uart_puts("COMPUTE TEST FAILED: ");

        print_hex(errors);

        newline();
    }
}


// ===================================
// Help menu
// ===================================

void print_menu(void)
{
    uart_puts("\r\nCommands:\r\n");

    uart_puts("1 - Turn LEDs on\r\n");
    uart_puts("0 - Turn LEDs off\r\n");
    uart_puts("s - Read switches\r\n");
    uart_puts("p - Display saved pattern\r\n");
    uart_puts("c - Print command count\r\n");

    uart_puts("m - Signed multiplication\r\n");
    uart_puts("a - Multiply accumulate\r\n");
    uart_puts("d - Vector dot product\r\n");
    uart_puts("M - Matrix multiplication\r\n");
    uart_puts("t - Arithmetic self-test\r\n");
    uart_puts("r - Read cycle counter\r\n");
    uart_puts("b - Run benchmarks\r\n");
    uart_puts("v - Receive vectors and calculate dot product\r\n");

    uart_puts("g - Matrix accelerator demo\r\n");
    uart_puts("e - Binary matrix exchange\r\n");
#ifdef PRODUCT_EXAMPLE
    uart_puts("P - Custom matrix check\r\n");
#endif
    uart_puts("h - Show help\r\n");
}


// ===================================
// Main application
// ===================================

int main(void)
{
    gpio_write(led_pattern);

    uart_puts("\r\nRISC-V SYSTEM READY\r\n");

    uart_puts("RV32I MATRIX PROCESSOR\r\n");

    print_menu();

    while (1) {

        char command = uart_getc();

        if (command == '\r' || command == '\n')
            continue;

        command_count++;

        switch (command) {

            case '1':
                gpio_write(0xFFFF);
                uart_puts("LEDs ON\r\n");
                break;

            case '0':
                gpio_write(0x0000);
                uart_puts("LEDs OFF\r\n");
                break;

            case 's':
                print_result(
                    "Switches = ",
                    gpio_read()
                );
                break;

            case 'p':
                gpio_write(led_pattern);

                print_result(
                    "Pattern = ",
                    led_pattern
                );
                break;

            case 'c':
                print_result(
                    "Commands = ",
                    command_count
                );
                break;

            case 'm':
                test_multiply();
                break;

            case 'a':
                test_mac();
                break;

            case 'd':
                test_dot_product();
                break;

            case 'M':
                test_matrix();
                break;

            case 't':
                self_test();
                break;

            case 'h':
                print_menu();
                break;

            case 'r':
                print_result(
                        "Cycles = ",
                        timer_read()
                    );
                break;

            case 'b':
                benchmark_all();
                break;

            case 'v':
                vector_uart_run();
                break;

#ifdef PRODUCT_EXAMPLE
            case 'P':
                uart_putc(product_example() == 0 ? 'Y' : 'N');
                break;
#endif
            case 'g':
                matrix_demo();
                break;

            case 'e':
                matrix_benchmark();
                break;

            default:
                uart_puts("Unknown command\r\n");
                break;
        }
    }

    return 0;
}
