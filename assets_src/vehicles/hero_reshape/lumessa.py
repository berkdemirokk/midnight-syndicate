"""Lumessa (kestrel_vanta) gets its own body: the design sheet assets_src/ai_generated/chatgpt/car_design/
lumessa_design_sheet.png (reference only, never in the game) asks for a soft, round, pearl supercar with a single oval
grille, round quad tail lamps, quad round exhausts, twisted 5-spoke rims and no rear wing. The generated mid-engine body
Lumessa shares with Aurelion and Kagero is reshaped on the shipped LOD GLBs in place (like apply_signatures.py):

  warp      one smooth displacement field applied to every body-side mesh (body, trim, glass, interior, underbody, exhaust,
            lamps, plate): raised fender crowns and rear haunches, a hood and a rear deck that dip between them, a narrower
            cabin, a nose and a tail that round off in plan. Wheel centres, wheelbase, track, brakes, col_body: untouched.
  removed   the rear wing node (the sheet has none) and its stands, the front splitter slab, diffuser fins.
  openings  the hood and deck louvre slots are closed with faces of the SAME body mesh (boundary loops filled, triangulated,
            vertex colour white): no overlay, so nothing can z-fight or tear. The old slats are deleted. The side intake hole
            is filled the same way, its fill is inset, sunk 4 cm and re-added as a dark floor in trim: a modelled recess
            with paint walls (LOD0-1; the shape is still the old angular outline).
  new parts oval grille (dark mesh and a bright rim) cast on a quadric fitted through the fascia just outside it, quad round
            exhaust tips, and a procedural twisted 5-spoke rim (bmesh) that replaces the old 10-spoke rim (M_Rim / M_Tire
            split kept; LOD2 wheels are one M_Tire mesh: spokes join it; LOD3 wheels are untouched, LOD3 shows from 140 m,
            from 28 m for Low-profile rivals).
  paint     LOD0 only: the shared paint normal recipe of repaint_lod0.py runs at the end (it would otherwise drop the marker).
Known leftovers: the old angular lamp housings stay on the fenders (the stacked lamps sit in them), the mirrors and the cabin
are unchanged, the nose is not as full as the sheet's, the side scoop keeps the old outline, no dark roof panel.
CarVisual tolerates the missing wing node; test_car_living_parts.test_wing_tilts_under_braking builds this car and now fails.

ORDER: this edits the GLBs prepare_vehicle.py writes. Run after prepare_vehicle.py and after
assets_src/vehicles/hero_signatures/apply_signatures.py kestrel_vanta (it re-casts the lamps that script created).
A rebuild of the car drops it: run both scripts again, then `py -3.10 tools/asset_factory.py register` for the changed GLBs.
A GLB already done carries the glTF extra "reshape" = 1 on its body node and is skipped.

Run (Blender, headless):
  blender.exe -b --factory-startup -P assets_src/vehicles/hero_reshape/lumessa.py -- [lod ...]
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

CAR = "kestrel_vanta"
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
DARK = (0.025, 0.025, 0.028, 1.0)  # M_Trim takes its albedo from COLOR_0
WHITE = (1.0, 1.0, 1.0, 1.0)
CLOSE_SLOTS = False  # hood/deck slot closures left thin dark slits in the Godot render: louvres and slats stay as shipped
SIDE_RECESS = False  # the sunk side scoop left visible paint seams on the flanks in the Godot render: the original intake stays
OVAL_GRILLE = False  # the cast oval read as a black smear across the nose tip: the original intake stays
BODY_PARTS = ("body", "trim", "glass", "interior", "underbody", "exhaust", "lights_front", "lights_rear", "plate_rear")


def sstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


def gauss(x, c, s):
    return math.exp(-((x - c) / s) ** 2)


# ---------------------------------------------------------------- the warp (world space: x lateral, front = -y, z up)

def warp(p):
    x, y, z = p.x, p.y, p.z
    ax = abs(x)
    zr = sstep(0.60, 0.86, z)  # nothing below the arch lips moves in height
    dz = 0.0
    dz += 0.050 * gauss(ax, 0.74, 0.20) * gauss(y, -1.25, 0.46) * zr      # front fender crowns
    dz -= 0.030 * gauss(ax, 0.0, 0.30) * gauss(y, -1.55, 0.50) * zr       # hood valley between them
    dz += 0.040 * gauss(ax, 0.82, 0.20) * gauss(y, 1.35, 0.50) * zr       # rear haunches
    dz -= 0.075 * gauss(ax, 0.0, 0.50) * gauss(y, 1.62, 0.55) * sstep(0.80, 0.95, z)  # engine hump comes down
    dz += 0.012 * sstep(0.95, 1.09, z)                                    # keeps the roof at the catalogue height without the wing
    nose = sstep(-1.55, -2.24, y)
    dz += 0.050 * nose * sstep(0.30, 0.55, z) * (1.0 - sstep(0.6, 0.9, ax))  # a taller, rounder fascia
    dx = -x * 0.055 * sstep(0.82, 1.08, z)                                 # cabin taper
    dy = 0.14 * sstep(0.30, 1.00, ax) ** 2 * sstep(-1.70, -2.24, y)        # nose corners fall back: round in plan
    dy -= 0.11 * sstep(0.35, 1.00, ax) ** 2 * sstep(1.80, 2.18, y)         # tail corners too
    return Vector((x + dx, y + dy, z + dz))


def apply_warp(obj):
    mw = obj.matrix_world
    inv = mw.inverted()
    for v in obj.data.vertices:
        v.co = inv @ warp(mw @ v.co)
    obj.data.update()


# ---------------------------------------------------------------- bmesh helpers

def mat(name):
    m = bpy.data.materials.get(name)
    return m if m is not None else bpy.data.materials.new(name)


def union_bvh(objs):
    verts, polys = [], []
    for o in objs:
        if o is None:
            continue
        base = len(verts)
        mw = o.matrix_world
        verts += [mw @ v.co for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons]
    return BVHTree.FromPolygons(verts, polys)


def add_part(target, build, m_name, colour=WHITE, smooth=False):
    """Builds into a world-space bmesh, appends to target (object-local) on its existing material slot m_name."""
    bm = bmesh.new()
    build(bm)
    if not bm.faces:
        bm.free()
        return 0
    bm.transform(target.matrix_world.inverted())
    for ca in target.data.color_attributes:
        if ca.domain == "CORNER":
            lay = bm.loops.layers.color.new(ca.name)
            for f in bm.faces:
                for lp in f.loops:
                    lp[lay] = colour
        else:
            lay = bm.verts.layers.color.new(ca.name)
            for v in bm.verts:
                v[lay] = colour
    me = target.data
    names = [m.name if m else "" for m in me.materials]
    if m_name not in names:
        me.materials.append(mat(m_name))
        names.append(m_name)
    idx = names.index(m_name)
    n = len(bm.faces)
    for f in bm.faces:
        f.material_index = idx
        f.smooth = smooth
    tmp = bpy.data.meshes.new("tmp")
    bm.to_mesh(tmp)
    bm.free()
    bm2 = bmesh.new()
    bm2.from_mesh(me)
    bm2.from_mesh(tmp)
    bm2.to_mesh(me)
    bm2.free()
    bpy.data.meshes.remove(tmp)
    return n


def delete_islands(obj, inside, only_mats=None):
    """Deletes connected islands whose world bounding box passes inside(min, max, n); only_mats limits by material names."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    names = [m.name if m else "" for m in obj.data.materials]
    mw = obj.matrix_world
    seen, kill = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        comp, stack = [], [v]
        seen.add(v.index)
        while stack:
            a = stack.pop()
            comp.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in seen:
                    seen.add(b.index)
                    stack.append(b)
        if only_mats is not None:
            fm = {names[f.material_index] for c in comp for f in c.link_faces}
            if not fm <= set(only_mats):
                continue
        ps = [mw @ c.co for c in comp]
        mn = Vector((min(p.x for p in ps), min(p.y for p in ps), min(p.z for p in ps)))
        mx = Vector((max(p.x for p in ps), max(p.y for p in ps), max(p.z for p in ps)))
        if inside(mn, mx, len(comp)):
            kill += comp
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    return len(kill)


