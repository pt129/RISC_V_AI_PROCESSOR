"""Run python matrix_benchmark.py COM6 from Windows. No NumPy required."""
import argparse
import csv
from datetime import datetime
import random
from statistics import median
import struct
import time


def read(port, n):
    buf = port.read(n)
    if len(buf) != n:
        raise RuntimeError(f"Expected {n} bytes, got {len(buf)}. Reset BTN0 and check firmware/baud.")
    return buf


def exchange(port, value, expected):
    port.write(bytes([value & 255]))
    got = read(port, 1)[0]
    if got != expected:
        raise RuntimeError(f"TX {value & 255:02X}, expected {expected:02X}, got {got:02X}")


def reference(a, b, k):
    return tuple(sum(a[r*k+i] * b[4*i+j] for i in range(k))
                 for r in range(4) for j in range(4))


def compare(label, actual, expected):
    for p, (got, want) in enumerate(zip(actual, expected)):
        if got != want:
            raise ValueError(f"{label} C[{p//4},{p%4}] got {got}, expected {want}")


def tile(port, a, b, k):
    exchange(port, ord('e'), 0xA6)
    exchange(port, k, 6)
    for x in a + b:
        exchange(port, x, 6)
    if read(port, 1) != b'[':
        raise RuntimeError("Wrong result marker")
    sw, *cpu = struct.unpack('<I16i', read(port, 68))
    rc = read(port, 1)[0]
    if rc:
        raise RuntimeError(f"matrix_run returned {rc}")
    poll, total, *fpga = struct.unpack('<II16i', read(port, 72))
    expected = reference(a, b, k)
    compare("RV32I", cpu, expected)
    compare("FPGA", fpga, expected)
    if not (sw and 0 < poll <= total):
        raise ValueError(f"Invalid cycle counts {sw}, {poll}, {total}")
    return sw, poll, total, fpga


def run_case(port, a, b, k):
    if not 1 <= k <= 64 or len(a) != 4*k or len(b) != 4*k:
        raise ValueError("Need 4*K entries in each flat row-major matrix")
    if any(not -128 <= x <= 127 for x in a+b):
        raise ValueError("Inputs must be signed INT8")
    result = [0]*16
    sw = poll = total = 0
    for start in range(0, k, 32):
        n = min(k-start, 32)
        aa = [a[r*k+start+i] for r in range(4) for i in range(n)]
        bb = b[4*start:4*(start+n)]
        s, p, t, c = tile(port, aa, bb, n)
        sw += s
        poll += p
        total += t
        result = [x+y for x, y in zip(result, c)]
    compare("Combined", result, reference(a, b, k))
    return sw, poll, total, result


def suite(port, runs, seed, out):
    for bad in (0, 33):
        exchange(port, ord('e'), 0xA6)
        exchange(port, bad, 0xE1)
    run_case(port, [1,2,3,4,-1,0,0,1], [5,-6,1,0,7,-8,0,1], 2)
    run_case(port, [-128]*128, [-128]*128, 32)
    run_case(port, [0]*128, [127]*128, 32)
    print("PASS invalid lengths, signed demo, extremes and zeros")
    rng = random.Random(seed)
    writer = csv.writer(out)
    writer.writerow(['seed','K','tiles','trial','sw_cycles','cmd_poll','hw_total','speedup'])
    print(" K  tiles   SW cycles   CMD+poll   HW total   median speedup")
    for k in (1, 2, 4, 8, 16, 32, 64):
        rows = []
        for trial in range(1, runs+1):
            a, b = [[rng.randint(-128,127) for _ in range(4*k)] for _ in range(2)]
            s, p, t, _ = run_case(port, a, b, k)
            rows.append((s, p, t, s/t))
            writer.writerow([seed,k,(k+31)//32,trial,s,p,t,s/t])
            out.flush()
        s,p,t,ratio = map(median, zip(*rows))
        print(f"{k:2} {(k+31)//32:6} {s:11g} {p:10g} {t:10g} {ratio:12.2f}x")
    print("PASS all results matched Python. K=64 sums two tiles, excluding host addition.")


if __name__ == '__main__':
    import serial
    parser = argparse.ArgumentParser()
    parser.add_argument('port')
    parser.add_argument('--runs', type=int, default=3)
    parser.add_argument('--seed', type=int, default=13)
    args = parser.parse_args()
    if args.runs < 1:
        parser.error("Use at least one run")
    name = datetime.now().strftime('matrix_benchmark_%Y%m%d_%H%M%S.csv')
    with serial.Serial(args.port, 115200, timeout=3, write_timeout=3) as port:
        input("Press and release BTN0, then press Enter...")
        time.sleep(0.5)
        port.reset_input_buffer()
        with open(name, 'x', newline='') as out:
            suite(port, args.runs, args.seed, out)
    print("Saved", name)
