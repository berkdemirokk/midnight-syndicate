"""STREET EMPIRE - Neon Wharf harbour kit, buildings (env-maslak-wharf lane).

blender.exe --background --factory-startup --python build_harbour.py -- build

Four families x two variants = 8 GLBs `bld_hb_<family>_<a|b>` with LOD0/LOD1/LOD2 and a box collider: an arched shipyard hangar
(a) / sawtooth shop (b), an old brick customs warehouse (a) / ochre plaster bonded store (b), a modern logistics hall with dock
doors (a) / cold store (b), and a port office with a signal mast (a, b). Built with the helpers of the existing building kit
(imported, its own MODE is a no-op). Only existing M_ material names are used. Blender Z up, front facade -Y, origin = centre of
the front facade at the pavement. Output: ./out (GLBs, textures/impostor_*, catalog.json, report.json).
"""
import importlib.util
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("kb", os.path.join(HERE, "..", "kit_buildings", "build_buildings.py"))
kb = importlib.util.module_from_spec(_spec)
_argv = sys.argv
sys.argv = [_argv[0], "--", "none"]
_spec.loader.exec_module(kb)
sys.argv = _argv

Builder, Face, fbox, quad_face, wall_decomp, emit_ops = kb.Builder, kb.Face, kb.fbox, kb.quad_face, kb.wall_decomp, kb.emit_ops
Vector, Z = kb.Vector, kb.Z
OUT = os.path.join(HERE, "out")
SEED = 20261201

# slots that exist in the engine's material tables but not in the building kit generator: preview values only
for _n, _base, _tint in (("M_Plaster_Ochre", "#B9914F", "#8E6C3A"), ("M_Plaster_Cream", "#E3D7BB", "#B9AD92"),
                         ("M_Roof_Tile", "#8A4A32", "#7A3A22"), ("M_Metal_Grey", "#525559", "#525559"),
                         ("M_Wood_Dark", "#3A2A1E", "#3A2A1E"), ("M_Metal_Dark", "#101218", "#101218")):
    kb.FLAT_SLOTS[_n] = dict(base=_base, rough=0.8, metal=0.1, emit="#000000", estr=0.0, tint=_tint, uv="metres")


def win_op(rng, u0, u1, v0, v1, r, wall, p_lit=0.25, cool=0.4):
    t = kb.pick_tile(rng, p_lit, cool_p=cool)
    return dict(kind="win", u0=u0, u1=u1, v0=v0, v1=v1, r=r, glass="M_WindowAtlas", uv=kb.tile_uv(t), tile=t, wall=wall, bars=False, sill=False)


def four_faces(W, D, H, x0=None):
    x0 = -W / 2 if x0 is None else x0
    return {"front": Face((x0, 0, 0), (1, 0, 0), (0, -1, 0), W, H), "right": Face((x0 + W, 0, 0), (0, 1, 0), (1, 0, 0), D, H),
            "back": Face((x0 + W, D, 0), (-1, 0, 0), (0, 1, 0), W, H), "left": Face((x0, D, 0), (0, -1, 0), (-1, 0, 0), D, H)}


def barrel(b, x0, x1, y0, y1, z0, rise, n, mat, cap_mat, caps=True):
    """Elliptical barrel roof over x0..x1 with n segments, gable caps under the arch on both ends."""
    a, xc = (x1 - x0) / 2.0, (x0 + x1) / 2.0
    prof = [(xc + a * math.cos(math.pi * (1 - k / n)), z0 + rise * math.sin(math.pi * (1 - k / n))) for k in range(n + 1)]
    s = 0.0
    for k in range(n):
        (xa, za), (xb, zb) = prof[k], prof[k + 1]
        ln = math.hypot(xb - xa, zb - za)
        b.poly([(xa, y0, za), (xb, y0, zb), (xb, y1, zb), (xa, y1, za)], (-(zb - za), 0, xb - xa), mat, [(s, y0), (s + ln, y0), (s + ln, y1), (s, y1)])
        s += ln
    if caps:
        # convex arch cap above the eave line, front and back
        pts = [(p[0], p[1]) for p in prof]
        b.poly([(x, y0, z) for x, z in pts], (0, -1, 0), cap_mat, [(x, z) for x, z in pts])
        b.poly([(x, y1, z) for x, z in pts][::-1], (0, 1, 0), cap_mat, [(x, z) for x, z in pts][::-1])
    return prof


