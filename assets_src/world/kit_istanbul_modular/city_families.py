"""Taksim (bld_tk_*) and Nisantasi (bld_ns_*) building families: Blender geometry from the plans in city_plan.py.

Imported by build_modular.py (which registers itself as `build_modular` so the helpers of the Yildirim generator are reused:
awning, water_tank, tilted_dish, stairhead, ...). Same conventions as build_modular: Blender metres, Z up, front facade faces -Y,
origin = centre of the front facade at the pavement, bb.Face(u across, v up, t depth: negative = outward).
Every box here is an `rbox` (five quads, built from the face frame) so the chamfered face of the Art Deco corner block works.

Families: tkstone (pre-1950 stone apartment), tkslab (travertine slab), tkhotel (podium + tower), nsbelle (Belle-Epoque apartment with
mansard), nsdeco (Art Deco corner block with a chamfer), nsshow (car showroom). Shop fronts have a real room behind the glass
(floor, ceiling with lit strips, side walls, lit back wall, furniture); the lobby, boutiques and the showroom are deeper.
"""
import math

import bpy
from mathutils import Vector

import build_modular as bm
import city_plan as cp

bb, bi, idt = bm.bb, bm.bi, bm.idt
Z = Vector((0.0, 0.0, 1.0))
IRON, BRASS, ZINC = "M_Iron_Black", "M_Brass", "M_Roof_Zinc"
SHOP_RECESS_M = 0.65                      # glass line of every shop bay, metres behind the facade (LOD0 room glass and the LOD1 card)


# ----------------------------------------------------------------------------- primitives
def rbox(b, f, u0, u1, v0, v1, t0, t1, mat, top=None, side=None):
    """Box on a face frame (works on rotated faces): front, top, bottom and the two ends (no back face)."""
    P = f.P
    ta, tb = min(t0, t1), max(t0, t1)
    b.poly([P(u0, v0, ta), P(u1, v0, ta), P(u1, v1, ta), P(u0, v1, ta)], f.N, mat)
    b.poly([P(u0, v1, ta), P(u1, v1, ta), P(u1, v1, tb), P(u0, v1, tb)], Z, top or mat)
    b.poly([P(u0, v0, tb), P(u1, v0, tb), P(u1, v0, ta), P(u0, v0, ta)], -Z, mat)
    b.poly([P(u0, v0, tb), P(u0, v0, ta), P(u0, v1, ta), P(u0, v1, tb)], -f.A, side or mat)
    b.poly([P(u1, v0, ta), P(u1, v0, tb), P(u1, v1, tb), P(u1, v1, ta)], f.A, side or mat)


def bar(b, f, u0, u1, v0, v1, t0, t1, mat):
    """Thin bar: front and left side only (4 triangles): balusters, mullions, slats."""
    P = f.P
    ta, tb = min(t0, t1), max(t0, t1)
    b.poly([P(u0, v0, ta), P(u1, v0, ta), P(u1, v1, ta), P(u0, v1, ta)], f.N, mat)
    b.poly([P(u0, v0, tb), P(u0, v0, ta), P(u0, v1, ta), P(u0, v1, tb)], -f.A, mat)


def shutters(b, f, o, mat, mode):
    """Louvred shutter leaves: closed pair flat on the wall (mode 0) or one leaf swung open (mode 1); leaf box plus three slat quads."""
    u0, u1, v0, v1 = o["u0"], o["u1"], o["v0"], o["v1"]
    w = 0.5 * (u1 - u0)

    def leaf(a, c):
        rbox(b, f, a, c, v0, v1, -0.04, 0.0, mat)
        for k in range(1, 3):
            v = v0 + (v1 - v0) * k / 3.0
            b.poly([f.P(a + 0.04, v, -0.05), f.P(c - 0.04, v, -0.05), f.P(c - 0.04, v + 0.06, -0.05), f.P(a + 0.04, v + 0.06, -0.05)], f.N, "M_Frame")
    if mode == 0:
        leaf(u0 - 0.1 - w, u0 - 0.1)
        leaf(u1 + 0.1, u1 + 0.1 + w)
    else:
        hu = u0 - 0.13
        rbox(b, f, hu - 0.02, hu + 0.02, v0, v1, -0.45, 0.0, mat)
        leaf(u1 + 0.1, u1 + 0.1 + w)


def blk(b, f, u0, u1, v0, v1, t0, mat):
    """Dentil / modillion block: front and underside only (4 triangles)."""
    P = f.P
    b.poly([P(u0, v0, t0), P(u1, v0, t0), P(u1, v1, t0), P(u0, v1, t0)], f.N, mat)
    b.poly([P(u0, v0, 0.0), P(u1, v0, 0.0), P(u1, v0, t0), P(u0, v0, t0)], -Z, mat)


def prism_at(b, f, u, t, v0, r, h, n, mat):
    p = f.P(u, v0, t)
    b.prism(p.x, p.y, p.z, r, h, n, mat)


def vprism(b, f, u, t, v0, r, h, n, mat):
    """Vertical prism whose axis stands at face position (u, t); z from the face height v0."""
    p = f.P(u, v0, t)
    b.prism(p.x, p.y, p.z, r, h, n, mat)


def cyl_y(b, cx, cy, cz, r, w, n, mat):
    """Cylinder with a horizontal axis along Y (wheels)."""
    ring = [(cx + r * math.cos(2 * math.pi * k / n), cz + r * math.sin(2 * math.pi * k / n)) for k in range(n)]
    for k in range(n):
        a, c = ring[k], ring[(k + 1) % n]
        m = 2 * math.pi * (k + 0.5) / n
        b.poly([(a[0], cy - w / 2, a[1]), (c[0], cy - w / 2, c[1]), (c[0], cy + w / 2, c[1]), (a[0], cy + w / 2, a[1])],
               (math.cos(m), 0, math.sin(m)), mat)
    b.poly([(p[0], cy - w / 2, p[1]) for p in ring], (0, -1, 0), mat)
    b.poly([(p[0], cy + w / 2, p[1]) for p in ring], (0, 1, 0), mat)


def sh(it, du, dv):
    """Item shifted into a face's local frame."""
    o = dict(it)
    for k in ("u0", "u1", "uc"):
        if k in o:
            o[k] -= du
    for k in ("v0", "v1", "v"):
        if k in o:
            o[k] -= dv
    return o


def M(sp, name):
    return {"wall": sp["wall"], "trim": sp["trim"], "base": sp["base"], "spand": sp.get("spand", "M_Metal_Dark")}.get(name, name)


def box_faces(x0, x1, D, z0, H):
    """front, right, back, left faces of an axis-aligned block (as build_modular.faces_of, with a base height)."""
    W = x1 - x0
    return {"front": bb.Face((x0, 0, z0), (1, 0, 0), (0, -1, 0), W, H),
            "right": bb.Face((x1, 0, z0), (0, 1, 0), (1, 0, 0), D, H),
            "back": bb.Face((x1, D, z0), (-1, 0, 0), (0, 1, 0), W, H),
            "left": bb.Face((x0, D, z0), (0, -1, 0), (-1, 0, 0), D, H)}


