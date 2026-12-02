#!/usr/bin/env python3
"""Ship the Barcelona signs and the four Barcelona layouts: py -3.10 assets_src/world/kit_barcelona/ship_signs_bcn.py
Copies signs_out/*.glb + catalog (as signs_catalog.json) to game/assets/world/kits/barcelona/ and each
assets_src/world/tracks/barcelona_<t>/layout_out/barcelona_<t>_layout.json to game/assets/world/barcelona_<t>/, and upserts
every file in ASSET_MANIFEST.json (generated, project-owned). Re-runnable."""
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import asset_factory  # noqa: E402

MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.json")


def ship(src, dst, ident, kind, notes):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copyfile(src, dst)
    rel = os.path.relpath(dst, REPO).replace("\\", "/")
    argv = ["--root", REPO, "--manifest", MANIFEST, "register", "--id", ident, "--kind", kind, "--path", rel,
            "--source", "generated:blender", "--license", "project-owned", "--notes", notes]
    if kind == "model":
        argv += ["--materials", "0"]
    if asset_factory.main(argv) != 0:
        raise SystemExit("register failed: " + rel)


out = os.path.join(HERE, "signs_out")
kit = os.path.join(REPO, "game", "assets", "world", "kits", "barcelona")
for name in sorted(os.listdir(out)):
    if name.endswith(".glb"):
        ship(os.path.join(out, name), os.path.join(kit, name), "barcelona_kit_" + name[:-4], "model",
             "Barcelona shop/hotel signs, invented Catalan names (assets_src/world/kit_barcelona/build_signs_bcn.py)")
ship(os.path.join(out, "catalog.json"), os.path.join(kit, "signs_catalog.json"), "barcelona_kit_signs_catalog", "generated",
     "Barcelona sign catalog (build_signs_bcn.py)")
for t in ("eixample", "montjuic", "garraf", "sitges"):
    src = os.path.join(REPO, "assets_src", "world", "tracks", "barcelona_" + t, "layout_out", "barcelona_%s_layout.json" % t)
    ship(src, os.path.join(REPO, "game", "assets", "world", "barcelona_" + t, "barcelona_%s_layout.json" % t),
         "world_world_barcelona_%s_barcelona_%s_layout" % (t, t), "generated", "world kit and tracks, shipped by tools/ship_world.py")
print("shipped")