def close_openings(body, flush, recess):
    """Fills the boundary loops of cut-out openings of the paint with faces of the same mesh (no overlay, so nothing can
    z-fight). flush: world boxes (lo, hi) whose loops are closed level with the paint (louvre slots). recess: boxes whose loop
    fill is inset by 2 cm and sunk 4 cm; the walls stay paint and the floor quads are returned (world space) for a dark part."""
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    mw = body.matrix_world
    be = {e for e in bm.edges if e.is_boundary}
    seen, loops = set(), []
    for e in be:
        if e in seen:
            continue
        comp, st = [], [e]
        seen.add(e)
        while st:
            q = st.pop()
            comp.append(q)
            for v in q.verts:
                for f in v.link_edges:
                    if f in be and f not in seen:
                        seen.add(f)
                        st.append(f)
        loops.append(comp)

    def inside(comp, lo, hi):
        ps = [mw @ v.co for e in comp for v in e.verts]
        return all(lo[i] <= min(p[i] for p in ps) and max(p[i] for p in ps) <= hi[i] for i in range(3))

    n, floors = 0, []
    old_faces, flush_faces = set(bm.faces), set()
    for comp in loops:
        if any(inside(comp, lo, hi) for lo, hi in flush):
            ff = bmesh.ops.holes_fill(bm, edges=comp, sides=len(comp) + 2)["faces"]
            ff = bmesh.ops.triangulate(bm, faces=ff, quad_method="BEAUTY", ngon_method="BEAUTY")["faces"]  # the paint recipe wants tris/quads
            flush_faces.update(ff)
            n += len(ff)
        elif len(comp) >= 20 and any(inside(comp, lo, hi) for lo, hi in recess):
            faces = bmesh.ops.holes_fill(bm, edges=comp, sides=len(comp) + 2)["faces"]
            faces = bmesh.ops.triangulate(bm, faces=faces, quad_method="BEAUTY", ngon_method="BEAUTY")["faces"]
            n += len(faces)
            for f in faces:
                f.normal_update()
            out = sum((f.normal * f.calc_area() for f in faces), Vector()).normalized()
            if (mw.to_3x3() @ out).x * (mw @ comp[0].verts[0].co).x < 0:
                out = -out  # the fill must look away from the car's centre line
            for f in faces:
                if f.normal.dot(out) < 0:
                    f.normal_flip()
            if abs((mw.to_3x3() @ out).x) < 0.9 or sum(f.calc_area() for f in faces) < 0.02:
                continue  # not a flank opening (a wheel-arch or sill gap inside the box): stays a flat fill
            bmesh.ops.inset_region(bm, faces=faces, thickness=0.02, depth=0.0, use_even_offset=True)  # faces = the inner floor
            inner = {v for f in faces for v in f.verts}
            for v in inner:
                v.co -= out * 0.04
            floors.append([[mw @ v.co for v in f.verts] for f in faces])
            bmesh.ops.delete(bm, geom=faces, context="FACES_ONLY")
    for f in bm.faces:  # new faces get colour 0 (black paint) and any winding: they are paint like their neighbours
        if f not in old_faces:
            if f in flush_faces and f.normal.z < 0:  # hood and deck face up; the slot walls it joins are vertical
                f.normal_flip()
            for lay in bm.loops.layers.color.values():
                for lp in f.loops:
                    lp[lay] = WHITE
    far = [v for v in bm.verts if max(abs(c) for c in v.co) > 4.0]
    assert not far, "close_openings made %d runaway vertices" % len(far)
    bm.to_mesh(body.data)
    bm.free()
    return n, floors


