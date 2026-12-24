#ifndef GPIO_H
#define GPIO_H

#define GPIO_LED \
    (*(volatile unsigned int *)0x20000000u)

#define GPIO_SWITCH \
    (*(volatile const unsigned int *)0x20000004u)

static inline void gpio_write(unsigned int value)
{
    GPIO_LED = value & 0xFFFFu;
}

static inline unsigned int gpio_read(void)
{
    return GPIO_SWITCH & 0xFFFFu;
}

#endif
