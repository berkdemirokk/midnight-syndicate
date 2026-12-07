#!/usr/bin/env python3
"""Ship the Barcelona street-name plaques: python3 assets_src/world/kit_barcelona/ship_plaques_bcn.py
Copies plaques_out/*.glb and textures to game/assets/world/kits/barcelona/, appends the items to that folder's catalog.json and
the M_BcnPlaque_* recipes to its materials.json (both replace an earlier copy of the same id, nothing else is touched), and
registers every file (and the four Barcelona layouts, whose hash changed when place_plaques_bcn.py added the plaques) in
ASSET_MANIFEST.json. Re-runnable. Run place_plaques_bcn.py first."""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import asset_factory  # noqa: E402

OUT = os.path.join(HERE, "plaques_out")
KIT = os.path.join(REPO, "game", "assets", "world", "kits", "barcelona")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.json")
NOTE = "Barcelona street-name plaque, invented Catalan name (assets_src/world/kit_barcelona/build_plaques_bcn.py)"


def reg(path, ident, kind, notes, src="generated:blender"):
    rel = os.path.relpath(path, REPO).replace("\\", "/")
    argv = ["--root", REPO, "--manifest", MANIFEST, "register", "--id", ident, "--kind", kind, "--path", rel,
            "--source", src, "--license", "project-owned", "--notes", notes]
    if kind == "model":
        argv += ["--materials", "1"]
    if asset_factory.main(argv) != 0:
        raise SystemExit("register failed: " + rel)


def dump(path, data):
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(json.dumps(data, indent=1))


def main():
    os.makedirs(os.path.join(KIT, "textures"), exist_ok=True)
    cat_p, mat_p = os.path.join(KIT, "catalog.json"), os.path.join(KIT, "materials.json")
    cat = json.load(open(cat_p, encoding="utf-8"))
    mats = json.load(open(mat_p, encoding="utf-8"))
    new_items = json.load(open(os.path.join(OUT, "catalog.json"), encoding="utf-8"))["items"]
    ids = {i["id"] for i in new_items}
    cat["items"] = [i for i in cat["items"] if i["id"] not in ids] + new_items
    mats["materials"].update(json.load(open(os.path.join(OUT, "materials.json"), encoding="utf-8"))["materials"])
    dump(cat_p, cat)
    dump(mat_p, mats)
    files = []
    for name in sorted(os.listdir(OUT)):
        if name.endswith(".glb"):
            shutil.copyfile(os.path.join(OUT, name), os.path.join(KIT, name))
            files.append((os.path.join(KIT, name), "barcelona_kit_" + name[:-4], "model", NOTE))
    for name in sorted(os.listdir(os.path.join(OUT, "textures"))):
        shutil.copyfile(os.path.join(OUT, "textures", name), os.path.join(KIT, "textures", name))
        files.append((os.path.join(KIT, "textures", name), "barcelona_kit_textures_" + name[:-4], "texture",
                      "Street-name plaque texture, 1024x512, lettering rendered with Liberation Serif Bold (SIL OFL 1.1, only pixels ship) (build_plaques_tex.py)"))
    for p, i, k, n in files:
        reg(p, i, k, n)
    for name in ("catalog.json", "materials.json"):   # same ids as ship_barcelona.py: only the hash changes
        reg(os.path.join(KIT, name), "barcelona_kit_kits_barcelona_" + name.replace(".", "_"), "generated",
            "Barcelona kit (assets_src/world/kit_barcelona), original designs; street-name plaques appended by ship_plaques_bcn.py")
    for t in ("eixample", "montjuic", "garraf", "sitges"):
        reg(os.path.join(REPO, "game", "assets", "world", "barcelona_" + t, "barcelona_%s_layout.json" % t),
            "world_world_barcelona_%s_barcelona_%s_layout" % (t, t), "generated",
            "world kit and tracks, shipped by tools/ship_world.py; street-name plaques appended by place_plaques_bcn.py")
    print("shipped", len(files), "files")


main()
