# Lane D sheets: concept | before | after for each district and shot, q85 JPG with labels.
#   py -3.10 evidence/lane_d/make_sheet.py <before_dir> <after_dir> <out_dir>
# Concepts are local only (docs/art/refs_local, not in git): copied from the day-premium worktree if missing.
import os
import sys
from PIL import Image, ImageDraw

CONCEPT = {"nisantasi": "05_Nisantasi.png", "dolapdere": "06_Dolapdere.png", "yildirim": "07_Yildirim.png"}
SHOTS = os.environ.get("SHOTS", "night_t1 night night_low day_low").split()  # phone-only rounds: SHOTS="day_low sunset_low night_low"
W, H = 960, 540
before, after, out = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(out, exist_ok=True)


def tile(path, label):
    im = Image.new("RGB", (W, H + 26), (0, 0, 0))
    if os.path.exists(path):
        im.paste(Image.open(path).convert("RGB").resize((W, H)), (0, 26))
    else:
        label += " (missing)"
    ImageDraw.Draw(im).text((8, 6), label, fill=(255, 255, 255))
    return im


for d, c in CONCEPT.items():
    rows = []
    for s in SHOTS:
        name = "%s_%s.png" % (d, s)
        row = [tile(os.path.join("docs/art/refs_local/districts", c), "concept " + c),
               tile(os.path.join(before, name), "before " + name), tile(os.path.join(after, name), "after " + name)]
        rows.append(row)
    sheet = Image.new("RGB", (W * 3, (H + 26) * len(rows)))
    for r, row in enumerate(rows):
        for k, t in enumerate(row):
            sheet.paste(t, (k * W, r * (H + 26)))
    p = os.path.join(out, "lane_d_%s.jpg" % d)
    sheet.save(p, quality=85)
    print(p)
