#include "Vmatrix_mmio.h"
#include <cstdio>
#include <cstdlib>
#include <string>
extern "C" {
#include "matrix_accel.h"
}
static Vmatrix_mmio dut;
static unsigned ticks=0xffffff80u, mode=0;
static std::string logtext;
static void check(bool ok) { if(!ok) std::abort(); }
static void edge() {
    dut.clk=1; dut.eval(); dut.clk=0; dut.eval(); ++ticks;
}
extern "C" void uart_putc(char c){logtext+=c;}
extern "C" unsigned read_word(unsigned address) {
    if(address==0x30000100) {unsigned t=ticks; edge(); return t;}
    if(mode && address==0x40000004) return mode==1 ? 1 : mode==2 ? 4 : 0;
    dut.addr=address; dut.mem_read=1; dut.eval();
    check(!dut.access_fault);
    unsigned data=dut.read_data; edge(); dut.mem_read=0; return data;
}
extern "C" void write_word(unsigned address,unsigned data) {
    if(mode) return;
    dut.addr=address;dut.write_data=data;dut.mem_write=1;dut.eval();
    check(!dut.access_fault);edge();dut.mem_write=0;
}
int main(){
    dut.f3=2; dut.reset=1; dut.mem_read=0;dut.mem_write=0;edge();dut.reset=0;
    matrix_demo();
    check(logtext.find("MATRIX PASS")!=std::string::npos);
    check(logtext.find("00000013 FFFFFFEA 00000001 00000002")!=std::string::npos);
    puts("PASS: UART demo and signed hex output");
    signed char a[256],b[256]; int c[16]; matrix_cycles t;
    for(int n=1;n<=64;n++){
        for(int i=0;i<n*4;i++){a[i]=(i*71+n*9)%256-128;b[i]=(i*13+n*23)%256-128;}
        check(matrix_run(a,b,n,c,&t)==0 && t.total>t.command_poll && t.command_poll>0);
        for(int r=0;r<4;r++) for(int j=0;j<4;j++){
            int sum=0;for(int i=0;i<n;i++)sum+=a[r*n+i]*b[i*4+j];
            check(c[4*r+j]==sum);
        }
    }
    puts("PASS: RTL vs C reference, K=1..64, 1024 signed results");
    check(matrix_run(a,b,0,c,&t)==1 && matrix_run(a,b,65,c,&t)==1);
    for(mode=1;mode<=3;mode++) check(matrix_run(a,b,2,c,&t)==int(mode+1));
    puts("PASS: argument checks and injected busy, error, timeout responses");
}