# ----------------------------------------------------------------------------- text
def text_tris(text, w, h):
    """Flat letter triangles in the XY plane, scaled into a w x h box (centred): [(p0, p1, p2)] with p = (x, y)."""
    cu = bpy.data.curves.new("txt", "FONT")
    cu.body = text
    cu.extrude = 0.0
    cu.resolution_u = 2
    cu.size = 1.0
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    cu.space_character = 1.1
    ob = bpy.data.objects.new("txt", cu)
    bpy.context.scene.collection.objects.link(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    me.calc_loop_triangles()
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    bw, bh = max(xs) - min(xs), max(ys) - min(ys)
    s = min(w / bw, h / bh)
    cx, cy = 0.5 * (max(xs) + min(xs)), 0.5 * (max(ys) + min(ys))
    tris = []
    for lt in me.loop_triangles:
        tris.append(tuple(((me.vertices[i].co.x - cx) * s, (me.vertices[i].co.y - cy) * s) for i in lt.vertices))
    bpy.data.objects.remove(ob)
    bpy.data.curves.remove(cu)
    bpy.data.meshes.remove(me)
    return tris


def letters(b, f, it, t, mat):
    w, h = it["u1"] - it["u0"], it["v1"] - it["v0"]
    uc, vc = 0.5 * (it["u0"] + it["u1"]), 0.5 * (it["v0"] + it["v1"])
    for tri in text_tris(it["text"], w, h):
        b.poly([f.P(uc + x, vc + y, t) for (x, y) in tri], f.N, mat)


# ----------------------------------------------------------------------------- window dressing
def pediment(b, f, u0, u1, v, mat, seg=False):
    um = 0.5 * (u0 + u1)
    hw = 0.5 * (u1 - u0) + 0.2
    h = 0.5
    P = f.P
    if not seg:
        A, B, C = (um - hw, v, -0.2), (um + hw, v, -0.2), (um, v + h, -0.2)
        b.poly([P(*A), P(*B), P(*C)], f.N, mat)
        b.poly([P(um - hw, v, 0.0), P(um - hw, v, -0.2), P(um, v + h, -0.2), P(um, v + h, 0.0)], -f.A + Z, mat)
        b.poly([P(um + hw, v, -0.2), P(um + hw, v, 0.0), P(um, v + h, 0.0), P(um, v + h, -0.2)], f.A + Z, mat)
        b.poly([P(um - hw, v, 0.0), P(um + hw, v, 0.0), P(um + hw, v, -0.2), P(um - hw, v, -0.2)], -Z, mat)
    else:
        pts = [(um + hw * math.cos(math.pi * (1 - k / 4)), v + h * math.sin(math.pi * (1 - k / 4))) for k in range(5)]
        b.poly([P(x, y, -0.2) for (x, y) in pts], f.N, mat)
        for k in range(4):
            a, c = pts[k], pts[k + 1]
            b.poly([P(a[0], a[1], -0.2), P(c[0], c[1], -0.2), P(c[0], c[1], 0.0), P(a[0], a[1], 0.0)], f.N * 0.4 + Z * 0.7, mat)
        b.poly([P(um - hw, v, 0.0), P(um + hw, v, 0.0), P(um + hw, v, -0.2), P(um - hw, v, -0.2)], -Z, mat)


def win_dress(b, f, o, it, sp, detail):
    """Surround, sill, sash bars and head of one window (rbox based: any face frame)."""
    u0, u1, v0, v1, r = o["u0"], o["u1"], o["v0"], o["v1"], o["r"]
    trim = sp["trim"]
    st = it["style"]
    um = 0.5 * (u0 + u1)
    if it.get("lite"):
        bar(b, f, u0 - 0.1, u0, v0 - 0.08, v1 + 0.1, -0.08, 0.0, trim)
        bar(b, f, u1, u1 + 0.1, v0 - 0.08, v1 + 0.1, -0.08, 0.0, trim)
        rbox(b, f, u0 - 0.14, u1 + 0.14, v1 + 0.08, v1 + 0.2, -0.11, 0.0, trim)
        bar(b, f, 0.5 * (u0 + u1) - 0.025, 0.5 * (u0 + u1) + 0.025, v0, v1, r - 0.06, r, trim)
        blk(b, f, u0 - 0.14, u1 + 0.14, v0 - 0.12, v0, -0.14, trim)
    elif st in ("sash", "french"):
        rbox(b, f, u0 - 0.14, u0, v0 - (0.0 if st == "french" else 0.08), v1 + 0.1, -0.16, 0.0, trim)
        rbox(b, f, u1, u1 + 0.14, v0 - (0.0 if st == "french" else 0.08), v1 + 0.1, -0.16, 0.0, trim)
        rbox(b, f, u0 - 0.18, u1 + 0.18, v1 + 0.08, v1 + 0.2, -0.2, 0.0, trim)
        if st == "sash":
            rbox(b, f, u0 - 0.18, u1 + 0.18, v0 - 0.12, v0 - 0.0, -0.22, 0.0, trim)
        bar(b, f, um - 0.025, um + 0.025, v0, v1, r - 0.06, r, trim)
        bar(b, f, u0, u1, v0 + 0.64 * (v1 - v0) - 0.025, v0 + 0.64 * (v1 - v0) + 0.025, r - 0.06, r, trim)
        if it.get("head") == "pedi":
            pediment(b, f, u0 - 0.18, u1 + 0.18, v1 + 0.2, trim)
        elif it.get("head") == "seg":
            pediment(b, f, u0 - 0.18, u1 + 0.18, v1 + 0.2, trim, seg=True)
    elif st == "deco":
        blk(b, f, u0 - 0.06, u1 + 0.06, v0 - 0.08, v0, -0.12, trim)
        if (u1 - u0) > 1.0:
            for k in (1, 2):
                uu = u0 + (u1 - u0) * k / 3.0
                bar(b, f, uu - 0.025, uu + 0.025, v0, v1, r - 0.06, r, "M_Frame")
        else:
            bar(b, f, um - 0.02, um + 0.02, v0, v1, r - 0.05, r, "M_Frame")
        bar(b, f, u0, u1, v0 + 0.66 * (v1 - v0) - 0.02, v0 + 0.66 * (v1 - v0) + 0.02, r - 0.05, r, "M_Frame")
    else:   # slot (chamfer)
        rbox(b, f, u0 - 0.12, u0, v0 - 0.08, v1 + 0.08, -0.1, 0.0, trim)
        rbox(b, f, u1, u1 + 0.12, v0 - 0.08, v1 + 0.08, -0.1, 0.0, trim)
        rbox(b, f, um - 0.025, um + 0.025, v0, v1, r - 0.06, r, "M_Frame")
        rbox(b, f, u0, u1, v0 + 0.5 * (v1 - v0) - 0.025, v0 + 0.5 * (v1 - v0) + 0.025, r - 0.06, r, "M_Frame")


def win_lite(b, f, o, trim):
    u0, u1, v0, v1, r = o["u0"], o["u1"], o["v0"], o["v1"], o["r"]
    um = 0.5 * (u0 + u1)
    blk(b, f, u0 - 0.08, u1 + 0.08, v0 - 0.1, v0, -0.1, trim)
    bar(b, f, um - 0.025, um + 0.025, v0, v1, r - 0.06, r, trim)


# ----------------------------------------------------------------------------- balconies
FLOWERS = ("M_Flower_Red", "M_Flower_Pink", "M_Flower_White")


def flower_box(b, f, u0, u1, v, pr, detail):
    """Terracotta box hung on the outside of a rail (rail top at v + hi), foliage heaped on it with a few blossoms."""
    rbox(b, f, u0 - 0.02, u1 + 0.02, v + 0.3, v + 0.64, -pr - 0.24, -pr - 0.02, "M_Planter_Box", top="M_Foliage")
    if not detail:
        rbox(b, f, u0, u1, v + 0.64, v + 0.86, -pr - 0.22, -pr - 0.04, "M_Foliage")
        return
    half = (u1 - u0) / 2.0
    for k, h in enumerate((0.3, 0.24)):                                                 # two heaped clumps of foliage
        rbox(b, f, u0 + k * half, u0 + (k + 1) * half, v + 0.64, v + 0.64 + h, -pr - 0.2, -pr - 0.06, "M_Foliage")
    n = max(3, int((u1 - u0) / 0.34))
    for k in range(n):                                                                  # blossoms: 4-triangle quads on the clumps
        uc = u0 + (k + 0.5) * (u1 - u0) / n
        hh = (0.3, 0.24)[min(1, int(2 * (k + 0.5) / n))]
        bar(b, f, uc - 0.05, uc + 0.05, v + 0.64 + hh - 0.1, v + 0.64 + hh + 0.04, -pr - 0.215, -pr - 0.205, FLOWERS[(k + int(u0 * 10)) % 3])


def winbox(b, f, it, sp, detail):
    """Window guard: stone sill slab, low iron rail, flower box. proj 0.4."""
    u0, u1, v, pr = it["u0"], it["u1"], it["v"], it["proj"]
    rbox(b, f, u0 - 0.1, u1 + 0.1, v - 0.06, v + 0.02, -pr - 0.04, 0.0, sp["trim"])
    rbox(b, f, u0 - 0.08, u1 + 0.08, v + 0.5, v + 0.54, -pr - 0.02, -pr + 0.02, IRON)
    rbox(b, f, u0 - 0.08, u1 + 0.08, v + 0.06, v + 0.1, -pr - 0.02, -pr + 0.02, IRON)
    if detail:
        n = max(4, int((u1 - u0) / 0.26))
        for k in range(n + 1):
            uc = u0 - 0.06 + k * (u1 - u0 + 0.12) / n
            bar(b, f, uc - 0.012, uc + 0.012, v + 0.1, v + 0.5, -pr - 0.01, -pr + 0.02, IRON)
    flower_box(b, f, u0, u1, v - 0.3, pr, detail)


def iron_balcony(b, f, it, sp, detail):
    u0, u1, v, pr, kind = it["u0"], it["u1"], it["v"], it["proj"], it["kind"]
    trim = sp["trim"]
    if kind == "winbox":
        winbox(b, f, it, sp, detail)
        return
    if kind == "juliet":
        rbox(b, f, u0, u1, v + 0.96, v + 1.02, -pr, -pr + 0.04, IRON)
        if detail:
            rbox(b, f, u0, u1, v + 0.1, v + 0.14, -pr, -pr + 0.03, IRON)
            n = max(3, int((u1 - u0) / (0.4 if it.get("lite") else 0.17)))
            for k in range(n + 1):
                uc = u0 + 0.02 + k * (u1 - u0 - 0.04) / n
                bar(b, f, uc - 0.012, uc + 0.012, v + 0.14, v + 0.96, -pr + 0.005, -pr + 0.03, IRON)
            if not it.get("lite"):
                rbox(b, f, u0 - 0.04, u0, v + 0.05, v + 1.02, -pr, 0.0, IRON)
                rbox(b, f, u1, u1 + 0.04, v + 0.05, v + 1.02, -pr, 0.0, IRON)
            else:
                bar(b, f, u0 - 0.03, u0, v + 0.05, v + 1.02, -pr, 0.0, IRON)
                bar(b, f, u1, u1 + 0.03, v + 0.05, v + 1.02, -pr, 0.0, IRON)
        else:
            rbox(b, f, u0, u1, v + 0.14, v + 0.96, -pr, -pr + 0.03, IRON)
        return
    hi = 1.02
    rbox(b, f, u0 - 0.12, u1 + 0.12, v - 0.17, v, -pr - 0.1, 0.0, trim)                     # stone slab
    if not detail:
        rbox(b, f, u0 - 0.1, u1 + 0.1, v, v + hi, -pr - 0.06, -pr, IRON)
        if it.get("flowers"):
            flower_box(b, f, u0, u1, v + 0.2, pr, False)
        return
    n = max(2, int((u1 - u0) / (2.0 if it.get("lite") else it.get("cb", 1.2))))
    for k in range(n + 1):                                                                # corbels under the slab
        uc = u0 + 0.1 + k * (u1 - u0 - 0.2) / n
        tri = [f.P(uc, v - 0.75, 0.0), f.P(uc, v - 0.17, -pr), f.P(uc, v - 0.17, 0.0)]
        for sg in (-1, 1):
            b.poly([q + f.A * (0.045 * sg) for q in tri], f.A * sg, trim)
        b.poly([f.P(uc - 0.045, v - 0.75, 0.0), f.P(uc + 0.045, v - 0.75, 0.0), f.P(uc + 0.045, v - 0.17, -pr), f.P(uc - 0.045, v - 0.17, -pr)],
               f.N * 0.6 - Z * 0.8, trim)
    rail_t = (-pr - 0.04, -pr + 0.03)
    rbox(b, f, u0 - 0.1, u1 + 0.1, v + hi - 0.04, v + hi + 0.04, rail_t[0] - 0.01, rail_t[1], BRASS if kind == "wrought" else IRON)
    rbox(b, f, u0 - 0.1, u1 + 0.1, v + 0.1, v + 0.15, rail_t[0], rail_t[1], IRON)
    rbox(b, f, u0 - 0.1, u1 + 0.1, v + 0.52, v + 0.55, rail_t[0] + 0.01, rail_t[1] - 0.01, IRON)
    pitch = it.get("pitch", 0.27 if kind == "cast" else 0.3)
    nb = max(3, int((u1 - u0 + 0.2) / pitch))
    for k in range(nb + 1):
        uc = u0 - 0.1 + 0.02 + k * (u1 - u0 + 0.16) / nb
        top = v + hi - 0.04
        bar(b, f, uc - 0.012, uc + 0.012, v + 0.15, top, -pr - 0.01, -pr + 0.02, IRON)
        if kind == "wrought" and k % 2 == 0 and not it.get("lite"):
            rbox(b, f, uc - 0.03, uc + 0.03, v + 0.3, v + 0.34, -pr - 0.03, -pr + 0.04, BRASS)          # scroll boss
    for uu in (u0 - 0.1, u1 + 0.06):                                                        # side returns
        rbox(b, f, uu, uu + 0.04, v + 0.1, v + hi + 0.04, -pr, 0.0, IRON)
        for k in range(1, 1 if it.get("lite") else 5):
            tt = -pr + k * pr / 5.0
            bar(b, f, uu + 0.01, uu + 0.03, v + 0.15, v + hi - 0.04, tt - 0.012, tt + 0.012, IRON)
    for uu in (u0 - 0.1, u1 + 0.1):                                                          # corner posts with ball finials
        rbox(b, f, uu - 0.03, uu + 0.03, v, v + hi + 0.06, -pr - 0.04, -pr + 0.02, IRON)
        if not it.get("lite"):
            vprism(b, f, uu, -pr - 0.005, v + hi + 0.06, 0.055, 0.1, 6, BRASS if kind == "wrought" else IRON)
    if it.get("flowers"):
        flower_box(b, f, u0, u1, v + 0.2, pr, True)


# ----------------------------------------------------------------------------- shop rooms, lobby, showroom
def room_shell(b, f, u0, u1, v0, v1, d, floor, ceil, wall, back_uv=None, back_mat="M_ShopInterior"):
    P = f.P
    b.poly([P(u0, v0, 0.0), P(u1, v0, 0.0), P(u1, v0, d), P(u0, v0, d)], Z, floor)
    b.poly([P(u0, v1, 0.0), P(u0, v1, d), P(u1, v1, d), P(u1, v1, 0.0)], -Z, ceil)
    b.poly([P(u0, v0, 0.0), P(u0, v0, d), P(u0, v1, d), P(u0, v1, 0.0)], f.A, wall)
    b.poly([P(u1, v0, 0.0), P(u1, v1, 0.0), P(u1, v1, d), P(u1, v0, d)], -f.A, wall)
    if back_uv is not None:
        b.poly([P(u0, v0, d), P(u1, v0, d), P(u1, v1, d), P(u0, v1, d)], f.N, back_mat, back_uv)
    else:
        b.poly([P(u0, v0, d), P(u1, v0, d), P(u1, v1, d), P(u0, v1, d)], f.N, wall)


def card_uv(card):
    qu, qv = bb.shop_quad(card)
    return [(qu + 0.01, qv + 0.01), (qu + 0.49, qv + 0.01), (qu + 0.49, qv + 0.49), (qu + 0.01, qv + 0.49)]


def light_strips(b, f, u0, u1, v, d, mat, n=2, dm=0.3):
    for k in range(n):
        tt = d * (k + 1) / (n + 1)
        rbox(b, f, u0 + 0.3, u1 - 0.3, v - 0.07, v - 0.0, tt - dm / 2, tt + dm / 2, mat)


def mannequin(b, f, u, t, v0, rng):
    vprism(b, f, u, t, v0, 0.07, 0.35, 6, "M_Metal_Dark")                                  # stand
    vprism(b, f, u, t, v0 + 0.3, 0.2, 0.55, 6, "M_Mannequin")                               # skirt / legs
    vprism(b, f, u, t, v0 + 0.85, 0.16, 0.5, 6, rng.choice(("M_Awn_Burgundy", "M_Awn_Navy", "M_Mannequin")))   # dress
    vprism(b, f, u, t, v0 + 1.35, 0.075, 0.28, 6, "M_Mannequin")                            # head


def shop_room(b, f, it, sp, rng, detail):
    """Deep shop window: opening already cut; floor, ceiling, walls, lit back card, furniture and the glass with a brass-capped frame."""
    u0, u1, v0, v1 = it["u0"], it["u1"], it["v0"], it["v1"]
    d = it["deep"]
    cfg = sp_shop(it["name"])
    style = it.get("style", "shop")
    premium = style in ("boutique", "lobby")
    fl = "M_Floor_Polished" if premium else "M_Wood_Planks"
    room_shell(b, f, u0, u1, 0.12, v1, d, fl, "M_Plaster_Stone_White", "M_Lamp_Interior" if premium else "M_Lamp_Interior",
               card_uv(cfg[2]))
    light_strips(b, f, u0, u1, v1, d, "M_Lamp_Warm" if premium else "M_CeilingStrip", n=2 if d < 5 else 3)
    cu = 0.5 * (u0 + u1)
    if style == "lobby":
        for k in (-1, 1):                                                                    # columns
            vprism(b, f, cu + k * (u1 - u0) * 0.32, d * 0.55, 0.12, 0.28, v1 - 0.12, 8, "M_Stone_Travertine")
        rbox(b, f, cu - 1.6, cu + 1.6, 0.12, 1.15, d * 0.8 - 0.8, d * 0.8, "M_Stone_Dark", top=BRASS)        # reception desk
        for k in range(4):
            uu = u0 + (u1 - u0) * (k + 0.5) / 4
            rbox(b, f, uu - 0.04, uu + 0.04, 0.12, v1, d - 0.12, d - 0.06, BRASS)
        for sg, uu in ((1, u0), (-1, u1)):                                                   # brass battens on the side walls
            for k in range(5):
                tt = 1.0 + k * (d - 1.6) / 4
                rbox(b, f, uu if sg > 0 else uu - 0.07, uu + 0.07 if sg > 0 else uu, 0.12, v1, tt - 0.05, tt + 0.05, BRASS)
        for k in (-1, 1):
            rbox(b, f, cu + k * 2.9 - 0.7, cu + k * 2.9 + 0.7, 0.12, 0.5, 1.2, 2.2, "M_Awn_Burgundy")            # sofas
        for k in range(3):
            vprism(b, f, cu + (k - 1) * 1.9, 3.2, v1 - 0.9, 0.16, 0.1, 6, "M_Lamp_Warm")                   # pendants
    elif premium:
        if it.get("arch") is None:
            rbox(b, f, u0 + 0.3, u0 + 1.3, 0.12, 0.3, 1.0, 1.9, "M_Floor_Polished", top="M_Plaster_Stone_White")
            rbox(b, f, u1 - 1.3, u1 - 0.3, 0.12, 0.3, 1.4, 2.3, "M_Floor_Polished", top="M_Plaster_Stone_White")
        mannequin(b, f, u0 + 0.8, 1.45, 0.3, rng)
        if it.get("arch") is None:
            mannequin(b, f, u1 - 0.8, 1.85, 0.3, rng)
        rbox(b, f, cu - 0.9, cu + 0.9, 0.12, 0.8, d - 0.7, d - 0.3, "M_Wood_Planks", top=BRASS)               # counter
        for k in range(2):
            vprism(b, f, cu + (k - 0.5) * 1.8, d * 0.4, v1 - 0.65, 0.13, 0.1, 6, "M_Lamp_Warm")
    else:
        rbox(b, f, u0 + 0.2, u1 - 0.2, 0.12, 1.0, d - 1.0, d - 0.5, "M_Wood_Planks", top="M_Concrete_Smooth")    # counter along the back
        rbox(b, f, u0 + 0.05, u0 + 0.4, 0.12, 2.2, 0.8, d - 1.2, "M_Dd_ShelfBlue" if cfg[2] in (0, 2) else "M_Wood_Planks")
        vprism(b, f, cu, d * 0.45, 0.12, 0.35, 0.72, 8, "M_Wood_Planks")                                       # table
    # glass, mullions, sill
    gt = SHOP_RECESS_M
    P = f.P
    b.poly([P(u0, v0, gt), P(u1, v0, gt), P(u1, v1, gt), P(u0, v1, gt)], f.N, "M_ShopGlass")
    mt = BRASS if premium else "M_Frame"
    nm = max(1, int(round((u1 - u0) / 2.0)))
    for k in range(1, nm):
        uu = u0 + (u1 - u0) * k / nm
        rbox(b, f, uu - 0.04, uu + 0.04, v0, v1, gt - 0.06, gt, mt)
    rbox(b, f, u0 - 0.05, u1 + 0.05, v1 - 0.12, v1, gt - 0.06, gt + 0.02, mt)
    rbox(b, f, u0 - 0.05, u1 + 0.05, v0, v0 + 0.1, gt - 0.08, gt + 0.02, mt)
    rbox(b, f, u0 - 0.1, u0, v0 - 0.02, v1 + 0.06, gt - 0.1, 0.0, mt)
    rbox(b, f, u1, u1 + 0.1, v0 - 0.02, v1 + 0.06, gt - 0.1, 0.0, mt)


def sp_shop(name):
    return bm.SHOPS.get(name, bm.SHOPS["mixed"])


# ----------------------------------------------------------------------------- cars (generic invented sedans / coupes)
def car(b, x, y, yaw, paint, rng, z=0.04):
    """Low-poly lofted body (about 190 triangles): stations along the length, ring of 6 points, glass band on the cabin, four wheels."""
    L, hw = 4.7, 0.93
    # stations: (x along, z_bottom, z_shoulder, z_roof or None, half_width_roof)
    st = [(-2.35, 0.34, 0.62, None, 0), (-2.2, 0.28, 0.82, None, 0), (-1.6, 0.26, 0.96, None, 0), (-0.95, 0.26, 0.98, 1.38, 0.62),
          (0.1, 0.26, 0.96, 1.42, 0.6), (0.95, 0.26, 0.92, 1.28, 0.64), (1.6, 0.26, 0.82, None, 0), (2.25, 0.3, 0.7, None, 0), (2.4, 0.4, 0.58, None, 0)]
    c, s = math.cos(yaw), math.sin(yaw)

    def T(px, py, pz):
        return (x + px * c - py * s, y + px * s + py * c, z + pz)

    rings = []
    for (px, zb, zs, zr, wr) in st:
        w = hw * (0.8 if abs(px) > 2.2 else 1.0)
        if zr is None:
            rings.append([(-w, zb), (-w, zs), (-w * 0.8, zs + 0.02), (w * 0.8, zs + 0.02), (w, zs), (w, zb)])
        else:
            rings.append([(-w, zb), (-w, zs), (-wr, zr), (wr, zr), (w, zs), (w, zb)])
    ctr = Vector(T(0.0, 0.0, 0.7))
    for i in range(len(st) - 1):
        for k in range(5):
            a0, a1 = rings[i][k], rings[i][k + 1]
            c0, c1 = rings[i + 1][k], rings[i + 1][k + 1]
            cabin = st[i][3] is not None and st[i + 1][3] is not None
            mat = "M_Car_Glass" if (k in (1, 3) and cabin) else paint
            pts = [Vector(T(st[i][0], a0[0], a0[1])), Vector(T(st[i + 1][0], c0[0], c0[1])),
                   Vector(T(st[i + 1][0], c1[0], c1[1])), Vector(T(st[i][0], a1[0], a1[1]))]
            nrm = (pts[1] - pts[0]).cross(pts[3] - pts[0])
            if nrm.length < 1e-9:
                continue
            if nrm.dot(sum(pts, Vector()) / 4 - ctr) < 0:
                nrm = -nrm
            b.poly(pts, nrm, mat)
    for (xe, sg) in ((st[0][0], -1), (st[-1][0], 1)):
        ring = rings[0] if sg < 0 else rings[-1]
        b.poly([T(xe, p[0], p[1]) for p in ring], (c * sg, s * sg, 0), paint)
    for px in (-1.4, 1.45):
        for sg in (-1, 1):
            p = T(px, sg * (hw - 0.02), 0.34)
            cyl_y_world(b, p, yaw, 0.34, 0.24, 8, "M_Dd_Tyre")


def cyl_y_world(b, p, yaw, r, w, n, mat):
    """Wheel with its axis across the car (local y rotated by yaw)."""
    c, s = math.cos(yaw), math.sin(yaw)
    axis = Vector((-s, c, 0.0))
    fwd = Vector((c, s, 0.0))
    ctr = Vector(p)
    ring_a = [ctr - axis * (w / 2) + fwd * r * math.cos(2 * math.pi * k / n) + Z * r * math.sin(2 * math.pi * k / n) for k in range(n)]
    ring_b = [q + axis * w for q in ring_a]
    for k in range(n):
        k1 = (k + 1) % n
        m = 2 * math.pi * (k + 0.5) / n
        b.poly([ring_a[k], ring_a[k1], ring_b[k1], ring_b[k]], fwd * math.cos(m) + Z * math.sin(m), mat)
    b.poly(ring_a, -axis, mat)
    b.poly(ring_b, axis, "M_Metal_Dark")


def showroom(b, f, it, sp, rng, detail):
    u0, u1, v0, v1, d = it["u0"], it["u1"], it["v0"], it["v1"], it["depth"]
    P = f.P
    room_shell(b, f, u0, u1, 0.1, v1, d, "M_Floor_Polished", "M_Plaster_Stone_White", "M_Metal_Dark", None)
    # back wall: dark panel with a lit warm slot and brass bars
    b.poly([P(u0, 0.1, d), P(u1, 0.1, d), P(u1, v1, d), P(u0, v1, d)], f.N, "M_Metal_Dark")
    rbox(b, f, u0 + 1.0, u1 - 1.0, 1.6, 2.1, d - 0.12, d - 0.0, "M_Lamp_Warm")
    for k in range(5):
        uu = u0 + (u1 - u0) * (k + 0.5) / 5
        rbox(b, f, uu - 0.05, uu + 0.05, 0.1, v1, d - 0.14, d - 0.04, BRASS)
    for k in range(3):                                                                       # ceiling light strips
        rbox(b, f, u0 + 0.5, u1 - 0.5, v1 - 0.08, v1, 2.0 + k * 3.6, 2.3 + k * 3.6, "M_Lamp_Warm")
    for k in range(5):                                                                       # ceiling cross beams with lit edges
        tt = 1.5 + k * 2.6
        rbox(b, f, u0 + 0.1, u1 - 0.1, v1 - 0.28, v1 - 0.08, tt - 0.12, tt + 0.12, "M_Metal_Dark")
        rbox(b, f, u0 + 0.5, u1 - 0.5, v1 - 0.3, v1 - 0.28, tt - 0.05, tt + 0.05, "M_Lamp_Warm")
    for sg, uu in ((1, u0), (-1, u1)):                                                       # brass pilasters on both side walls
        for k in range(5):
            tt = 1.6 + k * 2.2
            rbox(b, f, uu if sg > 0 else uu - 0.1, uu + 0.1 if sg > 0 else uu, 0.1, v1, tt - 0.07, tt + 0.07, BRASS)
    cu = 0.5 * (u0 + u1)
    # turntable and two cars
    p1 = P(cu - 1.7, 0.1, 5.2)
    p2 = P(cu + 2.0, 0.1, 8.6)
    b.prism(p1.x, p1.y, 0.1, 2.6, 0.12, 12, "M_Stone_Travertine")
    car(b, p1.x, p1.y, math.radians(-30), "M_Car_Silver", rng, z=0.22)
    car(b, p2.x, p2.y, math.radians(200), "M_Car_Blue", rng, z=0.12)
    rbox(b, f, cu + 1.2, cu + 2.8, 0.1, 0.9, d - 2.2, d - 1.4, "M_Stone_Dark", top=BRASS)     # plinth with a display
    pw = P(cu + 2.0, 0.9, d - 1.8)
    cyl_y(b, pw.x, pw.y, pw.z + 0.4, 0.4, 0.22, 10, "M_Car_Silver")                         # a wheel on show
    cyl_y(b, pw.x, pw.y, pw.z + 0.4, 0.28, 0.24, 10, "M_Dd_Tyre")
    rbox(b, f, u0 + 0.6, u0 + 3.4, 0.1, 1.1, d - 1.6, d - 0.7, "M_Stone_Dark", top=BRASS)        # reception desk
    rbox(b, f, u0 + 0.8, u0 + 3.2, 1.1, 1.14, d - 1.5, d - 0.8, "M_Lamp_Warm")
    for uu in (u0 + 0.7, u1 - 0.7):                                                            # potted plants
        vprism(b, f, uu, 2.4, 0.1, 0.32, 0.6, 8, "M_Stone_Dark")
        vprism(b, f, uu, 2.4, 0.7, 0.4, 1.2, 8, "M_Apt_AwningGreen")
    for k in range(2):                                                                         # leather benches
        rbox(b, f, cu - 4.2 + k * 0.0, cu - 2.6, 0.1, 0.5, 2.0 + k * 1.1, 2.6 + k * 1.1, "M_Awn_Black", top="M_Awn_Black")
    gt = 0.22
    b.poly([P(u0, v0, gt), P(u1, v0, gt), P(u1, v1, gt), P(u0, v1, gt)], f.N, "M_ShopGlass")
    n = int(round((u1 - u0) / 3.0))
    for k in range(1, n):
        uu = u0 + (u1 - u0) * k / n
        rbox(b, f, uu - 0.05, uu + 0.05, v0, v1, gt - 0.08, gt, "M_Metal_Dark")
    rbox(b, f, u0 - 0.05, u1 + 0.05, v1 - 0.18, v1, gt - 0.08, gt + 0.02, BRASS)
    rbox(b, f, u0 - 0.05, u1 + 0.05, v0, v0 + 0.16, gt - 0.1, gt + 0.02, "M_Metal_Dark")


# ----------------------------------------------------------------------------- one face
def emit_face(b, f, items, sp, lod, rng, aligned=True, gh=0.0, name="front", du=0.0, dv=0.0, counter=None, extra_ops=None):
    detail = lod == 0
    wall, base, trim = sp["wall"], sp["base"], sp["trim"]
    its = [sh(i, du, dv) for i in items]
    ops = []
    pairs = []
    for it in its:
        k = it["k"]
        if k == "win":
            bi.win_op(ops, rng, it["u0"], it["u1"], it["v0"], it["v1"], wall, it["p"], detail, shut=it.get("shut", False) and aligned)
            if detail:
                ops[-1]["r"] = it.get("r", 0.2 if it["style"] in ("sash", "french") else 0.17)
            pairs.append((it, ops[-1]))
        elif k == "ribbon":
            ops.append(dict(kind="rib", u0=it["u0"], u1=it["u1"], v0=it["v0"], v1=it["v1"], r=0.3 if detail else 0.05, wall=wall))
            pairs.append((it, ops[-1]))
        elif k in ("shop", "showroom"):
            if detail:
                ops.append(dict(kind="open", u0=it["u0"], u1=it["u1"], v0=it["v0"], v1=it["v1"], r=0.0, wall=base))
            else:
                cfg = sp_shop(it.get("name", "lobby"))
                ops.append(dict(kind="shop", u0=it["u0"], u1=it["u1"], v0=it["v0"], v1=it["v1"], r=SHOP_RECESS_M, glass="M_ShopGlass", wall=base,
                                interior=True, q=bb.shop_quad(cfg[2] if k == "shop" else 3)))
            pairs.append((it, ops[-1]))
        elif k == "door":
            r = it.get("recess", 0.3) if detail else 0.05
            ops.append(dict(kind="door", u0=it["u0"], u1=it["u1"], v0=it["v0"], v1=it["v1"], r=r,
                            glass="M_Door_Dark" if it.get("style") == "premium" else "M_Paint_Door_Blue", wall=base))
            pairs.append((it, ops[-1]))
    for (u0, u1, v0, v1) in (extra_ops or []):
        bi.win_op(ops, rng, u0, u1, v0, v1, wall, 0.3, detail)
    bb.wall_decomp(b, f, ops, wall, base, gh)
    bb.emit_ops(b, f, ops, detail and aligned)
    if not detail:                     # LOD1: the shop recess keeps its reveal walls (emit_ops draws them for LOD0 only)
        for o in ops:
            if o["kind"] == "shop":
                u0, u1, v0, v1, r, wm = o["u0"], o["u1"], o["v0"], o["v1"], o["r"], o["wall"]
                b.poly([f.P(u0, v0, 0), f.P(u0, v0, r), f.P(u0, v1, r), f.P(u0, v1, 0)], f.A, wm)
                b.poly([f.P(u1, v0, 0), f.P(u1, v1, 0), f.P(u1, v1, r), f.P(u1, v0, r)], -f.A, wm)
                b.poly([f.P(u0, v1, 0), f.P(u1, v1, 0), f.P(u1, v1, r), f.P(u0, v1, r)], -Z, wm)
    for (it, o) in pairs:
        k = it["k"]
        if k == "win":
            if it.get("arch"):
                arch_window(b, f, o, it, sp, lod)
            elif not detail and it.get("style") in ("sash", "french"):
                bar(b, f, o["u0"] - 0.16, o["u1"] + 0.16, o["v0"] - 0.14, o["v0"], -0.2, 0.0, sp["trim"])        # LOD1: sill and lintel keep the relief (front + one end)
                bar(b, f, o["u0"] - 0.16, o["u1"] + 0.16, o["v1"], o["v1"] + 0.2, -0.2, 0.0, sp["trim"])
            elif detail:
                win_dress(b, f, o, it, sp, detail)
                if it.get("shut") and aligned:
                    shutters(b, f, o, sp["shutter"], 0 if int(it["u0"] * 7 + it["v0"]) % 3 else 1)
        elif k == "ribbon":
            ribbon_glass(b, f, it, o, rng, detail)
        elif k == "shop":
            if detail:
                shop_room(b, f, it, sp, rng, detail)
            if it.get("arch"):
                arch_head(b, f, it["u0"], it["u1"], it["v1"], 0.32, sp["base"], sp["trim"], lod, ring=0.36, proud=0.16, jamb=0.0, brass=True)
            else:
                shop_dress_city(b, f, it, sp, lod)
        elif k == "showroom":
            if detail:
                showroom(b, f, it, sp, rng, detail)
        elif k == "door":
            if it.get("arch"):
                arch_door(b, f, it, o, sp, lod)
            else:
                door_dress(b, f, it, o, sp, detail)
    for it in its:
        k = it["k"]
        mat = M(sp, it.get("mat", "trim"))
        if k == "band":
            rbox(b, f, it["u0"], it["u1"], it["v0"], it["v1"], -it["proud"], 0.0, mat)
        elif k == "panel":
            rbox(b, f, it["u0"], it["u1"], it["v0"], it["v1"], -it["proud"], 0.0, mat)
        elif k == "rust" and detail:
            bm.rusticate(b, f, it["u0"], it["u1"], it["v0"], it["v1"], M(sp, "base"), course=it.get("course", 0.42))
        elif k == "dentil" and detail:
            u = it["u0"]
            while u + it["w"] <= it["u1"]:
                blk(b, f, u, u + it["w"], it["v0"], it["v1"], -it["proud"], mat)
                u += it["pitch"]
        elif k == "quoin" and detail:
            bar(b, f, it["u0"], it["u1"], it["v0"], it["v1"], -0.07, 0.0, mat)
        elif k == "fascia":
            rbox(b, f, it["u0"], it["u1"], it["v0"], it["v1"], -0.12, 0.0, M(sp, it.get("mat", "M_SignBand")))
            if it.get("anchor") and lod == 0 and counter is not None:
                counter[0] += 1
                b.anchor("anchor_sign_%02d" % counter[0], f.P(0.5 * (it["u0"] + it["u1"]), 0.5 * (it["v0"] + it["v1"]), -0.14), f.N)
        elif k == "iron":
            iron_balcony(b, f, it, sp, detail)
        elif k == "bay":
            bi.cumba(b, f, it["uc"], it["w"], it["proj"], it["v"], it["h"], wall, trim, rng, detail, 0.55, roof=False)
        elif k == "balust":
            balustrade(b, f, it, sp, detail)
        elif k == "canopy":
            canopy(b, f, it, sp, lod)
        elif k == "text":
            if detail:
                bd = it.get("board", 0.1)
                rbox(b, f, it["u0"] - 0.4, it["u1"] + 0.4, it["v0"] - 0.25, it["v1"] + 0.25, -bd, 0.0, "M_Metal_Dark")
                letters(b, f, it, -bd - 0.015, "M_Neon_Letters_Gold" if it["text"][0] == "H" else "M_Neon_Letters_Warm")
            else:
                rbox(b, f, it["u0"], it["u1"], it["v0"], it["v1"], -0.06, 0.0, "M_Neon_Letters_Warm")
    return ops


def ribbon_glass(b, f, it, o, rng, detail):
    u0, u1, v0, v1, r = o["u0"], o["u1"], o["v0"], o["v1"], o["r"]
    n = max(1, int(round((u1 - u0) / it["mull"])))
    w = (u1 - u0) / n
    for k in range(n):
        a, c = u0 + k * w + 0.02, u0 + (k + 1) * w - 0.02
        t = bb.pick_tile(rng, it["p"], 0.3)
        b.poly([f.P(a, v0, r), f.P(c, v0, r), f.P(c, v1, r), f.P(a, v1, r)], f.N, "M_WindowAtlas", bb.tile_uv(t))
        b.win_total += 1
        if t >= 16:
            b.win_lit += 1
    if detail:
        for k in range(n + 1):
            uu = u0 + k * w
            bar(b, f, uu - 0.03, uu + 0.03, v0, v1, r - 0.07, r, "M_Frame")
        bar(b, f, u0, u1, v0 + 0.64 * (v1 - v0) - 0.025, v0 + 0.64 * (v1 - v0) + 0.025, r - 0.06, r, "M_Frame")
        rbox(b, f, u0, u1, v0 - 0.03, v0 + 0.05, r - 0.08, r, "M_Frame")
        rbox(b, f, u0, u1, v1 - 0.05, v1 + 0.03, r - 0.08, r, "M_Frame")


def door_dress(b, f, it, o, sp, detail):
    u0, u1, v0, v1, r = o["u0"], o["u1"], o["v0"], o["v1"], o["r"]
    if not detail:
        return
    if it.get("style") == "premium":
        rbox(b, f, u0, u1, v1 - 0.12, v1, 0.0, r, "M_Lamp_Warm")                         # lit soffit of the recess
        rbox(b, f, u0 + 0.06, u0 + 0.14, 0.9, 1.4, r - 0.06, r, BRASS)
        rbox(b, f, u1 - 0.14, u1 - 0.06, 0.9, 1.4, r - 0.06, r, BRASS)
        um = 0.5 * (u0 + u1)
        rbox(b, f, um - 0.03, um + 0.03, v0, v1, r - 0.05, r, BRASS)
        for k in range(2):                                                                # threshold steps
            rbox(b, f, u0 - 0.1, u1 + 0.1, 0.0, 0.1 * (k + 1), -0.5 + 0.25 * k, 0.0, "M_Stone_Dark")
        rbox(b, f, u0 - 0.2, u0, 0.0, v1 + 0.2, -0.12, 0.0, sp["trim"])
        rbox(b, f, u1, u1 + 0.2, 0.0, v1 + 0.2, -0.12, 0.0, sp["trim"])
        rbox(b, f, u0 - 0.2, u1 + 0.2, v1 + 0.1, v1 + 0.3, -0.2, 0.0, sp["trim"])
    else:
        idt.door_panels(b, f, o, sp["trim"])
        rbox(b, f, u0 - 0.14, u1 + 0.14, v1, v1 + 0.14, -0.4, 0.05, sp["trim"])
        for k in range(2):
            rbox(b, f, u0 - 0.1, u1 + 0.1, 0.0, 0.14 * (k + 1), -0.3 + 0.14 * k, 0.0, "M_Concrete_Smooth")
        idt.lantern(b, f, u1 + 0.2, 1.8, "M_Metal_Painted")


# ----------------------------------------------------------------------------- arched openings (landmark)
def _ell(um, hw, spring, rise, n, k):
    a = math.pi * (1.0 - k / float(n))
    return um + hw * math.cos(a), spring + rise * math.sin(a)


def arch_head(b, f, u0, u1, crown, r, wmat, ringmat, lod, ring=0.32, proud=0.14, jamb=None, brass=False, key=True, rise=None, vault=True, inner=True, nseg=5):
    """Arched head over a rectangular opening that is cut up to `crown`: spandrels fill the corners (flush with the wall), a voussoir ring stands
    proud of it, a barrel vault lines the reveal to depth r, a keystone sits at the crown; jamb = bottom of the pilaster strips beside the opening."""
    hw = 0.5 * (u1 - u0)
    um = 0.5 * (u0 + u1)
    rise = hw if rise is None else rise
    spring = crown - rise
    n = nseg if lod == 0 else 4
    P = f.P
    pts = [_ell(um, hw, spring, rise, n, k) for k in range(n + 1)]
    for k in range(n):                                              # spandrels: vertical strips between the arc and the crown line
        a, c = pts[k], pts[k + 1]
        b.poly([P(a[0], a[1], 0.0), P(c[0], c[1], 0.0), P(c[0], crown, 0.0), P(a[0], crown, 0.0)], f.N, wmat)
    if lod != 0:
        return
    if r > 0.0 and vault:                                           # barrel vault of the reveal
        for k in range(n):
            a, c = pts[k], pts[k + 1]
            mu, mv = 0.5 * (a[0] + c[0]), 0.5 * (a[1] + c[1])
            nv = (um - mu, spring - mv)
            ln = math.hypot(*nv) or 1.0
            nw = f.A * (nv[0] / ln) + Z * (nv[1] / ln)
            b.poly([P(a[0], a[1], 0.0), P(a[0], a[1], r), P(c[0], c[1], r), P(c[0], c[1], 0.0)], nw, wmat)
    outer = [_ell(um, hw + ring, spring, rise + ring, n, k) for k in range(n + 1)]
    for k in range(n):                                              # voussoir ring: front, outer edge, inner edge
        a, c, oa, oc = pts[k], pts[k + 1], outer[k], outer[k + 1]
        b.poly([P(a[0], a[1], -proud), P(c[0], c[1], -proud), P(oc[0], oc[1], -proud), P(oa[0], oa[1], -proud)], f.N, ringmat)
        mu, mv = 0.5 * (oa[0] + oc[0]), 0.5 * (oa[1] + oc[1])
        nv = (mu - um, mv - spring)
        ln = math.hypot(*nv) or 1.0
        nw = f.A * (nv[0] / ln) + Z * (nv[1] / ln)
        b.poly([P(oa[0], oa[1], 0.0), P(oc[0], oc[1], 0.0), P(oc[0], oc[1], -proud), P(oa[0], oa[1], -proud)], nw, ringmat)
        if inner:
            b.poly([P(a[0], a[1], -proud), P(c[0], c[1], -proud), P(c[0], c[1], 0.0), P(a[0], a[1], 0.0)], -nw, ringmat)
        if brass:                                                   # thin brass moulding on the inner edge of the ring
            ia, ic = _ell(um, hw + 0.07, spring, rise + 0.07, n, k), _ell(um, hw + 0.07, spring, rise + 0.07, n, k + 1)
            b.poly([P(a[0], a[1], -proud - 0.025), P(c[0], c[1], -proud - 0.025), P(ic[0], ic[1], -proud - 0.025), P(ia[0], ia[1], -proud - 0.025)],
                   f.N, BRASS)
    if jamb is not None:                                            # pilaster strips down the jambs
        for (ja, jb) in ((u0 - ring, u0), (u1, u1 + ring)):
            rbox(b, f, ja, jb, jamb, spring, -proud, 0.0, ringmat)
        if brass:
            bar(b, f, u0, u0 + 0.07, jamb, spring, -proud - 0.025, -proud, BRASS)
            bar(b, f, u1 - 0.07, u1, jamb, spring, -proud - 0.025, -proud, BRASS)
    if key:
        rbox(b, f, um - 0.17, um + 0.17, crown - 0.04, crown + ring + 0.32, -proud - 0.08, 0.0, ringmat)


def arch_window(b, f, o, it, sp, lod):
    """Arched window: head, sill, sash bars with a fanlight and a transom (opening and reveal come from the wall ops)."""
    u0, u1, v0, v1, r = o["u0"], o["u1"], o["v0"], o["v1"], o["r"]
    trim = sp["trim"]
    arch_head(b, f, u0, u1, v1, r, sp["wall"], trim, lod, ring=0.26, proud=0.12, jamb=(v0 - 0.02) if it.get("jamb") else None, key=True, inner=False, nseg=4)
    if lod != 0:
        return
    hw = 0.5 * (u1 - u0)
    um = 0.5 * (u0 + u1)
    spring = v1 - hw
    P = f.P
    bar(b, f, um - 0.025, um + 0.025, v0, v1 - 0.02, r - 0.06, r, trim)
    bar(b, f, u0, u1, spring - 0.03, spring + 0.03, r - 0.06, r, trim)
    bar(b, f, u0, u1, v0 + 0.55 * (spring - v0) - 0.025, v0 + 0.55 * (spring - v0) + 0.025, r - 0.05, r, trim)
    for a in (math.pi * 0.25, math.pi * 0.75):                      # radial fanlight bars
        du, dv = math.cos(a), math.sin(a)
        w = 0.022
        b.poly([P(um - w * dv, spring + w * du, r), P(um + w * dv, spring - w * du, r), P(um + hw * du + w * dv, spring + hw * dv - w * du, r),
                P(um + hw * du - w * dv, spring + hw * dv + w * du, r)], f.N, trim)
    rbox(b, f, u0 - 0.16, u1 + 0.16, v0 - 0.12, v0 + 0.02, -0.18, 0.0, trim)                  # sill


def arch_door(b, f, it, o, sp, lod):
    u0, u1, v0, v1, r = o["u0"], o["u1"], o["v0"], o["v1"], o["r"]
    arch_head(b, f, u0, u1, v1, r, sp["base"], sp["trim"], lod, ring=0.36, proud=0.16, jamb=0.0, brass=True)
    if lod != 0:
        return
    um = 0.5 * (u0 + u1)
    hw = 0.5 * (u1 - u0)
    spring = v1 - hw
    rbox(b, f, u0 + 0.06, u0 + 0.14, 0.9, 1.4, r - 0.06, r, BRASS)
    rbox(b, f, u1 - 0.14, u1 - 0.06, 0.9, 1.4, r - 0.06, r, BRASS)
    bar(b, f, um - 0.03, um + 0.03, v0, spring, r - 0.05, r, BRASS)
    bar(b, f, u0, u1, spring - 0.03, spring + 0.03, r - 0.05, r, BRASS)
    rbox(b, f, u0, u1, spring + 0.0, spring + 0.1, 0.0, r, "M_Lamp_Warm")                    # lit soffit above the doors
    for k in range(3):                                                                        # threshold steps
        rbox(b, f, u0 - 0.1, u1 + 0.1, 0.0, 0.1 * (k + 1), -0.6 + 0.3 * k, 0.0, "M_Stone_Dark")


def shop_dress_city(b, f, it, sp, lod):
    u0, u1 = it["u0"], it["u1"]
    detail = lod == 0
    style = it.get("style", "shop")
    if style in ("boutique", "lobby"):
        if detail:
            rbox(b, f, u0 - 0.12, u0, 0.0, it["v1"] + 0.12, -0.14, 0.0, BRASS)
            rbox(b, f, u1, u1 + 0.12, 0.0, it["v1"] + 0.12, -0.14, 0.0, BRASS)
            rbox(b, f, u0 - 0.12, u1 + 0.12, it["v1"], it["v1"] + 0.12, -0.14, 0.0, BRASS)
        return
    cfg = sp_shop(it["name"])
    v_top = it["v1"] + 0.1 if detail else it["v1"]
    bm.awning(b, f, u0, u1, v_top, 2.45, 1.15, cfg[0])
    if detail:
        rbox(b, f, u0 - 0.12, u0, 0.0, it["v1"] + 0.12, -0.12, 0.0, sp["trim"])
        rbox(b, f, u1, u1 + 0.12, 0.0, it["v1"] + 0.12, -0.12, 0.0, sp["trim"])
        idt.awning_arms(b, f, [u0 + 0.2, u1 - 0.25], 2.45, 1.15, "M_Metal_Painted")


def balustrade(b, f, it, sp, detail):
    u0, u1, v0, h = it["u0"], it["u1"], it["v0"], it["h"]
    trim = sp["trim"]
    if not detail:
        rbox(b, f, u0, u1, v0, v0 + h, -0.14, 0.0, trim)
        return
    rbox(b, f, u0 - 0.1, u1 + 0.1, v0, v0 + 0.12, -0.2, 0.0, trim)
    rbox(b, f, u0 - 0.1, u1 + 0.1, v0 + h - 0.1, v0 + h + 0.08, -0.22, 0.0, trim)
    n = max(2, int((u1 - u0) / 0.42))
    for k in range(n + 1):
        uc = u0 + 0.05 + k * (u1 - u0 - 0.1) / n
        vprism(b, f, uc, -0.1, v0 + 0.12, 0.07, h - 0.22, 6, trim)


def canopy(b, f, it, sp, lod):
    u0, u1, v, pr, th = it["u0"], it["u1"], it["v"], it["proj"], it["thick"]
    rbox(b, f, u0, u1, v - th, v, -pr, 0.0, sp["trim"], top="M_Concrete_Smooth")
    rbox(b, f, u0, u1, v - th - 0.04, v - th, -pr + 0.1, 0.0, sp["trim"])                       # soffit
    for fr in (0.3, 0.7):                                                                      # two lit strips along the front
        rbox(b, f, u0 + 0.5, u1 - 0.5, v - th - 0.07, v - th - 0.04, -pr * fr - 0.15, -pr * fr + 0.15, "M_Lamp_Warm")
    if lod == 0:
        rbox(b, f, u0 - 0.04, u1 + 0.04, v - th - 0.04, v + 0.18, -pr - 0.06, -pr, BRASS)
        for uc in (u0 + 0.6, u1 - 0.6):
            vprism(b, f, uc, -pr + 0.55, 0.0, 0.2, v - th - 0.04, 8, "M_Stone_Travertine")
        if u1 - u0 > 14.0:
            vprism(b, f, 0.5 * (u0 + u1), -pr + 0.55, 0.0, 0.2, v - th - 0.04, 8, "M_Stone_Travertine")
    else:
        rbox(b, f, u0 - 0.04, u1 + 0.04, v - th, v + 0.18, -pr - 0.06, -pr, BRASS)


# ----------------------------------------------------------------------------- roofs
def roof_flat(b, sp, x0, x1, D, ze, lod, rng, front_balust=False, par=0.9, notch=None, y0=0.0):
    """Roof slab with solid parapets (back and sides, front unless a balustrade item draws it), plant and coping."""
    detail = lod == 0
    wall, trim = sp["wall"], sp["trim"]
    t = 0.2
    b.poly([(x0, y0, ze), (x1, y0, ze), (x1, D, ze), (x0, D, ze)], (0, 0, 1), "M_Roof_Bitumen")
    b.box((x0 - 0.05, D - t, ze), (x1 + 0.05, D + 0.05, ze + par), wall)
    b.box((x0 - 0.05, y0, ze), (x0 + t, D, ze + par), wall)
    b.box((x1 - t, y0, ze), (x1 + 0.05, D, ze + par), wall)
    if not front_balust:
        b.box((x0 - 0.05, y0 - 0.05, ze), (x1 + 0.05, y0 + t, ze + par), wall)
        b.box((x0 - 0.12, y0 - 0.12, ze + par), (x1 + 0.12, y0 + t + 0.1, ze + par + 0.1), trim)
    if detail:
        b.box((x0 - 0.12, D - t - 0.1, ze + par), (x1 + 0.12, D + 0.12, ze + par + 0.1), trim)
        b.box((x0 - 0.12, y0, ze + par), (x0 + t + 0.1, D, ze + par + 0.1), trim)
        b.box((x1 - t - 0.1, y0, ze + par), (x1 + 0.12, D, ze + par + 0.1), trim)
    W = x1 - x0
    xc = 0.5 * (x0 + x1)
    spots = [(xc - 0.28 * W, 0.42 * D), (xc + 0.27 * W, 0.58 * D), (xc, 0.3 * D), (xc - 0.3 * W, 0.75 * D)]
    for ti in range(sp.get("tanks", 0)):
        x, y = spots[ti % 4]
        bm.water_tank(b, x, y, ze, rng.uniform(0.62, 0.8), rng.uniform(1.1, 1.5), bm.TANK if ti % 2 == 0 else bm.TANK2, detail)
    if sp.get("tanks", 0) or sp.get("stair", True):
        sx = xc + W * 0.18
        if detail:
            bm.stairhead(b, sx, D - 3.4, sx + 3.0, D - 0.9, ze, wall, trim)
        else:
            b.box((sx, D - 3.4, ze), (sx + 3.0, D - 0.9, ze + 2.7), wall)
    if detail:
        for k in range(sp.get("dishes", 0)):
            bm.tilted_dish(b, x0 + W * 0.1 + k * 1.2, D * 0.25, ze + 0.1, 0.32, rng)
        b.box((xc + W * 0.38 - 0.4, D * 0.4, ze), (xc + W * 0.38 + 0.4, D * 0.4 + 0.4, ze + 0.55), bm.ACM)
        for k in range(2):
            b.box((xc - W * 0.1 + k * 0.5, D * 0.8, ze), (xc - W * 0.1 + k * 0.5 + 0.03, D * 0.8 + 0.03, ze + 3.2), "M_Metal_Painted")


def mansard(b, sp, W, D, ze, lod, rng, plan):
    """Mansard attic: steep lower slope, flat zinc top, dormers with lit windows on the front, brick chimneys."""
    md = cp.mansard_dims(sp)
    h, ins = md["h"], md["inset"]
    detail = lod == 0
    x0, x1 = -W / 2, W / 2
    e = 0.12
    # rings: eave (inset e), top of the steep slope (inset ins)
    R0 = [(x0 + e, 0.0 + e), (x1 - e, 0.0 + e), (x1 - e, D - e), (x0 + e, D - e)]
    R1 = [(x0 + ins, ins), (x1 - ins, ins), (x1 - ins, D - ins), (x0 + ins, D - ins)]
    nrm = [(0, -1, 0.45), (1, 0, 0.45), (0, 1, 0.45), (-1, 0, 0.45)]
    for k in range(4):
        a0, a1 = R0[k], R0[(k + 1) % 4]
        c0, c1 = R1[k], R1[(k + 1) % 4]
        b.poly([(a0[0], a0[1], ze), (a1[0], a1[1], ze), (c1[0], c1[1], ze + h), (c0[0], c0[1], ze + h)], nrm[k], ZINC)
    b.poly([(p[0], p[1], ze + h) for p in R1], (0, 0, 1), "M_Roof_Bitumen")
    if detail:     # lit eave band at the cornice and a ridge strip on the flat top
        for k in range(4):
            a0, a1 = R1[k], R1[(k + 1) % 4]
            b.poly([(a0[0], a0[1], ze + h), (a1[0], a1[1], ze + h), (a1[0], a1[1], ze + h + 0.12), (a0[0], a0[1], ze + h + 0.12)], nrm[k], BRASS)
    # dormers
    yf = 0.55
    for uc in md["dormers"]:
        xw = x0 + uc
        dw = 0.62
        zs, zt = ze + 0.45, ze + 2.15
        if lod == 0:
            tile = bb.pick_tile(rng, 0.55)
            b.poly([(xw - dw, yf, zs), (xw + dw, yf, zs), (xw + dw, yf, zt), (xw - dw, yf, zt)], (0, -1, 0), "M_WindowAtlas", bb.tile_uv(tile))
            for sgn in (-1, 1):
                xs = xw + sgn * dw
                b.poly([(xs, yf, zs), (xs, 1.5, zs), (xs, 1.5, zt), (xs, yf, zt)], (sgn, 0, 0), sp["wall"])
            rz = zt + 0.45
            b.poly([(xw - dw - 0.06, yf - 0.1, zt), (xw, yf - 0.1, rz), (xw, 1.5, rz), (xw - dw - 0.06, 1.5, zt)], (-0.7, -0.1, 0.7), ZINC)
            b.poly([(xw, yf - 0.1, rz), (xw + dw + 0.06, yf - 0.1, zt), (xw + dw + 0.06, 1.5, zt), (xw, 1.5, rz)], (0.7, -0.1, 0.7), ZINC)
            b.poly([(xw - dw - 0.06, yf - 0.1, zt), (xw + dw + 0.06, yf - 0.1, zt), (xw, yf - 0.1, rz)], (0, -1, 0), sp["trim"])
            b.box((xw - dw - 0.1, yf - 0.1, zs - 0.1), (xw + dw + 0.1, yf + 0.0, zs), sp["trim"])
            b.box((xw - 0.02, yf - 0.03, zs), (xw + 0.02, yf, zt), "M_Frame")
        else:
            b.poly([(xw - dw, yf, zs), (xw + dw, yf, zs), (xw + dw, yf, zt), (xw - dw, yf, zt)], (0, -1, 0), "M_WindowAtlas",
                   bb.tile_uv(bb.pick_tile(rng, 0.55)))
    if detail:
        for sx in (-W * 0.3, W * 0.28):
            bi.chimney(b, sx, D * 0.5, ze + h, 1.4)
        for k in range(sp.get("dishes", 0)):
            bm.tilted_dish(b, x0 + W * 0.25, D * 0.3, ze + h + 0.1, 0.32, rng)


# ----------------------------------------------------------------------------- the families
def side_ops(sp, f, span, zlist, fh, du=0.0, dv=0.0, ground=(1.3, 2.7)):
    out = []
    for (u0, u1, v0, v1) in cp.side_windows(sp, span, zlist, fh, ground):
        out.append((u0 - du, u1 - du, v0 - dv, v1 - dv))
    return out


def flat_band(b, f, u0, u1, v0, v1, z, mat):
    """LOD1 relief: one proud flat quad (two triangles) standing for a sill, band or cornice."""
    b.poly([f.P(u0, v0, z), f.P(u1, v0, z), f.P(u1, v1, z), f.P(u0, v1, z)], f.N, mat)


def side_sills(b, f, ops, trim):
    """LOD1 window sills on a side face: one flat quad per window, the cheapest reveal that still reads at distance."""
    for o in ops:
        if o["kind"] == "win":
            flat_band(b, f, o["u0"] - 0.06, o["u1"] + 0.06, o["v0"] - 0.12, o["v0"] - 0.01, -0.08, trim)


def plain_face(b, f, sp, lod, rng, ops_boxes, gh=0.0, cornice=None, frame=None):
    """Side/back face: wall with plain windows and a trim band under the roof."""
    ops = emit_face(b, f, [], sp, lod, rng, aligned=True, gh=gh, extra_ops=ops_boxes)
    if lod == 0:
        for o in ops:
            if o["kind"] == "win":
                win_lite(b, f, o, sp["trim"])
        if cornice is not None:
            rbox(b, f, -0.05, f.W + 0.05, cornice - 0.3, cornice + 0.1, -0.16, 0.0, sp["trim"])
    else:
        side_sills(b, f, ops, sp["trim"])
        if cornice is not None:
            flat_band(b, f, -0.05, f.W + 0.05, cornice - 0.3, cornice + 0.1, -0.16, sp["trim"])
    if frame is not None:
        side_frame(b, f, sp, frame, lod)


def side_frame(b, f, sp, plan, lod, corners=True):
    """Floor bands and corner columns of a side face, the front's frame. LOD1 uses flat quads: shortcut: no reveal depth at LOD1, budget +15%."""
    trim, zs, ze, W = sp["trim"], plan["zs"], plan["ze"], f.W
    for fl in range(2, sp["F"]):
        v0, v1 = zs[fl] - 0.14, zs[fl] + 0.08
        if lod == 0:
            rbox(b, f, -0.03, W + 0.03, v0, v1, -0.12, 0.0, trim)
        else:
            b.poly([f.P(-0.03, v0, -0.12), f.P(W + 0.03, v0, -0.12), f.P(W + 0.03, v1, -0.12), f.P(-0.03, v1, -0.12)], f.N, trim)
    for uu in ((0.0, W - 0.3) if corners else ()):
        if lod == 0:
            rbox(b, f, uu, uu + 0.3, zs[1], ze - 0.3, -0.1, 0.0, trim)
        else:
            b.poly([f.P(uu, zs[1], -0.1), f.P(uu + 0.3, zs[1], -0.1), f.P(uu + 0.3, ze - 0.3, -0.1), f.P(uu, ze - 0.3, -0.1)], f.N, trim)


def build_city(sp, lod, rng):
    fam = sp["family"]
    plan = cp.PLANS[fam](sp)
    b = bb.Builder()
    detail = lod == 0
    ze = plan["ze"]
    W, D = sp["W"], sp["D"]
    counter = [0]
    if fam in ("tkstone", "tkslab", "nsbelle", "nsshow"):
        faces = box_faces(-W / 2, W / 2, D, 0.0, ze)
        GH = sp["GH"]
        emit_face(b, faces["front"], plan["items"], sp, lod, rng, gh=GH, counter=counter)
        zs = plan["zs"]
        if fam == "nsshow":
            so = side_ops(sp, None, D, [GH], 3.0, ground=None)
            sb = side_ops(sp, None, W, [GH], 3.0, ground=None)
        else:
            so = side_ops(sp, None, D, zs[1:], sp["FH"])
            sb = side_ops(sp, None, W, zs[1:], sp["FH"])
        # showroom: one storey, no floor bands; slab (tkslab) and LOD0 budget: its floor bands are LOD1 only
        fr = None if (fam == "nsshow" or (fam == "tkslab" and lod == 0)) else plan
        plain_face(b, faces["right"], sp, lod, rng, so, 0.9, ze, frame=fr)
        plain_face(b, faces["left"], sp, lod, rng, so, 0.9, ze, frame=fr)
        plain_face(b, faces["back"], sp, lod, rng, sb, 0.9, ze, frame=fr)
        if fam == "tkstone" or fam == "tkslab":
            for u in (0.12, W - 0.21):
                if detail:
                    idt.downpipe(b, faces["front"], u, 0.18, ze - 0.45, "M_Metal_Painted")
        if fam == "tkstone":
            door = [i for i in plan["items"] if i["k"] == "door"][0]
            if lod == 0:
                b.anchor("anchor_blade_01", faces["front"].P(door["u0"] - 0.3, GH + 0.7, -0.3), faces["front"].N)
            roof_flat(b, sp, -W / 2, W / 2, D, ze + 0.18, lod, rng, front_balust=True)
            if detail:
                for sx in (-W * 0.25, W * 0.3)[: sp.get("chim", 0)]:
                    bi.chimney(b, sx, D * 0.6, ze + 0.2, 1.8)
        elif fam == "tkslab":
            roof_flat(b, sp, -W / 2, W / 2, D, ze + 0.2, lod, rng, par=0.9)
            if detail:
                rbox(b, faces["front"], 2.0, W - 2.0, ze + 0.2, ze + 1.4, -0.0, 0.0, "M_Metal_Dark")
        elif fam == "nsbelle":
            door = [i for i in plan["items"] if i["k"] == "door"][0]
            if lod == 0:
                b.anchor("anchor_blade_01", faces["front"].P(door["u1"] + 0.55, GH + 0.5, -0.3), faces["front"].N)
            ro = ze + 0.2
            mansard(b, sp, W, D, ro, lod, rng, plan)
        else:
            roof_flat(b, sp, -W / 2, W / 2, D, ze, lod, rng, par=0.5)
            if detail:
                fr = faces["front"]
                for uu in (1.6, 4.4, W - 4.4, W - 1.6):                       # brass-capped bollards on the kerb side of the forecourt
                    vprism(b, fr, uu, -1.3, 0.0, 0.1, 0.8, 8, "M_Metal_Dark")
                    vprism(b, fr, uu, -1.3, 0.8, 0.11, 0.05, 8, BRASS)
                for k in range(3):                                           # roof plant
                    b.box((-W * 0.3 + k * 2.6, D * 0.4, ze), (-W * 0.3 + k * 2.6 + 1.6, D * 0.4 + 1.2, ze + 0.9), bm.ACM)
                b.box((W * 0.1, D * 0.7, ze), (W * 0.1 + 2.4, D * 0.7 + 2.0, ze + 2.2), sp["wall"])
                b.prism(-W * 0.35, D * 0.8, ze, 0.04, 3.4, 6, "M_Metal_Painted")
                sf = faces["right"]
                rbox(b, sf, 1.0, 2.1, 0.0, 2.2, -0.12, 0.0, "M_Metal_Dark")                    # service door
                rbox(b, sf, 0.9, 2.2, 2.2, 2.34, -0.2, 0.0, sp["trim"])
    elif fam == "nsdeco":
        build_deco(b, sp, plan, lod, rng, counter)
    elif fam == "nslandmark":
        build_landmark(b, sp, plan, lod, rng, counter)
    elif fam == "tkhotel":
        build_hotel(b, sp, plan, lod, rng, counter)
    import os
    if os.environ.get("CITY_PROFILE") and lod == 0:
        print("PROFILE", sp["variant"], b.total_tris(), sorted(b.tris().items(), key=lambda kv: -kv[1])[:12])
    return b, ze


def build_deco(b, sp, plan, lod, rng, counter):
    W, D, c = sp["W"], sp["D"], sp["chamfer"]
    ze, zs, GH = plan["ze"], plan["zs"], sp["GH"]
    detail = lod == 0
    x1 = W / 2
    Wf = plan["Wf"]
    front = bb.Face((-W / 2, 0, 0), (1, 0, 0), (0, -1, 0), Wf, ze)
    s2 = math.sqrt(0.5)
    cham = bb.Face((x1 - c, 0, 0), (s2, s2, 0), (s2, -s2, 0), plan["cw"], ze)
    right = bb.Face((x1, c, 0), (0, 1, 0), (1, 0, 0), plan["Dr"], ze)
    back = bb.Face((x1, D, 0), (-1, 0, 0), (0, 1, 0), W, ze)
    left = bb.Face((-W / 2, D, 0), (0, -1, 0), (-1, 0, 0), D, ze)
    emit_face(b, front, plan["items"], sp, lod, rng, gh=GH, counter=counter)
    emit_face(b, cham, plan["chamfer_items"], sp, lod, rng, aligned=False, gh=GH, counter=counter)
    emit_face(b, right, plan["right_items"], sp, lod, rng, gh=GH, counter=counter)
    so = side_ops(sp, None, D, zs[1:], sp["FH"])
    sb = side_ops(sp, None, W, zs[1:], sp["FH"])
    fr = plan if lod == 1 else None                       # LOD0 budget (LOD0 tris limit 9500): bands on the Low block only
    plain_face(b, left, sp, lod, rng, so, 0.9, ze, frame=fr)
    plain_face(b, back, sp, lod, rng, sb, 0.9, ze, frame=fr)
    door = [i for i in plan["items"] if i["k"] == "door"][0]
    if lod == 0:
        b.anchor("anchor_blade_01", front.P(door["u0"] - 0.35, GH + 0.7, -0.3), front.N)
    # roof: pentagon slab, parapet along every face (rotation-safe quads), stepped crown over the corner and the middle of the front
    pts = [(-W / 2, 0.0, ze), (x1 - c, 0.0, ze), (x1, c, ze), (x1, D, ze), (-W / 2, D, ze)]
    b.poly(pts, (0, 0, 1), "M_Roof_Bitumen")
    par = 0.7
    for f in (front, cham, right, back, left):
        rbox(b, f, -0.05, f.W + 0.05, ze, ze + par, -0.05, 0.2, sp["wall"])
        if detail:
            rbox(b, f, -0.1, f.W + 0.1, ze + par, ze + par + 0.1, -0.12, 0.28, sp["trim"])
    cw = plan["cw"]
    cx, cy = x1 - c * 0.5 - 1.0, c * 0.5 + 0.9           # a point on the inner side of the chamfer, for the lamp mast
    if detail:
        # stepped corner tower standing on the chamfer face: three setbacks (u half-width, height range, depth into the block)
        for (hw, za, zb, dep, mt) in ((1.9, 0.0, 1.5, 3.0, sp["trim"]), (1.4, 1.5, 2.6, 2.6, sp["wall"]), (0.9, 2.6, 3.5, 2.2, sp["trim"])):
            rbox(b, cham, 0.5 * cw - hw, 0.5 * cw + hw, ze + par + za, ze + par + zb, -0.05, dep, mt)
        mast = cham.P(0.5 * cw, 0.0, 1.6)
        b.prism(mast.x, mast.y, ze + par + 3.5, 0.05, 2.2, 6, BRASS)
        b.prism(mast.x, mast.y, ze + par + 5.5, 0.18, 0.3, 8, "M_Lamp_Warm")
        for k in range(3):
            ux = -W * 0.18 + k * 1.1
            b.box((ux - 0.35, 0.5, ze + par), (ux + 0.35, 1.2, ze + par + 1.6 - 0.45 * abs(k - 1)), sp["trim"])
        for k in range(sp.get("dishes", 0)):
            bm.tilted_dish(b, -W * 0.3 + k * 1.2, D * 0.3, ze + 0.1, 0.32, rng)
        b.box((-W * 0.1, D * 0.55, ze), (-W * 0.1 + 3.0, D * 0.55 + 2.5, ze + 2.4), sp["wall"])
    else:
        rbox(b, cham, 0.5 * cw - 1.9, 0.5 * cw + 1.9, ze + par, ze + par + 3.5, -0.05, 3.0, sp["trim"])


# ----------------------------------------------------------------------------- Nisantasi landmark
def inset_poly(pts, d):
    """Convex counter-clockwise polygon moved inward by d (mitred)."""
    n = len(pts)
    lines = []
    for i in range(n):
        a, c = pts[i], pts[(i + 1) % n]
        dx, dy = c[0] - a[0], c[1] - a[1]
        ln = math.hypot(dx, dy)
        nx, ny = -dy / ln, dx / ln
        lines.append(((a[0] + nx * d, a[1] + ny * d), (dx, dy)))
    out = []
    for i in range(n):
        (p1, d1), (p2, d2) = lines[i - 1], lines[i]
        den = d1[0] * d2[1] - d1[1] * d2[0]
        t = ((p2[0] - p1[0]) * d2[1] - (p2[1] - p1[1]) * d2[0]) / den
        out.append((p1[0] + t * d1[0], p1[1] + t * d1[1]))
    return out


def dormer(b, f, uc, ro, T, lod, rng, sp, dw=0.68, zs_off=0.5, zt_off=2.25):
    """Dormer on a mansard: lit window with a frame and a curved pediment, side cheeks, zinc gable roof. f is the facade face, T the depth of the flat top."""
    tf = 0.6
    df = bb.Face(f.O - f.N * tf, f.A, f.N, f.W, f.H)
    zs, zt = ro + zs_off, ro + zt_off
    tile = bb.pick_tile(rng, 0.55)
    P = df.P
    b.poly([P(uc - dw, zs, 0.0), P(uc + dw, zs, 0.0), P(uc + dw, zt, 0.0), P(uc - dw, zt, 0.0)], df.N, "M_WindowAtlas", bb.tile_uv(tile))
    if lod != 0:
        return
    trim = sp["trim"]
    Tb = T - tf
    for sg in (-1, 1):
        us = uc + sg * dw
        b.poly([P(us, zs, 0.0), P(us, zs, Tb), P(us, zt, Tb), P(us, zt, 0.0)], df.A * -sg, sp["wall"])
        bar(b, df, us - 0.07 if sg < 0 else us, us if sg < 0 else us + 0.07, zs - 0.05, zt + 0.1, -0.1, 0.0, trim)
    rbox(b, df, uc - dw - 0.1, uc + dw + 0.1, zs - 0.12, zs, -0.16, 0.0, trim)
    rbox(b, df, uc - dw - 0.1, uc + dw + 0.1, zt, zt + 0.12, -0.12, 0.0, trim)
    bar(b, df, uc - 0.02, uc + 0.02, zs, zt, -0.02, 0.0, "M_Frame")
    bar(b, df, uc - dw, uc + dw, zs + 0.62 * (zt - zs) - 0.02, zs + 0.62 * (zt - zs) + 0.02, -0.02, 0.0, "M_Frame")
    rz = zt + 0.5
    b.poly([P(uc - dw - 0.08, zt + 0.12, -0.1), P(uc + dw + 0.08, zt + 0.12, -0.1), P(uc, rz, -0.1)], df.N, trim)
    b.poly([P(uc - dw - 0.08, zt + 0.12, -0.1), P(uc, rz, -0.1), P(uc, rz, Tb), P(uc - dw - 0.08, zt + 0.12, Tb)], df.N * -0.0 + df.A * -0.7 + Z * 0.7, ZINC)
    b.poly([P(uc, rz, -0.1), P(uc + dw + 0.08, zt + 0.12, -0.1), P(uc + dw + 0.08, zt + 0.12, Tb), P(uc, rz, Tb)], df.A * 0.7 + Z * 0.7, ZINC)


def mansard_poly(b, sp, pts, faces, dorm, ze, lod, rng):
    """Mansard attic over a convex plan: steep zinc slopes, a flat top, a brass eave line and dormers on the faces listed in dorm
    (face index -> list of u centres)."""
    h, ins = sp.get("mans_h", 3.0), 1.6
    e = 0.14
    ro = ze + 0.24
    R0 = inset_poly(pts, e)
    R1 = inset_poly(pts, ins)
    n = len(pts)
    for k in range(n):
        a0, a1 = R0[k], R0[(k + 1) % n]
        c0, c1 = R1[k], R1[(k + 1) % n]
        dx, dy = pts[(k + 1) % n][0] - pts[k][0], pts[(k + 1) % n][1] - pts[k][1]
        ln = math.hypot(dx, dy)
        nrm = (dy / ln, -dx / ln, 0.45)
        b.poly([(a0[0], a0[1], ro), (a1[0], a1[1], ro), (c1[0], c1[1], ro + h), (c0[0], c0[1], ro + h)], nrm, ZINC)
        if lod == 0:
            b.poly([(c0[0], c0[1], ro + h), (c1[0], c1[1], ro + h), (c1[0], c1[1], ro + h + 0.14), (c0[0], c0[1], ro + h + 0.14)], nrm, BRASS)
    b.poly([(p[0], p[1], ro + h) for p in R1], (0, 0, 1), "M_Roof_Bitumen")
    for fi, us in dorm.items():
        for u in us:
            dormer(b, faces[fi], u, ro, ins, lod, rng, sp)


def build_turret(b, sp, cham, ze, lod, rng):
    """Octagonal drum on the chamfer axis (arched windows with real reveals, corner pilasters, cornice) and a ribbed zinc dome with a lantern."""
    cw = cham.W
    Rd, H = 3.55, 4.9
    ctr = cham.P(0.5 * cw, 0.0, 2.45)                           # drum centre: 3.1 m behind the chamfer plane
    z0 = ze + 0.24
    base = math.atan2(cham.N.y, cham.N.x)
    verts = [(ctr.x + Rd * math.cos(base + math.pi / 8 + k * math.pi / 4), ctr.y + Rd * math.sin(base + math.pi / 8 + k * math.pi / 4)) for k in range(8)]
    faces = []
    for k in range(8):
        a, c = verts[k], verts[(k + 1) % 8]
        dx, dy = c[0] - a[0], c[1] - a[1]
        ln = math.hypot(dx, dy)
        A = Vector((dx / ln, dy / ln, 0.0))
        N = Vector((dy / ln, -dx / ln, 0.0))
        faces.append(bb.Face((a[0], a[1], z0), A, N, ln, H))
    wsp = dict(sp, wall=sp["wall"])
    wh = 3.9
    for fc in faces:
        um = fc.W / 2
        facing = fc.N.x * cham.N.x + fc.N.y * cham.N.y
        items = [dict(k="win", u0=um - 0.55, u1=um + 0.55, v0=0.9, v1=wh, style="sash", head="none", shut=False, p=0.6, arch=True, r=0.34)] if facing > -0.2 else []
        items += [
                 dict(k="band", u0=-0.02, u1=fc.W + 0.02, v0=H - 0.5, v1=H - 0.3, proud=0.18, mat="trim"),
                 dict(k="band", u0=-0.08, u1=fc.W + 0.08, v0=H - 0.14, v1=H, proud=0.42, mat="trim"),
                 dict(k="band", u0=-0.02, u1=fc.W + 0.02, v0=0.0, v1=0.35, proud=0.16, mat="trim")]
        emit_face(b, fc, items, wsp, lod, rng, aligned=False, gh=0.0)
    zt = z0 + H
    if lod == 0:
        for (vx, vy) in verts:
            b.prism(vx, vy, z0, 0.2, H - 0.5, 4, sp["trim"])
            b.prism(vx, vy, z0 + H - 0.5, 0.26, 0.2, 4, sp["trim"])
    # dome: profile (radius, height) from the cornice ring up to the lantern base
    prof = [(Rd + 0.3, 0.0), (Rd + 0.14, 0.16), (3.55, 0.6), (3.35, 1.3), (2.85, 2.1), (2.1, 2.9), (1.3, 3.5), (0.6, 3.85)]
    if lod > 0:
        prof = [prof[0], prof[3], prof[5], prof[7]]
    rings = [[(ctr.x + r * math.cos(base + math.pi / 8 + k * math.pi / 4), ctr.y + r * math.sin(base + math.pi / 8 + k * math.pi / 4), zt + dz)
              for k in range(8)] for (r, dz) in prof]
    for i in range(len(rings) - 1):
        for k in range(8):
            k1 = (k + 1) % 8
            a = base + math.pi / 8 + (k + 0.5) * math.pi / 4
            rr = prof[i + 1][0] - prof[i][0]
            dz = prof[i + 1][1] - prof[i][1]
            nz = -rr / math.hypot(rr, dz)
            nxy = dz / math.hypot(rr, dz)
            b.poly([rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k]], (nxy * math.cos(a), nxy * math.sin(a), nz), ZINC)
    if lod == 99:
        for k in range(8):                                         # gilt ribs along the vertices of the dome
            for i in range(len(rings) - 1):
                p0, p1 = rings[i][k], rings[i + 1][k]
                ox, oy = -math.sin(base + math.pi / 8 + k * math.pi / 4) * 0.045, math.cos(base + math.pi / 8 + k * math.pi / 4) * 0.045
                b.poly([(p0[0] - ox, p0[1] - oy, p0[2] + 0.01), (p0[0] + ox, p0[1] + oy, p0[2] + 0.01), (p1[0] + ox, p1[1] + oy, p1[2] + 0.01),
                        (p1[0] - ox, p1[1] - oy, p1[2] + 0.01)], (math.cos(base + k * math.pi / 4), math.sin(base + k * math.pi / 4), 0.3), BRASS)
        ztop = zt + prof[-1][1]
        b.prism(ctr.x, ctr.y, ztop, 0.46, 0.2, 8, BRASS)
        b.prism(ctr.x, ctr.y, ztop + 0.2, 0.36, 0.75, 8, "M_Lamp_Warm")       # lantern
        b.prism(ctr.x, ctr.y, ztop + 0.95, 0.48, 0.1, 8, BRASS)
        b.prism(ctr.x, ctr.y, ztop + 1.05, 0.2, 0.28, 8, ZINC)
        b.prism(ctr.x, ctr.y, ztop + 1.33, 0.025, 1.3, 6, BRASS)                # finial spire
    else:
        ztop = zt + prof[-1][1]
        b.prism(ctr.x, ctr.y, ztop, 0.36, 1.0, 6, "M_Lamp_Warm")
        b.prism(ctr.x, ctr.y, ztop + 1.0, 0.03, 1.6, 4, BRASS)
    return ctr


