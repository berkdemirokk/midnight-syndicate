#!/usr/bin/env python3
"""Dolapdere hanging trade signs: square boards on brackets over the pavement (concept 06_Dolapdere: TORNA FREZE KAYNAK,
EGZOZ PERFORMANS), one per workshop block (DolapdereDressing._blade). Generic trade words in Turkish, no shop names, no
brands; lettering in Anton (OFL, game/assets/branding/fonts). Weathered: grime, a rust run from the bracket bolts.

Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_dolapdere/make_dd_blades.py
Writes game/assets/world/istanbul_dolapdere/dd_blades.png, 1024x512 RGB, a 4x2 grid of 256x256 boards (cell = i % 4,
i // 4). The outer 7 px of every board is dark bare metal: the bracket strip samples it. Deterministic (fixed seed).
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
OUT = os.path.join(REPO, "game", "assets", "world", "istanbul_dolapdere", "dd_blades.png")
FONT = os.path.join(REPO, "game", "assets", "branding", "fonts", "Anton-Regular.ttf")
C = 256
# lines, board colour, lettering colour, icon
SIGNS = [
    (["TORNA", "FREZE", "KAYNAK"], (34, 34, 36), (236, 230, 214), "gear"),
    (["EGZOZ", "PERFORMANS"], (26, 26, 28), (240, 236, 226), "flag"),
    (["OTO", "ELEKTRİK"], (20, 30, 52), (250, 214, 90), "bolt"),
    (["KAPORTA", "BOYA"], (86, 18, 16), (244, 232, 214), "stripe"),
    (["LASTİK", "BALANS"], (30, 30, 30), (232, 228, 220), "tyre"),
    (["YEDEK", "PARÇA"], (22, 44, 30), (236, 230, 200), "gear"),
    (["MOTOR", "REVİZYON"], (40, 36, 32), (250, 200, 70), "flag"),
    (["RADYATÖR", "KLİMA"], (24, 36, 48), (226, 236, 240), "bolt"),
]


def icon(d, kind, cx, cy, r, ink):
    if kind == "gear":
        for k in range(8):
            a = k * math.pi / 4
            d.rectangle([cx + math.cos(a) * r * 0.85 - 5, cy + math.sin(a) * r * 0.85 - 5, cx + math.cos(a) * r * 0.85 + 5, cy + math.sin(a) * r * 0.85 + 5], fill=ink)
        d.ellipse([cx - r * 0.8, cy - r * 0.8, cx + r * 0.8, cy + r * 0.8], fill=ink)
        d.ellipse([cx - r * 0.35, cy - r * 0.35, cx + r * 0.35, cy + r * 0.35], fill=(0, 0, 0))
    elif kind == "flag":
        s = r * 0.5
        for i in range(4):
            for j in range(2):
                if (i + j) % 2 == 0:
                    d.rectangle([cx - 2 * s + i * s, cy - s + j * s, cx - s + i * s, cy + j * s], fill=ink)
        d.rectangle([cx - 2 * s, cy - s, cx + 2 * s, cy + s], outline=ink, width=2)
    elif kind == "bolt":
        d.polygon([(cx + r * 0.2, cy - r), (cx - r * 0.45, cy + r * 0.1), (cx - r * 0.02, cy + r * 0.1), (cx - r * 0.25, cy + r), (cx + r * 0.45, cy - r * 0.15), (cx + r * 0.02, cy - r * 0.15)], fill=ink)
    elif kind == "tyre":
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=ink, width=7)
        d.ellipse([cx - r * 0.35, cy - r * 0.35, cx + r * 0.35, cy + r * 0.35], fill=ink)
    else:  # stripe
        for k in range(3):
            d.polygon([(cx - r * 1.4 + k * r * 0.9, cy + r * 0.5), (cx - r * 1.0 + k * r * 0.9, cy - r * 0.5), (cx - r * 0.7 + k * r * 0.9, cy - r * 0.5), (cx - r * 1.1 + k * r * 0.9, cy + r * 0.5)], fill=ink)


def board(lines, base, ink, kind, rng):
    cell = Image.new("RGB", (C, C), (14, 13, 12))
    d = ImageDraw.Draw(cell)
    d.rectangle([7, 7, C - 8, C - 8], fill=base)
    d.rectangle([13, 13, C - 14, C - 14], outline=tuple(min(255, int(v * 0.8)) for v in ink), width=3)
    icon(d, kind, C // 2, 50, 22, ink)
    size = 72
    while size > 20:
        f = ImageFont.truetype(FONT, size)
        wide = max(d.textbbox((0, 0), t, font=f)[2] for t in lines)
        if wide <= C - 46 and size * 1.08 * len(lines) <= C - 104:
            break
        size -= 2
    step = int(size * 1.08)
    y = 82 + (C - 104 - step * len(lines)) // 2 - int(size * 0.12)
    for t in lines:
        l, tp, r, b = d.textbbox((0, 0), t, font=f)
        d.text(((C - (r - l)) // 2 - l, y), t, font=f, fill=ink)
        y += step
    # weather: blotchy grime, dark lower edge, a rust run under each bracket bolt
    a = np.asarray(cell, dtype=np.float32)
    noise = np.asarray(Image.fromarray((np.random.RandomState(rng.randint(0, 1 << 30)).rand(16, 16) * 255).astype(np.uint8)).resize((C, C), Image.BICUBIC), dtype=np.float32) / 255.0
    yy = np.linspace(0.0, 1.0, C, dtype=np.float32)[:, None]
    a *= (0.78 + 0.3 * noise[:, :, None]) * (1.0 - 0.25 * yy[:, :, None] ** 3)
    for bx in (40 + rng.randint(-6, 6), C - 40 + rng.randint(-6, 6)):
        ln = rng.randint(40, 110)
        for yv in range(16, 16 + ln):
            w = 2 + (yv - 16) * 0.05
            k = 0.6 * (1.0 - (yv - 16) / ln)
            x0, x1 = int(bx - w), int(bx + w) + 1
            a[yv, x0:x1] = a[yv, x0:x1] * (1.0 - k) + np.array([92, 44, 20], dtype=np.float32) * k
    out = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))
    return out


def main():
    rng = random.Random(2026121)
    atlas = Image.new("RGB", (C * 4, C * 2), (0, 0, 0))
    for i, (lines, base, ink, kind) in enumerate(SIGNS):
        atlas.paste(board(lines, base, ink, kind, rng), ((i % 4) * C, (i // 4) * C))
    atlas.save(OUT, optimize=True)
    print("wrote", OUT, atlas.size)


if __name__ == "__main__":
    main()
