#!/usr/bin/env python3
"""Writes images/backdrop.png, the Backdrop's tiles (ADR-0018): a row for each Backdrop pattern and
a column for each of its frames.

The shapes are the Omarchy version's (the shader in its src/build.js), as whole pixels. The tiles are
white and see-through, for src/backdrop.lua to tint: a pattern's thin figure is as strong as it gets,
its wide lines fainter.

Usage: python3 tools/make_backdrop.py
"""
import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TILE_W, TILE_H, FRAMES = 64, 32, 8
LINE, FIGURE = 0.45, 1.0  # the Omarchy version draws them at 0.09 and 0.2


def offset(metric, period):
    """How far `metric` is from the nearest multiple of `period`: negative just before it."""
    return (metric + period / 2) % period - period / 2


def on_ring(metric, period):
    """Whether a pixel is on a one-pixel line where a round or square `metric` is a multiple of `period`."""
    return -0.5 <= offset(metric, period) < 0.5


def on_diamond(metric, period):
    """The same for a diamond's metric, whose lines go two pixels across for each one down."""
    return abs(offset(metric, period)) <= 0.5


def fading(value, start, end):
    """0 up to `start`, 1 from `end`, and smooth between: GLSL's smoothstep."""
    t = min(1, max(0, (value - start) / (end - start)))
    return t * t * (3 - 2 * t)


def diamond(x, y):
    return abs(x) + 2 * abs(y)


def square(x, y):
    return max(abs(x), abs(y))


# Each pattern gives a pixel's strength, 0 to 1, in frame `f`. (dx, dy) is the pixel from the middle of a
# 32-pixel cell and (ex, ey) from the middle of a 16-pixel one.


def ripples(dx, dy, ex, ey, f):
    """Rings growing out of a dot."""
    r = math.hypot(dx, dy)
    if r <= 1.6:
        return FIGURE
    return LINE * (1 - 0.55 * fading(r, 6, 22)) if on_ring(r - 2 * f, 16) else 0


def diamonds(dx, dy, ex, ey, f):
    """Diamonds growing out of a dot."""
    m = diamond(dx, dy)
    if math.hypot(dx, dy) <= 1.6:
        return FIGURE
    return LINE * (1 - 0.5 * fading(m, 8, 32)) if on_diamond(m - 4 * f, 32) else 0


def nested_diamonds(dx, dy, ex, ey, f):
    """Large diamonds growing over small ones."""
    if on_diamond(diamond(dx, dy) - 4 * f, 32):
        return LINE
    return FIGURE if on_diamond(diamond(ex, ey) - 2 * f, 16) else 0


def squares(dx, dy, ex, ey, f):
    """Large squares growing over small ones that breathe."""
    if on_ring(square(dx, dy) - 2 * f, 16):
        return LINE
    breath = 3 - 2 * math.cos(math.tau * (f + 0.5) / FRAMES)
    return FIGURE if -0.5 <= square(ex, ey) - breath < 0.5 else 0


PATTERNS = [ripples, diamonds, nested_diamonds, squares]  # in the order of `session.backdrop_pattern`


def strength(pattern, frame, x, y):
    """A tile's strength at pixel (x, y)."""
    x, y = x + 0.5, y + 0.5
    return pattern(x % 32 - 16, y % 32 - 16, x % 16 - 8, y % 16 - 8, frame)


def chunk(kind, data):
    """One PNG chunk: its length, kind, data and checksum."""
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


rows = bytearray()
for pattern in PATTERNS:
    for y in range(TILE_H):
        rows.append(0)
        for frame in range(FRAMES):
            for x in range(TILE_W):
                rows += bytes((255, 255, 255, round(255 * strength(pattern, frame, x, y))))
header = struct.pack(">IIBBBBB", TILE_W * FRAMES, TILE_H * len(PATTERNS), 8, 6, 0, 0, 0)
(ROOT / "images").mkdir(exist_ok=True)
(ROOT / "images/backdrop.png").write_bytes(
    b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(bytes(rows), 9)) + chunk(b"IEND", b"")
)
print(f"images/backdrop.png: {len(PATTERNS)} patterns of {FRAMES} frames")
