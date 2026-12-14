"""Superseded on 2026-12-14: the game now ships photo people in this atlas (assets_src/ai_generated/chatgpt/build_crowd_variants.py).
Pack the Taksim crowd cells (build_crowd_cards.py output) into one 2048 x 2048 atlas of 64 x 128 cells.
py -3.10 pack_crowd_atlas.py <cells_dir>
Cell index = person * 64 + frame * 8 + angle; 32 columns, so each person fills two rows.
Frames 0-5: one walk stride; 6-7: idle. Colour bleeds into the transparent border so mipmaps keep no dark fringe."""
import os, sys
from PIL import Image, ImageFilter

CELLS = sys.argv[1]
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
OUT = os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "crowd", "taksim_crowd_atlas.png")
CW, CH, COLS, PEOPLE, FRAMES, ANGLES = 64, 128, 32, 8, 8, 8


def bleed(im):
    """Fill transparent RGB with the nearest opaque colour (a few dilation passes), alpha unchanged."""
    a = im.getchannel("A")
    rgb = Image.new("RGB", im.size)
    rgb.paste(im.convert("RGB"), mask=a)
    mask = a.point(lambda v: 255 if v > 0 else 0)
    for _ in range(6):
        grown = rgb.filter(ImageFilter.MaxFilter(3))
        gmask = mask.filter(ImageFilter.MaxFilter(3))
        fill = Image.composite(rgb, grown, mask)
        rgb, mask = fill, gmask
    out = rgb.convert("RGBA")
    out.putalpha(a)
    return out


atlas = Image.new("RGBA", (CW * COLS, CH * (PEOPLE * FRAMES * ANGLES // COLS)), (0, 0, 0, 0))
missing = 0
for p in range(PEOPLE):
    for f in range(FRAMES):
        for a in range(ANGLES):
            path = os.path.join(CELLS, "p%d_f%d_a%d.png" % (p, f, a))
            if not os.path.exists(path):
                missing += 1
                continue
            im = Image.open(path).convert("RGBA")
            # premultiplied downscale keeps the silhouette edge clean
            pm = im.convert("RGBa").resize((CW, CH), Image.LANCZOS).convert("RGBA")
            i = p * 64 + f * 8 + a
            atlas.paste(pm, ((i % COLS) * CW, (i // COLS) * CH))
assert missing == 0, "%d cells missing" % missing
os.makedirs(os.path.dirname(OUT), exist_ok=True)
bleed(atlas).save(OUT, optimize=True)
print("ATLAS", OUT, atlas.size)
