"""Nisantasi-only LOD1 relief variants of the bld_ns_* blocks (bld_ns_<variant>r), for the Low preset and every block past LOD0.

The shipped bld_ns_* LOD1 (kit_istanbul_modular, shared with Galata) is a flat box: window glass 4 cm in with no reveal, the shop
window a flat interior card 0.9 m behind the glass. From the race camera on Low that reads as flat facades and blocky windows
(evidence/final_premium/QUALITY_SCORECARD.md). This driver reuses the kit generator unchanged and only changes what LOD1 draws:
  - windows sit 28 cm deep with jamb and head reveals, a stone lintel with a lip over each one and a projecting sill
    (the Art Deco blocks: jambs only, to stay inside the kit's LOD1 <= 30 % of LOD0 rule);
  - shop windows get a real room at LOD1: floor, ceiling, warm-lit side walls, the interior card at the back, one lit strip,
    the glass 32 cm in behind a brass (boutique) frame;
LOD0 is the kit's own except the shop-room side walls (stone, not self-lit: room_shell below); LOD2 is the kit's impostor. Output goes to out/ beside this file (KIT_OUT), never to the shared kit's out/.
Run (Blender 5.3, deterministic, CPU only):
  blender.exe --background --factory-startup --python assets_src/world/istanbul_nisantasi/build_ns_relief.py
Then: py -3.10 assets_src/world/istanbul_nisantasi/ship_ns_relief.py
"""
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.join(HERE, "..", "kit_istanbul_modular")
os.environ["KIT_OUT"] = os.path.join(HERE, "out")
sys.path.insert(0, KIT)
_argv = sys.argv
sys.argv = ["x", "--", "noop"]
import build_modular as bm  # noqa: E402
import city_families as cf  # noqa: E402
import impostor_facade  # noqa: E402
sys.argv = _argv

IDS = ("a1", "a2", "a3", "a4", "b1", "b2", "s1")
SUFFIX = "r"
LOD1_RATIO_MAX = 0.30  # same rule as the kit (test_istanbul_kit_families.gd)

_lod = [0]
_street = [False]  # True while emit_face draws a street face (it has plan items); side and back faces keep the kit's flat LOD1
_trim = ["M_Plaster_Stone_White"]
_lintel = [True]  # stone lintels on the Belle-Epoque fronts; the Art Deco blocks (nsdeco) have piers and spandrels instead
_orig_win_op = bm.bi.win_op
_orig_emit_ops = bm.bb.emit_ops
_orig_emit_face = cf.emit_face
_orig_build_city = cf.build_city
_orig_room_shell = cf.room_shell


def room_shell(b, f, u0, u1, v0, v1, d, floor, ceil, wall, back_uv=None, back_mat="M_ShopInterior"):
    """Shop rooms (LOD0 and LOD1): stone side walls instead of the kit's self-lit M_Lamp_Interior. Three walls of one flat
    emissive colour read as a glowing peach slab at night; with stone walls the depth comes from the contrast between the
    lit strips, the lit interior card at the back and the walls in their shade."""
    if wall == "M_Lamp_Interior":
        wall = "M_Plaster_Stone_White"
    _orig_room_shell(b, f, u0, u1, v0, v1, d, floor, ceil, wall, back_uv, back_mat)


def win_op(ops, rng, u0, u1, v0, v1, wall, p, detail, shut=False, balc=False):
    _orig_win_op(ops, rng, u0, u1, v0, v1, wall, p, detail, shut, balc)
    if _lod[0] == 1:
        ops[-1]["r"] = 0.28   # a 40-50 cm stone wall: deeper than LOD0's 16 cm so the reveal still reads at 40-110 m on Low


def emit_ops(b, f, ops, detail):
    if _lod[0] != 1 or not _street[0]:
        return _orig_emit_ops(b, f, ops, detail)
    for o in ops:
        if o["kind"] == "shop" and o.get("interior"):
            o.update(kind="open", r=0.0, interior=False)   # the hole stays cut, the room is built by emit_face
    _orig_emit_ops(b, f, ops, False)
    P, Z = f.P, cf.Z
    for o in ops:
        r = o.get("r", 0.0)
        if o["kind"] not in ("win", "door") or r <= 0.0:
            continue
        u0, u1, v0, v1, wm = o["u0"], o["u1"], o["v0"], o["v1"], o["wall"]
        # jambs and head soffit; the sill quad faces up and the race camera is below it, so it is left out
        b.poly([P(u0, v0, 0), P(u0, v0, r), P(u0, v1, r), P(u0, v1, 0)], f.A, wm)
        b.poly([P(u1, v0, 0), P(u1, v1, 0), P(u1, v1, r), P(u1, v0, r)], -f.A, wm)
        if _lintel[0]:   # Art Deco: jambs only, its window triples would push LOD1 over 30 % of LOD0
            b.poly([P(u0, v1, 0), P(u1, v1, 0), P(u1, v1, r), P(u0, v1, r)], -Z, wm)
        if _lintel[0] and o["kind"] == "win" and v1 - v0 > 0.6:
            cf.rbox(b, f, u0 - 0.14, u1 + 0.14, v1 + 0.04, v1 + 0.26, -0.16, 0.0, _trim[0])    # lintel with a lip: its underside is a dark line from below
            if v0 > 1.0:
                cf.rbox(b, f, u0 - 0.1, u1 + 0.1, v0 - 0.1, v0, -0.14, 0.0, _trim[0])         # projecting sill


