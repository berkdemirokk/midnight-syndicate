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

ri.OUT = os.environ.get("KIT_OUT") or os.path.join(KIT, "out")
ri.REN = os.environ.get("KIT_REN") or os.path.join(KIT, "renders")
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
if os.environ.get("QA_CYCLES"):       # no GPU / EGL (headless Linux): Cycles on the CPU, same scene and QA materials
    _setup = ri.setup

    def setup_cycles(w=1600, h=900, samples=48, sky=(0.012, 0.02, 0.05)):
        sc = _setup(w, h, samples, sky)
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.samples = int(os.environ.get("QA_SAMPLES", "24"))
        sc.cycles.use_denoising = True
        sc.cycles.max_bounces = 4
        return sc

    ri.setup = setup_cycles
args = _argv[_argv.index("--") + 1:]
group, ids = args[0], args[1:]
files = [i + ".glb" for i in ids] or ["bld_apt_%s.glb" % v for v in ("a1", "b1", "c1", "d1", "e1")]
if group == "street":
    sc = ri.street_scene(files, 14.5, back=44.0, lens=24.0, look_z=8.0, eye=1.8,
                         lods=tuple(int(x) for x in os.environ.get("KIT_LODS", "0").split(",")))   # KIT_LODS=1 for the Low preset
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
elif group == "dd":
    # Dolapdere families: a front three-quarter view and a back-roof view of each id, ../renders/dd_<id>.png and dd_<id>_back.png
    import json
    cat = {b["id"]: b for b in ri.jload(os.path.join(ri.OUT, "catalog.json"))["buildings"]}
    for i in ids:
        bd = cat[i]
        H, Wd, Dd = bd["height"], bd["width"], bd["depth"]
        for tag, eye, tgt, lens in (("", (-0.4 * Wd - 3.0, -max(15.0, 1.2 * H + 8.0), 1.7), (0.0, 0.0, 0.4 * H), 30.0),
                                    ("_back", (0.7 * Wd + 6.0, Dd + max(18.0, 1.3 * H), H + 7.0), (0.0, 0.5 * Dd, 0.55 * H), 30.0)):
            sc = ri.setup(1200, 900)
            ri.sun(sc, 0.35)
            ri.import_glb(i + ".glb")
            ri.ground(sc, -80, 80, -50, 0.0)
            ri.ground(sc, -80, 80, 0.0, 14.0, "M_Walk_QA", (0.09, 0.09, 0.10), 0.7)
            ri.ground(sc, -80, 80, 14.0, 80.0)
            for lx in (-6.0, 0.0, 6.0):
                ri.lamp(sc, (lx, -5.0, 4.0), 900.0, (1.0, 0.8, 0.55))
            ri.cam(sc, eye, tgt, lens)
            ri.render(os.path.join(ri.REN, "dd_%s%s.png" % (i[len("bld_dd_"):], tag)))
if group == "city":
    # Taksim / Nisantasi families: bld_tk_* / bld_ns_*  ->  ../renders/tk_<v>[_close|_corner|_back][_day].png
    cat = {b["id"]: b for b in ri.jload(os.path.join(ri.OUT, "catalog.json"))["buildings"]}
    only = os.environ.get("CITY_VIEWS", "main,close").split(",")
    for i in ids:
        bd = cat[i]
        H, Wd, Dd = bd["height"], bd["width"], bd["depth"]
        short = i[len("bld_"):]
        views = {"main": ((-0.45 * Wd - 4.0, -max(16.0, 1.15 * H + 8.0), 1.7), (0.0, 0.0, 0.42 * H), 32.0),
                 "close": ((-0.18 * Wd - 1.0, -11.0, 1.7), (0.0, 0.0, 3.2), 30.0),
                 "corner": ((0.75 * Wd + 12.0, -max(14.0, 0.9 * H), 1.7), (0.0, 0.0, 0.42 * H), 32.0),
                 "back": ((0.7 * Wd + 6.0, Dd + max(18.0, 1.3 * H), H + 7.0), (0.0, 0.5 * Dd, 0.55 * H), 30.0)}
        for tag in only:
            eye, tgt, lens = views[tag]
            sc = ri.setup(1200, 900)
            ri.sun(sc, 0.35)
            ri.import_glb(i + ".glb")
            ri.ground(sc, -80, 80, -50, 0.0)
            ri.ground(sc, -80, 80, 0.0, 14.0, "M_Walk_QA", (0.09, 0.09, 0.10), 0.7)
            ri.ground(sc, -80, 80, 14.0, 80.0)
            for lx in (-6.0, 0.0, 6.0):
                ri.lamp(sc, (lx, -5.0, 4.0), 900.0, (1.0, 0.8, 0.55))
            ri.cam(sc, eye, tgt, lens)
            ri.render(os.path.join(ri.REN, "%s%s.png" % (short, "" if tag == "main" else "_" + tag)))
if group == "lod2":
    # LOD2 impostor cards of the given ids side by side, front view, at street distance: ../renders/lod2_<ids>_day.png
    sc = ri.setup(1600, 700)
    ri.sun(sc, 0.35)
    x = 0.0
    for fn in files:
        ri.import_glb(fn, (x, 0, 0), 0.0, (2,))
        x += 26.0
    ri.ground(sc, -80, 200, -60, 0.0)
    ri.ground(sc, -80, 200, 0.0, 14.0, "M_Walk_QA", (0.09, 0.09, 0.10), 0.7)
    ri.cam(sc, (0.5 * (x - 26.0), -62.0, 6.0), (0.5 * (x - 26.0), 0.0, 13.0), 28.0)
    ri.render(os.path.join(ri.REN, "lod2_%s.png" % "_".join(i[4:] for i in ids)))
