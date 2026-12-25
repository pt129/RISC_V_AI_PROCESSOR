import serial
import random
import struct
import time
import csv
import argparse


BAUD_RATE = 115200
CPU_FREQ = 50_000_000

READY = 0xA5
ACK = 0x06
RESULT = 0x5A
BAD_LENGTH = 0xE1

MAX_LENGTH = 64


# ========================================
# 1. Receive one byte with timeout
# ========================================

def read_byte(ser, timeout=5.0):

    deadline = time.monotonic() + timeout

    while time.monotonic() < deadline:

        data = ser.read(1)

        if data:
            return data[0]

    raise TimeoutError("UART receive timeout")


# ========================================
# 2. Wait for ready marker
# ========================================

def wait_ready(ser, timeout=5.0):

    deadline = time.monotonic() + timeout

    while time.monotonic() < deadline:

        data = ser.read(1)

        if data and data[0] == READY:
            return

    raise TimeoutError("FPGA did not send READY")


# ========================================
# 3. Send one byte and verify ACK
# ========================================

def send_with_ack(ser, value):

    ser.write(bytes([value & 0xFF]))

    response = read_byte(ser)

    if response != ACK:

        raise RuntimeError(
            f"Expected ACK 0x06, received 0x{response:02X}"
        )


# ========================================
# 4. Receive exact number of bytes
# ========================================

def read_exact(ser, length):

    data = bytearray()

    deadline = time.monotonic() + 5.0

    while len(data) < length:

        if time.monotonic() >= deadline:
            raise TimeoutError("Incomplete result packet")

        data.extend(
            ser.read(length - len(data))
        )

    return bytes(data)


# ========================================
# 5. Execute dot product on FPGA
# ========================================

def fpga_dot_product(ser, a, b):

    if len(a) != len(b):
        raise ValueError("Vector lengths do not match")

    if not 1 <= len(a) <= MAX_LENGTH:
        raise ValueError("Invalid vector length")

    for value in a + b:

        if not -128 <= value <= 127:
            raise ValueError("Value outside INT8 range")


    # Enter binary protocol mode

    ser.write(b"v")

    wait_ready(ser)


    # Send vector length

    send_with_ack(ser, len(a))


    # Send vector A

    for value in a:
        send_with_ack(ser, value)


    # Send vector B

    for value in b:
        send_with_ack(ser, value)


    # Wait for result marker

    marker = read_byte(ser)

    if marker != RESULT:

        raise RuntimeError(
            f"Incorrect result marker: 0x{marker:02X}"
        )


    # Receive signed result and unsigned cycles

    packet = read_exact(ser, 8)

    result, cycles = struct.unpack("<iI", packet)

    if cycles == 0:
        raise RuntimeError("Invalid zero cycle count")

    return result, cycles


# ========================================
# 6. Software reference implementation
# ========================================

def reference_dot_product(a, b):

    return sum(x * y for x, y in zip(a, b))


# ========================================
# 7. Execute individual test case
# ========================================

def run_test(ser, name, a, b):

    expected = reference_dot_product(a, b)

    result, cycles = fpga_dot_product(ser, a, b)

    execution_us = cycles / CPU_FREQ * 1_000_000

    passed = result == expected

    status = "PASS" if passed else "FAIL"

    print(
        f"[{status}] {name:22s} "
        f"N={len(a):2d} "
        f"RESULT={result:9d} "
        f"EXPECTED={expected:9d} "
        f"CYCLES={cycles:8d} "
        f"TIME={execution_us:.2f} us"
    )

    return {
        "test": name,
        "length": len(a),
        "expected": expected,
        "fpga_result": result,
        "cycles": cycles,
        "execution_us": execution_us,
        "passed": passed
    }


# ========================================
# 8. Main hardware test
# ========================================

def main():

    parser = argparse.ArgumentParser()

    parser.add_argument("port")

    args = parser.parse_args()

    results = []

    random.seed(42)

    with serial.Serial(
        args.port,
        BAUD_RATE,
        timeout=0.1,
        write_timeout=5
    ) as ser:

        print("================================")
        print("FPGA BINARY VECTOR TEST")
        print("================================")

        input(
            "Press and release BTN0, then press Enter..."
        )

        time.sleep(0.5)

        # Predefined test cases

        tests = [

            (
                "Basic",
                [1, -2, 3, 4],
                [5, 6, -7, 8]
            ),

            (
                "Positive values",
                [1, 2, 3, 4],
                [5, 6, 7, 8]
            ),

            (
                "Negative result",
                [-128],
                [127]
            ),

            (
                "INT8 minimum",
                [-128],
                [-128]
            ),

            (
                "Zero vector",
                [0] * 16,
                [127] * 16
            ),

            (
                "Maximum positive sum",
                [-128] * 64,
                [-128] * 64
            ),

            (
                "Maximum negative sum",
                [-128] * 64,
                [127] * 64
            )
        ]


        # Randomly generated test cases

        for n in [1, 4, 8, 16, 32, 64]:

            for trial in range(5):

                a = [
                    random.randint(-128, 127)
                    for _ in range(n)
                ]

                b = [
                    random.randint(-128, 127)
                    for _ in range(n)
                ]

                tests.append(
                    (
                        f"Random N={n} T={trial}",
                        a,
                        b
                    )
                )


        # Run all test cases

        for name, a, b in tests:

            results.append(
                run_test(ser, name, a, b)
            )


        # Test invalid vector length

        ser.write(b"v")

        wait_ready(ser)

        ser.write(bytes([0]))

        response = read_byte(ser)

        if response != BAD_LENGTH:

            raise RuntimeError(
                "Invalid vector length was not rejected"
            )

        print("[PASS] Invalid vector length rejected")


    # Save software performance measurements

    filename = "vector_results.csv"

    with open(filename, "w", newline="") as file:

        writer = csv.DictWriter(
            file,
            fieldnames=results[0].keys()
        )

        writer.writeheader()

        writer.writerows(results)


    # Final summary

    passed = sum(r["passed"] for r in results)

    total = len(results)

    print("\n================================")
    print(f"PASSED: {passed}/{total}")
    print(f"RESULTS SAVED: {filename}")

    if passed == total:
        print("VECTOR PASSED")
    else:
        print("VECTOR FAILED")

    print("================================")

    if passed != total:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
