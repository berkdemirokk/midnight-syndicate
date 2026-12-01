#!/usr/bin/env python3
"""Ship the Dolapdere props: py -3.10 assets_src/world/tracks/istanbul_dolapdere/ship_props_dolapdere.py
props_out/*.glb -> game/assets/world/kits/props (where CityBuilder._prop_path looks first, beside the Yildirim signs),
props_out/catalog.json -> game/assets/world/istanbul_dolapdere/catalog.json (as tools/ship_world.py --track does for Yildirim).
Every file is registered in ASSET_MANIFEST.json through tools/ship_world.py (generated:blender, project-owned). Re-runnable."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools"))
import ship_world  # noqa: E402

PROPS = os.path.join(HERE, "props_out")


def main() -> int:
    pairs = [(os.path.join(PROPS, n), "kits/props") for n in sorted(os.listdir(PROPS)) if n.endswith(".glb")]
    pairs.append((os.path.join(PROPS, "catalog.json"), "istanbul_dolapdere"))
    n = ship_world._copy_and_register(pairs, os.path.join(REPO, "ASSET_MANIFEST.json"))
    print("ship_props_dolapdere: %d files copied and registered" % n)
    return 0


if __name__ == "__main__":
    sys.exit(main())
