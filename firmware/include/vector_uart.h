#ifndef VECTOR_UART_H
#define VECTOR_UART_H

#define VECTOR_MAX_LENGTH    64

#define VECTOR_READY         0xA5
#define VECTOR_ACK           0x06
#define VECTOR_RESULT        0x5A
#define VECTOR_BAD_LENGTH    0xE1

void vector_uart_run(void);

#endif

