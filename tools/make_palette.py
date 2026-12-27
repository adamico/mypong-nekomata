#!/usr/bin/env python3
"""Writes palette.png from the hex codes in src/colours.lua: one pixel for each slot, in order.

Usage: python3 tools/make_palette.py
"""
import re
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SLOT = re.compile(r"^\s*(\w+) = (\d+), -- #([0-9a-f]{6})$", re.MULTILINE)


def chunk(kind, data):
    """One PNG chunk: its length, kind, data and checksum."""
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def png(colours):
    """A one-row PNG with a pixel of each colour."""
    header = struct.pack(">IIBBBBB", len(colours), 1, 8, 2, 0, 0, 0)
    row = b"\0" + b"".join(bytes.fromhex(colour) for colour in colours)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(row, 9)) + chunk(b"IEND", b"")


slots = SLOT.findall((ROOT / "src/colours.lua").read_text())
if [int(slot) for _, slot, _ in slots] != list(range(1, len(slots) + 1)):
    raise SystemExit("src/colours.lua: the slots must run 1, 2, 3... in order, each with its hex code")
(ROOT / "palette.png").write_bytes(png([colour for _, _, colour in slots]))
print(f"palette.png: {len(slots)} colours")
