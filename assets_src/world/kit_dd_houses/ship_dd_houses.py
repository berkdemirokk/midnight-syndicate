#!/usr/bin/env python3
"""Ship the Dolapdere houses: py -3.10 assets_src/world/kit_dd_houses/ship_dd_houses.py
out/ -> game/assets/world/yildirim/kit (GLBs; their catalog entries are added to / replaced in the shared kit catalog.json, which
CityBuilder reads for Dolapdere) and the impostor atlases -> kits/buildings/textures (where MaterialLibrary._impostor reads them).
Every file is registered in ASSET_MANIFEST.json (generated:blender, project-owned). Re-runnable; other catalog entries keep their bytes.
"""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "kit_istanbul_modular"))
import ship_modular as sm  # noqa: E402

OUT = os.path.join(HERE, "out")


def main():
    cat = json.load(open(os.path.join(OUT, "catalog.json"), encoding="utf-8"))
    for bd in cat["buildings"]:
        name = bd["id"]
        shutil.copy2(os.path.join(OUT, name + ".glb"), os.path.join(sm.DST, name + ".glb"))
        sm.reg(os.path.join(sm.DST, name + ".glb"), "model")
        for t in ("basecolor", "emissive"):
            fn = "impostor_%s_%s.png" % (name, t)
            shutil.copy2(os.path.join(OUT, "textures", fn), os.path.join(sm.BTEX, fn))
            sm.reg(os.path.join(sm.BTEX, fn), "texture", "generated:python")
        bd["impostor_textures"] = [p.replace("textures/impostor_", "../../kits/buildings/textures/impostor_") for p in bd["impostor_textures"]]
    kpath = os.path.join(sm.DST, "catalog.json")
    raw = open(kpath, encoding="utf-8", newline="").read()
    kit = json.loads(raw)
    nl = "\r\n" if "\r\n" in raw else "\n"                    # keep the file's own line ends and indent
    second = raw.split("\n", 1)[1]
    ind = len(second) - len(second.lstrip(" "))
    have = {bd["id"]: i for i, bd in enumerate(kit["buildings"])}
    for bd in cat["buildings"]:
        if bd["id"] in have:
            kit["buildings"][have[bd["id"]]] = bd
        else:
            kit["buildings"].append(bd)
    with open(kpath, "w", newline=nl) as fh:
        json.dump(kit, fh, indent=ind)
    sm.reg(kpath, "generated")
    print("shipped", len(cat["buildings"]), "houses")


if __name__ == "__main__":
    main()