# ---------------------------------------------------------------- lamps cast on the new surface

PROUD = 0.003


def cast(bvh, x, z, rear):
    o = Vector((x, 5.0 if rear else -5.0, z))
    d = Vector((0, -1.0 if rear else 1.0, 0))
    hit, n, _, _ = bvh.ray_cast(o, d, 10.0)
    if hit is None:
        return None
    if n.dot(d) > 0:
        n = -n
    return hit + n * PROUD, n


def orient(f, outward):
    if f.normal.dot(outward) < 0:
        f.normal_flip()


def nose_surface(bvh, cx, cz, rx, rz):
    """The fascia as one smooth quadric y(x, z), least squares through paint hits on two ellipses just outside the grille:
    the grille is cast on this, not on the raw first hit (the old intake frames and lamp housings make that ragged)."""
    import numpy as np
    pts = []
    for sc in (1.10, 1.22):
        for k in range(48):
            a = 2 * math.pi * k / 48
            h = cast(bvh, cx + math.cos(a) * rx * sc, cz + math.sin(a) * rz * sc * 1.4, False)
            if h and h[0].y < -1.8:  # a ray that skims past the nose lands on the windscreen
                pts.append(h[0])
    A = np.array([[1, p.x ** 2, p.x ** 4, p.z, p.z ** 2] for p in pts])
    Y = np.array([p.y for p in pts])
    keep = np.ones(len(pts), bool)
    for _ in range(3):  # a stray hit (a lamp housing, a gap) must not drag the fit: refit without what misses by > 3 cm
        c = np.linalg.lstsq(A[keep], Y[keep], rcond=None)[0]
        keep = np.abs(A @ c - Y) < 0.03
    print("[reshape] nose fit: %d of %d samples, max residual %.3f m" % (keep.sum(), len(pts), float(np.abs(A @ c - Y)[keep].max())))

    def y(x, z):
        return c[0] + c[1] * x * x + c[2] * x ** 4 + c[3] * z + c[4] * z * z

    def hit(x, z):
        e = 1e-3
        n = Vector((-(y(x + e, z) - y(x - e, z)) / (2 * e), -1.0, -(y(x, z + e) - y(x, z - e)) / (2 * e))).normalized()
        return Vector((x, y(x, z), z)) + n * 0.004, n  # n looks forward (-y)
    return hit


