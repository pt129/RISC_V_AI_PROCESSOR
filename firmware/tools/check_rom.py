"""Compare a ROM image with its binary and check word padding."""
import argparse
from pathlib import Path
import hashlib,re
parser=argparse.ArgumentParser()
parser.add_argument('folder', nargs='?', type=Path, default=Path(__file__).resolve().parents[1]/'prebuilt')
base=parser.parse_args().folder
b=(base/'program.bin').read_bytes()
lines=(base/'program.mem').read_text().splitlines()
if not 0<len(b)<=8192 or len(lines)!=2048:
    raise SystemExit(f"Unexpected sizes: {len(b)} bytes, {len(lines)} ROM lines")
if not all(re.fullmatch('[0-9a-fA-F]{8}',x.strip()) for x in lines):
    raise SystemExit("Expected one eight-digit hex word per line")
image=b''.join(int(x,16).to_bytes(4,'little') for x in lines)
# Verify actual firmware contents
if image[:len(b)] != b:
    raise SystemExit("Firmware contents mismatch")

# Verify unused ROM space
aligned = (len(b) + 3) & ~3

if image[len(b):aligned] != bytes(aligned - len(b)):
    raise SystemExit("Invalid partial-word padding")

for i in range(aligned, 8192, 4):
    word = int.from_bytes(image[i:i+4], 'little')

    if word not in (0x00000000, 0x00000013):
        raise SystemExit(
            f"Unexpected ROM padding at 0x{i:04X}"
        )

print("PASS: Firmware and ROM padding verified")
print(f"PASS: {len(b)}/8192 bytes, 2048 words")
print("ROM SHA256", hashlib.sha256(image).hexdigest())
