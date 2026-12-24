#include "uart.h"

#define UART_DATA \
    (*(volatile unsigned int *)0x30000000u)

#define UART_STATUS \
    (*(volatile unsigned int *)0x30000004u)

#define UART_TX_READY  (1u << 0)
#define UART_RX_READY  (1u << 1)


void uart_putc(char c)
{
    while (!(UART_STATUS & UART_TX_READY)) {
    }

    UART_DATA = (unsigned char)c;
}


char uart_getc(void)
{
    while (!(UART_STATUS & UART_RX_READY)) {
    }

    return (char)UART_DATA;
}


void uart_puts(const char *str)
{
    while (*str != '\0') {

        uart_putc(*str);

        str++;
    }
}
