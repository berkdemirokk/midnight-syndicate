"""Original Turkish shop-sign atlas for the Bogaz shop fronts (Storefront fascia, photo_facade.gdshader).

12 rows of 1024 x 171 px in a 1024 x 2048 atlas, one sign per row: a board with a frame and Anton lettering (OFL, game/assets/branding/fonts),
every name invented for this project (no real shops or brands). The shader lights the whole picture as an emissive
sign after dark, so the boards are baked at the colour they should glow.
Usage: py -3.10 tools/gen_shop_signs.py
"""
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
FONT = os.path.join(ROOT, "game", "assets", "branding", "fonts", "Anton-Regular.ttf")
OUT = os.path.join(ROOT, "game", "assets", "world", "kits", "photo_fronts", "shop_signs.png")
CELL_W, CELL_H, ROWS = 1024, 171, 12
ATLAS_H = 2048  # power of two for the mobile texture compressors; row i starts at round(i * ATLAS_H / ROWS)
# Hanging blade signs (square boards at right angles to the wall, read head-on from the road): the same 12 shops, the
# name wrapped on up to three lines, in a 4 x 4 grid of 256 px cells (cell = row % 4, row // 4).
BLADE_OUT = os.path.join(ROOT, "game", "assets", "world", "kits", "photo_fronts", "shop_blades.png")
BLADE_CELL, BLADE_COLS = 256, 4

# name, board colour, lettering colour, frame colour, glow letters
SIGNS = [
    ("İSKELE KAHVE", (92, 14, 10), (255, 226, 160), (232, 176, 70), True),
    ("BOĞAZ ECZANESİ", (10, 16, 20), (255, 90, 70), (200, 60, 50), True),
    ("LİMAN LOKANTASI", (8, 30, 62), (255, 244, 220), (214, 170, 80), False),
    ("ORTAKÖY KUMPİR", (22, 46, 28), (255, 214, 110), (230, 190, 90), False),
    ("MARTI BALIK EVİ", (178, 164, 132), (150, 20, 24), (120, 20, 20), False),
    ("YALI KİTABEVİ", (18, 12, 10), (255, 176, 60), (200, 120, 40), True),
    ("SAHİL SİMİT FIRINI", (118, 52, 10), (255, 238, 190), (240, 190, 90), False),
    ("MAVİ KONAK OTEL", (12, 14, 44), (110, 200, 255), (70, 150, 230), True),
    ("KÖPRÜ ALTI ÇAYEVİ", (60, 10, 30), (255, 200, 150), (230, 150, 100), False),
    ("BAKLAVA & ÇAY", (14, 40, 40), (255, 236, 170), (220, 190, 100), False),
    ("DENİZ ÇİÇEKÇİLİK", (12, 12, 14), (255, 120, 190), (230, 80, 150), True),
    ("ESKİ İSTANBUL HEDİYELİK", (36, 26, 14), (255, 224, 140), (210, 160, 60), False),
]


def fit_font(draw, text, w, h):
    size = h
    while size > 20:
        f = ImageFont.truetype(FONT, size)
        l, t, r, b = draw.textbbox((0, 0), text, font=f)
        if r - l <= w:
            return f, (l, t, r, b)
        size -= 2
    f = ImageFont.truetype(FONT, 20)
    return f, draw.textbbox((0, 0), text, font=f)


def main():
    atlas = Image.new("RGB", (CELL_W, ATLAS_H), (0, 0, 0))
    for i, (name, board, ink, frame, glow) in enumerate(SIGNS):
        cell = Image.new("RGB", (CELL_W, CELL_H), board)
        d = ImageDraw.Draw(cell)
        # soft vertical shading of the board and a double frame
        for y in range(CELL_H):
            k = 0.82 + 0.18 * (1.0 - abs(y - CELL_H / 2) / (CELL_H / 2))
            d.line([(0, y), (CELL_W, y)], fill=tuple(int(c * k) for c in board))
        d.rectangle([6, 6, CELL_W - 7, CELL_H - 7], outline=frame, width=5)
        d.rectangle([18, 18, CELL_W - 19, CELL_H - 19], outline=tuple(int(c * 0.6) for c in frame), width=2)
        f, (l, t, r, b) = fit_font(d, name, CELL_W - 120, CELL_H - 54)
        tx = (CELL_W - (r - l)) // 2 - l
        ty = (CELL_H - (b - t)) // 2 - t
        if glow:
            halo = Image.new("RGB", (CELL_W, CELL_H), (0, 0, 0))
            ImageDraw.Draw(halo).text((tx, ty), name, font=f, fill=tuple(int(c * 0.9) for c in ink))
            halo = halo.filter(ImageFilter.GaussianBlur(7))
            cell = ImageChops.add(cell, halo)
            d = ImageDraw.Draw(cell)
        d.text((tx + 2, ty + 3), name, font=f, fill=tuple(int(c * 0.25) for c in board))
        d.text((tx, ty), name, font=f, fill=ink)
        atlas.paste(cell, (0, round(i * ATLAS_H / ROWS)))
    atlas.save(OUT, optimize=True)
    print("wrote", OUT, atlas.size)
    blades = Image.new("RGB", (BLADE_CELL * BLADE_COLS, BLADE_CELL * BLADE_COLS), (0, 0, 0))
    for i, (name, board, ink, frame, glow) in enumerate(SIGNS):
        blades.paste(blade_cell(name, board, ink, frame), ((i % BLADE_COLS) * BLADE_CELL, (i // BLADE_COLS) * BLADE_CELL))
    blades.save(BLADE_OUT, optimize=True)
    print("wrote", BLADE_OUT, blades.size)


def blade_cell(name, board, ink, frame):
    c = BLADE_CELL
    cell = Image.new("RGB", (c, c), board)
    d = ImageDraw.Draw(cell)
    for y in range(c):
        k = 0.8 + 0.2 * (1.0 - abs(y - c / 2) / (c / 2))
        d.line([(0, y), (c, y)], fill=tuple(int(v * k) for v in board))
    d.rounded_rectangle([5, 5, c - 6, c - 6], radius=18, outline=frame, width=6)
    d.rounded_rectangle([17, 17, c - 18, c - 18], radius=10, outline=tuple(int(v * 0.6) for v in frame), width=2)
    words = name.split(" ")
    best = None  # the wrap (1 to 3 lines) that allows the largest lettering
    for a in range(1, len(words) + 1):
        for b in range(a, len(words) + 1):
            lines = [" ".join(words[:a]), " ".join(words[a:b]), " ".join(words[b:])]
            lines = [t for t in lines if t]
            size = (c - 84) // len(lines)
            while size > 16:
                f = ImageFont.truetype(FONT, size)
                if max(d.textbbox((0, 0), t, font=f)[2] for t in lines) <= c - 52:
                    break
                size -= 2
            if best is None or size > best[0]:
                best = (size, lines)
    size, lines = best
    f = ImageFont.truetype(FONT, size)
    step = int(size * 1.08)
    y = (c - step * len(lines)) // 2 - int(size * 0.18)
    for t in lines:
        l, tp, r, b = d.textbbox((0, 0), t, font=f)
        d.text(((c - (r - l)) // 2 - l, y), t, font=f, fill=ink)
        y += step
    return cell


if __name__ == "__main__":
    main()
