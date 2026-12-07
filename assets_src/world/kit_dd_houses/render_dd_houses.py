"""QA renders of the Dolapdere houses (EEVEE; QA only, the engine lights and shaders differ). The houses stand as one terraced row.
  KIT_OUT=<out dir> blender.exe --background --factory-startup --python render_dd_houses.py -- <lod> <view> [ids...]
lod 0 or 1; view: oblique (race camera down the street, near kerb), front (across the street), far (40 m down the street).
ISTANBUL_QA_DAY=1 for daylight. Writes renders/houses_lod<lod>_<view>[_day].png.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault("KIT_OUT", os.path.join(HERE, "out"))
os.environ.setdefault("KIT_REN", os.path.join(HERE, "renders"))
_argv = sys.argv
args = _argv[_argv.index("--") + 1:]
sys.argv = ["x", "--", "none"]                    # render_modular: no group matches, it only sets up the QA materials
sys.path.insert(0, os.path.join(HERE, "..", "kit_istanbul_modular"))
import render_modular as rm  # noqa: E402
sys.argv = _argv
ri = rm.ri

lod, view = int(args[0]), args[1]
ids = args[2:] or ["bld_ddh_a1", "bld_ddh_b1", "bld_ddh_c1", "bld_ddh_a2", "bld_ddh_b2"]
cat = {b["id"]: b for b in ri.jload(os.path.join(ri.OUT, "catalog.json"))["buildings"]}
widths = [cat[i]["width"] for i in ids]
sc = ri.setup(1600, 900)
ri.sun(sc, 0.35)
x = -0.5 * sum(widths)
for i in ids:
    w = cat[i]["width"]
    ri.import_glb(i + ".glb", (x + 0.5 * w, 0, 0), 0.0, (lod,))
    x += w
ri.ground(sc, -200, 200, -40, -3.0)
ri.ground(sc, -200, 200, -3.0, 0.0, "M_Walk_QA", (0.09, 0.09, 0.10), 0.7)
for lx in (-10.0, 0.0, 10.0):
    ri.lamp(sc, (lx, -6.0, 5.5), 1600.0)
cams = {"oblique": ((-24.0, -7.5, 1.5), (4.0, 0.0, 5.0), 28.0),
        "front": ((0.0, -17.0, 1.6), (0.0, 0.0, 6.0), 28.0),
        "far": ((-48.0, -7.5, 1.5), (0.0, 0.0, 5.5), 35.0)}
eye, tgt, lens = cams[view]
ri.cam(sc, eye, tgt, lens)
ri.render(os.path.join(ri.REN, "houses_lod%d_%s.png" % (lod, view)))
