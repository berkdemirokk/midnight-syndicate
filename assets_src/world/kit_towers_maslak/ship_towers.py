#!/usr/bin/env python3
"""Ship the Maslak tower kit: py -3.10 assets_src/world/kit_towers_maslak/ship_towers.py

GLBs go to kits/istanbul (CityBuilder._bld_path falls back to that folder), impostor atlases to kits/buildings/textures
(MaterialLibrary._impostor reads them there), and kits/towers/catalog.json is the building catalog + the new towers
(the Maslak scene points catalog_path at it). Every file is registered in ASSET_MANIFEST.json. Re-runnable."""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import asset_factory  # noqa: E402

OUT = os.path.join(HERE, "out")
KITS = os.path.join(REPO, "game", "assets", "world", "kits")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.json")


def reg(path, kind):
    rel = os.path.relpath(path, REPO).replace("\\", "/")
    ident = "maslak_towers_" + "".join(c if c.isalnum() else "_" for c in rel[len("game/assets/world/"):]).strip("_")
    argv = ["--root", REPO, "--manifest", MANIFEST, "register", "--id", ident, "--kind", kind, "--path", rel,
            "--source", "generated:blender", "--license", "project-owned",
            "--notes", "Maslak office tower kit (assets_src/world/kit_towers_maslak)"]
    if kind == "model":
        argv += ["--materials", "0"]
    if asset_factory.main(argv) != 0:
        raise SystemExit("register failed: " + rel)


def main():
    ist = os.path.join(KITS, "istanbul")
    btex = os.path.join(KITS, "buildings", "textures")
    for name in sorted(os.listdir(OUT)):
        if name.endswith(".glb"):
            shutil.copy2(os.path.join(OUT, name), os.path.join(ist, name))
            reg(os.path.join(ist, name), "model")
    for name in sorted(os.listdir(os.path.join(OUT, "textures"))):
        shutil.copy2(os.path.join(OUT, "textures", name), os.path.join(btex, name))
        reg(os.path.join(btex, name), "texture")
    base = json.load(open(os.path.join(KITS, "buildings", "catalog.json"), encoding="utf-8"))
    mine = json.load(open(os.path.join(OUT, "catalog.json"), encoding="utf-8"))
    os.makedirs(os.path.join(KITS, "towers"), exist_ok=True)
    cat_path = os.path.join(KITS, "towers", "catalog.json")
    keep = []   # harbour buildings merged by kit_harbour_wharf/ship_harbour.py survive a re-run
    if os.path.exists(cat_path):
        keep = [b for b in json.load(open(cat_path, encoding="utf-8"))["buildings"] if b["id"].startswith("bld_hb_")]
    base["buildings"] = base["buildings"] + mine["buildings"] + keep
    json.dump(base, open(cat_path, "w", encoding="utf-8"), indent=1)
    reg(cat_path, "generated")


if __name__ == "__main__":
    main()