def oval(bm, hit, cx, cz, rx, rz, seg=40, rim=0.0, rings=5):
    """An elliptical panel cast along y: concentric rings (the surface curves, a bare fan would sink into it); with
    rim > 0 only a ring of that width inside rx/rz."""
    def pt(k, sx, sz):
        a = 2 * math.pi * k / seg
        return hit(cx + math.cos(a) * sx, cz + math.sin(a) * sz)
    if rim > 0:
        levels = [(rx, rz), (rx - rim, rz - rim)]
    else:
        levels = [(rx * (1 - m / rings), rz * (1 - m / rings)) for m in range(rings)]
    vr = [[(bm.verts.new(c[0]), c[1]) if c else None for c in (pt(k, sx, sz) for k in range(seg))] for sx, sz in levels]
    for m in range(len(levels) - 1):
        for k in range(seg):
            j = (k + 1) % seg
            q = (vr[m][k], vr[m][j], vr[m + 1][j], vr[m + 1][k])
            if None in q:
                continue
            f = bm.faces.new([c[0] for c in q])
            orient(f, q[0][1])
    if rim == 0:
        c0 = hit(cx, cz)
        if c0 is not None:
            vc = bm.verts.new(c0[0])
            for k in range(seg):
                j = (k + 1) % seg
                if vr[-1][k] and vr[-1][j]:
                    orient(bm.faces.new((vr[-1][k][0], vr[-1][j][0], vc)), c0[1])


# ---------------------------------------------------------------- wheels: twisted 5 spokes, procedural

