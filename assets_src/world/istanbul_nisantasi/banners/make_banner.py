"""Nisantasi lamp-post banner (original: district name in the house type, no brand), 256 x 704 px RGB.

Run:  py -3.10 make_banner.py
Out:  game/assets/world/istanbul_nisantasi/banners/ns_banner.png
Deep burgundy cloth with a faint vertical weave, a thin gold border, a large gold "N" monogram and the district and
city names. Manrope (OFL, game/assets/branding/fonts) is the only font.
"""
import os, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", "..", ".."))
FONT = os.path.join(ROOT, "game", "assets", "branding", "fonts", "Manrope-Bold.ttf")
FONT_M = os.path.join(ROOT, "game", "assets", "branding", "fonts", "Manrope-Medium.ttf")
OUT = os.path.join(ROOT, "game", "assets", "world", "istanbul_nisantasi", "banners", "ns_banner.png")
W, H = 256, 704
CLOTH = (96, 18, 32)
GOLD = (206, 168, 104)

rng = random.Random(5)
im = Image.new("RGB", (W, H), CLOTH)
px = im.load()
for x in range(W):  # weave: thread-to-thread value jitter, plus a soft fold shading across the width
    col = rng.uniform(-7, 7)
    fold = 10 * (abs((x / W) * 2 - 1) ** 2)
    for y in range(H):
        v = col + rng.uniform(-3, 3) - fold
        px[x, y] = tuple(max(0, min(255, int(c + v))) for c in CLOTH)
d = ImageDraw.Draw(im)
d.rectangle([10, 10, W - 11, H - 11], outline=GOLD, width=2)
d.rectangle([16, 16, W - 17, H - 17], outline=(150, 118, 70), width=1)
f_big = ImageFont.truetype(FONT, 150)
f_name = ImageFont.truetype(FONT, 27)
f_city = ImageFont.truetype(FONT_M, 17)


def centred(text, font, y, fill, spacing=0):
    w = sum(d.textlength(ch, font=font) for ch in text) + spacing * (len(text) - 1)
    x = (W - w) / 2
    for ch in text:
        d.text((x, y), ch, font=font, fill=fill)
        x += d.textlength(ch, font=font) + spacing


centred("N", f_big, 150, GOLD)
d.line([(W / 2 - 40, 380), (W / 2 + 40, 380)], fill=GOLD, width=2)
centred("NİŞANTAŞI", f_name, 410, GOLD, 3)
centred("İSTANBUL", f_city, 456, (190, 156, 100), 5)
im = im.filter(ImageFilter.GaussianBlur(0.4))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
im.save(OUT)
print(OUT)
