"""Adds LOD3 to every catalog car: runs make_lod3.py (Blender) on the car's LOD2 GLB, hooks the LOD3 node into the car's
scene and registers the file in ASSET_MANIFEST.json. LOD0-2 files are never rewritten. Idempotent.

Run from the repo root:  py -3.10 assets_src/pipeline/make_lod3_all.py [car_id ...]
After it: godot --headless --path game --import ; py -3.10 tools/asset_factory.py licenses ; validate.
"""
import copy
import hashlib
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from asset_factory import Manifest  # noqa: E402
BLENDER = os.environ.get("BLENDER", r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")


def catalog():
    text = open(os.path.join(ROOT, "game/vehicles/car_catalog.gd"), encoding="utf-8").read()
    block = text[text.index("const DEFAULT_CARS"):text.index("static func scene_path")]
    ids = re.findall(r'\{"id": "(\w+)"', block)
    scenes = dict(re.findall(r'\{"id": "(\w+)"[^}]*?"scene": "res://([^"]+)"', block, re.S))
    return [(i, "game/" + scenes.get(i, "vehicles/%s/%s.tscn" % (i, i))) for i in ids]


def hook_scene(tscn, lod3_res):
    text = open(os.path.join(ROOT, tscn), encoding="utf-8", newline="").read()
    if "_lod3.glb" in text:
        return
    nl = "\r\n" if "\r\n" in text else "\n"
    steps = int(re.search(r"load_steps=(\d+)", text).group(1))
    text = text.replace("load_steps=%d" % steps, "load_steps=%d" % (steps + 1), 1)
    line = '[ext_resource type="PackedScene" path="%s" id="5_lod3"]' % lod3_res
    m = re.search(r'\[ext_resource[^\n]*id="4_lod2"\]', text)
    text = text[:m.end()] + nl + line + text[m.end():]
    text = text.rstrip() + nl + nl + '[node name="LOD3" parent="." instance=ExtResource("5_lod3")]' + nl
    open(os.path.join(ROOT, tscn), "w", encoding="utf-8", newline="").write(text)


def main():
    want = sys.argv[1:]
    done = []
    for cid, tscn in catalog():
        if want and cid not in want:
            continue
        text = open(os.path.join(ROOT, tscn), encoding="utf-8").read()
        lod2_res = re.search(r'path="(res://[^"]+_lod2\.glb)"', text).group(1)
        lod2 = "game/" + lod2_res[len("res://"):]
        lod3 = lod2.replace("_lod2.glb", "_lod3.glb")
        run = subprocess.run([BLENDER, "-b", "--factory-startup", "--disable-autoexec", "-P", os.path.join(HERE, "make_lod3.py"), "--", lod2, lod3],
                             cwd=ROOT, capture_output=True, text=True, errors="replace")
        out = run.stdout + run.stderr
        m = re.search(r"LOD3 tris=(\d+) materials=\[(.*?)\]", out)
        if run.returncode != 0 or not m:
            raise SystemExit("%s: blender failed\n%s" % (cid, out[-1500:]))
        tris, mats = int(m.group(1)), m.group(2).count("'")  // 2
        print(cid, tris, mats)
        hook_scene(tscn, lod2_res.replace("_lod2.glb", "_lod3.glb"))
        done.append((lod2, lod3, tris, mats))
    with Manifest(os.path.join(ROOT, "ASSET_MANIFEST.json")) as man:
        recs = man.data["records"]
        by_path = {r["path"]: r for r in recs}
        for lod2, lod3, tris, mats in done:
            data = open(os.path.join(ROOT, lod3), "rb").read()
            rec = by_path.get(lod3)
            if rec is None:
                rec = copy.deepcopy(by_path[lod2])
                rec["id"] = rec["id"][:-1] + "3"
                rec["path"] = lod3
                recs.insert(recs.index(by_path[lod2]) + 1, rec)
            rec.update(bytes=len(data), sha256=hashlib.sha256(data).hexdigest(), tris=tris, material_count=mats, added="2026-11-30")
            if "LOD3 made" not in rec["notes"]:
                rec["notes"] += " LOD3 made from the LOD2 file (make_lod3.py): about 2k triangles, 3 materials."
    print("LOD3 files: %d, bytes %d" % (len(done), sum(os.path.getsize(os.path.join(ROOT, d[1])) for d in done)))


if __name__ == "__main__":
    main()
