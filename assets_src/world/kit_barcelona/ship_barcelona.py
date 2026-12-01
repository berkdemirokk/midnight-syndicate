#!/usr/bin/env python3
"""Ship the Barcelona kit: py -3.10 assets_src/world/kit_barcelona/ship_barcelona.py
Copies out/ -> game/assets/world/kits/barcelona (GLBs and JSON flat, PNGs under textures/), copies the LOD2
impostor atlases also to kits/buildings/textures/ (MaterialLibrary._impostor reads them there), and registers
every file in ASSET_MANIFEST.json (generated:blender, project-owned). Re-runnable."""
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import asset_factory  # noqa: E402

OUT = os.path.join(HERE, "out")
DST = os.path.join(REPO, "game", "assets", "world", "kits", "barcelona")
BTEX = os.path.join(REPO, "game", "assets", "world", "kits", "buildings", "textures")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.json")


def reg(path, kind):
    rel = os.path.relpath(path, REPO).replace("\\", "/")
    ident = "barcelona_kit_" + "".join(c if c.isalnum() else "_" for c in rel[len("game/assets/world/"):]).strip("_")
    argv = ["--root", REPO, "--manifest", MANIFEST, "register", "--id", ident, "--kind", kind, "--path", rel,
            "--source", "generated:blender", "--license", "project-owned",
            "--notes", "Barcelona kit (assets_src/world/kit_barcelona), original designs"]
    if kind == "model":
        argv += ["--materials", "0"]
    if asset_factory.main(argv) != 0:
        raise SystemExit("register failed: " + rel)


def main():
    os.makedirs(os.path.join(DST, "textures"), exist_ok=True)
    for name in sorted(os.listdir(OUT)):
        if "_partial" in name:
            continue
        full = os.path.join(OUT, name)
        if os.path.isdir(full):
            continue
        shutil.copy2(full, os.path.join(DST, name))
        reg(os.path.join(DST, name), "model" if name.endswith(".glb") else "generated")
    for name in sorted(os.listdir(os.path.join(OUT, "textures"))):
        shutil.copy2(os.path.join(OUT, "textures", name), os.path.join(DST, "textures", name))
        reg(os.path.join(DST, "textures", name), "texture")
        if name.startswith("impostor_"):
            shutil.copy2(os.path.join(OUT, "textures", name), os.path.join(BTEX, name))
            reg(os.path.join(BTEX, name), "texture")




def validate():
    """The catalog must carry the same keys as the Istanbul kit, and every file it names must exist."""
    import json
    cat = json.load(open(os.path.join(DST, "catalog.json")))
    ref = json.load(open(os.path.join(REPO, "game", "assets", "world", "kits", "istanbul", "catalog.json")))
    bad = []
    if set(cat.keys()) != set(ref.keys()):
        bad.append("top-level keys differ: %s" % sorted(set(cat.keys()) ^ set(ref.keys())))
    if set(cat["buildings"][0].keys()) != set(ref["buildings"][0].keys()):
        bad.append("building keys differ: %s" % sorted(set(cat["buildings"][0].keys()) ^ set(ref["buildings"][0].keys())))
    for b in cat["buildings"]:
        if set(b.keys()) != set(ref["buildings"][0].keys()):
            bad.append("keys " + b["id"])
        for k in ("file",):
            if not os.path.exists(os.path.join(DST, b[k])):
                bad.append("missing " + b[k])
        for t in b["impostor_textures"]:
            if not os.path.exists(os.path.join(DST, t)):
                bad.append("missing " + t)
            if not os.path.exists(os.path.join(BTEX, os.path.basename(t))):
                bad.append("missing in buildings/textures: " + t)
        if not b["anchors"] or not all(a["name"].startswith("anchor_sign_") for a in b["anchors"]):
            bad.append("no sign anchors " + b["id"])
    iref = set(ref["items"][0].keys())
    for it in cat["items"]:
        if set(it.keys()) != iref:
            bad.append("item keys " + it["id"])
        if not os.path.exists(os.path.join(DST, it["file"])):
            bad.append("missing " + it["file"])
        if it["lod1_file"] and not os.path.exists(os.path.join(DST, it["lod1_file"])):
            bad.append("missing " + it["lod1_file"])
    mats = json.load(open(os.path.join(DST, "materials.json")))["materials"]
    for name, rec in mats.items():
        for k, v in rec.get("textures", {}).items():
            if not os.path.exists(os.path.join(REPO, v)):
                bad.append("material %s texture missing: %s" % (name, v))
    print("VALIDATE:", "OK" if not bad else bad, "- %d buildings, %d items, %d materials" % (len(cat["buildings"]), len(cat["items"]), len(mats)))
    return not bad


if __name__ == "__main__":
    main()
    raise SystemExit(0 if validate() else 1)
