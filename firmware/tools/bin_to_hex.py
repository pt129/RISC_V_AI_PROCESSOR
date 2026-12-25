from pathlib import Path

ROM_WORDS = 2048
ROM_BYTES = ROM_WORDS * 4
NOP = 0x00000013

# Read raw machine code
import sys
folder = Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'build'
binary = (folder/'program.bin').read_bytes()

# Validate program size
if len(binary) == 0:
    raise ValueError("Program is empty")

if len(binary) > ROM_BYTES:
    raise ValueError("Program exceeds instruction ROM capacity")

if len(binary) % 4 != 0:
    raise ValueError("Program is not aligned to 32-bit instructions")

# Convert little-endian bytes into instruction words
instructions = []

for offset in range(0, len(binary), 4):

    chunk = binary[offset:offset + 4]

    instruction = int.from_bytes(
        chunk,
        byteorder="little"
    )

    instructions.append(instruction)

used_words = len(instructions)

# Fill unused ROM locations with NOP instructions
while len(instructions) < ROM_WORDS:
    instructions.append(NOP)

# Write hexadecimal memory initialization file
with (folder/"program.mem").open("w") as file:

    for instruction in instructions:
        file.write(f"{instruction:08X}\n")

print("Program conversion successful")
print(f"Program size: {len(binary)} bytes")
print(f"Instructions: {used_words}")
print(f"ROM capacity: {ROM_WORDS} instructions")
print(f"ROM utilization: {100 * used_words / ROM_WORDS:.2f}%")
print("Output: program.mem")
