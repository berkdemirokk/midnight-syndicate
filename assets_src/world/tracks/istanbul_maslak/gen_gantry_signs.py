"""Maslak gantry sign pictures (dark green, white lettering, our own wording; place names only, no brands).
py -3.10 gen_gantry_signs.py <out_dir>   writes sign_a.png, sign_b.png (1024x512; panels are 4.8 m x 2.4 m)"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1]
FONT = "C:/Windows/Fonts/arialbd.ttf"
GREEN = (6, 66, 36)
W, H = 1024, 512


def arrow(d, cx, cy, kind):
    wh = (255, 255, 255)
    if kind == "up":
        d.rectangle([cx - 16, cy - 10, cx + 16, cy + 70], fill=wh)
        d.polygon([(cx - 48, cy - 8), (cx, cy - 70), (cx + 48, cy - 8)], fill=wh)
    else:  # right bend
        d.rectangle([cx - 56, cy + 10, cx - 24, cy + 70], fill=wh)
        d.rectangle([cx - 56, cy - 10, cx + 18, cy + 22], fill=wh)
        d.polygon([(cx + 10, cy - 52), (cx + 66, cy + 6), (cx + 10, cy + 64)], fill=wh)


def sign(name, lines, kind):
    im = Image.new("RGB", (W, H), GREEN)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([14, 14, W - 15, H - 15], radius=36, outline=(240, 240, 240), width=10)
    f1 = ImageFont.truetype(FONT, 118)
    f2 = ImageFont.truetype(FONT, 92)
    arrow(d, 180, 255, kind)
    y = 120
    for i, t in enumerate(lines):
        d.text((330, y), t, font=f1 if i == 0 else f2, fill=(246, 246, 246))
        y += 150
    im.save(os.path.join(OUT, name))
    print("wrote", name)


os.makedirs(OUT, exist_ok=True)
sign("sign_a.png", ["Maslak", "Ayazağa"], "up")
sign("sign_b.png", ["Levent", "Esentepe"], "right")
