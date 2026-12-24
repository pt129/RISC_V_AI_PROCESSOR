// Functional mock only. Counter values have no hardware timing meaning.
#include <assert.h>
#include <stdio.h>
#include "uart.h"
static unsigned a[64], b[64], ticks;
static int out[16];
void uart_putc(char c) { putchar((unsigned char)c); }
char uart_getc(void) { int x=getchar(); assert(x!=EOF); return (char)x; }
static int lane(unsigned w, int i) { return (signed char)(w >> (8*i)); }
unsigned read_word(unsigned addr) {
    if (addr==0x30000100) return ++ticks;
    if (addr==0x40000004) return 2;
    assert(addr>=0x40000300 && addr<=0x4000033c);
    return (unsigned)out[(addr-0x40000300)/4];
}
void write_word(unsigned addr, unsigned v) {
    if (addr==0x40000000) {
        assert(v>=1 && v<=64);
        for (int p=0;p<16;p++) {
            out[p]=0;
            for (unsigned i=0;i<v;i++) out[p]+=lane(a[i],p/4)*lane(b[i],p%4);
        }
    } else {
        assert(addr>=0x40000100 && addr<0x40000300);
        (addr<0x40000200?a:b)[(addr&255)/4]=v;
    }
}
void matrix_benchmark(void);
int product_example(void);
int main(void) {
    setbuf(stdout,NULL);
    assert(product_example()==0);
    int cmd;
    while ((cmd=getchar())!=EOF) { assert(cmd=='e'); matrix_benchmark(); }
    return 0;
}
