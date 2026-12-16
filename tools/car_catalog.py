"""Builds docs/release/car_catalog_five.jpg: every catalog car in its own paint, from fresh car_audit captures.
Run from the repo root with APPDATA set to a scratch folder and the GPU lock held:  py -3.10 tools/car_catalog.py
Steps: car_audit per car (--paint=<hex>), draws = worst angle minus the empty stage, front34 tiles with name and draws."""
import json
import os
import re
import subprocess

from PIL import Image, ImageDraw

GODOT = r"C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe"
PAINTS = ["#c1121f", "#1d4ed8", "#f5f5f0", "#111114", "#f2b705", "#0f7b4a", "#6d28d9", "#ea580c", "#64748b", "#be185d",
          "#0e7490", "#7c2d12", "#a3e635", "#38bdf8", "#facc15", "#14532d", "#9ca3af", "#831843", "#b45309", "#1e293b"]
src = open("game/vehicles/car_catalog.gd", encoding="utf-8").read()
ids = re.findall(r'\{"id": "(\w+)"', src[src.index("const DEFAULT_CARS"):src.index("const LEGACY_CARS")])
brands = open("game/vehicles/car_brands.gd", encoding="utf-8").read()
makers = dict(re.findall(r'"(\w+)": \{"name": "(\w+)"', brands))
models = {m[0]: (makers[m[1]], m[2]) for m in re.findall(r'"(\w+)": \["(\w+)", "([^"]+)"\]', brands)}
D = "evidence/screens/car_audit"
tiles = []
for i, cid in enumerate(ids):
    done = os.path.exists("%s/%s_front34.jpg" % (D, cid)) and not os.path.exists("%s/%s_front34.png" % (D, cid)) and os.environ.get("RESUME")
    if done:  # an earlier run got this far: rebuild the tile from the saved JPG
        d = {a: json.load(open("%s/%s_%s.json" % (D, cid, a)))["perf"]["draw_calls"] for a in ("empty", "front34", "side", "rear34", "top")}
        draws = max(d[a] for a in ("front34", "side", "rear34", "top")) - d["empty"]
        im = Image.open("%s/%s_front34.jpg" % (D, cid)).convert("RGB").crop((200, 80, 1080, 640)).resize((480, 306))
        mk, md = models.get(cid, ("", cid))
        ImageDraw.Draw(im).text((8, 284), "%s %s  (%d draws)" % (mk, md, draws), fill=(255, 255, 255))
        tiles.append((cid, im, draws))
        continue
    subprocess.run([GODOT, "--path", "game", "--audio-driver", "Dummy", "--resolution", "1920x1080", "--position", "20000,0",
                    "res://devtools/capture_boot.tscn", "--", "--capture=car_audit", "--car=" + cid,
                    "--paint=" + PAINTS[i % len(PAINTS)], "--timeout=420"], capture_output=True)
    d = {a: json.load(open("%s/%s_%s.json" % (D, cid, a)))["perf"]["draw_calls"] for a in ("empty", "front34", "side", "rear34", "top")}
    draws = max(d[a] for a in ("front34", "side", "rear34", "top")) - d["empty"]
    im = Image.open("%s/%s_front34.png" % (D, cid)).convert("RGB")
    im = im.crop((300, 120, 1620, 960)).resize((480, 306))
    mk, md = models.get(cid, ("", cid))
    ImageDraw.Draw(im).text((8, 284), "%s %s  (%d draws)" % (mk, md, draws), fill=(255, 255, 255))
    tiles.append((cid, im, draws))
    for a in ("empty", "front34", "side", "rear34", "top"):  # keep disk: a 1280 px JPG replaces each big PNG
        big = Image.open("%s/%s_%s.png" % (D, cid, a)).convert("RGB")
        big.resize((1280, round(big.height * 1280 / big.width))).save("%s/%s_%s.jpg" % (D, cid, a), quality=84)
        os.remove("%s/%s_%s.png" % (D, cid, a))
    print(cid, draws, flush=True)
cols = len(ids)
sheet = Image.new("RGB", (480 * cols, 306 * ((len(tiles) + cols - 1) // cols)))
for i, (_c, im, _d) in enumerate(tiles):
    sheet.paste(im, ((i % cols) * 480, (i // cols) * 306))
sheet.save("docs/release/car_catalog_five.jpg", quality=86)
over = [(c, d) for c, _i, d in tiles if d > 20]
print("cars", len(tiles), "over 20 draws:", over or "none")
