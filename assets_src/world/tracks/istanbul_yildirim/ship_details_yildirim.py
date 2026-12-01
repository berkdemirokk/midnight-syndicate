#!/usr/bin/env python3
"""Ship the Yildirim detail props (python3 assets_src/world/tracks/istanbul_yildirim/ship_details_yildirim.py).
details_out/prop_yd_*.glb (+ _lod1) -> game/assets/world/kits/istanbul/ (CityBuilder._prop_path looks there after kits/props),
details_out/materials.json -> game/assets/world/yildirim/details/materials.json (MaterialLibrary.MATERIAL_JSON),
layout_out/istanbul_yildirim_layout.json -> game/assets/world/istanbul_yildirim/ (same copy tools/ship_world.py makes).
Every file is registered in ASSET_MANIFEST.json (source generated:blender / licence project-owned are the only values the
manifest tool accepts for original procedural Blender work; the notes say so). Re-runnable."""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import asset_factory  # noqa: E402

OUT = os.path.join(HERE, "details_out")
GAME = os.path.join(REPO, "game", "assets", "world")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.json")
NOTES = "original procedural (Blender), Yildirim neighbourhood details (assets_src/world/tracks/istanbul_yildirim/build_details_props.py)"


def reg(path, ident, kind, tris=0, mats=0, notes=NOTES):
    rel = os.path.relpath(path, REPO).replace("\\", "/")
    argv = ["--root", REPO, "--manifest", MANIFEST, "register", "--id", ident, "--kind", kind, "--path", rel,
            "--source", "generated:blender", "--license", "project-owned", "--notes", notes, "--tris", str(tris),
            "--materials", str(mats)]
    if asset_factory.main(argv) != 0:
        raise SystemExit("register failed: " + rel)


def main():
    cat = {i["file"]: i for i in json.load(open(os.path.join(OUT, "catalog.json")))["items"]}
    dst = os.path.join(GAME, "kits", "istanbul")
    for item in cat.values():
        for fname, tris in ((item["file"], item["tris"]), (item["lod1_file"], item["lod1_tris"])):
            shutil.copy2(os.path.join(OUT, fname), os.path.join(dst, fname))
            reg(os.path.join(dst, fname), "yildirim_details_" + fname[len("prop_yd_"):-len(".glb")], "model", tris,
                len(item["materials"]))
    d = os.path.join(GAME, "yildirim", "details")
    os.makedirs(d, exist_ok=True)
    shutil.copy2(os.path.join(OUT, "materials.json"), os.path.join(d, "materials.json"))
    reg(os.path.join(d, "materials.json"), "yildirim_details_materials_json", "generated")
    lay = os.path.join(HERE, "layout_out", "istanbul_yildirim_layout.json")
    ld = os.path.join(GAME, "istanbul_yildirim")
    shutil.copy2(lay, os.path.join(ld, "istanbul_yildirim_layout.json"))
    reg(os.path.join(ld, "istanbul_yildirim_layout.json"), "world_world_istanbul_yildirim_istanbul_yildirim_layout", "generated",
        notes="world kit and tracks, shipped by tools/ship_world.py; Yildirim detail props appended by build_details_yildirim.py")


if __name__ == "__main__":
    main()
