#!/usr/bin/env python3
"""Ship the Nisantasi LOD1 relief blocks (bld_ns_<variant>r, built by build_ns_relief.py) and point the Nisantasi layout at them.
py -3.10 assets_src/world/istanbul_nisantasi/ship_ns_relief.py
- GLBs -> game/assets/world/yildirim/kit/ (CityBuilder._bld_path looks there), impostor atlases -> kits/buildings/textures/;
- their catalog entries are appended to (or replaced in) the shared kit catalog.json; no other entry is touched;
- the Nisantasi layout's bld_ns_<v> first-row and back-row blocks become bld_ns_<v>r (Galata keeps the kit's bld_ns_*);
- every shipped file is registered in ASSET_MANIFEST.json (generated:blender, project-owned). Re-runnable."""
import json
import os
import re
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import asset_factory  # noqa: E402

OUT = os.path.join(HERE, "out")
DST = os.path.join(REPO, "game", "assets", "world", "yildirim", "kit")
BTEX = os.path.join(REPO, "game", "assets", "world", "kits", "buildings", "textures")
LAYOUT = os.path.join(REPO, "game", "assets", "world", "istanbul_nisantasi", "istanbul_nisantasi_layout.json")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.json")


def reg(path, kind, source="generated:blender", ident=None):
    """ident: the record that already owns a shared file (the kit catalog, the layout); new files get a nisantasi_relief_ id."""
    rel = os.path.relpath(path, REPO).replace("\\", "/")
    note = "Nisantasi LOD1 relief variant of the modular Istanbul kit (assets_src/world/istanbul_nisantasi/build_ns_relief.py)"
    if ident:   # keep the owning record's notes (register rewrites them)
        note = next(r.get("notes", "") for r in json.load(open(MANIFEST, encoding="utf-8"))["records"] if r["id"] == ident)
    notes = ["--notes", note]
    ident = ident or "nisantasi_relief_" + "".join(c if c.isalnum() else "_" for c in os.path.basename(rel)).strip("_")
    argv = ["--root", REPO, "--manifest", MANIFEST, "register", "--id", ident, "--kind", kind, "--path", rel,
            "--source", source, "--license", "project-owned"] + notes
    if kind == "model":
        argv += ["--materials", "0"]
    if asset_factory.main(argv) != 0:
        raise SystemExit("register failed: " + rel)


def main():
    cat_new = json.load(open(os.path.join(OUT, "catalog.json"), encoding="utf-8"))
    ids = [b["id"] for b in cat_new["buildings"]]
    for i in ids:
        shutil.copy2(os.path.join(OUT, i + ".glb"), os.path.join(DST, i + ".glb"))
        reg(os.path.join(DST, i + ".glb"), "model")
        for ch in ("basecolor", "emissive"):
            name = "impostor_%s_%s.png" % (i, ch)
            shutil.copy2(os.path.join(OUT, "textures", name), os.path.join(BTEX, name))
            reg(os.path.join(BTEX, name), "texture", "generated:python")
    cpath = os.path.join(DST, "catalog.json")
    cat = json.load(open(cpath, encoding="utf-8"))
    have = {b["id"]: k for k, b in enumerate(cat["buildings"])}
    for b in cat_new["buildings"]:
        b["impostor_textures"] = [t.replace("textures/impostor_", "../../kits/buildings/textures/impostor_") for t in b["impostor_textures"]]
        if b["id"] in have:
            cat["buildings"][have[b["id"]]] = b
        else:
            cat["buildings"].append(b)
    with open(cpath, "w", newline="\r\n") as fh:
        json.dump(cat, fh, indent=1)
    reg(cpath, "generated", ident="yildirim_kit_yildirim_kit_catalog_json")
    lay = json.load(open(LAYOUT, encoding="utf-8"))
    n = 0
    for inst in lay["instances"]:
        a = inst["asset"]
        if inst["kind"].startswith("building") and re.fullmatch(r"bld_ns_[a-z]\d", a) and a + "r" in ids:
            inst["asset"] = a + "r"
            inst["file"] = "assets_src/world/istanbul_nisantasi/out/%sr.glb" % a
            n += 1
    with open(LAYOUT, "w", encoding="utf-8", newline="") as fh:
        fh.write(json.dumps(lay, separators=(",", ":")))   # the generator's compact form, so the diff is only the remapped blocks
    reg(LAYOUT, "generated", ident="world_world_istanbul_nisantasi_istanbul_nisantasi_layout")
    print("shipped", ids, "layout blocks remapped:", n)


if __name__ == "__main__":
    main()
