#!/usr/bin/env python3
"""Generate the app icon PNG (no external image libraries needed).

Draws a 1024x1024 icon: dark teal gradient, golden crescent moon, horizon
line and a green checkmark - the app is a schedule you tick off.

    python tools/make_icon.py
"""

from __future__ import annotations

import math
import os
import struct
import zlib

SIZE = 1024
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "Assets.xcassets", "AppIcon.appiconset", "AppIcon1024.png")

# Colours
TOP = (15, 18, 22)
BOTTOM = (13, 48, 43)
GLOW = (34, 120, 99)
GOLD = (251, 191, 36)
GOLD_SOFT = (252, 211, 92)
SLATE = (58, 67, 79)
GREEN = (74, 222, 128)


def lerp(a, b, t):
    return a + (b - a) * t


def mix(c1, c2, t):
    return tuple(lerp(c1[i], c2[i], t) for i in range(3))


def clamp(v, lo=0.0, hi=1.0):
    return max(lo, min(hi, v))


def smoothstep(edge0, edge1, x):
    if edge1 == edge0:
        return 0.0 if x < edge0 else 1.0
    t = clamp((x - edge0) / (edge1 - edge0))
    return t * t * (3 - 2 * t)


def dist_to_segment(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    wx, wy = px - ax, py - ay
    length2 = vx * vx + vy * vy
    if length2 == 0:
        return math.hypot(wx, wy)
    t = clamp((wx * vx + wy * vy) / length2)
    return math.hypot(px - (ax + t * vx), py - (ay + t * vy))


def rounded_bar_alpha(px, py, x0, y0, x1, y1, radius):
    """Signed coverage for a rounded rectangle."""
    cx = min(max(px, x0 + radius), x1 - radius)
    cy = min(max(py, y0 + radius), y1 - radius)
    d = math.hypot(px - cx, py - cy)
    return smoothstep(radius + 0.8, radius - 0.8, d)


def build_pixels():
    pixels = bytearray()
    moon_cx, moon_cy, moon_r = 512.0, 430.0, 248.0
    cut_cx, cut_cy, cut_r = 604.0, 372.0, 232.0
    glow_r = 330.0
    horizon = (150.0, 700.0, 874.0, 722.0)
    check_a = (404.0, 806.0)
    check_b = (470.0, 872.0)
    check_c = (620.0, 742.0)
    check_w = 30.0

    for y in range(SIZE):
        for x in range(SIZE):
            fx, fy = x + 0.5, y + 0.5

            # Background: vertical gradient plus a soft teal glow behind the moon.
            t = y / (SIZE - 1)
            base = mix(TOP, BOTTOM, t)
            gd = math.hypot(fx - moon_cx, fy - moon_cy) / glow_r
            glow = (1.0 - smoothstep(0.0, 1.0, gd)) * 0.55
            color = mix(base, GLOW, glow)

            # Crescent moon = big circle minus an offset circle.
            d_outer = math.hypot(fx - moon_cx, fy - moon_cy)
            d_cut = math.hypot(fx - cut_cx, fy - cut_cy)
            moon = smoothstep(moon_r + 1.0, moon_r - 1.0, d_outer)
            cut = smoothstep(cut_r + 1.0, cut_r - 1.0, d_cut)
            moon_alpha = clamp(moon - cut)

            if moon_alpha > 0:
                # Slight vertical shading on the moon for depth.
                shade = clamp((fy - (moon_cy - moon_r)) / (2 * moon_r))
                moon_color = mix(GOLD, GOLD_SOFT, 1.0 - shade * 0.55)
                color = mix(color, moon_color, moon_alpha)

            # Horizon line.
            hz = rounded_bar_alpha(fx, fy, *horizon, radius=11.0)
            if hz > 0:
                color = mix(color, SLATE, hz)

            # Checkmark (two thick round-capped strokes).
            d1 = dist_to_segment(fx, fy, *check_a, *check_b)
            d2 = dist_to_segment(fx, fy, *check_b, *check_c)
            d = min(d1, d2)
            tick = smoothstep(check_w + 1.0, check_w - 1.0, d)
            if tick > 0:
                color = mix(color, GREEN, tick)

            pixels.extend((int(color[0]), int(color[1]), int(color[2]), 255))
    return bytes(pixels)


def write_png(path, raw, width=SIZE, height=SIZE):
    def chunk(tag, data):
        out = struct.pack(">I", len(data)) + tag + data
        return out + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", header)
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as fh:
        fh.write(png)


def main():
    print("rendering icon (this takes a few seconds)...")
    raw = bytearray()
    for y in range(SIZE):
        raw.append(0)  # PNG filter type 0 for this scanline
    # build row by row so the filter byte can be prepended
    rows = build_pixels()
    out = bytearray()
    stride = SIZE * 4
    for y in range(SIZE):
        out.append(0)
        out.extend(rows[y * stride:(y + 1) * stride])
    path = os.path.abspath(OUT)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    write_png(path, bytes(out))
    print(f"wrote {path} ({os.path.getsize(path)} bytes)")


if __name__ == "__main__":
    main()