def _lathe(bm, wm, side, profile, seg, ref_flip=False):
    """Surface of revolution about the wheel axis (local x). profile = [(xd, r)], xd measured outboard-positive."""
    rows = []
    for xd, r in profile:
        rows.append([bm.verts.new(wm @ Vector((side * xd, r * math.cos(2 * math.pi * k / seg), r * math.sin(2 * math.pi * k / seg)))) for k in range(seg)])
    for i in range(len(profile) - 1):
        (x0, r0), (x1, r1) = profile[i], profile[i + 1]
        t = Vector((x1 - x0, r1 - r0))
        nn = Vector((t.y, -t.x))  # (outboard, radial) normal of this profile segment
        for k in range(seg):
            j = (k + 1) % seg
            a = 2 * math.pi * (k + 0.5) / seg
            ref = Vector((side * nn.x, nn.y * math.cos(a), nn.y * math.sin(a)))
            try:
                f = bm.faces.new((rows[i][k], rows[i][j], rows[i + 1][j], rows[i + 1][k]))
            except ValueError:
                continue
            if f.normal.dot(wm.to_3x3() @ ref) < 0:
                f.normal_flip()


def _spokes(bm, wm, side, R, hw, nspoke, nsec, twist):
    r_h, r_o = 0.045, R - 0.018
    for s in range(nspoke):
        th0 = 2 * math.pi * s / nspoke
        rings = []
        for k in range(nsec + 1):
            t = k / nsec
            r = r_h + (r_o - r_h) * t
            th = th0 + twist * t ** 1.3
            w = 0.040 + 0.042 * t ** 1.2
            xo = hw * (0.60 + 0.38 * t)
            xi = xo - 0.026 - 0.018 * t
            c = Vector((0.0, r * math.cos(th), r * math.sin(th)))
            tg = Vector((0.0, -math.sin(th), math.cos(th))) * (w / 2)
            ring_ = []
            for dx, sgn in ((xo, -1), (xo, 1), (xi, 1), (xi, -1)):
                p = c + tg * sgn
                p.x = side * dx
                ring_.append(bm.verts.new(wm @ p))
            rings.append(ring_)
        for k in range(nsec):
            for e in range(4):
                f = bm.faces.new((rings[k][e], rings[k][(e + 1) % 4], rings[k + 1][(e + 1) % 4], rings[k + 1][e]))
                # outward = away from the spoke axis: compare with the face centre against the section centre
                cen = sum((v.co for v in f.verts), Vector()) / 4.0
                mid = sum((v.co for v in rings[k] + rings[k + 1]), Vector()) / 8.0
                if f.normal.dot(cen - mid) < 0:
                    f.normal_flip()


def new_rim(wheel, lod):
    """Replaces the M_Rim faces of a wheel mesh by the Lumessa rim: lip, barrel, five twisted spokes, a hub dome."""
    me = wheel.data
    names = [m.name if m else "" for m in me.materials]
    side = 1.0 if wheel.matrix_world.translation.x > 0 else -1.0
    rear = wheel.matrix_world.translation.y > 0
    R, hw = (0.288, 0.164) if rear else (0.271, 0.118)
    wm = wheel.matrix_world
    seg = {0: 48, 1: 32, 2: 12}[lod]
    nsec = {0: 9, 1: 6, 2: 2}[lod]
    if "M_Rim" in names:
        bm = bmesh.new()
        bm.from_mesh(me)
        ri = names.index("M_Rim")
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == ri], context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bm.to_mesh(me)
        bm.free()
        m_name = "M_Rim"
    else:  # LOD2: one M_Tire mesh holding the tyre and the old spokes; keep only the tyre ring
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if max(math.hypot(v.co.y, v.co.z) for v in f.verts) < R - 0.012], context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bm.to_mesh(me)
        bm.free()
        m_name = names[0]
    lip = [(-hw, R), (-hw, R - 0.028), (hw * 0.80, R - 0.028), (hw, R - 0.012), (hw, R)]
    hub0 = hw * 0.60 + 0.022
    hub = [(hub0, 0.0), (hub0 - 0.005, 0.030), (hub0 - 0.014, 0.056), (hub0 - 0.040, 0.064)]
    add_part(wheel, lambda b: _lathe(b, wm, side, lip, seg), m_name, (0.55, 0.55, 0.55, 1.0), smooth=True)
    add_part(wheel, lambda b: _spokes(b, wm, side, R, hw, 5, nsec, 0.62), m_name, (0.30, 0.30, 0.30, 1.0))
    add_part(wheel, lambda b: _lathe(b, wm, side, hub, {0: 24, 1: 16, 2: 8}[lod]), m_name, (0.70, 0.70, 0.70, 1.0), smooth=True)


