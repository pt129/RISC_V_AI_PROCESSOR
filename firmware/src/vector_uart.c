#include "vector_uart.h"
#include "compute.h"
#include "uart.h"

// Existing counter hardware cycle counter
#define CYCLE_COUNTER \
    (*(volatile const unsigned int *)0x30000100u)

// Storage for two signed INT8 vectors
static int8 vector_a[VECTOR_MAX_LENGTH];
static int8 vector_b[VECTOR_MAX_LENGTH];


// ========================================
// 1. Read one unsigned byte from UART
// ========================================

static unsigned char read_byte(void)
{
    return (unsigned char)uart_getc();
}


// ========================================
// 2. Send one byte through UART
// ========================================

static void write_byte(unsigned char value)
{
    uart_putc(value);
}


// ========================================
// 3. Convert received byte into signed INT8
// ========================================

static int8 decode_int8(unsigned char value)
{
    if (value >= 128)
        return (int8)((int)value - 256);

    return (int8)value;
}


// ========================================
// 4. Send a 32-bit little-endian value
// ========================================

static void send_uint32(unsigned int value)
{
    write_byte((value >>  0) & 0xFF);
    write_byte((value >>  8) & 0xFF);
    write_byte((value >> 16) & 0xFF);
    write_byte((value >> 24) & 0xFF);
}


// ========================================
// 5. Receive vectors and calculate result
// ========================================

void vector_uart_run(void)
{
    unsigned int length;
    unsigned int i;

    unsigned int start_cycles;
    unsigned int end_cycles;
    unsigned int elapsed_cycles;

    int32 result;


    // Step 1: Tell Python that FPGA is ready

    write_byte(VECTOR_READY);


    // Step 2: Receive vector length

    length = read_byte();


    // Step 3: Validate vector length

    if ((length == 0) ||
        (length > VECTOR_MAX_LENGTH))
    {
        write_byte(VECTOR_BAD_LENGTH);
        return;
    }

    write_byte(VECTOR_ACK);


    // Step 4: Receive vector A

    for (i = 0; i < length; i++)
    {
        vector_a[i] = decode_int8(read_byte());

        write_byte(VECTOR_ACK);
    }


    // Step 5: Receive vector B

    for (i = 0; i < length; i++)
    {
        vector_b[i] = decode_int8(read_byte());

        write_byte(VECTOR_ACK);
    }


    // Step 6: Measure computation time

    start_cycles = CYCLE_COUNTER;

    result = dot_product(
        vector_a,
        vector_b,
        length
    );

    end_cycles = CYCLE_COUNTER;

    elapsed_cycles = end_cycles - start_cycles;


    // Step 7: Transmit result packet

    write_byte(VECTOR_RESULT);

    send_uint32((unsigned int)result);

    send_uint32(elapsed_cycles);
}
