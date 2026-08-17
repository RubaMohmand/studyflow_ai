#!/usr/bin/env python3
"""Generates the Google Play listing graphics.

Play requires a 512x512 32-bit PNG icon and a 1024x500 feature graphic.
Reuses the renderer from make_icons.py so the store art matches the launcher
icon and the in-app logo exactly.
"""
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from make_icons import render, write_png, lerp, BG_TOP, BG_BOTTOM, ACCENT, ACCENT_ALT  # noqa: E402

OUT = pathlib.Path(__file__).resolve().parent.parent / "store"


def feature_graphic(w=1024, h=500):
    """Dark gradient field with the ring mark offset left, glow behind it."""
    cx, cy = w * 0.30, h * 0.5
    radius = h * 0.26
    stroke = radius * 0.30
    node_r = radius * 0.26
    start = -math.pi / 2
    sweep = math.radians(295)

    px = []
    for y in range(h):
        for x in range(w):
            # Vertical base gradient.
            base = lerp(BG_TOP, BG_BOTTOM, y / (h - 1))

            # Soft radial glow behind the mark.
            d = math.hypot(x - cx, y - cy)
            glow = max(0.0, 1.0 - d / (radius * 3.2)) ** 2
            colour = tuple(
                min(255, round(base[i] + (ACCENT[i] - base[i]) * glow * 0.28))
                for i in range(3)
            )

            t = min(1.0, max(0.0, ((x - cx) + (y - cy)) / (radius * 3) + 0.5))
            mark = lerp(ACCENT, ACCENT_ALT, t)

            # Ring stroke.
            if abs(d - radius) <= stroke / 2:
                ang = math.atan2(y - cy, x - cx)
                if (ang - start) % (2 * math.pi) <= sweep:
                    colour = mark
                else:
                    for cap in (start, start + sweep):
                        if math.hypot(
                            x - (cx + radius * math.cos(cap)),
                            y - (cy + radius * math.sin(cap)),
                        ) <= stroke / 2:
                            colour = mark
                            break
            if d <= node_r:
                colour = mark

            px.append(colour + (255,))
    return px


def main():
    OUT.mkdir(parents=True, exist_ok=True)

    icon = render(512, with_background=True, logo_scale=0.62)
    write_png(OUT / "play-icon-512.png", icon, 512, 512)
    print("  store/play-icon-512.png       512x512")

    fg = feature_graphic()
    write_png(OUT / "play-feature-1024x500.png", fg, 1024, 500)
    print("  store/play-feature-1024x500.png  1024x500")


if __name__ == "__main__":
    main()