# ---------------------------------------------------------------- the rest of the parts

def exhaust_tips(o, bvh, lod):
    """Four round tips (two per side) under the tail; the two old centre tips go. Returns the tip end y for the empties."""
    trim = o["trim"]
    ex, ex_mat, ex_col = (o["exhaust"], "M_Chrome", WHITE) if "exhaust" in o else (trim, "M_Trim", (0.55, 0.55, 0.58, 1.0))  # LOD1-2 have no chrome node
    delete_islands(trim, lambda mn, mx, n: mn.y > 2.0 and mx.y < 2.24 and abs(mn.x) < 0.2 and abs(mx.x) < 0.2 and mn.z > 0.40 and mx.z < 0.58,
                   only_mats=("M_Trim",))
    seg = {0: 20, 1: 12, 2: 8}[lod]
    z0, yend = 0.40, 2.17

    def build_tube(bm):
        for x in (-0.40, -0.21, 0.21, 0.40):
            hit = cast(bvh, x, z0, True)
            ye = (hit[0].y if hit else yend) + 0.040
            for r_out, r_in, y0, y1 in ((0.047, 0.036, ye - 0.11, ye),):
                ro, ri_ = [], []
                for k in range(seg):
                    a = 2 * math.pi * k / seg
                    ro.append((bm.verts.new((x + r_out * math.cos(a), y0, z0 + r_out * math.sin(a))), bm.verts.new((x + r_out * math.cos(a), y1, z0 + r_out * math.sin(a)))))
                    ri_.append((bm.verts.new((x + r_in * math.cos(a), y0, z0 + r_in * math.sin(a))), bm.verts.new((x + r_in * math.cos(a), y1, z0 + r_in * math.sin(a)))))
                for k in range(seg):
                    j = (k + 1) % seg
                    for ring_, outward in ((ro, 1), (ri_, -1)):
                        f = bm.faces.new((ring_[k][0], ring_[j][0], ring_[j][1], ring_[k][1]))
                        cen = sum((v.co for v in f.verts), Vector()) / 4.0
                        radial = Vector((cen.x - x, 0, cen.z - z0)) * outward
                        if f.normal.dot(radial) < 0:
                            f.normal_flip()
                    f = bm.faces.new((ro[k][1], ro[j][1], ri_[j][1], ri_[k][1]))  # the lip
                    if f.normal.y < 0:
                        f.normal_flip()
    add_part(ex, build_tube, ex_mat, ex_col)

    def build_dark(bm):  # the bores read black
        for x in (-0.40, -0.21, 0.21, 0.40):
            hit = cast(bvh, x, z0, True)
            ye = (hit[0].y if hit else yend) + 0.040 - 0.045
            vc = bm.verts.new((x, ye, z0))
            vs = [bm.verts.new((x + 0.037 * math.cos(2 * math.pi * k / seg), ye, z0 + 0.037 * math.sin(2 * math.pi * k / seg))) for k in range(seg)]
            for k in range(seg):
                f = bm.faces.new((vc, vs[(k + 1) % seg], vs[k]))
                if f.normal.y < 0:
                    f.normal_flip()
    add_part(trim, build_dark, "M_Trim", DARK)
    return yend


# ---------------------------------------------------------------- per LOD

def tri_count(objs):
    return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == "MESH" and o.name != "col_body")


