"""Send a user-defined matrix product to the FPGA, or check it offline."""
import argparse
import json
import time
from pathlib import Path
from matrix_benchmark import reference, run_case

def load(path):
    data = json.loads(Path(path).read_text())
    a, b = data['A'], data['B']
    k = len(b)
    for matrix, rows, cols in [(a,4,k), (b,k,4)]:
        if not (1 <= k <= 64 and isinstance(matrix,list) and len(matrix)==rows
                and all(isinstance(row,list) and len(row)==cols for row in matrix)):
            raise ValueError('Expected A[4][K], B[K][4], K=1..64')
        if any(type(x) is not int or not -128 <= x <= 127 for row in matrix for x in row):
            raise ValueError('Use signed integers from -128 through 127')
    return sum(a,[]), sum(b,[]), k

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('file', nargs='?', default=Path(__file__).resolve().parents[1]/'examples/input.json')
    parser.add_argument('--port', help='Serial port, for example COM6 or /dev/ttyUSB1')
    args = parser.parse_args()
    try:
        a,b,k = load(args.file)
    except (ValueError, TypeError, KeyError, OSError) as exc:
        parser.error(str(exc))
    if args.port:
        import serial
        with serial.Serial(args.port,115200,timeout=3,write_timeout=3) as port:
            input('Press and release BTN0, then press Enter...')
            time.sleep(0.5)
            port.reset_input_buffer()
            sw,poll,total,c = run_case(port,a,b,k)
        print(f'Board matches Python. RV32I {sw}, command+poll {poll}, accelerator path {total} cycles')
        if k > 32:
            print('Two tiles. Counts exclude host addition.')
    else:
        print('Python reference only')
        c = reference(a,b,k)
    for i in range(0,16,4):
        print(*c[i:i+4])
