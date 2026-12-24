import serial
import time
import re

import sys
PORT = sys.argv[1] if len(sys.argv) > 1 else "COM6"
BAUD_RATE = 115200


# ====================================
# Convert hexadecimal to signed INT32
# ====================================

def hex_to_signed(value):

    result = int(value, 16)

    if result & 0x80000000:

        result -= 0x100000000

    return result


# ====================================
# Receive UART response
# ====================================

def receive_response(ser, timeout=3):

    response = bytearray()

    deadline = time.monotonic() + timeout

    while time.monotonic() < deadline:

        data = ser.read(256)

        if data:

            response.extend(data)

        elif response:

            break

    return response.decode(
        "ascii",
        errors="replace"
    )


# ====================================
# Send command and extract result
# ====================================

def send_command(ser, command):

    ser.write(command.encode("ascii"))
    ser.flush()

    response = receive_response(ser)

    print(response.strip())

    return response


def extract_numbers(response):

    values = re.findall(
        r"0x[0-9A-Fa-f]{8}",
        response
    )

    return [
        hex_to_signed(value)
        for value in values
    ]


# ====================================
# Automatic verification
# ====================================

def check(ser, command, expected):

    print(f"\n[TEST] Command: {command}")

    response = send_command(ser, command)

    actual = extract_numbers(response)

    print("Expected:", expected)
    print("Received:", actual)

    if actual == expected:

        print("[PASS]")

        return True

    else:

        print("[FAIL]")

        return False


# ====================================
# Main test program
# ====================================

with serial.Serial(
    PORT,
    BAUD_RATE,
    timeout=0.05
) as ser:

    time.sleep(0.2)

    ser.reset_input_buffer()

    print("================================")
    print("FPGA COMPUTATION TEST")
    print("================================")

    input(
        "Press and release BTN0,"
        " then press Enter..."
    )

    startup = receive_response(ser)

    print(startup)

    if "RISC-V SYSTEM READY" not in startup:

        print("[FAIL] Incorrect firmware or no response")

        raise SystemExit(1)


    results = []


    # Test 1: Multiplication

    results.append(
        check(ser, "m", [-13 * 7])
    )


    # Test 2: MAC

    results.append(
        check(ser, "a", [10 + 3 * 4])
    )


    # Test 3: Dot product

    A = [2, 3, -1, 4]
    B = [5, -2, 3, 1]

    expected_dot = sum(
        a * b for a, b in zip(A, B)
    )

    results.append(
        check(ser, "d", [expected_dot])
    )


    # Test 4: Matrix multiplication

    A = [
        [1, 2],
        [3, 4]
    ]

    B = [
        [5, -6],
        [7, -8]
    ]

    expected_matrix = [

        sum(
            A[i][k] * B[k][j]
            for k in range(2)
        )

        for i in range(2)
        for j in range(2)
    ]

    results.append(
        check(ser, "M", expected_matrix)
    )


    # Test 5: FPGA internal self-test

    print("\n[TEST] Arithmetic self-test")

    response = send_command(ser, "t")

    passed = "ALL COMPUTE TESTS PASSED" in response

    results.append(passed)

    print("[PASS]" if passed else "[FAIL]")


    # Final results

    print("\n================================")

    print(
        f"Passed: {sum(results)}/{len(results)}"
    )

    if all(results):

        print("ALL COMPUTE HARDWARE TESTS PASSED")

    else:

        print("SOME COMPUTE TESTS FAILED")

    print("================================")