def sliding_door(b, f, u0, u1, h, mat_leaf="M_Metal_Painted"):
    """Large industrial sliding door: leaf strips, top track, guide posts."""
    n = int(round((u1 - u0) / 1.5))
    for k in range(n):
        a = u0 + k * (u1 - u0) / n
        fbox(b, f, a + 0.03, a + (u1 - u0) / n - 0.03, 0.2, h, -0.18, 0.0, mat_leaf)
    fbox(b, f, u0 - 0.3, u1 + 0.3, h, h + 0.35, -0.35, 0.0, "M_Metal_Grey")
    fbox(b, f, u0 - 0.35, u0 - 0.1, 0.0, h + 0.35, -0.3, 0.0, "M_Metal_Grey")
    fbox(b, f, u1 + 0.1, u1 + 0.35, 0.0, h + 0.35, -0.3, 0.0, "M_Metal_Grey")


# ----------------------------------------------------------------------------- 01 hangar / saw shop
def t_hangar(sp, vr, lod, rng):
    b = Builder()
    W, D, eave = sp["W"], sp["D"], sp["eave"]
    detail = lod == 0
    wall, plinth = vr["wall"], vr["plinth"]
    faces = four_faces(W, D, eave)
    bays = int(D // 6)
    for name, f in faces.items():
        ops = []
        r = 0.2 if detail else 0.04
        if name == "front":
            dw = sp["door_w"]
            cu = W / 2
            ops.append(dict(kind="door", u0=cu - dw / 2, u1=cu + dw / 2, v0=0.0, v1=sp["door_h"], r=r, glass="M_Metal_Dark", wall=wall))
            ops.append(dict(kind="door", u0=1.2, u1=2.3, v0=0.0, v1=2.2, r=r, glass="M_Metal_Painted", wall=wall))
            for k in range(int(W // 4.5)):
                u = 1.5 + k * 4.5
                if cu - dw / 2 - 0.5 < u + 2.0 and u < cu + dw / 2 + 0.5:
                    continue
                if u + 2.0 < W - 1.0:
                    ops.append(win_op(rng, u, u + 2.0, sp["eave"] - 2.6, sp["eave"] - 1.2, r, wall))
        else:
            span = W if name == "back" else D
            nb = max(2, int(span // 6))
            bw = span / nb
            for k in range(nb):
                ops.append(win_op(rng, k * bw + 1.4, k * bw + bw - 1.4, eave - 2.8, eave - 1.3, r, wall))
            if name in ("right", "left") and rng.random() < 0.9:
                ops.append(dict(kind="door", u0=span * 0.3, u1=span * 0.3 + 4.0, v0=0.0, v1=4.5, r=r, glass="M_Metal_Painted", wall=wall))
        wall_decomp(b, f, ops, wall, plinth, 1.1)
        emit_ops(b, f, ops, detail and name != "back")
        if detail and name != "back":
            span = f.W
            n = int(span // 6) + 1
            for k in range(n):   # portal frame columns
                u = min(span - 0.2, k * span / (n - 1)) if n > 1 else 0.0
                if any(o["u0"] - 0.3 < u + 0.2 and u < o["u1"] + 0.3 for o in ops if o["v0"] < 1.0 and o["v1"] > 3.0):
                    continue
                fbox(b, f, u, u + 0.28, 0.0, eave, -0.3, 0.0, "M_Metal_Grey")
            fbox(b, f, 0.0, span, eave - 0.45, eave, -0.35, 0.0, "M_Metal_Grey")   # eave gutter beam
            for o in ops:
                if o["kind"] == "win":
                    fbox(b, f, o["u0"] - 0.05, o["u1"] + 0.05, o["v0"] - 0.1, o["v0"], -0.12, 0.0, "M_Metal_Grey")
        if name == "front" and detail:
            sliding_door(b, f, W / 2 - sp["door_w"] / 2, W / 2 + sp["door_w"] / 2, sp["door_h"])
            # bollards and a rain canopy over the man door, inside the 1.45 m reserve
            fbox(b, f, 0.8, 3.0, 2.4, 2.6, -1.2, 0.0, "M_Metal_Grey")
    if sp["roof"] == "barrel":
        prof = barrel(b, -W / 2, W / 2, 0.0, D, eave, sp["rise"], 12 if lod == 0 else 6, "M_Metal_Corrugated", "M_Metal_Corrugated")
        if lod == 0:
            for k in range(4):
                b.box((-1.2 + k * 0.9 - 0.4, D * 0.5 - 0.5, eave + sp["rise"] - 0.1), (-1.2 + k * 0.9 + 0.4, D * 0.5 + 0.5, eave + sp["rise"] + 0.8), "M_Metal_Grey")
        top = eave + sp["rise"]
    else:   # sawtooth: teeth along the width, glazed faces looking away from the road
        n, tw = 4, W / 4.0
        hi, lo = sp["saw_hi"], eave
        for k in range(n):
            xa, xb = -W / 2 + k * tw, -W / 2 + (k + 1) * tw
            b.poly([(xa, 0, lo), (xa, D, lo), (xb, D, hi), (xb, 0, hi)], (-(hi - lo), 0, tw), "M_Metal_Corrugated", [(0, 0), (D, 0), (D, tw), (0, tw)])
            # north light: vertical glazed face at xb
            if lod == 0:
                nbn = int(D // 3)
                bw = D / nbn
                nops = [win_op(rng, i * bw + 0.15, (i + 1) * bw - 0.15, 0.25, hi - lo - 0.2, 0.0, "M_Metal_Grey", 0.4, 0.5) for i in range(nbn)]
                fn = Face((xb, 0, lo), (0, 1, 0), (1, 0, 0), D, hi - lo)
                wall_decomp(b, fn, nops, "M_Metal_Grey", "M_Metal_Grey", 0.0)
                emit_ops(b, fn, nops, False)
            else:
                b.poly([(xb, 0, lo), (xb, D, lo), (xb, D, hi), (xb, 0, hi)], (1, 0, 0), "M_Metal_Grey")
            b.poly([(xa, 0, lo), (xb, 0, lo), (xb, 0, hi)], (0, -1, 0), "M_Metal_Corrugated")
            b.poly([(xb, D, lo), (xa, D, lo), (xb, D, hi)], (0, 1, 0), "M_Metal_Corrugated")
        top = hi
        if lod == 0:
            for k in range(3):
                x = -W / 2 + 4.0 + k * 7.0
                b.prism(x, D * 0.7, hi, 0.5, 4.0, 8, "M_Metal_Grey")
    return b, [(-W / 2, W / 2, 0.0, D, 0.0, eave + 1.0)], top


# ----------------------------------------------------------------------------- 02 customs warehouse
def t_customs(sp, vr, lod, rng):
    b = Builder()
    W, D, S = sp["W"], sp["D"], sp["floors"]
    fh = 4.6
    H = S * fh
    detail = lod == 0
    wall, base, trim = vr["wall"], vr["base"], vr["trim"]
    faces = four_faces(W, D, H)
    for name, f in faces.items():
        ops = []
        r = 0.32 if detail else 0.05
        span = f.W
        nb = max(2, int(round(span / 3.6)))
        bw = span / nb
        for fl in range(S):
            vb = fl * fh
            for bi in range(nb):
                cu = (bi + 0.5) * bw
                if name == "front" and fl == 0 and bi in (nb // 2 - 1, nb // 2):
                    continue
                if fl == 0 and name == "front":
                    ops.append(dict(kind="win", u0=cu - 0.7, u1=cu + 0.7, v0=1.0, v1=3.1, r=r, glass="M_Metal_Dark", uv=kb.tile_uv(0), tile=0, wall=wall, bars=False, sill=False))
                    continue
                v0, v1 = (vb + 1.0, vb + 3.3) if fl else (vb + 1.1, vb + 3.2)
                ops.append(win_op(rng, cu - 0.75, cu + 0.75, v0, v1, r, wall, p_lit=0.2, cool=0.2))
        if name == "front":   # two big ground-floor timber loading doors in the middle bays and a first-floor hatch above
            for k in (nb // 2 - 1, nb // 2):
                cu = (k + 0.5) * bw
                ops.append(dict(kind="door", u0=cu - 1.3, u1=cu + 1.3, v0=0.0, v1=3.9, r=r, glass="M_Wood_Dark", wall=wall))
        wall_decomp(b, f, ops, wall, base, 0.9)
        emit_ops(b, f, ops, detail)
        if detail:
            for o in ops:
                if o["kind"] == "win":
                    fbox(b, f, o["u0"] - 0.2, o["u1"] + 0.2, o["v1"], o["v1"] + 0.38, -0.12, 0.0, trim)    # brick/stone lintel
                    fbox(b, f, o["u0"] - 0.12, o["u1"] + 0.12, o["v0"] - 0.14, o["v0"], -0.14, 0.0, "M_Concrete_Smooth")   # sill
                    if name != "back":
                        for u in (o["u0"] + 0.5 * (o["u1"] - o["u0"]),):
                            fbox(b, f, u - 0.03, u + 0.03, o["v0"], o["v1"], -0.05, 0.0, "M_Frame")
                elif o["kind"] == "door":
                    fbox(b, f, o["u0"] - 0.2, o["u1"] + 0.2, o["v1"], o["v1"] + 0.45, -0.18, 0.0, trim)
                    fbox(b, f, o["u0"] - 0.2, o["u0"], 0.0, o["v1"], -0.18, 0.0, trim)
                    fbox(b, f, o["u1"], o["u1"] + 0.2, 0.0, o["v1"], -0.18, 0.0, trim)
            for fl in range(1, S + 1):   # string course
                fbox(b, f, 0.0, span, fl * fh - 0.1, fl * fh + 0.2, -0.1, 0.0, trim)
    # pitched tile roof, gable towards the street, hoist beam with pulley at the front gable
    ridge = H + 3.6 + (W - 22.0) * 0.1
    kb.roof_prism(b, -W / 2, W / 2, 0.0, D, H, ridge, vr["roof"])
    if lod == 0:
        b.box((-0.18, -1.3, ridge - 1.4), (0.18, 0.1, ridge - 1.05), "M_Metal_Dark")        # hoist beam
        b.box((-0.05, -1.25, ridge - 2.4), (0.05, -1.15, ridge - 1.4), "M_Metal_Dark")       # rope
        b.box((-0.25, -1.3, ridge - 2.8), (0.25, -0.9, ridge - 2.4), "M_Metal_Grey")         # hook block
        cx = W / 2 - 3.0
        b.box((cx - 0.5, D * 0.6 - 0.5, ridge - 0.3), (cx + 0.5, D * 0.6 + 0.5, ridge + 2.6), "M_Brick_Dark")    # chimney
        b.box((cx - 0.65, D * 0.6 - 0.65, ridge + 2.6), (cx + 0.65, D * 0.6 + 0.65, ridge + 2.85), "M_Concrete_Smooth")
        for k in range(3):   # skylights on the long roof slopes
            x = -W / 2 + 4.0 + k * 3.0
            b.box((x, D * 0.35, H + 0.9), (x + 1.0, D * 0.35 + 1.2, H + 1.2), "M_Metal_Grey")
    return b, [(-W / 2, W / 2, 0.0, D, 0.0, H)], ridge


# ----------------------------------------------------------------------------- 03 logistics hall / cold store
def t_logistics(sp, vr, lod, rng):
    b = Builder()
    W, D, H = sp["W"], sp["D"], sp["H"]
    detail = lod == 0
    wall, base = vr["wall"], vr["base"]
    faces = four_faces(W, D, H)
    off = sp["office_w"]
    for name, f in faces.items():
        ops = []
        r = 0.25 if detail else 0.04
        if name == "front":
            nd = sp["docks"]
            pitch = (W - off - 4.0) / nd
            for k in range(nd):
                cu = off + 2.0 + (k + 0.5) * pitch
                ops.append(dict(kind="door", u0=cu - 1.6, u1=cu + 1.6, v0=1.1, v1=4.6, r=r, glass="M_Metal_Painted", wall=wall))
            # office wing at the left end: two floors of glazing and an entrance
            nb = max(2, int(off // 3))
            bw = off / nb
            for fl in range(2):
                for bi in range(nb):
                    ops.append(win_op(rng, bi * bw + 0.15, (bi + 1) * bw - 0.15, 3.2 + fl * 3.6 + 0.9, 3.2 + fl * 3.6 + 3.3, r, "M_Metal_Grey", 0.3, 0.7))
            ops.append(dict(kind="door", u0=1.5, u1=3.6, v0=0.0, v1=2.5, r=r, glass="M_Frame", wall=base))
            ops.append(dict(kind="shop", u0=3.7, u1=off - 0.6, v0=0.4, v1=3.0, r=r, glass="M_ShopGlass", wall=base, interior=True, q=kb.shop_quad(rng.randrange(4))))
        else:
            span = f.W
            nb = max(2, int(span // 8))
            bw = span / nb
            for k in range(nb):
                ops.append(win_op(rng, k * bw + 2.5, k * bw + bw - 2.5, H - 3.4, H - 2.2, r, wall, 0.2, 0.5))
            if name == "right":
                ops.append(dict(kind="door", u0=D * 0.25, u1=D * 0.25 + 4.5, v0=0.0, v1=4.6, r=r, glass="M_Metal_Painted", wall=wall))
        wall_decomp(b, f, ops, wall, base, 1.2)
        emit_ops(b, f, ops, detail and name != "back")
        if detail:
            span = f.W
            for k in range(0, int(span // 1.5) + 1):   # sandwich panel joints
                u = min(span - 0.05, k * 1.5)
                if any(o["u0"] - 0.1 < u < o["u1"] + 0.1 and o["v0"] < H - 1.0 for o in ops):
                    continue
                if name != "back":
                    fbox(b, f, u, u + 0.05, 1.2, H, -0.06, 0.0, "M_Metal_Grey")
            fbox(b, f, 0.0, span, H - 0.35, H + 0.35, -0.3, 0.1, "M_Metal_Grey")   # parapet cap
            if name == "front":
                for o in ops:
                    if o["kind"] == "door" and o["v1"] > 4.0:   # dock door: canopy and bumpers, inside the layout reserve
                        fbox(b, f, o["u0"] - 0.35, o["u1"] + 0.35, o["v1"] + 0.15, o["v1"] + 0.35, -1.3, 0.0, "M_Metal_Grey")
                        fbox(b, f, o["u0"] + 0.1, o["u0"] + 0.4, 0.8, 1.5, -0.4, 0.0, "M_Metal_Dark")
                        fbox(b, f, o["u1"] - 0.4, o["u1"] - 0.1, 0.8, 1.5, -0.4, 0.0, "M_Metal_Dark")
                fbox(b, f, 1.0, 4.2, 2.7, 2.95, -1.3, 0.0, "M_Concrete_Smooth")   # office entrance canopy
    b.poly([(-W / 2, 0, H), (W / 2, 0, H), (W / 2, D, H), (-W / 2, D, H)], (0, 0, 1), "M_Roof_Bitumen")
    if lod == 0:
        for k in range(sp["units"]):   # rooftop plant, condensers or chillers
            x = -W / 2 + 7.0 + k * 6.5
            b.box((x, D * 0.35, H), (x + 4.0, D * 0.35 + 3.0, H + 2.0), "M_Metal_Grey")
            b.box((x + 0.3, D * 0.35 + 0.3, H + 2.0), (x + 3.7, D * 0.35 + 2.7, H + 2.15), "M_Metal_Dark")
        if sp.get("stacks"):
            for k in range(2):
                b.prism(W / 2 - 5.0 - k * 3.0, D * 0.6, H, 0.8, 9.0, 10, "M_Metal_Grey")
    return b, [(-W / 2, W / 2, 0.0, D, 0.0, H + 0.4)], H + 2.0


# ----------------------------------------------------------------------------- 04 port office with signal mast
def t_office(sp, vr, lod, rng):
    b = Builder()
    W, D, S = sp["W"], sp["D"], sp["floors"]
    fh = 3.7
    H = 5.0 + (S - 1) * fh
    detail = lod == 0
    wall, base = vr["wall"], vr["base"]
    faces = four_faces(W, D, H)
    for name, f in faces.items():
        ops = []
        r = 0.25 if detail else 0.04
        span = f.W
        nb = max(2, int(round(span / 3.2)))
        bw = span / nb
        if name == "front":
            ops.append(dict(kind="door", u0=span / 2 - 1.2, u1=span / 2 + 1.2, v0=0.0, v1=2.5, r=r, glass="M_Frame", wall=base))
            ops.append(dict(kind="shop", u0=span / 2 - 4.0, u1=span / 2 - 1.3, v0=0.5, v1=3.8, r=r, glass="M_ShopGlass", wall=base, interior=True, q=kb.shop_quad(1)))
            ops.append(dict(kind="shop", u0=span / 2 + 1.3, u1=span / 2 + 4.0, v0=0.5, v1=3.8, r=r, glass="M_ShopGlass", wall=base, interior=True, q=kb.shop_quad(2)))
        for fl in range(1, S):
            vb = 5.0 + (fl - 1) * fh
            for bi in range(nb):
                ops.append(win_op(rng, (bi + 0.5) * bw - 0.7, (bi + 0.5) * bw + 0.7, vb + 0.9, vb + 2.6, r, wall, 0.3, 0.5))
        wall_decomp(b, f, ops, wall, base, 5.0)
        emit_ops(b, f, ops, detail)
        if detail:
            for fl in range(1, S + 1):
                fbox(b, f, 0.0, span, 5.0 + (fl - 1) * fh - 0.15, 5.0 + (fl - 1) * fh + 0.1, -0.12, 0.0, "M_Concrete_Smooth")
            if name == "front":
                fbox(b, f, span / 2 - 4.5, span / 2 + 4.5, 3.9, 4.15, -1.3, 0.0, "M_Concrete_Smooth")
    b.poly([(-W / 2, 0, H), (W / 2, 0, H), (W / 2, D, H), (-W / 2, D, H)], (0, 0, 1), "M_Roof_Bitumen")
    b.box((-W / 2 - 0.2, -0.2, H), (W / 2 + 0.2, D + 0.2, H + 0.6), "M_Concrete_Smooth", top="M_Roof_Bitumen")
    top = H + 0.6
    if lod == 0:
        # watch room on the roof with glazing all round and a signal mast with a yard arm and radar
        wr0, wr1 = -3.0, 3.0
        yb = D * 0.5 - 3.0
        b.box((wr0, yb, top), (wr1, yb + 6.0, top + 0.3), "M_Concrete_Smooth")
        fw = four_faces(6.0, 6.0, 2.8, x0=-3.0)
        for nm, fc in fw.items():
            fc.O = fc.O + Vector((0, yb, top + 0.3))
            ops = [win_op(rng, 0.2, 5.8, 0.4, 2.3, 0.05, "M_Frame", 0.2, 0.3)]
            wall_decomp(b, fc, ops, "M_Frame", "M_Frame", 0.0)
            emit_ops(b, fc, ops, False)
        b.box((wr0 - 0.5, yb - 0.5, top + 3.1), (wr1 + 0.5, yb + 6.5, top + 3.5), "M_Metal_Grey")
        mx, my = 0.0, yb + 3.0
        b.box((mx - 0.12, my - 0.12, top + 3.5), (mx + 0.12, my + 0.12, top + 12.0), "M_Metal_Grey")
        b.box((mx - 2.2, my - 0.05, top + 9.5), (mx + 2.2, my + 0.05, top + 9.65), "M_Metal_Grey")
        b.box((mx - 0.9, my - 0.25, top + 12.0), (mx + 0.9, my + 0.25, top + 12.2), "M_Metal_Dark")
        b.box((mx - 0.2, my - 0.2, top + 12.2), (mx + 0.2, my + 0.2, top + 12.8), "M_Aircraft_Red")
    return b, [(-W / 2, W / 2, 0.0, D, 0.0, top + 3.5)], top + 12.0


def lod2(boxes, extra_roof=None):
    b = Builder()
    mat = "M_ImpostorAtlas"
    quad = {"front": (0.0, 0.5, 0.5, 1.0), "back": (0.5, 1.0, 0.5, 1.0), "left": (0.0, 0.5, 0.0, 0.5), "right": (0.5, 1.0, 0.0, 0.5)}
    e = 0.004

    def uvq(n):
        u0, u1, v0, v1 = quad[n]
        return [(u0 + e, v0 + e), (u1 - e, v0 + e), (u1 - e, v1 - e), (u0 + e, v1 - e)]

    for (x0, x1, y0, y1, z0, z1) in boxes:
        b.poly([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, -1, 0), mat, uvq("front"))
        b.poly([(x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)], (0, 1, 0), mat, uvq("back"))
        b.poly([(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)], (-1, 0, 0), mat, uvq("left"))
        b.poly([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (1, 0, 0), mat, uvq("right"))
        b.poly([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1), mat, [(0.006, 0.006), (0.02, 0.006), (0.02, 0.02), (0.006, 0.02)])
    return b


FAMILIES = [
    dict(id="bld_hb_hangar", fn=t_hangar, tags=["wharf", "shipyard", "hangar", "industrial"],
         a=dict(W=30.0, D=44.0, eave=9.0, rise=4.5, roof="barrel", door_w=12.0, door_h=8.0, storeys=2,
                vr=dict(wall="M_Metal_Corrugated", plinth="M_Concrete_Stained")),
         b=dict(W=32.0, D=40.0, eave=7.5, saw_hi=10.5, roof="saw", door_w=8.0, door_h=6.0, storeys=2,
                vr=dict(wall="M_Brick_Dark", plinth="M_Concrete_Stained"))),
    dict(id="bld_hb_customs", fn=t_customs, tags=["wharf", "customs", "brick", "old_port"],
         a=dict(W=26.0, D=20.0, floors=3, storeys=3, vr=dict(wall="M_Brick_Red", base="M_Concrete_Stained", trim="M_Brick_Painted", roof="M_Roof_Tile")),
         b=dict(W=22.0, D=18.0, floors=2, storeys=2, vr=dict(wall="M_Plaster_Ochre", base="M_Concrete_Stained", trim="M_Plaster_Cream", roof="M_Roof_Tile"))),
    dict(id="bld_hb_logistics", fn=t_logistics, tags=["wharf", "logistics", "dock_doors", "modern"],
         a=dict(W=42.0, D=36.0, H=11.0, docks=5, office_w=10.0, units=4, storeys=2,
                vr=dict(wall="M_Metal_Painted", base="M_Concrete_Panels")),
         b=dict(W=36.0, D=34.0, H=13.0, docks=3, office_w=9.0, units=3, stacks=True, storeys=2,
                vr=dict(wall="M_Concrete_Panels", base="M_Concrete_Smooth"))),
    dict(id="bld_hb_office", fn=t_office, tags=["wharf", "port_office", "signal_mast"],
         a=dict(W=20.0, D=16.0, floors=5, storeys=5, vr=dict(wall="M_Concrete_Smooth", base="M_Concrete_Stained")),
         b=dict(W=17.0, D=15.0, floors=4, storeys=4, vr=dict(wall="M_Plaster_Cream", base="M_Concrete_Stained"))),
]


def main():
    os.makedirs(os.path.join(OUT, "textures"), exist_ok=True)
    cat = {"coords": "godot_y_up", "generator": "build_harbour.py", "seed": SEED, "kit": "wharf_harbour", "buildings": []}
    rep = {"buildings": {}}
    idx = 0
    for fam in FAMILIES:
        for vk in ("a", "b"):
            idx += 1
            sp = dict(fam[vk])
            vr = sp.pop("vr")
            name = "%s_%s" % (fam["id"], vk)
            kb.clear_scene()
            root = kb.bpy.data.objects.new(name, None)
            kb.bpy.context.scene.collection.objects.link(root)
            lods = {}
            for lod in (0, 1):
                bl, vol, top = fam["fn"](sp, vr, lod, random.Random(SEED + idx * 97 + lod))
                lods[lod] = bl
            sp_imp = dict(storeys=max(3, sp["storeys"] * 2), W=vol[0][1] - vol[0][0], D=vol[0][3] - vol[0][2])
            ib, ie = kb.impostor_atlas(random.Random(SEED + idx * 131), sp_imp, dict(wall=vr["wall"]))
            kb.write_png(os.path.join(OUT, "textures", "impostor_%s_basecolor.png" % name), ib)
            kb.write_png(os.path.join(OUT, "textures", "impostor_%s_emissive.png" % name), ie)
            lods[2] = lod2(vol)
            objs, tri = [], {}
            for lod in (0, 1, 2):
                objs.append(kb.mesh_object("LOD%d" % lod, lods[lod], root))
                tri["LOD%d" % lod] = lods[lod].total_tris()
            (x0, x1), (y0, y1), (z0, z1) = kb.bounds(lods[0])
            objs.append(kb.mesh_object(name + "-colonly", kb._box_builder((x0, y0, z0), (x1, y1, z1)), root))
            anchors = []
            for an, p, n in lods[0].anchors:
                e = kb.bpy.data.objects.new(an, None)
                e.location = p
                e.parent = root
                kb.bpy.context.scene.collection.objects.link(e)
                objs.append(e)
                anchors.append(dict(name=an, position=kb.to_godot(p), normal=kb.to_godot(n)))
            kb.export_glb(os.path.join(OUT, name + ".glb"), root, objs)
            mats = sorted(set(sum([list(lods[i].parts.keys()) for i in (0, 1, 2)], [])))
            cat["buildings"].append(dict(
                id=name, type=fam["id"], variant=vk, file=name + ".glb", district="waterfront", tags=fam["tags"], storeys=sp["storeys"],
                width=round(x1 - x0, 3), depth=round(y1 - y0, 3), height=round(z1 - z0, 3), tris=tri, materials=mats,
                impostor_textures=["textures/impostor_%s_basecolor.png" % name, "textures/impostor_%s_emissive.png" % name],
                anchors=anchors,
                collider=dict(name=name + "-colonly", type="box", size=[round(x1 - x0, 3), round(z1 - z0, 3), round(y1 - y0, 3)],
                              center=kb.to_godot(Vector((0.5 * (x0 + x1), 0.5 * (y0 + y1), 0.5 * (z0 + z1)))))))
            rep["buildings"][name] = dict(tris=tri, lod1_ratio=round(tri["LOD1"] / max(1, tri["LOD0"]), 3), height_m=round(z1 - z0, 1),
                                          footprint=[round(x1 - x0, 1), round(y1 - y0, 1)])
            print("BUILT", name, tri, "h", round(z1 - z0, 1), "fp", round(x1 - x0, 1), round(y1 - y0, 1))
    json.dump(cat, open(os.path.join(OUT, "catalog.json"), "w"), indent=1)
    json.dump(rep, open(os.path.join(OUT, "report.json"), "w"), indent=1)


main()
