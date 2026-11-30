#!/usr/bin/env python3
"""Ship the Istanbul facade attachments: py -3.10 assets_src/world/kit_istanbul_ext/ship_ext.py
Copies out/*.glb to game/assets/world/kits/istanbul/ext/ and registers them in ASSET_MANIFEST.json. Re-runnable."""
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import asset_factory  # noqa: E402

OUT = os.path.join(HERE, "out")
DST = os.path.join(REPO, "game", "assets", "world", "kits", "istanbul", "ext")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.json")


def main():
    os.makedirs(DST, exist_ok=True)
    for name in sorted(os.listdir(OUT)):
        if not name.endswith(".glb"):
            continue
        shutil.copy2(os.path.join(OUT, name), os.path.join(DST, name))
        rel = "game/assets/world/kits/istanbul/ext/" + name
        ident = "istanbul_ext_" + name[:-4]
        argv = ["--root", REPO, "--manifest", MANIFEST, "register", "--id", ident, "--kind", "model", "--path", rel,
                "--source", "generated:blender", "--license", "project-owned",
                "--notes", "Istanbul facade attachment (assets_src/world/kit_istanbul_ext)", "--materials", "0"]
        if asset_factory.main(argv) != 0:
            raise SystemExit("register failed: " + rel)


if __name__ == "__main__":
    main()
