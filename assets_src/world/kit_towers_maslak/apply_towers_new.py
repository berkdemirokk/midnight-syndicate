#!/usr/bin/env python3
"""Ship the chamfer and twist archetypes (build_towers.py with TOWER_ONLY=bld_mt_chamfer,bld_mt_twist -> out_new) and swap some of
the Maslak layout's towers for them: py -3.10 assets_src/world/kit_towers_maslak/apply_towers_new.py

Why a pass and not a pool edit: the layout generator draws every building and gap from one random stream, so a changed pool moves
every building of the lap (see kit_harbour_wharf/apply_wharf.py). This keeps each slot (position, yaw, side, s) and only swaps the
asset when the new tower's footprint fits inside the old one's. Not idempotent in effect but safe to re-run: swapped records no longer match the map.
Writes assets_src/world/tracks/istanbul_maslak/layout_out/istanbul_maslak_layout.json and the shipped copy."""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
import ship_towers  # noqa: E402

OUT = os.path.join(HERE, "out_new")
KITS = os.path.join(REPO, "game", "assets", "world", "kits")
LAYOUT_SRC = os.path.join(REPO, "assets_src", "world", "tracks", "istanbul_maslak", "layout_out", "istanbul_maslak_layout.json")
LAYOUT_GAME = os.path.join(REPO, "game", "assets", "world", "istanbul_maslak", "istanbul_maslak_layout.json")
SWAP_MAP = {"bld_mt_slab_c": "bld_mt_chamfer_b", "bld_mt_sloped_a": "bld_mt_twist_b"}   # chamfer_a and twist_a ship as spares


def main():
    ist = os.path.join(KITS, "istanbul")
    btex = os.path.join(KITS, "buildings", "textures")
    for name in sorted(os.listdir(OUT)):
        if name.endswith(".glb"):
            shutil.copy2(os.path.join(OUT, name), os.path.join(ist, name))
            ship_towers.reg(os.path.join(ist, name), "model")
    for name in sorted(os.listdir(os.path.join(OUT, "textures"))):
        shutil.copy2(os.path.join(OUT, "textures", name), os.path.join(btex, name))
        ship_towers.reg(os.path.join(btex, name), "texture")
    cat_path = os.path.join(KITS, "towers", "catalog.json")
    cat = json.load(open(cat_path, encoding="utf-8"))
    mine = json.load(open(os.path.join(OUT, "catalog.json"), encoding="utf-8"))["buildings"]
    ids = {b["id"] for b in mine}
    cat["buildings"] = [b for b in cat["buildings"] if b["id"] not in ids] + mine
    json.dump(cat, open(cat_path, "w", encoding="utf-8"), indent=1)
    ship_towers.reg(cat_path, "generated")
    new = {b["id"]: b for b in mine}
    old = {b["id"]: b for b in cat["buildings"]}

    lay = json.load(open(LAYOUT_SRC, encoding="utf-8"))
    swapped = 0
    # Whole asset types are replaced, so the number of distinct tower assets in a frame (draw calls) stays the same, and each pair
    # fits the old footprint with LOD0 and LOD1 triangle counts close to the old ones (frame budget).
    for inst in lay["instances"]:
        if not inst["kind"].startswith("building") or inst["asset"] not in SWAP_MAP:
            continue
        pick = SWAP_MAP[inst["asset"]]
        b = new[pick]
        assert float(b["width"]) <= float(inst["width_m"]) + 0.05 and float(b["depth"]) <= float(inst["depth_m"]) + 0.05, (inst["asset"], pick)
        inst["asset"] = pick
        inst["file"] = "assets_src/world/kit_towers_maslak/out_new/%s.glb" % pick
        inst["storeys"], inst["height_m"], inst["width_m"], inst["depth_m"] = b["storeys"], b["height"], b["width"], b["depth"]
        swapped += 1
    for path in (LAYOUT_SRC, LAYOUT_GAME):
        json.dump(lay, open(path, "w", encoding="utf-8"), separators=(",", ":"))
    print("towers swapped", swapped)


if __name__ == "__main__":
    main()