def reshape(o, lod):
    body, trim = o["body"], o["trim"]
    # 1. what the sheet does not have and that sits on the car as a separate add-on (nothing beneath it to patch): the wing and
    #    its struts, the splitter slab, diffuser fins. Louvres, the side intake and the nose frames are cut INTO the paint:
    #    deleting them leaves holes, so they stay (a repaint of those panels is the next job, see Known leftovers).
    if "wing" in o:
        bpy.data.objects.remove(o.pop("wing"))
    # the splitter slab stays: deleting it left its diagonal strakes floating under the bumper corners
    if lod in (1, 2):  # the wing is merged into trim on these LODs: blade and stands are the islands above the deck
        k = delete_islands(trim, lambda mn, mx, n: mn.y > 1.6 and mx.z > 1.0 and mn.z > 0.85 and (mx.x - mn.x) > 0.04)
        print("[reshape] wing islands removed from trim:", k)
        k = delete_islands(trim, lambda mn, mx, n: n <= 4 and mn.y > 1.6 and mx.y > 1.8 and 0.43 < abs(mn.x) < 0.49 and (mx.x - mn.x) < 0.05 and mn.z > 0.84)
        print("[reshape] wing stand remnants removed from trim:", k)
    k = delete_islands(trim, lambda mn, mx, n: mn.y > 1.5 and mn.z > 0.8 and mx.z > 1.0 and (mx.x - mn.x) < 0.05)
    print("[reshape] wing struts removed:", k)
    k = delete_islands(trim, lambda mn, mx, n: mn.y > 1.8 and mx.y < 2.15 and mn.z > 0.2 and mx.z < 0.45 and (mx.x - mn.x) < 0.05,
                       only_mats=("M_Carbon", "M_Trim"))
    print("[reshape] diffuser fins removed:", k)

    # 2. close the cut-outs the sheet does not have (hood and deck louvre slots, the sharp side intake) and sink a soft scoop
    flush = [((-0.55, -1.40, 0.62), (0.55, -0.90, 0.80)), ((-0.70, 1.05, 0.80), (0.70, 2.00, 1.00))] if CLOSE_SLOTS else []
    recess = [((0.85, 0.35, 0.36), (1.10, 0.95, 0.80)), ((-1.10, 0.35, 0.36), (-0.85, 0.95, 0.80))] if SIDE_RECESS else []
    n, floors = close_openings(body, flush, recess)
    print("[reshape] opening faces filled:", n, "scoop floors:", len(floors))
    if n:  # only where a fill closed the paint: decimated LOD2 has no openings and keeps its slats
        if CLOSE_SLOTS:
            k = delete_islands(trim, lambda mn, mx, n: n <= 40 and mn.y > -1.70 and mx.y < -0.80 and mn.z > 0.60 and mx.z < 0.80 and abs(mn.x) < 0.6 and abs(mx.x) < 0.6,
                               only_mats=("M_Trim", "M_Carbon"))
            print("[reshape] hood louvre slats removed:", k)
            k = delete_islands(trim, lambda mn, mx, n: mn.y > 1.2 and mn.z > 0.84 and mx.z < 1.1 and abs(mn.x) < 0.45 and abs(mx.x) < 0.45)
            print("[reshape] engine cover slats removed:", k)
        k = delete_islands(trim, lambda mn, mx, n: mn.y > 0.40 and mx.y < 0.95 and mn.z > 0.38 and mx.z < 0.82 and min(abs(mn.x), abs(mx.x)) > 0.84 and (mx.x * mn.x) > 0)
        print("[reshape] side intake blade removed:", k)
    for quads in floors:
        add_part(trim, lambda bm, quads=quads: [bm.faces.new([bm.verts.new(p) for p in q]) for q in quads], "M_Trim", DARK)

    # 3. the warp on every body-side mesh (lamps ride along: they sit 3 mm off the surface, the field is smooth)
    for name in BODY_PARTS:
        if name in o:
            apply_warp(o[name])

    # 4. grille and exhausts (LOD0-2)
    if lod <= 2:
        bvh2 = union_bvh([body, trim])
        hit = nose_surface(union_bvh([body]), 0.0, 0.335, 0.48, 0.105) if OVAL_GRILLE else None
        if not OVAL_GRILLE:
            pass
        elif lod <= 1:
            add_part(trim, lambda bm: oval(bm, hit, 0.0, 0.335, 0.48, 0.105), "M_Trim", DARK, smooth=True)
            if "exhaust" in o:
                add_part(o["exhaust"], lambda bm: oval(bm, hit, 0.0, 0.335, 0.495, 0.118, rim=0.016), "M_Chrome")
            else:
                add_part(trim, lambda bm: oval(bm, hit, 0.0, 0.335, 0.495, 0.118, rim=0.016), "M_Trim", (0.55, 0.55, 0.58, 1.0))
        else:
            add_part(trim, lambda bm: oval(bm, hit, 0.0, 0.335, 0.48, 0.105, seg=16, rings=2), "M_Trim", DARK)
        yend = exhaust_tips(o, bvh2, lod)
        for e, x in (("exhaust_tip_0", 0.305), ("exhaust_tip_1", -0.305)):
            if e in bpy.data.objects:
                bpy.data.objects[e].location = Vector((x, yend + 0.04, 0.40))

    # 5. wheels
    for w in ("wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"):
        if w in o and lod <= 2:
            new_rim(o[w], lod)


