#!/usr/bin/env python3
"""Ship the harbour kit (buildings, props) and the Maslak davit lamp:
py -3.10 assets_src/world/kit_harbour_wharf/ship_harbour.py   (run build_harbour.py and build_props.py in Blender first)

Building and prop GLBs go to kits/istanbul (CityBuilder falls back to that folder), impostor atlases to kits/buildings/textures,
the harbour buildings are merged into kits/towers/catalog.json (the Maslak and City 01 scenes point catalog_path at it; run
kit_towers_maslak/ship_towers.py first). Every file is registered in ASSET_MANIFEST.json. Re-runnable."""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import asset_factory  # noqa: E402

KITS = os.path.join(REPO, "game", "assets", "world", "kits")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.json")


def reg(path, kind, ident=None):
    rel = os.path.relpath(path, REPO).replace("\\", "/")
    ident = ident or "wharf_harbour_" + "".join(c if c.isalnum() else "_" for c in rel[len("game/assets/world/"):]).strip("_")
    argv = ["--root", REPO, "--manifest", MANIFEST, "register", "--id", ident, "--kind", kind, "--path", rel,
            "--source", "generated:blender", "--license", "project-owned",
            "--notes", "Neon Wharf harbour kit (assets_src/world/kit_harbour_wharf)"]
    if kind == "model":
        argv += ["--materials", "0"]
    if asset_factory.main(argv) != 0:
        raise SystemExit("register failed: " + rel)


def main():
    ist = os.path.join(KITS, "istanbul")
    btex = os.path.join(KITS, "buildings", "textures")
    out = os.path.join(HERE, "out")
    for name in sorted(os.listdir(out)):
        if name.endswith(".glb"):
            shutil.copy2(os.path.join(out, name), os.path.join(ist, name))
            reg(os.path.join(ist, name), "model")
    for name in sorted(os.listdir(os.path.join(out, "textures"))):
        shutil.copy2(os.path.join(out, "textures", name), os.path.join(btex, name))
        reg(os.path.join(btex, name), "texture")
    props = os.path.join(HERE, "out_props")
    for name in sorted(os.listdir(props)):
        if name.endswith(".glb"):
            shutil.copy2(os.path.join(props, name), os.path.join(ist, name))
            reg(os.path.join(ist, name), "model")
    cat_path = os.path.join(KITS, "towers", "catalog.json")
    base = json.load(open(cat_path, encoding="utf-8"))
    mine = json.load(open(os.path.join(out, "catalog.json"), encoding="utf-8"))
    base["buildings"] = [b for b in base["buildings"] if not b["id"].startswith("bld_hb_")] + mine["buildings"]
    json.dump(base, open(cat_path, "w", encoding="utf-8"), indent=1)
    reg(cat_path, "generated", "maslak_towers_kits_towers_catalog_json")   # one file, one record (ship_towers registers it first)


if __name__ == "__main__":
    main()
