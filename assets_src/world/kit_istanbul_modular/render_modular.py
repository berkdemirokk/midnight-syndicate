"""QA renders of the modular Istanbul kit (EEVEE, Blender, day or night). Run with the GPU lock held:
  blender.exe --background --factory-startup --python render_modular.py -- <group> [ids...]
Groups: street (all blocks side by side from the road), close <id> (one block at pavement distance), roof <id>
ISTANBUL_QA_DAY=1 renders a daylight sky (files get a _day suffix). QA only: the engine lights and shaders differ.
"""
import os
import sys

_argv = sys.argv
sys.argv = ["x", "--", "noop"]
KIT = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(KIT, "..", "kit_istanbul"))
import render_istanbul as ri  # noqa: E402
sys.argv = _argv

ri.OUT = os.path.join(KIT, "out")
ri.REN = os.path.join(KIT, "renders")
os.makedirs(ri.REN, exist_ok=True)
mine = ri.jload(os.path.join(ri.OUT, "materials.json"))["materials"]
ri.RECS.update(mine)
for k, v in ri.jload(os.path.join(ri.ROOT, "game/assets/world/kits/istanbul/materials.json"))["materials"].items():
    ri.RECS.setdefault(k, v)
# the Istanbul kit textures live in the shipped kit folder
_abs = ri.abspath


def abspath(rel):
    if rel.startswith("game/"):
        return os.path.join(ri.ROOT, rel)
    return _abs(rel)


ri.abspath = abspath
args = _argv[_argv.index("--") + 1:]
group, ids = args[0], args[1:]
files = [i + ".glb" for i in ids] or ["bld_apt_%s.glb" % v for v in ("a1", "b1", "c1", "d1", "e1")]
if group == "street":
    sc = ri.street_scene(files, 14.5, back=44.0, lens=24.0, look_z=8.0, eye=1.8)
    ri.render(os.path.join(ri.REN, "street_%s.png" % ("_".join(i[8:] for i in ids) if ids else "all")))
elif group == "close":
    sc = ri.setup(1600, 900)
    ri.sun(sc, 0.35)
    ri.import_glb(files[0])
    ri.ground(sc, -80, 80, -50, 0.0)
    ri.ground(sc, -80, 80, 0.0, 14.0, "M_Walk_QA", (0.09, 0.09, 0.10), 0.7)
    for lx in (-6.0, 0.0, 6.0):
        ri.lamp(sc, (lx, -5.0, 4.0), 900.0, (1.0, 0.8, 0.55))
    ri.cam(sc, (-3.0, -13.0, 1.6), (0.5, 0.0, 6.5), 30.0)
    ri.render(os.path.join(ri.REN, "close_%s.png" % ids[0][8:]))
elif group == "roof":
    sc = ri.setup(1600, 900)
    ri.sun(sc, 0.35)
    ri.import_glb(files[0])
    ri.ground(sc, -80, 80, -50, 0.0)
    ri.cam(sc, (-6.0, -30.0, 20.0), (0.0, 6.0, 14.0), 35.0)
    ri.render(os.path.join(ri.REN, "roof_%s.png" % ids[0][8:]))
