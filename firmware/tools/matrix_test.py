"""Run python matrix_test.py COM6 on Windows after programming the Urbana."""
import argparse, csv, re, time
from pathlib import Path
from datetime import datetime

HEX = r'[0-9a-fA-F]{8}'
EXPECTED = [19,-22,1,2,43,-50,3,4,-5,6,-1,0,7,-8,0,1]

def decode(packet):
    rows = [s.strip() for s in packet.replace('\r','').splitlines() if s.strip()]
    if len(rows)!=7 or rows[0]!='MATRIX START' or rows[-1]!='MATRIX PASS':
        raise ValueError("Incomplete or failed matrix report")
    values=[]
    for line in rows[1:5]:
        words=line.split()
        if len(words)!=4 or any(not re.fullmatch(HEX,w) for w in words):
            raise ValueError("Expected four eight-digit hex words per row")
        values += [int(w,16) for w in words]
    for i,v in enumerate(values):
        actual = v if v<2**31 else v-2**32
        if actual!=EXPECTED[i]:
            raise ValueError(f"C[{i//4}][{i%4}]={actual}, expected {EXPECTED[i]}")
    m=re.fullmatch(r'CMD_POLL=0x('+HEX+r')\s+TOTAL=0x('+HEX+r')',rows[5])
    if not m: raise ValueError("Missing cycle counts")
    cmd,total=(int(s,16) for s in m.groups())
    if not 0<cmd<total: raise ValueError(f"Implausible counts {cmd}, {total}")
    return cmd,total

def request(port):
    port.write(b'g')
    port.flush()
    buf=bytearray()
    end=time.monotonic()+5
    while time.monotonic()<end:
        buf.extend(port.read(port.in_waiting or 1))
        text=buf.decode('ascii','replace').replace('\r','')
        if 'Unknown command' in text or 'MATRIX FAIL' in text or re.search(r'MATRIX ERROR 0x[0-9A-Fa-f]{8}', text):
            raise ValueError(text)
        if 'MATRIX START' in text and 'MATRIX PASS\n' in text:
            packet=text[text.index('MATRIX START'):text.index('MATRIX PASS\n')+12]
            return packet,decode(packet)
    raise ValueError("No complete reply within 5 seconds. Received "+repr(bytes(buf[-400:])))

def main():
    p=argparse.ArgumentParser()
    p.add_argument('port',nargs='?',default='COM6')
    p.add_argument('--runs',type=int,default=3)
    args=p.parse_args()
    if args.runs<1: p.error('--runs must be positive')
    try: import serial
    except ImportError: raise SystemExit('Install with python -m pip install pyserial')
    fn=Path(__file__).resolve().parent / datetime.now().strftime('matrix_test_%Y%m%d_%H%M%S_%f.csv')
    with serial.Serial(args.port,115200,timeout=.1,write_timeout=2) as port:
        input('Press and release BTN0, then press Enter here ... ')
        time.sleep(.5)
        port.reset_input_buffer()
        with fn.open('x',newline='') as f:
            out=csv.writer(f)
            out.writerow(['run','cmd_poll_cycles','total_cycles','cmd_poll_us_50MHz','total_us_50MHz'])
            for i in range(1,args.runs+1):
                packet,(cmd,total)=request(port)
                if i==1: print(packet)
                print(f'PASS {i}/{args.runs}: all 16 results, CMD_POLL={cmd}, TOTAL={total}, {total/50:.2f} us at 50 MHz')
                out.writerow([i,cmd,total,cmd/50,total/50])
                f.flush()
    print('board UART PASSED. Saved',fn)

if __name__=='__main__':
    try: main()
    except (OSError,ValueError) as e: raise SystemExit(f'FAIL: {e}')
