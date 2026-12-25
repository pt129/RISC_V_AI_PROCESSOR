import serial
import time
import re
import csv

import sys
PORT = sys.argv[1] if len(sys.argv) > 1 else "COM6"
BAUD_RATE = 115200
CPU_FREQ = 50_000_000


# ====================================
# Convert hexadecimal to signed INT32
# ====================================

def to_signed(value):

    if value & 0x80000000:
        return value - 0x100000000

    return value


# ====================================
# Receive until expected marker
# ====================================

def receive_until(ser, marker, timeout=5):

    response = bytearray()

    deadline = time.monotonic() + timeout

    target = marker.encode("ascii")

    while time.monotonic() < deadline:

        data = ser.read(ser.in_waiting or 1)

        if data:
            response.extend(data)

        if target in response:

            return response.decode(
                "ascii",
                errors="replace"
            )

    raise TimeoutError(
        f"Expected {marker!r}\n"
        f"Received: {response!r}"
    )


# ====================================
# Read hardware cycle counter
# ====================================

def read_counter(ser):

    ser.write(b"r")

    deadline = time.monotonic() + 3

    response = bytearray()

    while time.monotonic() < deadline:

        response.extend(
            ser.read(ser.in_waiting or 1)
        )

        match = re.search(
            rb"Cycles = 0x([0-9A-Fa-f]{8})\r\n",
            response
        )

        if match:

            return int(match.group(1), 16)

    raise TimeoutError("Counter read failed")


# ====================================
# Main hardware test
# ====================================

with serial.Serial(
    PORT,
    BAUD_RATE,
    timeout=0.05
) as ser:

    time.sleep(0.2)

    ser.reset_input_buffer()

    print("================================")
    print("FPGA COUNTER BENCHMARK")
    print("================================")

    input(
        "Press and release BTN0,"
        " then press Enter..."
    )


    # Verify firmware version

    startup = receive_until(
        ser,
        "h - Show help\r\n"
    )

    print(startup)

    if "RISC-V SYSTEM READY" not in startup:

        raise RuntimeError(
            "Incorrect firmware loaded"
        )


    # =================================
    # Verify free-running counter
    # =================================

    first = read_counter(ser)

    time.sleep(0.1)

    second = read_counter(ser)

    difference = (
        second - first
    ) & 0xFFFFFFFF

    print("\n[TEST] Cycle counter")

    print(f"First read:  {first}")
    print(f"Second read: {second}")
    print(f"Difference:  {difference}")

    if difference == 0:

        raise RuntimeError(
            "Cycle counter is not incrementing"
        )

    print("[PASS] Counter increments")


    # =================================
    # Execute benchmarks
    # =================================

    print("\nRunning benchmarks...\n")

    ser.write(b"b")

    response = receive_until(
        ser,
        "BENCHMARK END\r\n"
    )

    print(response)


    # Extract repetition count

    repeat_match = re.search(
        r"REPEAT=0x([0-9A-Fa-f]{8})",
        response
    )

    if not repeat_match:

        raise RuntimeError(
            "Missing repeat count"
        )

    repeats = int(
        repeat_match.group(1), 16
    )

    if repeats == 0:
        raise RuntimeError("Invalid repeat count")


    # Parse benchmark results

    matches = re.findall(
        r"(\w+) CYCLES=0x([0-9A-Fa-f]{8})"
        r" RESULT=0x([0-9A-Fa-f]{8})",
        response
    )

    measurements = {}

    for name, cycles, result in matches:

        measurements[name] = (

            int(cycles, 16),

            to_signed(int(result, 16))

        )


    # Expected computation results

    expected = {
        "MULTIPLY": -91,
        "MAC":       22,
        "DOT":        5,
        "MATRIX":    19
    }


    if "OVERHEAD" not in measurements:

        raise RuntimeError(
            "Missing overhead measurement"
        )

    overhead = measurements["OVERHEAD"][0]

    print(f"Measurement overhead: {overhead} cycles")


    # =================================
    # Calculate benchmark statistics
    # =================================

    rows = []

    print("\nPERFORMANCE RESULTS")
    print("-" * 68)

    print(
        f"{'Operation':<12}"
        f"{'Total cycles':>14}"
        f"{'Cycles/op':>14}"
        f"{'Time (us)':>14}"
        f"{'Status':>10}"
    )

    print("-" * 68)


    for name, expected_result in expected.items():

        if name not in measurements:

            raise RuntimeError(
                f"Missing benchmark: {name}"
            )

        cycles, result = measurements[name]

        average = cycles / repeats

        time_us = (
            average / CPU_FREQ
        ) * 1_000_000

        passed = (
            result == expected_result
            and cycles > overhead
        )

        status = "PASS" if passed else "FAIL"

        print(
            f"{name:<12}"
            f"{cycles:>14}"
            f"{average:>14.2f}"
            f"{time_us:>14.3f}"
            f"{status:>10}"
        )

        rows.append({

            "operation": name,

            "clock_hz": CPU_FREQ,

            "repetitions": repeats,

            "total_cycles": cycles,

            "measurement_overhead": overhead,

            "cycles_per_operation": average,

            "time_us": time_us,

            "result": result,

            "expected": expected_result,

            "status": status

        })


    # =================================
    # Save benchmark data
    # =================================

    with open(
        "counter_benchmark.csv",
        "w",
        newline=""
    ) as file:

        writer = csv.DictWriter(

            file,

            fieldnames=rows[0].keys()

        )

        writer.writeheader()

        writer.writerows(rows)


    print("-" * 68)

    print(
        "Results saved to counter_benchmark.csv"
    )

    if all(
        row["status"] == "PASS"
        for row in rows
    ):

        print(
            "\nALL COUNTER HARDWARE TESTS PASSED"
        )

    else:

        print(
            "\nSOME BENCHMARK TESTS FAILED"
        )

        raise SystemExit(1)
