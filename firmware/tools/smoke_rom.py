"""Run the actual RV32I image with functional peripherals. No timing simulation."""
from pathlib import Path
from collections import deque
import argparse
from matrix_benchmark import run_case
from custom import load

MASK = 0xffffffff

def signed(x, bits=32):
    sign = 1 << (bits-1)
    return (x & (sign-1)) - (x & sign)

class Board:
    def __init__(self, path):
        self.rom = b''.join(int(w,16).to_bytes(4,'little') for w in Path(path).read_text().split())
        assert len(self.rom)==8192
        self.ram = bytearray(1024)
        self.x = [0]*32
        self.pc = self.ticks = self.led = 0
        self.rx, self.tx = deque(), bytearray()
        self.ports = {0x40000004:0,0x20000004:0}

    def read_mem(self, addr, size):
        if addr%size: raise ValueError('misaligned load')
        if addr < len(self.rom):
            return int.from_bytes(self.rom[addr:addr+size],'little')
        if 0x10000000 <= addr < 0x10000400:
            i = addr-0x10000000
            return int.from_bytes(self.ram[i:i+size],'little')
        if addr==0x30000004: return 3 if self.rx else 1
        if addr==0x30000000: return self.rx.popleft()
        if addr==0x30000100: return self.ticks
        if addr==0x20000000: return self.led
        return self.ports[addr]

    def store(self, addr, size, v):
        if addr%size: raise ValueError('misaligned store')
        if 0x10000000 <= addr < 0x10000400:
            i = addr-0x10000000
            self.ram[i:i+size] = v.to_bytes(4,'little')[:size]
        elif addr==0x30000000: self.tx.append(v&255)
        elif addr==0x20000000: self.led=v&65535
        elif 0x40000100<=addr<0x40000300: self.ports[addr]=v
        elif addr==0x40000000:
            assert 1<=v<=64
            for p in range(16):
                total = 0
                for k in range(v):
                    a = self.ports[0x40000100+4*k] >> (8*(p//4))
                    b = self.ports[0x40000200+4*k] >> (8*(p%4))
                    total += signed(a,8)*signed(b,8)
                self.ports[0x40000300+4*p]=total&MASK
            self.ports[0x40000004]=2
        else: raise ValueError(hex(addr))

    def step(self):
        pc = self.pc
        assert 0<=pc<8192 and pc%4==0
        w = self.read_mem(pc,4)
        self.pc += 4
        self.ticks += 1
        op, rd, f = w&127, (w>>7)&31, (w>>12)&7
        a,b = self.x[(w>>15)&31],self.x[(w>>20)&31]
        imm = signed(w>>20,12)
        if op==0x37: value=w&0xfffff000
        elif op==0x17: value=pc+(w&0xfffff000)
        elif op==0x6f:
            value=pc+4
            self.pc=pc+signed(((w>>31)<<20)|(w&0xff000)|((w>>9)&0x800)|((w>>20)&0x7fe),21)
        elif op==0x67:
            value=pc+4
            self.pc=(a+imm)&0xfffffffe
        elif op==0x63:
            take={0:a==b,1:a!=b,4:signed(a)<signed(b),5:signed(a)>=signed(b),6:a<b,7:a>=b}[f]
            if take:
                self.pc=pc+signed(((w>>31)<<12)|((w<<4)&0x800)|((w>>20)&0x7e0)|(rd&30),13)
            return
        elif op==3:
            n=1<<(f&3)
            value=self.read_mem((a+imm)&MASK,n)
            if f<4: value=signed(value,n*8)
        elif op==0x23:
            self.store((a+signed(((w>>25)<<5)|rd,12))&MASK,1<<f,b)
            return
        elif op in (0x13,0x33):
            if op==0x13: b=imm&MASK
            alt=(w>>30)&1
            value=(a-b if op==0x33 and alt else a+b, a<<(b&31),
                   int(signed(a)<signed(b)), int(a<b), a^b,
                   (signed(a) if alt else a)>>(b&31),a|b,a&b)[f]
        else: raise ValueError(f'Unsupported {w:08x} at {pc:08x}')
        if rd: self.x[rd]=value&MASK

    def write(self,data):
        self.rx.extend(data)

    def read(self,n):
        for _ in range(500000):
            if len(self.tx)>=n:
                data=bytes(self.tx[:n])
                del self.tx[:n]
                return data
            self.step()
        raise TimeoutError(f'UART stalled at PC {self.pc:08x}')

if __name__=='__main__':
    root=Path(__file__).resolve().parents[1]
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--rom',default=root/'prebuilt/program.mem')
    parser.add_argument('--input',default=root/'examples/input.json')
    args=parser.parse_args()
    board=Board(args.rom)
    for _ in range(50000): board.step()
    assert b'RISC-V SYSTEM READY' in board.tx and board.led==15
    board.tx.clear()
    board.write(b'g')
    for _ in range(50000): board.step()
    assert b'MATRIX PASS' in board.tx
    board.tx.clear()
    *_,result=run_case(board,*load(args.input))
    print('PASS ROM startup, GPIO, g and e against a functional matrix model')
    for i in range(0,16,4): print(*result[i:i+4])
