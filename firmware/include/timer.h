#ifndef TIMER_H
#define TIMER_H

#define TIMER_COUNTER \
    (*(volatile const unsigned int *)0x30000100u)


static inline unsigned int timer_read(void)
{
    return TIMER_COUNTER;
}

#endif