def shop_room_lod1(b, f, it, sp):
    u0, u1, v0, v1 = it["u0"], it["u1"], it["v0"], it["v1"]
    d = min(2.4, it.get("deep", 2.4))
    premium = it.get("style", "shop") in ("boutique", "lobby")
    # LOD1 seen from 35-110 m: a self-lit ceiling keeps the "lit shop" read at that size, the stone walls keep the depth
    room_shell(b, f, u0, u1, 0.12, v1, d, "M_Floor_Polished" if premium else "M_Wood_Planks", "M_Lamp_Interior",
                  "M_Lamp_Interior", cf.card_uv(cf.sp_shop(it.get("name", "mixed"))[2]))
    cf.light_strips(b, f, u0, u1, v1, d, "M_Lamp_Warm" if premium else "M_CeilingStrip", n=1)
    gt = 0.32
    P = f.P
    b.poly([P(u0, v0, gt), P(u1, v0, gt), P(u1, v1, gt), P(u0, v1, gt)], f.N, "M_ShopGlass")
    mt = cf.BRASS if premium else "M_Frame"
    cf.rbox(b, f, u0 - 0.05, u1 + 0.05, v1 - 0.12, v1, gt - 0.06, gt + 0.02, mt)
    cf.rbox(b, f, u0 - 0.1, u0, v0 - 0.02, v1 + 0.06, gt - 0.1, 0.0, mt)
    cf.rbox(b, f, u1, u1 + 0.1, v0 - 0.02, v1 + 0.06, gt - 0.1, 0.0, mt)


def emit_face(b, f, items, sp, lod, rng, aligned=True, gh=0.0, name="front", du=0.0, dv=0.0, counter=None, extra_ops=None):
    _trim[0] = sp["trim"]
    _lintel[0] = sp["family"] != "nsdeco"
    _street[0] = bool(items)
    try:
        ops = _orig_emit_face(b, f, items, sp, lod, rng, aligned, gh, name, du, dv, counter, extra_ops)
    finally:
        _street[0] = False
    if lod == 1:
        for it in items:
            if it["k"] == "shop":
                shop_room_lod1(b, f, cf.sh(it, du, dv), sp)
    return ops


def build_city(sp, lod, rng):
    _lod[0] = lod
    try:
        return _orig_build_city(sp, lod, rng)
    finally:
        _lod[0] = 0


bm.bi.win_op = win_op
bm.bb.emit_ops = emit_ops
cf.emit_face = emit_face
cf.build_city = build_city
cf.room_shell = room_shell
for fam in [k for k, v in bm.DD_BUILD.items() if v is _orig_build_city]:
    bm.DD_BUILD[fam] = build_city


def main():
    out = os.environ["KIT_OUT"]
    tex = os.path.join(out, "textures")
    os.makedirs(tex, exist_ok=True)
    bm.OUT, bm.TEXD = out, tex
    bm.bi.OUT, bm.bi.TEXD = out, tex
    bm.register_slots()
    cat = {"coords": "godot_y_up", "generator": "build_ns_relief.py", "seed": bm.SEED, "kit": "istanbul_modular",
           "source": "assets_src/world/istanbul_nisantasi/build_ns_relief.py", "materials_file": "materials.json",
           "buildings": [], "items": []}
    rep = {"buildings": {}}
    for idx, sp in enumerate(bm.SPECS, start=1):   # same index as the kit build: same seed, same impostor atlas
        if sp["id"] != "bld_ns" or sp["variant"] not in IDS:
            continue
        build = bm.DD_BUILD[sp["family"]]
        l0, ze = build(sp, 0, random.Random(bm.SEED + idx))
        l1, _ = build(sp, 1, random.Random(bm.SEED + idx))
        var = sp["variant"] + SUFFIX
        name = "bld_ns_" + var
        spv = dict(sp, variant=var, storeys=sp["F"])
        ib, ie = impostor_facade.atlas(sp, idx)
        bm.bb.write_png(os.path.join(tex, "impostor_%s_basecolor.png" % name), ib)
        bm.bb.write_png(os.path.join(tex, "impostor_%s_emissive.png" % name), ie)
        l2 = bm.lod2_dd(sp, ze)
        bm.bi.export_building(name, "bld_ns", var, "apartman", {0: l0, 1: l1, 2: l2}, None, spv, None,
                              bm.FAMILY_TAGS[sp["family"]], cat, rep)
        t = rep["buildings"][name]
        print("RELIEF", name, t)
    import json
    with open(os.path.join(out, "catalog.json"), "w", newline="\r\n") as fh:
        json.dump(cat, fh, indent=1)
    with open(os.path.join(out, "report.json"), "w", newline="\r\n") as fh:
        json.dump(rep, fh, indent=1)


main()
