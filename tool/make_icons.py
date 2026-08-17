#!/usr/bin/env python3
"""Generates the Android launcher icons.

Pillow is not available in this environment, so this writes PNGs directly:
zlib-compressed scanlines wrapped in the three mandatory chunks (IHDR/IDAT/IEND).
The mark matches the in-app StudyFlowLogo — an open progress ring with a centre
node on the purple->indigo gradient — rendered with 4x supersampling for clean
edges.

Outputs:
  mipmap-*/ic_launcher.png            legacy square icon, all densities
  mipmap-*/ic_launcher_foreground.png adaptive foreground (66% safe zone)
"""
import math
import pathlib
import struct
import zlib

RES = pathlib.Path(__file__).resolve().parent.parent / "android/app/src/main/res"

# Legacy launcher icon sizes per density bucket.
DENSITIES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}

# Adaptive icon foregrounds are 108dp with the logo confined to the inner 66dp.
FOREGROUND = {
    "mdpi": 108,
    "hdpi": 162,
    "xhdpi": 216,
    "xxhdpi": 324,
    "xxxhdpi": 432,
}

BG_TOP = (0x12, 0x12, 0x1C)
BG_BOTTOM = (0x0B, 0x0B, 0x10)
ACCENT = (0x7C, 0x5C, 0xFF)
ACCENT_ALT = (0x4D, 0x7C, 0xFE)

SS = 4  # supersampling factor


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def write_png(path, pixels, width, height):
    """pixels: flat list of RGBA tuples, row-major."""
    raw = bytearray()
    for y in range(height):
        raw.append(0)  # filter type 0 (None) for each scanline
        for x in range(width):
            raw.extend(pixels[y * width + x])

    def chunk(tag, data):
        out = struct.pack(">I", len(data)) + tag + data
        return out + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def render(size, with_background, logo_scale):
    """Renders one icon at `size` px, supersampled then box-filtered down."""
    big = size * SS
    cx = cy = big / 2.0
    radius = big * logo_scale * 0.5
    stroke = radius * 0.30
    node_r = radius * 0.26

    # Open ring: starts at 12 o'clock, sweeps 295 degrees, leaving a gap.
    start = -math.pi / 2
    sweep = math.radians(295)

    out = []
    for y in range(big):
        for x in range(big):
            px = None

            if with_background:
                px = lerp(BG_TOP, BG_BOTTOM, y / max(1, big - 1)) + (255,)
            else:
                px = (0, 0, 0, 0)

            dx = x - cx
            dy = y - cy
            dist = math.hypot(dx, dy)

            # Gradient runs along the top-left -> bottom-right diagonal.
            t = ((dx + dy) / (big * 0.9)) + 0.5
            colour = lerp(ACCENT, ACCENT_ALT, min(1.0, max(0.0, t)))

            # --- ring ---
            if abs(dist - radius) <= stroke / 2:
                ang = math.atan2(dy, dx)
                delta = (ang - start) % (2 * math.pi)
                if delta <= sweep:
                    px = colour + (255,)
                else:
                    # Rounded caps at both ends of the arc.
                    for cap_ang in (start, start + sweep):
                        capx = cx + radius * math.cos(cap_ang)
                        capy = cy + radius * math.sin(cap_ang)
                        if math.hypot(x - capx, y - capy) <= stroke / 2:
                            px = colour + (255,)
                            break

            # --- centre node ---
            if dist <= node_r:
                px = colour + (255,)

            out.append(px)

    # Box-filter down from the supersampled buffer.
    final = []
    for y in range(size):
        for x in range(size):
            r = g = b = a = 0
            for sy in range(SS):
                for sx in range(SS):
                    p = out[(y * SS + sy) * big + (x * SS + sx)]
                    r += p[0] * p[3]
                    g += p[1] * p[3]
                    b += p[2] * p[3]
                    a += p[3]
            n = SS * SS
            if a == 0:
                final.append((0, 0, 0, 0))
            else:
                final.append((r // a, g // a, b // a, a // n))
    return final


def main():
    for density, size in DENSITIES.items():
        px = render(size, with_background=True, logo_scale=0.62)
        write_png(RES / f"mipmap-{density}/ic_launcher.png", px, size, size)
        print(f"  mipmap-{density}/ic_launcher.png  {size}x{size}")

    for density, size in FOREGROUND.items():
        # 0.40 keeps the mark inside the 66/108 adaptive-icon safe zone.
        px = render(size, with_background=False, logo_scale=0.40)
        write_png(
            RES / f"mipmap-{density}/ic_launcher_foreground.png", px, size, size
        )
        print(f"  mipmap-{density}/ic_launcher_foreground.png  {size}x{size}")


if __name__ == "__main__":
    main()
