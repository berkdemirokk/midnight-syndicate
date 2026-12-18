"""Kagero (noctra_sable) stops being the shared mid-engine body: it is pushed toward the owner-approved sheet
assets_src/ai_generated/chatgpt/car_design/kagero_design_sheet.png (reference only, never in the game): a track coupe with a
flat louvred bonnet, one wide black mesh mouth with vertical L light blades, a slim vertical gill behind the front wheel,
a full-width C-shaped tail light bar, a GT wing on swan-neck pylons, one rectangular exhaust outlet and heavy 5-spoke rims
with red calipers.

What it edits, on the shipped LOD GLBs in place (like hero_signatures/apply_signatures.py):
  1. The shared mid-engine details leave: the old wing struts, the engine-cover louvre frames, the side intake frames, the
     two round exhaust tips, the old lamp parts. A smooth warp of every non-wheel node (lower roof, flatter nose, wider
     haunches, higher and blunter tail); vertex normals go through the warp's Jacobian, so the paint keeps its smooth
     stored normals (no recomputed normals).
  2. Holes in the paint (side intakes, deck louvre slots) are closed with a paint skin that follows the surrounding
     surface (a morphological closing of the ray-cast height field, 2 mm proud, smooth normals from the skin itself).
  3. New parts cast onto the warped surface: a bonnet vent (dark panel with angled slats), a wide mouth (a skin over the
     old twin intakes plus a diamond mesh) and vertical L light blades, a slim vertical gill, a full-width C light bar
     (plate moved under it), a rectangular exhaust outlet, swan-neck wing pylons, red calipers on the brake nodes (red
     vertex colour in M_BrakeDisc: no new surface). Dark parts join trim (M_Trim / M_Carbon), lamps join
     lights_front / lights_rear, paint skins join body, calipers join brake_*: LOD0 surface count does not grow.
  4. The rim part of every wheel (M_Rim) is replaced by an original 5-spoke wheel built in bmesh with the same radius,
     width and hub position; M_Tire is kept. The wheels exist in the LOD0 file only: the other LODs draw them through
     the wheel batch built from it (car_wheel_batch.gd), so they cannot show the old rim.

ORDER: this edits the GLBs prepare_vehicle.py writes and apply_signatures.py has already edited. A rebuild of the car
(rebuild_vehicles.py / prepare_vehicle.py) drops it: run prepare, then apply_signatures.py noctra_sable, then this, then
`py -3.10 tools/asset_factory.py register` for the changed GLBs. Run the paint gate after (test_car_paint_surface,
tools/car_paint_noise.py).

Run (Blender, headless):
  blender.exe -b --factory-startup -P assets_src/vehicles/hero_reshape/kagero.py -- [--from DIR] [--to DIR] [lod ...]
--from / --to (default: the shipped car folder) let a trial run write elsewhere. A GLB already done carries the glTF
extra "reshape" on its body node and is skipped.
"""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc
from mathutils.kdtree import KDTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
CAR = "noctra_sable"
DARK = (0.025, 0.025, 0.028, 1.0)  ## M_Trim takes its albedo from COLOR_0 (car_materials)
WHITE = (1.0, 1.0, 1.0, 1.0)
RED = (0.62, 0.03, 0.025, 1.0)  ## caliper: M_BrakeDisc is vertex coloured
KEEP = ("wheel_", "brake_", "col_body")  ## nodes the warp never touches

# --- warp strengths, metres: large smooth moves only (a bonnet dip or crowns made lumps in the zebra view)
ROOF_DROP = 0.060    # greenhouse lowered at the roof
NOSE_SQUEEZE = 0.20  # nose top pressed toward the splitter (fraction of height above 0.20)
FRONT_FLARE = 0.040  # front fender widening (fraction of |x|)
REAR_FLARE = 0.050   # rear haunch widening
TAIL_UP = 0.060      # tail deck raised
TAIL_OUT = 0.030     # tail face pushed back (col_body reaches 2.32, the shipped tail is at 2.18)