def build_landmark(b, sp, plan, lod, rng, counter):
    W, D, c = sp["W"], sp["D"], sp["chamfer"]
    ze, zs, GH = plan["ze"], plan["zs"], sp["GH"]
    detail = lod == 0
    x1 = W / 2
    Wf = plan["Wf"]
    front = bb.Face((-W / 2, 0, 0), (1, 0, 0), (0, -1, 0), Wf, ze)
    s2 = math.sqrt(0.5)
    cham = bb.Face((x1 - c, 0, 0), (s2, s2, 0), (s2, -s2, 0), plan["cw"], ze)
    right = bb.Face((x1, c, 0), (0, 1, 0), (1, 0, 0), plan["Dr"], ze)
    back = bb.Face((x1, D, 0), (-1, 0, 0), (0, 1, 0), W, ze)
    left = bb.Face((-W / 2, D, 0), (0, -1, 0), (-1, 0, 0), D, ze)
    emit_face(b, front, plan["items"], sp, lod, rng, gh=GH, counter=counter)
    emit_face(b, cham, plan["chamfer_items"], sp, lod, rng, aligned=False, gh=GH, counter=counter)
    emit_face(b, right, plan["right_items"], sp, lod, rng, gh=GH, counter=counter)
    so = [(u0, u1, v0, v1) for (u0, u1, v0, v1) in cp.lm_side_windows(sp, D)]
    sb = [(u0, u1, v0, v1) for (u0, u1, v0, v1) in cp.lm_side_windows(sp, W)]
    plain_face(b, left, sp, lod, rng, so, 0.9, ze)
    plain_face(b, back, sp, lod, rng, sb[::4], 0.9, ze)
    pts = [(-W / 2, 0.0), (x1 - c, 0.0), (x1, c), (x1, D), (-W / 2, D)]
    # dormers: window centres of the front, the chamfer and the cross-street face (u of each face)
    def centres(items):
        return [0.5 * (i["u0"] + i["u1"]) for i in items if i["k"] in ("shop", "door")]
    fl_faces = [front, cham, right, back, left]
    dorm = {0: centres(plan["items"]), 1: [0.5 * plan["cw"]], 2: centres(plan["right_items"])}
    mansard_poly(b, sp, pts, fl_faces, dorm, ze, lod, rng)
    build_turret(b, sp, cham, ze, lod, rng)
    if detail:
        for sx, sy in ((-W * 0.3, D * 0.55), (-W * 0.05, D * 0.7)):
            bi.chimney(b, sx, sy, ze + 0.24 + sp.get("mans_h", 3.0), 1.5)


