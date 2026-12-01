#!/usr/bin/env python3
"""Ship the chamfer and twist archetypes (build_towers.py with TOWER_ONLY=bld_mt_chamfer,bld_mt_twist -> out_new) and swap some of
the Maslak layout's towers for them: py -3.10 assets_src/world/kit_towers_maslak/apply_towers_new.py

Why a pass and not a pool edit: the layout generator draws every building and gap from one random stream, so a changed pool moves
every building of the lap (see kit_harbour_wharf/apply_wharf.py). This keeps each slot (position, yaw, side, s) and only swaps the
asset when the new tower's footprint fits inside the old one's. Seeded, but NOT idempotent: run it once on a layout that still has the original towers (git checkout the two layout files first).
Writes assets_src/world/tracks/istanbul_maslak/layout_out/istanbul_maslak_layout.json and the shipped copy."""
import json
import os
import random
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
SEED = 20261201
SWAP_FAMILIES = ("bld_mt_slab", "bld_mt_stepped", "bld_mt_sloped", "bld_mt_drum", "bld_mt_twin")
SHARE = 0.38   # about this share of the swappable towers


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
    rng = random.Random(SEED)
    used = {k: 0 for k in new}
    swapped = 0
    cand_ids = sorted(new)
    # a building and its far LOD2-only twin are separate records at different s: decide per record, balanced by use
    for inst in lay["instances"]:
        if not inst["kind"].startswith("building"):
            continue
        fam = inst["asset"].rsplit("_", 1)[0]
        if fam not in SWAP_FAMILIES:
            continue
        r = rng.random()
        if r > SHARE:
            continue
        w, d = float(inst["width_m"]), float(inst["depth_m"])
        fits = [k for k in cand_ids if float(new[k]["width"]) <= w + 0.05 and float(new[k]["depth"]) <= d + 0.05]
        if not fits:
            continue
        pick = sorted(fits, key=lambda k: (used[k], rng.random()))[0]
        used[pick] += 1
        b = new[pick]
        inst["asset"] = pick
        inst["file"] = "assets_src/world/kit_towers_maslak/out_new/%s.glb" % pick
        inst["storeys"], inst["height_m"], inst["width_m"], inst["depth_m"] = b["storeys"], b["height"], b["width"], b["depth"]
        swapped += 1
    for path in (LAYOUT_SRC, LAYOUT_GAME):
        json.dump(lay, open(path, "w", encoding="utf-8"), separators=(",", ":"))
    print("towers swapped", swapped, used)


if __name__ == "__main__":
    main()
