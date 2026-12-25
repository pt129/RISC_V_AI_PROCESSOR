import serial
import time

# ============================
# UART configuration
# ============================

import sys
PORT = sys.argv[1] if len(sys.argv) > 1 else "COM6"
BAUD_RATE = 115200

ser = serial.Serial(
    port=PORT,
    baudrate=BAUD_RATE,
    bytesize=8,
    parity="N",
    stopbits=1,
    timeout=0.05
)


# ============================
# Receive UART output
# ============================

def receive_response(timeout=2):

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


# ============================
# Main program
# ============================

try:

    time.sleep(0.2)

    ser.reset_input_buffer()

    print("================================")
    print("UART - RISC-V SOC HARDWARE TEST")
    print("================================")
    print(f"Port: {PORT}")
    print(f"Baud rate: {BAUD_RATE}")

    input(
        "\nPress and release BTN0 on Urbana,"
        " then press Enter..."
    )

    startup = receive_response()

    if "RISC-V SYSTEM READY" in startup:

        print("\n[PASS] Firmware startup")
        print(startup)

    else:

        print("\n[FAIL] Startup banner not detected")
        print(startup)

    while True:

        command = input("RISC-V > ")

        if command == "exit":
            break

        if command in ("v", "e"):
            print("Use vector_test.py or custom.py for binary transfers.")
            continue

        if len(command) != 1:
            print("Enter a single character.")
            continue

        ser.write(command.encode("ascii"))
        ser.flush()

        response = receive_response()

        if response:

            print(response.strip())

        else:

            print("[FAIL] No UART response")

finally:

    ser.close()

    print("Serial connection closed.")