def build_hotel(b, sp, plan, lod, rng, counter):
    W, D, Wt, tx = sp["W"], sp["D"], sp["Wt"], sp["tx"]
    ze, ze_p, GH = plan["ze"], plan["ze_p"], sp["GH"]
    detail = lod == 0
    x0 = -W / 2
    pod = box_faces(x0, W / 2, D, 0.0, ze_p)
    tow = box_faces(x0 + tx, x0 + tx + Wt, D, ze_p, ze - ze_p)
    pod_items = [i for i in plan["items"] if i["k"] == "canopy" or i.get("v0", 0.0) < ze_p - 0.05]
    tow_items = [i for i in plan["items"] if i not in pod_items]
    emit_face(b, pod["front"], pod_items, sp, lod, rng, gh=GH, counter=counter)
    # podium side/back faces
    Fp, FHp = sp["Fp"], sp["FHp"]
    zl = [GH + i * FHp for i in range(Fp - 1)]
    emit_face_plain = lambda f, span, zlist, fh, gh, du=0.0, dv=0.0, ground=(1.3, 3.4): plain_face(
        b, f, sp, lod, rng, side_ops(sp, None, span, zlist, fh, du, dv, ground), gh)
    emit_face_plain(pod["right"], D, zl, FHp, 0.9)
    emit_face_plain(pod["left"], D, zl, FHp, 0.9)
    emit_face_plain(pod["back"], W, zl, FHp, 0.9)
    # tower
    emit_face(b, tow["front"], tow_items, sp, lod, rng, gh=0.0, du=tx, dv=ze_p, counter=counter)
    Ft, FHt = sp["Ft"], sp["FHt"]
    zt = [ze_p + i * FHt for i in range(Ft - 1)]
    for nm, span in (("right", D), ("left", D), ("back", Wt)):
        plain_face(b, tow[nm], sp, lod, rng, side_ops(sp, None, span, zt, FHt, 0.0, ze_p, None), 0.0, ze - ze_p)
    # tower top: parapet, plant room, a lit crown strip
    roof_flat(b, sp, x0 + tx, x0 + tx + Wt, D, ze, lod, rng, par=0.9)
    if detail:
        b.box((x0 + tx + 2.0, D * 0.35, ze), (x0 + tx + Wt - 2.0, D * 0.7, ze + 2.6), sp["wall"])
    # podium roof terrace (two strips beside the tower), parapet, planters
    t = 0.2
    par = 0.9
    for (xa, xb) in ((x0, x0 + tx), (x0 + tx + Wt, W / 2)):
        if xb - xa < 0.5:
            continue
        b.poly([(xa, 0.0, ze_p), (xb, 0.0, ze_p), (xb, D, ze_p), (xa, D, ze_p)], (0, 0, 1), "M_Roof_Bitumen")
    for (xa, xb) in ((x0, x0 + tx), (x0 + tx + Wt, W / 2)):
        b.box((xa - 0.05, -0.05, ze_p), (xb + 0.05, t, ze_p + par), sp["wall"])
        b.box((xa - 0.05, D - t, ze_p), (xb + 0.05, D + 0.05, ze_p + par), sp["wall"])
    b.box((x0 - 0.05, 0, ze_p), (x0 + t, D, ze_p + par), sp["wall"])
    b.box((W / 2 - t, 0, ze_p), (W / 2 + 0.05, D, ze_p + par), sp["wall"])
    if detail:
        for (xa, xb) in ((x0, x0 + tx), (x0 + tx + Wt, W / 2)):
            b.box((xa + 0.8, 2.0, ze_p), (xa + 1.8, 3.0, ze_p + 0.5), "M_Wood_Planks")
    door = [i for i in plan["items"] if i["k"] == "shop"][1]
    if lod == 0:
        b.anchor("anchor_blade_01", pod["front"].P(door["u0"] - 0.45, GH + 0.5, -0.3), pod["front"].N)
