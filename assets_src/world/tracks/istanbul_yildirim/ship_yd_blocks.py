#!/usr/bin/env python3
"""Ship Yildirim's own blocks: py -3.10 assets_src/world/tracks/istanbul_yildirim/ship_yd_blocks.py [--no-swap]

blocks_out/ (build_yd_blocks.py) ->
  game/assets/world/yildirim/kit/bld_yd_*.glb                (CityBuilder._bld_path looks there)
  game/assets/world/kits/buildings/textures/impostor_bld_yd_*  (MaterialLibrary._impostor reads them there)
  game/assets/world/yildirim/blocks/catalog.json              (the Yildirim scene's catalog_path: colliders of the bld_yd blocks)
  the new material names merged into details_out/materials.json and game/assets/world/yildirim/details/materials.json
  (MaterialLibrary.MATERIAL_JSON lists the latter; ship_details_yildirim.py copies the former, so the names survive a details reship).
Before copying, every bld_yd anchor is checked against its bld_apt twin (same name, same position within 1 mm): the layout's signs,
blades and the SHATO sign were placed from the bld_apt anchors and stay valid. Then (unless --no-swap) the Yildirim layout, the
shipped copy and layout_out/, swaps every bld_apt_<v> instance, first row and back row, for bld_yd_<v> one for one.
Every shipped file is registered in ASSET_MANIFEST.json. Re-runnable."""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import asset_factory  # noqa: E402

OUT = os.path.join(HERE, "blocks_out")
KIT = os.path.join(REPO, "game", "assets", "world", "yildirim", "kit")
BTEX = os.path.join(REPO, "game", "assets", "world", "kits", "buildings", "textures")
CAT_DIR = os.path.join(REPO, "game", "assets", "world", "yildirim", "blocks")
DET_SRC = os.path.join(HERE, "details_out", "materials.json")
DET_DST = os.path.join(REPO, "game", "assets", "world", "yildirim", "details", "materials.json")
TRIM_DIR = os.path.join(REPO, "game", "assets", "world", "yildirim", "trim")
LAYOUTS = [os.path.join(HERE, "layout_out", "istanbul_yildirim_layout.json"),
           os.path.join(REPO, "game", "assets", "world", "istanbul_yildirim", "istanbul_yildirim_layout.json")]
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.json")
NOTES = "Yildirim blocks bld_yd_* (assets_src/world/tracks/istanbul_yildirim/build_yd_blocks.py)"


def reg(path, kind, source="generated:blender", notes=NOTES):
    rel = os.path.relpath(path, REPO).replace("\\", "/")
    recs = json.load(open(MANIFEST, encoding="utf-8"))["records"]
    have = [r["id"] for r in (recs.values() if isinstance(recs, dict) else recs) if r.get("path") == rel]
    ident = have[0] if have else \
        "yildirim_blocks_" + "".join(c if c.isalnum() else "_" for c in rel[len("game/assets/world/"):]).strip("_")   # a shipped file keeps its record
    argv = ["--root", REPO, "--manifest", MANIFEST, "register", "--id", ident, "--kind", kind, "--path", rel,
            "--source", source, "--license", "project-owned", "--notes", notes]
    if kind == "model":
        argv += ["--materials", "0"]
    if asset_factory.main(argv) != 0:
        raise SystemExit("register failed: " + rel)


def check_anchors(cat):
    apt = {b["id"]: b for b in json.load(open(os.path.join(KIT, "catalog.json"), encoding="utf-8"))["buildings"]}
    for b in cat["buildings"]:
        twin = apt[b["id"].replace("bld_yd_", "bld_apt_")]
        mine = {a["name"]: a["position"] for a in b["anchors"]}
        theirs = {a["name"]: a["position"] for a in twin["anchors"]}
        if set(mine) != set(theirs):
            raise SystemExit("%s anchors %s differ from %s" % (b["id"], sorted(mine), sorted(theirs)))
        for n, p in theirs.items():
            if max(abs(x - y) for x, y in zip(p, mine[n])) > 0.001:
                raise SystemExit("%s %s moved: %s vs %s" % (b["id"], n, mine[n], p))


def merge_materials(mats):
    for path in (DET_SRC, DET_DST):
        d = json.load(open(path, encoding="utf-8"))
        d["materials"].update(mats)
        nl = "\r\n" if b"\r\n" in open(path, "rb").read(200) else "\n"     # keep each file's line ends
        with open(path, "w", newline=nl) as fh:
            json.dump(d, fh, indent=2)
    reg(DET_DST, "generated", notes="Yildirim details materials plus the bld_yd block materials")


def swap_layouts():
    for path in LAYOUTS:
        lay = json.load(open(path, encoding="utf-8"))
        n = 0
        for i in lay["instances"]:
            if i["kind"] in ("building", "building_lod2_only") and i["asset"].startswith("bld_apt_"):
                i["asset"] = i["asset"].replace("bld_apt_", "bld_yd_")
                i["file"] = "assets_src/world/tracks/istanbul_yildirim/blocks_out/%s.glb" % i["asset"]
                n += 1
        with open(path, "w", newline="") as fh:
            json.dump(lay, fh, separators=(",", ":"))
        print("swapped", n, "instances in", os.path.relpath(path, REPO))
    reg(LAYOUTS[1], "generated", notes="Yildirim layout; buildings swapped to bld_yd_* by ship_yd_blocks.py")


def main():
    cat = json.load(open(os.path.join(OUT, "catalog.json"), encoding="utf-8"))
    check_anchors(cat)
    os.makedirs(CAT_DIR, exist_ok=True)
    for b in cat["buildings"]:
        shutil.copy2(os.path.join(OUT, b["file"]), os.path.join(KIT, b["file"]))
        reg(os.path.join(KIT, b["file"]), "model")
        for t in b["impostor_textures"]:
            name = os.path.basename(t)
            shutil.copy2(os.path.join(OUT, "textures", name), os.path.join(BTEX, name))
            reg(os.path.join(BTEX, name), "texture", "generated:python")
        b["impostor_textures"] = ["../../kits/buildings/textures/" + os.path.basename(t) for t in b["impostor_textures"]]
        b["file"] = "../kit/" + b["file"]
    with open(os.path.join(CAT_DIR, "catalog.json"), "w", newline="\r\n") as fh:
        json.dump(cat, fh, indent=1)
    reg(os.path.join(CAT_DIR, "catalog.json"), "generated")
    for name in sorted(os.listdir(TRIM_DIR)):
        if name.endswith(".png"):
            reg(os.path.join(TRIM_DIR, name), "texture", "generated:python",
                "Yildirim trim sheet (assets_src/world/tracks/istanbul_yildirim/trim/build_trim_sheet.py); grain from a CC0 Poly Haven set")
    merge_materials(json.load(open(os.path.join(OUT, "materials.json"), encoding="utf-8"))["materials"])
    if "--no-swap" not in sys.argv:
        swap_layouts()


if __name__ == "__main__":
    main()