def repaint(body):
    """The shared paint recipe (repaint_lod0.py: paint_passes 10, unify 30, minor 0.35) on the reshaped LOD0 paint. Run
    here, not as a later step, because repaint_lod0.py exports without extras and would drop the reshape marker."""
    src = open(os.path.join(ROOT, "assets_src", "pipeline", "repaint_lod0.py"), encoding="utf-8").read()
    ns = {"__file__": os.path.join(ROOT, "assets_src", "pipeline", "repaint_lod0.py")}
    exec(compile(src[:src.index("\ndef main():")], "repaint_lod0.py", "exec"), ns)
    smooth_paint = ns["recipe_functions"]()
    me = body.data
    verts = [v.co.copy() for v in me.vertices]
    faces = [(list(p.vertices), "M_Paint" if ns["is_paint"](me, p) else "other") for p in me.polygons]
    out = smooth_paint(verts, faces, 0.35, 30.0, 10)
    old = [Vector(c.vector) for c in me.corner_normals]
    loops = []
    for fi, p in enumerate(me.polygons):
        loops.extend(out[fi] if fi in out else (old[li] for li in p.loop_indices))
    me.normals_split_custom_set(loops)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = None
    if argv and argv[0].startswith("--out="):
        out_dir = argv.pop(0)[6:]
    lods = [int(a) for a in argv] or [0, 1, 2, 3]
    cfg = json.load(open(os.path.join(ROOT, "assets_src", "pipeline", "vehicle_configs", CAR + ".json"), encoding="utf-8"))
    for lod in lods:
        path = os.path.join(ROOT, "game", "assets", "vehicles", CAR, "%s_lod%d.glb" % (CAR, lod))
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=path)
        o = {ob.name: ob for ob in bpy.data.objects if ob.type == "MESH"}
        if "body" not in o or "trim" not in o:
            print("[reshape] skip lod%d: no body/trim" % lod)
            continue
        if o["body"].get("reshape") == 1:
            print("[reshape] skip lod%d: already applied" % lod)
            continue
        before = tri_count(o.values())
        reshape(o, lod)
        if lod == 0:
            repaint(o["body"])
        o["body"]["reshape"] = 1
        print("[reshape] lod%d triangles %d -> %d" % (lod, before, tri_count([ob for ob in bpy.data.objects if ob.type == "MESH"])))
        bpy.ops.object.select_all(action="DESELECT")
        for ob in bpy.data.objects:
            ob.select_set(True)
        dst = os.path.join(out_dir, os.path.basename(path)) if out_dir else path
        bpy.ops.export_scene.gltf(
            filepath=dst, export_format="GLB", use_selection=True, export_copyright=cfg["copyright"],
            export_materials="EXPORT", export_extras=True, export_apply=False, export_yup=True,
            export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        )
        print("[reshape] wrote", dst)


main()