def ss(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


def displacement(x, y, z):
    ax = abs(x)
    low = 1.0 - ss(0.95, 1.12, z)  # the wing (above z 1.0) rides on its own pylons: only the body below it moves
    dx = dy = dz = 0.0
    cab = ss(-1.30, -1.05, y) * (1.0 - ss(0.95, 1.20, y))
    dz -= ROOF_DROP * ss(0.78, 1.09, z) * cab
    dz -= NOSE_SQUEEZE * ss(-1.60, -2.15, y) * max(z - 0.20, 0.0)
    fw = ss(-0.95, -1.20, y) * (1.0 - ss(-1.95, -2.20, y))
    dx += x * FRONT_FLARE * ss(0.20, 0.80, ax) * fw * ss(0.20, 0.40, z)
    dz += TAIL_UP * ss(1.30, 2.10, y) * ss(0.45, 0.62, z) * low
    dy += TAIL_OUT * ss(1.85, 2.15, y) * ss(0.40, 0.60, z) * low
    rw = ss(0.85, 1.25, y) * (1.0 - ss(1.80, 2.10, y))
    dx += x * REAR_FLARE * ss(0.20, 0.80, ax) * rw * ss(0.20, 0.40, z) * low
    return Vector((dx, dy, dz))


def warp_point(p):
    return p + displacement(p.x, p.y, p.z)


def jacobian(p, h=0.002):
    cols = []
    for k in range(3):
        a, b = p.copy(), p.copy()
        a[k] += h
        b[k] -= h
        cols.append((warp_point(a) - warp_point(b)) / (2 * h))
    return Matrix(((cols[0][0], cols[1][0], cols[2][0]), (cols[0][1], cols[1][1], cols[2][1]), (cols[0][2], cols[1][2], cols[2][2])))


def warp_object(o):
    me = o.data
    cn = [Vector(c.vector) for c in me.corner_normals]
    jt = {v.index: jacobian(v.co).inverted_safe().transposed() for v in me.vertices}
    for v in me.vertices:
        v.co = warp_point(v.co)
    new = []
    for lp, n in zip(me.loops, cn):
        m = jt[lp.vertex_index] @ n
        new.append(m.normalized() if m.length > 1e-9 else n)
    me.update()
    me.normals_split_custom_set(new)
    me.update()


# ---------------------------------------------------------------- casting

PROUD = 0.003
MODES = {  # mode: (origin(a, b), direction, height of a hit along the ray's reverse)
    "top": (lambda a, b: Vector((a, b, 3.0)), Vector((0, 0, -1.0))),
    "front": (lambda a, b: Vector((a, -5.0, b)), Vector((0, 1.0, 0))),
    "rear": (lambda a, b: Vector((a, 5.0, b)), Vector((0, -1.0, 0))),
    "sideR": (lambda a, b: Vector((5.0, a, b)), Vector((-1.0, 0, 0))),  # a = y, b = z
    "sideL": (lambda a, b: Vector((-5.0, a, b)), Vector((1.0, 0, 0))),
}


def union_bvh(objs):
    verts, polys = [], []
    for o in objs:
        base = len(verts)
        mw = o.matrix_world
        verts += [mw @ v.co for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons]
    return BVHTree.FromPolygons(verts, polys)


def cast(bvh, mode, a, b):
    org, d = MODES[mode]
    hit, n, _, _ = bvh.ray_cast(org(a, b), d, 12.0)
    if hit is None:
        return None
    if n.dot(d) > 0:
        n = -n
    return hit, n


def orient(f, outward):
    if f.normal.dot(outward) < 0:
        f.normal_flip()


def grid(bm, bvh, mode, dom, nu, nv, proud=PROUD, max_edge=0.09):
    """A skin over the surface: dom(u, v) in 0..1 gives the (a, b) the ray is cast at."""
    pts = [[cast(bvh, mode, *dom(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
    vs = [[bm.verts.new(c[0] + c[1] * proud) if c else None for c in row] for row in pts]
    for j in range(nv):
        for i in range(nu):
            q = (vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i])
            if None in q or any((q[k].co - q[(k + 1) % 4].co).length > max_edge for k in range(4)):
                continue
            f = bm.faces.new(q)
            orient(f, pts[j][i][1])


def ribbon(bm, bvh, mode, p0, p1, h0, h1, proud=PROUD, max_edge=0.09):
    """A raised bar between two cast paths (same length): top rises from h0 at p0 to h1 at p1, a wall on each long side."""
    cs0 = [cast(bvh, mode, *q) for q in p0]
    cs1 = [cast(bvh, mode, *q) for q in p1]
    prev = None
    for c0, c1 in zip(cs0, cs1):
        if c0 is None or c1 is None:
            prev = None
            continue
        b0, b1 = c0[0] + c0[1] * proud, c1[0] + c1[1] * proud
        t0, t1 = c0[0] + c0[1] * (proud + h0), c1[0] + c1[1] * (proud + h1)
        cur = [bm.verts.new(v) for v in (b0, b1, t0, t1)] + [(c0[1] + c1[1]).normalized(), (b0 - b1).normalized()]
        if prev is not None and (prev[2].co - cur[2].co).length < max_edge:
            for quad, out in (((prev[2], prev[3], cur[3], cur[2]), cur[4]),   # top
                              ((prev[0], prev[2], cur[2], cur[0]), cur[5]),   # wall on the p0 side
                              ((prev[1], prev[3], cur[3], cur[1]), -cur[5])):  # wall on the p1 side
                f = bm.faces.new(quad)
                orient(f, out)
        prev = cur


def strip(bm, bvh, mode, path, width, step=0.008, proud=PROUD, smooth=0):
    """A lamp strip: the (a, b) path cast onto the surface along mode, width across the path.
    smooth > 0: the cast points and normals are averaged over +-smooth samples and the strip is widened in 3D along the
    surface (a width taken in the cast plane tears where the surface leans away from the ray)."""
    pts = [Vector(path[0])]
    for p, q in zip(path, path[1:]):
        p, q = Vector(p), Vector(q)
        k = max(1, int((q - p).length / step))
        pts += [p.lerp(q, (i + 1) / k) for i in range(k)]
    if smooth:
        cs = [cast(bvh, mode, p.x, p.y) for p in pts]
        runs, cur = [], []
        for c in cs:
            if c is None:
                if len(cur) > 1:
                    runs.append(cur)
                cur = []
            else:
                cur.append(c)
        if len(cur) > 1:
            runs.append(cur)
        for run in runs:
            n = len(run)
            P = [sum((run[j][0] for j in range(max(0, i - smooth), min(n, i + smooth + 1))), Vector()) / (min(n, i + smooth + 1) - max(0, i - smooth)) for i in range(n)]
            N = [sum((run[j][1] for j in range(max(0, i - smooth), min(n, i + smooth + 1))), Vector()).normalized() for i in range(n)]
            prev = None
            for i in range(n):
                t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
                side = t.cross(N[i]).normalized() * (width * 0.5)
                cur = (bm.verts.new(P[i] + side + N[i] * proud), bm.verts.new(P[i] - side + N[i] * proud), N[i])
                if prev is not None:
                    f = bm.faces.new((prev[0], prev[1], cur[1], cur[0]))
                    orient(f, cur[2])
                prev = cur
        return
    prev = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        nr = Vector((-t.y, t.x)) * (width * 0.5)
        l, r = cast(bvh, mode, p.x + nr.x, p.y + nr.y), cast(bvh, mode, p.x - nr.x, p.y - nr.y)
        if l is None or r is None or (l[0] - r[0]).length > width * 3.0:
            prev = None
            continue
        cur = (bm.verts.new(l[0] + l[1] * proud), bm.verts.new(r[0] + r[1] * proud), (l[1] + r[1]).normalized())
        if prev is not None and ((prev[0].co - cur[0].co).length > 0.03 or (prev[1].co - cur[1].co).length > 0.03):
            prev = None
        if prev is not None:
            f = bm.faces.new((prev[0], prev[1], cur[1], cur[0]))
            orient(f, cur[2])
        prev = cur


def add_part(target, build, m_name, colour, smooth_normals=None):
    """Builds into a world-space bmesh, appends to target on its existing material slot (apply_signatures does the same).
    smooth_normals: a list of one normal per new loop (in build order) to store as custom normals."""
    bm = bmesh.new()
    build(bm)
    if not bm.faces:
        bm.free()
        return 0
    bm.transform(target.matrix_world.inverted())
    for ca in target.data.color_attributes:
        lay = bm.loops.layers.color.new(ca.name) if ca.domain == "CORNER" else bm.verts.layers.color.new(ca.name)
        for f in bm.faces:
            for lp in f.loops:
                lp[lay] = colour(lp.vert.co) if callable(colour) else colour
    me = target.data
    names = [m.name if m else "" for m in me.materials]
    if m_name not in names:
        me.materials.append(bpy.data.materials.get(m_name) or bpy.data.materials.new(m_name))
        names.append(m_name)
    n_old = len(me.loops)
    for f in bm.faces:
        f.material_index = names.index(m_name)
        f.smooth = smooth_normals is not None
    loop_n = None
    if smooth_normals is not None:
        bm.normal_update()
        loop_n = [lp.vert.normal.copy() if smooth_normals is True else smooth_normals(lp.vert.co) for f in bm.faces for lp in f.loops]
    n = len(bm.faces)
    cn = [Vector(c.vector) for c in me.corner_normals] if smooth_normals is not None else None
    tmp = bpy.data.meshes.new("tmp")
    bm.to_mesh(tmp)
    bm.free()
    bm2 = bmesh.new()
    bm2.from_mesh(me)
    bm2.from_mesh(tmp)
    bm2.to_mesh(me)
    bm2.free()
    bpy.data.meshes.remove(tmp)
    me.update()
    if smooth_normals is not None:
        me.normals_split_custom_set(cn + loop_n)
        me.update()
    return n


# ---------------------------------------------------------------- deleting what the shared body had

def faces_where(obj, pred):
    return [f for f in obj.data.polygons if pred([obj.data.vertices[i].co for i in f.vertices])]


def delete_faces(obj, pred):
    """Deletes the faces whose vertex positions pass pred(list of co); orphan vertices go too."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    kill = [f for f in bm.faces if pred([v.co for v in f.verts])]
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bm.to_mesh(obj.data)
        obj.data.update()
    bm.free()
    return len(kill)


def delete_islands(obj, inside):
    """Deletes connected islands whose bounding box passes inside(min, max); the box must not straddle the mid plane."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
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
        mn = Vector((min(c.co.x for c in comp), min(c.co.y for c in comp), min(c.co.z for c in comp)))
        mx = Vector((max(c.co.x for c in comp), max(c.co.y for c in comp), max(c.co.z for c in comp)))
        if inside(mn, mx):
            kill += comp
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="VERTS")
        bm.to_mesh(obj.data)
        obj.data.update()
    bm.free()
    return len(kill)


# ---------------------------------------------------------------- closing holes in the paint with a skin

STEP = 0.012  # the skin grid step, m: process() coarsens it on the far LODs (triangle budget)


def height_field(bvh, mode, a0, a1, b0, b1):
    """Hit coordinate along the ray (grown toward the viewer) on a regular grid; -1e3 where the ray missed."""
    na, nb = int(round((a1 - a0) / STEP)) + 1, int(round((b1 - b0) / STEP)) + 1
    H = np.full((nb, na), -1e3)
    for j in range(nb):
        for i in range(na):
            c = cast(bvh, mode, a0 + i * STEP, b0 + j * STEP)
            if c:
                H[j, i] = {"top": c[0].z, "front": -c[0].y, "rear": c[0].y, "sideR": c[0].x, "sideL": -c[0].x}[mode]
    return H


def _filter(H, w, fn):
    r = w // 2
    P = np.pad(H, r, mode="edge")
    out = P[r:r + H.shape[0], r:r + H.shape[1]].copy()
    for dj in range(-r, r + 1):
        for di in range(-r, r + 1):
            out = fn(out, P[r + dj:r + dj + H.shape[0], r + di:r + di + H.shape[1]])
    return out


def closing(H, w):
    """Max then min over a window of w metres: slots narrower than w fill up, the convex surface stays where it is."""
    c = max(3, int(round(w / STEP)) // 2 * 2 + 1)
    return _filter(_filter(H, c, np.maximum), c, np.minimum)


def point_of(mode, a, b, h):
    return {"top": Vector((a, b, h)), "front": Vector((a, -h, b)), "rear": Vector((a, h, b)),
            "sideR": Vector((h, a, b)), "sideL": Vector((-h, a, b))}[mode]


def paint_colour_fn(body):
    """The paint shade (the lightest of the nearest vertices: the livery stripes are darker) of the body skin."""
    me = body.data
    col = {}
    lay = me.color_attributes[0]
    for p in me.polygons:
        for li in p.loop_indices:
            col.setdefault(me.loops[li].vertex_index, tuple(lay.data[li].color))
    kd = KDTree(len(me.vertices))
    for v in me.vertices:
        kd.insert(v.co, v.index)
    kd.balance()

    def f(co):
        near = kd.find_n(co, 12)
        return max((col[i] for _, i, _ in near), key=lambda c: c[0] + c[1] + c[2])
    return f


def paint_normals(body):
    """Stored smooth normal of the paint at a point: nearest triangle, barycentric blend of its corner normals."""
    me = body.data
    cn = [Vector(c.vector) for c in me.corner_normals]
    verts = [v.co.copy() for v in me.vertices]
    polys = [list(p.vertices) for p in me.polygons]
    bvh = BVHTree.FromPolygons(verts, polys)

    def at(co):
        loc, _, fi, _ = bvh.find_nearest(co)
        p = me.polygons[fi]
        w = poly_3d_calc([verts[i] for i in p.vertices], loc)
        n = sum((cn[li] * wi for li, wi in zip(p.loop_indices, w)), Vector())
        return n.normalized() if n.length > 1e-9 else Vector((0, 0, 1))
    return at


def _relax(A, free, iters):
    """Jacobi diffusion of A (nb, na, k) over the cells where free is set; the other cells stay fixed."""
    for _ in range(iters):
        P = np.pad(A, ((1, 1), (1, 1), (0, 0)), mode="edge")
        M = 0.25 * (P[:-2, 1:-1] + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:])
        A = np.where(free[..., None], M, A)
    return A


def dilate(M, n):
    for _ in range(n):
        r = M.copy()
        r[1:, :] |= M[:-1, :]
        r[:-1, :] |= M[1:, :]
        r[:, 1:] |= M[:, :-1]
        r[:, :-1] |= M[:, 1:]
        M = r
    return M


def paint_skin(o, bvh, mode, box, window, min_gain=0.04, seed=None, misses=True):
    """Closes the holes of the paint inside box = (a0, a1, b0, b1) with a paint skin that follows the surface around them.
    Heights are relaxed across the hole from its rim, and the stored normals are diffused from the rim's paint normals, so
    the patch shades like the panel around it (a flat patch with its own normals read as a scar)."""
    a0, a1, b0, b1 = box
    H = height_field(bvh, mode, a0, a1, b0, b1)
    C = closing(H, window)
    hole = (C - H > min_gain) & (C > -100) & ((H > -100) | misses)  # a miss inside the box is an open slot, unless the mesh is too coarse to tell
    other = np.zeros_like(hole)
    if seed is not None:  # only the hole component at seed = (a, b): the wheel arch and the window opening are not holes
        i0, j0 = int(round((seed[0] - a0) / STEP)), int(round((seed[1] - b0) / STEP))
        keep = np.zeros_like(hole)
        stack = [(j0, i0)] if hole[j0, i0] else []
        while stack:
            j, i = stack.pop()
            if keep[j, i]:
                continue
            keep[j, i] = True
            for dj, di in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                jj, ii = j + dj, i + di
                if 0 <= jj < hole.shape[0] and 0 <= ii < hole.shape[1] and hole[jj, ii] and not keep[jj, ii]:
                    stack.append((jj, ii))
        other = dilate(hole & ~keep, 1)  # other dips (arch, window opening) stay out of the skin
        hole = keep
    free = dilate(hole, 2) & (C > -100)  # the skin leaves the old rim (its normals curl into the hole) and blends in beyond it
    ring = dilate(hole, 5) & (C > -100) & ~other
    nb, na = H.shape
    C = _relax(np.where(free, C, np.where(H > -100, H, C))[..., None], free, 300)[..., 0]
    at = paint_normals(o["body"])
    N = np.zeros((nb, na, 3))
    for j in range(nb):
        for i in range(na):
            if ring[j, i] and not free[j, i]:
                v = at(point_of(mode, a0 + i * STEP, b0 + j * STEP, C[j, i]))
                N[j, i] = (v.x, v.y, v.z)
    N = _relax(N, free, 300)
    nrm = np.linalg.norm(N, axis=2, keepdims=True)
    N = N / np.where(nrm > 1e-9, nrm, 1.0)
    colour = paint_colour_fn(o["body"])

    def build(bm):
        vs = {}

        def V(i, j):
            if (i, j) not in vs:
                vs[(i, j)] = bm.verts.new(point_of(mode, a0 + i * STEP, b0 + j * STEP, C[j, i] + 0.002))
            return vs[(i, j)]
        out = point_of(mode, 0, 0, 1.0) - point_of(mode, 0, 0, 0.0)
        k = 2  # the skin is meshed at twice the height-field step: it is smooth, and the far LODs have a triangle budget
        for j in range(0, nb - k, k):
            for i in range(0, na - k, k):
                if ring[j, i] and ring[j, i + k] and ring[j + k, i + k] and ring[j + k, i]:
                    f = bm.faces.new((V(i, j), V(i + k, j), V(i + k, j + k), V(i, j + k)))
                    orient(f, out)

    def normal_of(co):
        a, b = {"top": (co.x, co.y)}.get(mode, (co.y, co.z))
        i = int(round((a - a0) / STEP))
        j = int(round((b - b0) / STEP))
        v = N[max(0, min(nb - 1, j)), max(0, min(na - 1, i))]
        return Vector((v[0], v[1], v[2]))
    n_faces = add_part(o["body"], build, "M_Paint", colour, smooth_normals=normal_of)
    return n_faces, int(hole.sum())


# ---------------------------------------------------------------- parts

def mouth_skin(bm, bvh, lod):
    """One wide mouth across the nose: a skin over the twin intakes and the paint between them (cast on a closed height
    field, so it ends in straight edges and does not dive into the old intake holes)."""
    x_max, z0, z1 = 0.74, 0.245, 0.405
    H = height_field(bvh, "front", -x_max - 0.02, x_max + 0.02, z0 - 0.02, z1 + 0.02)
    C = closing(H, 0.25)

    def hgt(x, z):
        fi, fj = (x + x_max + 0.02) / STEP, (z - z0 + 0.02) / STEP
        i0, j0 = int(max(0, min(C.shape[1] - 2, math.floor(fi)))), int(max(0, min(C.shape[0] - 2, math.floor(fj))))
        tx, tz = fi - i0, fj - j0
        return (C[j0, i0] * (1 - tx) * (1 - tz) + C[j0, i0 + 1] * tx * (1 - tz) + C[j0 + 1, i0] * (1 - tx) * tz + C[j0 + 1, i0 + 1] * tx * tz)

    nu, nv = (28, 8) if lod == 0 else (14, 4) if lod == 1 else (8, 2)
    rows = []
    for j in range(nv + 1):
        v = j / nv
        z = z0 + (z1 - z0) * v
        hw = 0.60 + (x_max - 0.60) * v  # angular: narrower at the bottom
        rows.append([bm.verts.new((-hw + 2 * hw * i / nu, -(hgt(-hw + 2 * hw * i / nu, z) + 0.004), z)) for i in range(nu + 1)])
    for j in range(nv):
        for i in range(nu):
            f = bm.faces.new((rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]))
            orient(f, Vector((0, -1, 0)))
    return hgt, x_max, z0, z1


def mouth_mesh(o, bvh, lod, mat, col):
    """The wide black mouth plus (LOD0/1) a diamond lattice of raised bars over it."""
    state = {}

    def build(bm):
        state["hgt"] = mouth_skin(bm, bvh, lod)

    add_part(o["trim"], build, "M_Trim", DARK)
    hgt, x_max, z0, z1 = state["hgt"]
    if lod > 1:
        return

    def surf(x, z):
        return Vector((x, -(hgt(x, z) + 0.004), z))

    def bars(bm):
        pitch = 0.075 if lod == 0 else 0.11
        zs = (z0 + 0.02, z1 - 0.02)
        k = int((2 * (x_max - 0.1)) / pitch)
        for s in (-1, 1):  # two diagonal families
            for n in range(-k, k + 1):
                xa = n * pitch
                pa = [(xa + s * 1.2 * (z - 0.5 * (z0 + z1)), z) for z in zs]
                if any(abs(p[0]) > x_max - 0.12 for p in pa):
                    continue
                for (x0, za), (x1, zb) in zip(pa, pa[1:]):
                    a, b = surf(x0, za), surf(x1, zb)
                    t = (b - a)
                    nrm = Vector((0, -1, 0))
                    w = t.cross(nrm).normalized() * 0.0045
                    h = nrm * 0.006
                    v = [bm.verts.new(p) for p in (a - w, a + w, b + w, b - w, a - w + h, a + w + h, b + w + h, b - w + h)]
                    for q, out in (((4, 5, 6, 7), nrm), ((0, 4, 7, 3), -w), ((1, 2, 6, 5), w)):
                        f = bm.faces.new([v[i] for i in q])
                        orient(f, out)
        # frame: top and bottom edge bars
        for z, hh in ((z0 + 0.004, 0.012), (z1 - 0.004, 0.012)):
            prev = None
            for i in range(0, 41):
                x = -(x_max - 0.1) + 2 * (x_max - 0.1) * i / 40
                a = surf(x, z)
                cur = (bm.verts.new(a), bm.verts.new(a + Vector((0, -hh, 0))))
                if prev:
                    f = bm.faces.new((prev[1], cur[1], cur[0], prev[0]))
                    orient(f, Vector((0, 0, 1 if z > z0 + 0.1 else -1)))
                prev = cur
    if lod == 0:
        add_part(o["trim"], bars, mat, col)


def front_blades(o, bvh):
    """Vertical L light blades on the front corners (replaces the old swept hook): one thin upper sliver on the lamp
    housing, one tall blade down the bumper corner."""
    lf = o.get("lights_front")
    if lf is None or "M_LightFront" not in [m.name for m in lf.data.materials if m]:
        return 0
    n = delete_faces(lf, lambda cs: True)
    for s in (-1.0, 1.0):
        L = [(s * 0.50, 0.640), (s * 0.66, 0.636), (s * 0.755, 0.62), (s * 0.795, 0.585)]  # the brow only: the tall corner blade tore
        add_part(lf, lambda bm: strip(bm, bvh, "front", L, 0.026, proud=0.004, smooth=4), "M_LightFront", WHITE)
    return n


def bonnet_vent(o, bvh, carbon, lod):
    y0, y1 = -1.86, -1.43

    def hw(y):
        return 0.20 + 0.10 * (y - y0) / (y1 - y0)

    def dom(u, v):
        y = y0 + (y1 - y0) * v
        return (-hw(y) + 2 * hw(y) * u, y)

    nu, nv, ns = {0: (14, 12, 12), 1: (8, 7, 7), 2: (6, 4, 0), 3: (4, 3, 0)}[lod]
    add_part(o["trim"], lambda bm: grid(bm, bvh, "top", dom, nu, nv, 0.004), "M_Trim", DARK)
    mat, col = ("M_Carbon", WHITE) if carbon else ("M_Trim", DARK)
    count = {0: 7, 1: 5, 2: 0, 3: 0}[lod]
    for k in range(count):
        yk = y0 + 0.04 + (y1 - y0 - 0.08) * k / max(count - 1, 1)
        w = hw(yk) - 0.02
        xs = [-w + 2 * w * i / ns for i in range(ns + 1)]
        add_part(o["trim"], lambda bm: ribbon(bm, bvh, "top", [(x, yk - 0.010) for x in xs], [(x, yk + 0.010) for x in xs], 0.004, 0.020, 0.004), mat, col)


def flank_gill(o, bvh, carbon, lod):
    """A slim vertical slot in the front flank behind the wheel arch: a dark panel and a thin raised lip each side."""
    y_c, z0, z1, hw_y = -0.84, 0.44, 0.70, 0.022
    for mode in ("sideR", "sideL"):
        nv = (10, 6, 3, 2)[lod]

        def dom(u, v):
            zz = z0 + (z1 - z0) * v
            lean = 0.05 * v  # slightly raked
            return (y_c + lean + hw_y * (2 * u - 1), zz)
        add_part(o["trim"], lambda bm: grid(bm, bvh, mode, dom, 2, nv, 0.004), "M_Trim", DARK)
        if lod < 2:
            mat, col = ("M_Carbon", WHITE) if carbon else ("M_Trim", DARK)
            for sgn in (-1, 1):
                zs = [z0 + (z1 - z0) * i / nv for i in range(nv + 1)]
                add_part(o["trim"], lambda bm: ribbon(bm, bvh, mode, [(y_c + 0.05 * (z - z0) / (z1 - z0) + sgn * hw_y, z) for z in zs],
                                                      [(y_c + 0.05 * (z - z0) / (z1 - z0) + sgn * (hw_y + 0.007), z) for z in zs], 0.005, 0.005, 0.004), mat, col)


def rear_bar(o, bvh, lod):
    """The tail lamps become one full-width C-shaped bar: top line across, rounded C ends hooking down."""
    lr = o["lights_rear"]
    if "M_LightRear" not in [m.name for m in lr.data.materials if m]:
        return None
    zs = [lr.data.vertices[i].co.z for p in lr.data.polygons for i in p.vertices if lr.data.vertices[i].co.y > 1.5]
    zc = sum(zs) / len(zs)
    delete_faces(lr, lambda cs: sum(c.y for c in cs) / len(cs) > 1.5)
    t = 0.036  # half height of the C
    path = [(-0.60, zc - t), (-0.68, zc - t)]
    for k in range(1, 8):  # the C: a half circle on the outside, centre (-0.68, zc)
        a = -math.pi / 2 - math.pi * k / 8.0
        path.append((-0.68 + t * math.cos(a) * 0.9, zc + t * math.sin(a)))
    path += [(-0.68, zc + t), (0.68, zc + t)]
    for k in range(1, 8):
        a = math.pi / 2 - math.pi * k / 8.0
        path.append((0.68 + t * math.cos(a) * 0.9, zc + t * math.sin(a)))
    path += [(0.68, zc - t), (0.60, zc - t)]
    pr = (0.004, 0.005, 0.014)[lod]
    add_part(lr, lambda bm: strip(bm, bvh, "rear", path, 0.030 if lod < 2 else 0.045, proud=pr), "M_LightRear", WHITE)
    add_part(lr, lambda bm: strip(bm, bvh, "rear", [(-0.60, zc + t), (0.60, zc + t)], 0.044, proud=pr), "M_LightRear", WHITE)
    while lr.data.uv_layers:  # no atlas UVs: car_materials draws LED rows by projection
        lr.data.uv_layers.remove(lr.data.uv_layers[0])
    return zc


def move_plate(o, bvh, zc):
    """The number plate goes under the light bar (it sat between the two old lamps)."""
    pl = o.get("plate_rear")
    if pl is None:
        return
    me = pl.data
    zs = [v.co.z for v in me.vertices]
    top = zc - 0.075
    dz = top - max(zs)
    h = cast(bvh, "rear", 0.0, 0.5 * (top + min(zs) + dz))
    ys = [v.co.y for v in me.vertices]
    for v in me.vertices:
        v.co.z += dz
        if h:
            v.co.y += h[0].y + 0.004 - sum(ys) / len(ys)
    me.update()


def exhaust_outlet(o, bvh, carbon, lod):
    """One rectangular central outlet in the diffuser: a dark opening with a thin rim (the round tips are deleted)."""
    mat, col = ("M_Carbon", WHITE) if carbon else ("M_Trim", DARK)
    x0, x1, z0, z1 = -0.19, 0.19, 0.405, 0.51

    def dom(u, v):
        return (x0 + (x1 - x0) * u, z0 + (z1 - z0) * v)
    add_part(o["trim"], lambda bm: grid(bm, bvh, "rear", dom, 4, 2, 0.012), "M_Trim", DARK)
    if lod > 1:
        return
    for zc in (z0, z1):
        xs = [x0 + (x1 - x0) * i / 6 for i in range(7)]
        add_part(o["trim"], lambda bm: ribbon(bm, bvh, "rear", [(x, zc - 0.009) for x in xs], [(x, zc + 0.009) for x in xs], 0.026, 0.026, 0.0), mat, col)
    for xc in (x0, x1):
        zs = [z0 + (z1 - z0) * i / 3 for i in range(4)]
        add_part(o["trim"], lambda bm: ribbon(bm, bvh, "rear", [(xc - 0.009, z) for z in zs], [(xc + 0.009, z) for z in zs], 0.026, 0.026, 0.0), mat, col)


def diffuser(o, bvh, carbon, lod):
    """The shark-tooth diffuser of the shared body becomes a flat dark diffuser panel with straight vertical fins."""
    mat, col = ("M_Carbon", WHITE) if carbon else ("M_Trim", DARK)
    x_max, z0, z1 = 0.70, 0.215, 0.385

    def dom(u, v):
        return (-x_max + 2 * x_max * u, z0 + (z1 - z0) * v)
    add_part(o["trim"], lambda bm: grid(bm, bvh, "rear", dom, (20, 10, 5, 3)[lod], (4, 3, 2, 1)[lod], 0.008, 0.14), "M_Trim", DARK)
    nf = (9, 7, 5, 0)[lod]
    for k in range(nf):
        x = -x_max + 0.07 + (2 * x_max - 0.14) * k / max(nf - 1, 1)
        zs = [z0 + (z1 - z0) * i / 4 for i in range(5)]
        add_part(o["trim"], lambda bm: ribbon(bm, bvh, "rear", [(x - 0.007, z) for z in zs], [(x + 0.007, z) for z in zs], 0.034, 0.034, 0.008, 0.14), mat, col)


def swan_necks(o, bvh, carbon, lod):
    """The wing hangs on two swan-neck pylons that rise from the deck and arch over the wing's front edge."""
    mat, col = ("M_Carbon", WHITE) if carbon else ("M_Trim", DARK)
    seg = (14, 9, 6, 4)[lod]
    for s in (-1.0, 1.0):
        x = s * 0.46
        c = cast(bvh, "top", x, 1.62)
        z0 = c[0].z - 0.02 if c else 0.90
        # side-view path (y, z): out of the deck, up, then over and down onto the wing's top skin
        P = [(1.60, z0), (1.68, z0 + 0.10), (1.80, 1.12), (1.92, 1.225), (2.03, 1.262), (2.10, 1.215)]

        def pt(t):
            n = len(P) - 1
            k = min(int(t * n), n - 1)
            f = t * n - k
            a, b = P[max(k - 1, 0)], P[k]
            c2, d = P[k + 1], P[min(k + 2, n)]
            return tuple(0.5 * ((2 * b[i]) + (-a[i] + c2[i]) * f + (2 * a[i] - 5 * b[i] + 4 * c2[i] - d[i]) * f * f + (-a[i] + 3 * b[i] - 3 * c2[i] + d[i]) * f ** 3) for i in range(2))

        def build(bm):
            pts = [pt(i / seg) for i in range(seg + 1)]
            rings = []
            for i, (y, z) in enumerate(pts):
                a, b = pts[max(i - 1, 0)], pts[min(i + 1, seg)]
                tg = Vector((0, b[0] - a[0], b[1] - a[1])).normalized()
                nrm = Vector((0, -tg.z, tg.y))  # in-plane normal
                taper = 0.050 - 0.016 * i / seg  # half chord along the normal
                hx = 0.021
                cen = Vector((x, y, z))
                rings.append([bm.verts.new(cen + nrm * a_ + Vector((1, 0, 0)) * b_) for a_, b_ in ((taper, -hx), (taper, hx), (-taper, hx), (-taper, -hx))])
            for i in range(seg):
                for k in range(4):
                    q = (rings[i][k], rings[i][(k + 1) % 4], rings[i + 1][(k + 1) % 4], rings[i + 1][k])
                    f = bm.faces.new(q)
                    mid = sum((v.co for v in rings[i] + rings[i + 1]), Vector()) / 8
                    orient(f, sum((v.co for v in q), Vector()) / 4 - mid)
            for r_, out in ((rings[0], Vector((0, 0, -1))), (rings[-1], Vector((0, 0.3, -0.7)))):
                f = bm.faces.new(r_)
                orient(f, out)
        add_part(o["trim"], build, mat, col)


def calipers(o, lod):
    """A red caliper on each brake node: a block straddling the disc, red vertex colour (M_BrakeDisc is vertex coloured)."""
    for nm in ("brake_FL", "brake_FR", "brake_RL", "brake_RR"):
        b = o.get(nm)
        if b is None:
            continue
        sg = 1.0 if b.location.x > 0 else -1.0
        r0, r1 = 0.125, 0.205
        a0, a1 = math.radians(100), math.radians(150)  # above and a little behind the hub

        def build(bm):
            def ring(r, x, n=8):
                return [bm.verts.new((sg * x, r * math.cos(a0 + (a1 - a0) * i / n), r * math.sin(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
            xs = (-0.050, 0.040)
            lo_in, lo_out = ring(r0, xs[0]), ring(r1, xs[0])
            hi_in, hi_out = ring(r0, xs[1]), ring(r1, xs[1])
            n = len(lo_in) - 1
            for i in range(n):
                for quad, hint in (((hi_out[i], hi_out[i + 1], lo_out[i + 1], lo_out[i]), "r"), ((hi_in[i], hi_in[i + 1], hi_out[i + 1], hi_out[i]), "x"),
                                   ((lo_in[i], lo_out[i], lo_out[i + 1], lo_in[i + 1]), "-x"), ((lo_in[i], lo_in[i + 1], hi_in[i + 1], hi_in[i]), "-r")):
                    f = bm.faces.new(quad)
                    c = sum((v.co for v in quad), Vector()) / 4
                    rad = Vector((0, c.y, c.z)).normalized()
                    orient(f, {"r": rad, "x": Vector((sg, 0, 0)), "-x": Vector((-sg, 0, 0)), "-r": -rad}[hint])
            for end, (li, lo, hi_, ho) in ((0, (lo_in[0], lo_out[0], hi_in[0], hi_out[0])), (1, (lo_in[-1], lo_out[-1], hi_in[-1], hi_out[-1]))):
                f = bm.faces.new((li, lo, ho, hi_))
                c = (li.co + lo.co + ho.co + hi_.co) / 4
                tang = Vector((0, -c.z, c.y)).normalized() * (-1 if end == 0 else 1)
                orient(f, tang)
        add_part(b, build, "M_BrakeDisc", RED)


# ---------------------------------------------------------------- wheel

def rim_extent(o):
    """Lip radius, half width and outward sign of the old rim part (or of the whole wheel when there is no M_Rim)."""
    me = o.data
    names = [m.name if m else "" for m in me.materials]
    rim_idx = names.index("M_Rim") if "M_Rim" in names else None
    rs, us = [], []
    for p in me.polygons:
        if rim_idx is not None and p.material_index != rim_idx:
            continue
        for v in p.vertices:
            c = me.vertices[v].co
            rs.append(math.hypot(c.y, c.z))
            us.append(abs(c.x))
    if rim_idx is None:  # LOD2: one dark material; the rim lip sits at 0.82 of the tyre radius, its half width at 0.9
        return 0.82 * max(rs), 0.90 * max(us), None
    return max(rs), max(us), rim_idx


def build_wheel(bm, sg, R_lip, Wh, segs, vcol_main, vcol_dark, nodes_per_spoke, lite=False):
    """The 5-spoke wheel, wheel-local: axis x, outward = sg * x. Material index 0 = rim part."""
    R_in = R_lip - 0.024
    col = bm.loops.layers.color.verify() if False else None
    faces = []

    def V(u, r, th):
        return bm.verts.new((sg * u, r * math.cos(th), r * math.sin(th)))

    def face(vs, hint, colour):
        f = bm.faces.new(vs)
        n = f.normal
        if n.dot(hint) < 0:
            f.normal_flip()
        faces.append((f, colour))

    def revolve(profile, colour):
        """profile: list of (u, r, (nu, nr) outward hint of the segment a->b)."""
        rings = []
        for (u, r, _) in profile:
            rings.append([V(u, r, 2 * math.pi * k / segs) for k in range(segs)])
        for s in range(len(profile) - 1):
            nu, nr = profile[s][2]
            for k in range(segs):
                k2 = (k + 1) % segs
                th = 2 * math.pi * (k + 0.5) / segs
                hint = Vector((sg * nu, nr * math.cos(th), nr * math.sin(th)))
                a, b = rings[s][k], rings[s][k2]
                c, d = rings[s + 1][k2], rings[s + 1][k]
                if (a.co - d.co).length < 1e-7 and (b.co - c.co).length < 1e-7:
                    continue
                try:
                    if (a.co - d.co).length < 1e-7:
                        face((a, b, c), hint, colour)
                    elif (b.co - c.co).length < 1e-7:
                        face((a, b, d), hint, colour)
                    else:
                        face((a, b, c, d), hint, colour)
                except ValueError:
                    pass

    u_hub = 0.58 * Wh
    if lite:  # LOD3 (a 90 triangle wheel): the lip ring and a flat hub; the spokes below are single faces
        revolve([(Wh, R_lip, (1, 0)), (Wh, R_in, (1, 0))], vcol_main)
        revolve([(u_hub + 0.02, 0.0, (1, 0)), (u_hub + 0.02, 0.07, (1, 0))], vcol_dark)
    else:
        # lip, barrel and back flange, the lip's outer edge, then a hub boss with a centre cap
        revolve([(Wh, R_lip, (1, 0)), (Wh, R_in, (1, 0)), (Wh - 0.012, R_in - 0.006, (0.4, -1)), (-Wh + 0.015, R_in - 0.022, (0, -1)),
                 (-Wh, R_in - 0.022 + 0.004, (-1, 0)), (-Wh, R_lip, (-1, 0))], vcol_main)
        revolve([(Wh, R_lip, (0, 1)), (Wh - 0.025, R_lip, (0, 1))], vcol_main)
        revolve([(u_hub + 0.020, 0.0, (1, 0)), (u_hub + 0.020, 0.030, (1, 0)), (u_hub + 0.012, 0.040, (0.6, 0.8)),
                 (u_hub + 0.012, 0.062, (1, 0)), (u_hub, 0.070, (0.6, 0.8)), (u_hub - 0.030, 0.070, (0, 1)),
                 (u_hub - 0.030, 0.0, (-1, 0))], vcol_dark)
    # five spokes: a blade that narrows then flares to the barrel, face dished toward the lip
    r0, r1 = 0.060, R_in - 0.003
    thick = 0.30 * Wh
    for sp in range(5):
        th0 = math.pi / 2 + 2 * math.pi * sp / 5
        st = []
        for i in range(nodes_per_spoke + 1):
            t = i / nodes_per_spoke
            r = r0 + (r1 - r0) * t
            hw = 0.034 - 0.008 * math.sin(math.pi * min(t * 1.6, 1.0) * 0.5) + 0.046 * t ** 2.2  # arc half width at r
            top = u_hub + 0.005 + (0.80 * Wh - u_hub) * t ** 1.4
            hwt = hw * 0.72
            dth, dtt = hw / r, hwt / r
            st.append((V(top, r, th0 - dtt), V(top, r, th0 + dtt), V(top - thick, r, th0 + dth), V(top - thick, r, th0 - dth), th0, top))
        for i in range(nodes_per_spoke):
            a, b = st[i], st[i + 1]
            th = th0
            rad = Vector((0, math.cos(th), math.sin(th)))
            tang = Vector((0, -math.sin(th), math.cos(th)))
            out = Vector((sg, 0, 0))
            face((a[0], a[1], b[1], b[0]), out, vcol_main)
            if lite:
                continue
            face((a[1], a[2], b[2], b[1]), tang + out * 0.5, vcol_main)
            face((a[3], a[0], b[0], b[3]), -tang + out * 0.5, vcol_main)
            face((a[2], a[3], b[3], b[2]), -out, vcol_dark)
        e = st[-1]
        if not lite:
            face((e[0], e[1], e[2], e[3]), rad, vcol_dark)
    return faces


def rebuild_wheel(o, segs, nodes, lite):
    me = o.data
    R_lip, Wh, rim_idx = rim_extent(o)
    sg = 1.0 if o.location.x > 0 else -1.0
    names = [m.name if m else "" for m in me.materials]
    bm = bmesh.new()
    bm.from_mesh(me)
    if rim_idx is not None:
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == rim_idx], context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        m_idx = rim_idx
    else:
        # LOD2/3: the wheel is one dark material. Keep only what is outside the rim part (tyre skin), drop the rest.
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if max(math.hypot(v.co.y, v.co.z) for v in f.verts) < R_lip - 0.004], context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        m_idx = 0
    n0 = len(bm.faces)
    ca = [(c.name, c.domain) for c in me.color_attributes]
    new = build_wheel(bm, sg, R_lip, Wh, segs, 1.0, 0.35, nodes, lite)
    for f, colour in new:
        f.material_index = m_idx
        f.smooth = False
        for name, dom in ca:
            if dom == "CORNER":
                lay = bm.loops.layers.color.get(name)
                for lp in f.loops:
                    lp[lay] = (colour, colour, colour, 1.0)
            else:
                lay = bm.verts.layers.color.get(name)
                for v in f.verts:
                    v[lay] = (colour, colour, colour, 1.0)
    bm.to_mesh(me)
    bm.free()
    me.update()
    return R_lip, Wh, n0


# ---------------------------------------------------------------- main

def strip_shared_details(o, lod):
    """What the shared mid-engine body carries and the sheet does not (all before the warp, in the shipped positions)."""
    trim = o["trim"]
    # the shared side intake and the engine-cover louvre frames stay: a paint skin over the slots (and over the side
    # intake) rendered as a pale stair-stepped patch in the Godot render
    n = delete_islands(trim, lambda mn, mx: abs(mn.x) < 0.2 and abs(mx.x) < 0.2 and mn.y > 2.0 and mn.z > 0.40 and mx.z < 0.58)
    print("[reshape] round exhaust tip verts removed:", n)
    n = delete_islands(trim, lambda mn, mx: mn.y > 1.8 and mx.y < 2.2 and mn.z > 0.2 and mx.z < 0.46 and abs(mn.x) < 0.8 and abs(mx.x) < 0.8)
    print("[reshape] shark-tooth diffuser verts removed:", n)
    if "exhaust" in o:
        n = delete_islands(o["exhaust"], lambda mn, mx: mx.y > 1.7 and mx.z < 0.30 and abs(mn.x) < 0.5 and abs(mx.x) < 0.5)
        print("[reshape] chrome muffler and tail pipe verts removed:", n)  # the pipe ends at y 1.82, z 0.08: it hung under the diffuser
    n = delete_faces(trim, lambda cs: all(0.43 < abs(c.x) < 0.49 and 1.6 < c.y < 2.05 and 0.84 < c.z < 1.14 for c in cs))
    print("[reshape] old wing strut faces removed:", n)


def is_orange(c):
    return c[0] > 0.25 and c[2] < 0.12 and c[0] > 3 * c[2]


def delete_hood_stripes(trim):
    """The bonnet stripes of the shared body are triangulated around the old vent seat and dip there (a pinched dent):
    returns their colour, they are rebuilt as smooth strips on the warped bonnet."""
    bm = bmesh.new()
    bm.from_mesh(trim.data)
    lay = bm.loops.layers.color.active
    if lay is None:
        bm.free()
        return None
    kill, col = [], None
    for f in bm.faces:
        cs = [lp[lay] for lp in f.loops]
        if all(is_orange(c) for c in cs) and all(v.co.y < -1.0 and abs(v.co.x) < 0.21 for v in f.verts):
            kill.append(f)
            col = tuple(cs[0])
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bm.to_mesh(trim.data)
        trim.data.update()
    bm.free()
    print("[reshape] hood stripe faces removed:", len(kill))
    return col


def hood_stripes(o, bvh, col, lod):
    """Two smooth stripes cast on the warped bonnet (x 0.07..0.20, y -2.05..-1.28, 3 mm proud)."""
    nv = (28, 14, 8, 6)[lod]
    for s in (-1.0, 1.0):
        def dom(u, v):
            return (s * (0.07 + 0.13 * u), -2.05 + 0.77 * v)
        add_part(o["trim"], lambda bm: grid(bm, bvh, "top", dom, 2, nv, 0.003), "M_Trim", col, smooth_normals=True)


def process(path_in, path_out, lod, cfg):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path_in)
    o = {ob.name: ob for ob in bpy.data.objects if ob.type == "MESH"}
    if "body" not in o or "trim" not in o:
        print("[reshape] skip lod%d: no body/trim" % lod)
        return
    if o["body"].get("reshape") == 1:
        print("[reshape] skip lod%d: already applied" % lod)
        return
    tris0 = sum(len(ob.data.polygons) for ob in o.values())
    globals()["STEP"] = (0.012, 0.024, 0.048, 0.07)[lod]
    strip_shared_details(o, lod)
    stripe_col = delete_hood_stripes(o["trim"])
    for name, ob in o.items():
        if not name.startswith(KEEP):
            warp_object(ob)
    carbon = "M_Carbon" in [m.name for m in o["trim"].data.materials if m]
    bvh = union_bvh([o["body"]])
    bvh_all = union_bvh([o["body"], o["trim"]])
    n_before = len(o["trim"].data.polygons)
    if stripe_col is not None:
        hood_stripes(o, bvh, stripe_col, lod)
    print("[reshape] front brow strips: old lamp faces", front_blades(o, bvh_all))
    mouth_mesh(o, bvh_all, lod, *(("M_Carbon", WHITE) if carbon else ("M_Trim", DARK)))
    flank_gill(o, bvh, carbon, lod)
    zc = rear_bar(o, bvh_all, lod)
    if zc is not None:
        move_plate(o, bvh_all, zc)
    exhaust_outlet(o, bvh_all, carbon, lod)
    diffuser(o, bvh_all, carbon, lod)
    swan_necks(o, bvh, carbon, lod)
    print("[reshape] lod%d parts: trim faces %d -> %d" % (lod, n_before, len(o["trim"].data.polygons)))
    segs = {0: 48, 1: 22, 2: 12, 3: 8}[lod]
    for wn in ("wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"):
        if wn in o:
            r, w, n0 = rebuild_wheel(o[wn], segs, {0: 8, 1: 3, 2: 2, 3: 1}[lod], lod == 3)
            print("[reshape] %s R_lip %.3f half width %.3f faces now %d" % (wn, r, w, len(o[wn].data.polygons)))
    calipers(o, lod)
    o["body"]["reshape"] = 1
    bpy.ops.object.select_all(action="DESELECT")
    for ob in bpy.data.objects:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=path_out, export_format="GLB", use_selection=True, export_copyright=cfg["copyright"],
        export_materials="EXPORT", export_extras=True, export_apply=False, export_yup=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False,
    )
    print("[reshape] wrote", path_out, "faces", tris0, "->", sum(len(ob.data.polygons) for ob in bpy.data.objects if ob.type == "MESH"))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    src = dst = os.path.join(ROOT, "game", "assets", "vehicles", CAR)
    lods = []
    i = 0
    while i < len(argv):
        if argv[i] == "--from":
            src = argv[i + 1]
            i += 2
        elif argv[i] == "--to":
            dst = argv[i + 1]
            i += 2
        else:
            lods.append(int(argv[i]))
            i += 1
    lods = lods or [0, 1, 2, 3]
    cfg = json.load(open(os.path.join(ROOT, "assets_src", "pipeline", "vehicle_configs", CAR + ".json"), encoding="utf-8"))
    os.makedirs(dst, exist_ok=True)
    for lod in lods:
        name = "%s_lod%d.glb" % (CAR, lod)
        process(os.path.join(src, name), os.path.join(dst, name), lod, cfg)


main()
