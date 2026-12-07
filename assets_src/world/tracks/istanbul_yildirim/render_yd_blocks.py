"""QA renders of the Yildirim blocks (bld_yd_*), EEVEE in Blender. QA only: the game's lights and shaders differ.
  blender.exe --background --factory-startup --python render_yd_blocks.py -- <street|main|close> [ids ...]
street: all given blocks side by side from the road (renders/street_<n>.png); main / close: one view per id (renders/<id>[_close].png).
Hold the capture lock (the repo-root .capture.lock folder) while it runs. ISTANBUL_QA_DAY=1 for a daylight sky.
"""
import os
import sys

_argv = sys.argv
sys.argv = ["x", "--", "noop"]
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "kit_istanbul"))
import render_istanbul as ri  # noqa: E402
sys.argv = _argv

ri.OUT = os.path.join(HERE, "blocks_out")
ri.REN = os.path.join(HERE, "blocks_renders")
os.makedirs(ri.REN, exist_ok=True)
ri.RECS.update(ri.jload(os.path.join(ri.OUT, "materials.json"))["materials"])
for p in ("game/assets/world/yildirim/kit/materials.json", "game/assets/world/kits/istanbul/materials.json"):
    for k, v in ri.jload(os.path.join(ri.ROOT, p))["materials"].items():
        ri.RECS.setdefault(k, v)
for k in ("M_YdTrim_Cream", "M_YdTrim_Grey"):      # the trim UVs are already metres / 4: no extra scale in the QA material
    ri.RECS[k] = dict(ri.RECS[k], uv_tile_m=1.0)
_abs = ri.abspath
ri.abspath = lambda rel: os.path.join(ri.ROOT, rel) if rel.startswith("game/") else _abs(rel)

args = _argv[_argv.index("--") + 1:]
group, ids = args[0], args[1:]
cat = {b["id"]: b for b in ri.jload(os.path.join(ri.OUT, "catalog.json"))["buildings"]}
ids = ids or sorted(cat)
day = "_day" if os.environ.get("ISTANBUL_QA_DAY") else ""
if group == "street":
    ri.street_scene([i + ".glb" for i in ids], 14.8, back=40.0, lens=24.0, look_z=8.0, eye=1.8)
    ri.render(os.path.join(ri.REN, "street_%d%s.png" % (len(ids), day)))
else:
    for i in ids:
        bd = cat[i]
        H, Wd = bd["height"], bd["width"]
        eye, tgt, lens = {"main": ((-0.45 * Wd - 4.0, -max(16.0, 1.15 * H + 8.0), 1.7), (0.0, 0.0, 0.42 * H), 32.0),
                          "close": ((-0.18 * Wd - 1.0, -11.0, 1.7), (0.0, 0.0, 3.6), 30.0)}[group]
        sc = ri.setup(1200, 900)
        ri.sun(sc, 0.35)
        ri.import_glb(i + ".glb")
        ri.ground(sc, -80, 80, -50, 0.0)
        ri.ground(sc, -80, 80, 0.0, 14.0, "M_Walk_QA", (0.09, 0.09, 0.10), 0.7)
        ri.ground(sc, -80, 80, 14.0, 80.0)
        for lx in (-6.0, 0.0, 6.0):
            ri.lamp(sc, (lx, -5.0, 4.0), 900.0, (1.0, 0.8, 0.55))
        ri.cam(sc, eye, tgt, lens)
        ri.render(os.path.join(ri.REN, "%s%s%s.png" % (i[len("bld_"):], "" if group == "main" else "_" + group, day)))
