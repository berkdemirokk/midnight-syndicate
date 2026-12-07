"""Texture memory diet (plan Track F2, ROADMAP step 3): every texture under game/assets/vehicles and game/assets/world
is VRAM compressed (ETC2/ASTC on iOS), except the owner's near-camera set in KEEP_LOSSLESS.

    py -3.10 tools/texture_diet.py          # list what would change
    py -3.10 tools/texture_diet.py --apply  # rewrite the .import files, then run godot --headless --path game --import

Only compress/mode 0 (lossless) becomes 2 (VRAM compressed). Names with "normal" get the normal-map flag; plates,
plaques and signs (lettering) get high-quality compression (BC7 / ASTC 4x4). Mipmaps are left as they are.
game/tests/test_memory_diet.gd fails on any lossless 3D texture that is not in KEEP_LOSSLESS; keep the two lists equal.
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "game")
DIRS = ("assets/vehicles", "assets/world")
## Owner decision 2026-12-03 (commit 5110e4ec): the garage car looked softer with these compressed; they sit closest to
## the camera, so they stay lossless. Same classes: car paint reflection panoramas, tail-light atlases, tyre face.
KEEP_LOSSLESS = re.compile(r"^assets/vehicles/shared/(street_pano_.*|workshop_pano|tail_atlas_.*|car_tyre_face(_normal)?)\.(jpg|png)$")
LETTERING = re.compile(r"(plate|plaque|sign)", re.I)


def main() -> int:
    apply = "--apply" in sys.argv
    changed = 0
    for d in DIRS:
        for dp, _, files in os.walk(os.path.join(ROOT, d)):
            for f in files:
                if not f.endswith(".import"):
                    continue
                path = os.path.join(dp, f)
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")[: -len(".import")]
                with open(path, encoding="utf-8", newline="") as fh:
                    text = fh.read()
                if 'importer="texture"' not in text or "compress/mode=0" not in text or KEEP_LOSSLESS.match(rel):
                    continue
                new = text.replace("compress/mode=0", "compress/mode=2")
                if "normal" in os.path.basename(rel).lower():
                    new = new.replace("compress/normal_map=0", "compress/normal_map=1")
                if LETTERING.search(os.path.basename(rel)):
                    new = new.replace("compress/high_quality=false", "compress/high_quality=true")
                changed += 1
                print(("apply " if apply else "would ") + rel)
                if apply:
                    with open(path, "w", encoding="utf-8", newline="") as fh:
                        fh.write(new)
    print("%d texture(s) %s" % (changed, "changed" if apply else "to change"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
