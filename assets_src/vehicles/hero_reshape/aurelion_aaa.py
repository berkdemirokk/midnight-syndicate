"""Aurelion (bosfor_yildirim), owner directive 2026-12-12 gate 1: professional mobile-racer quality (CSR2 / CarX garage close-ups).
Last "post" step of vehicle_configs/bosfor_yildirim.json, edits the shipped LOD GLBs in place (like aurelion.py).
Reference (art direction only, never in the game): assets_src/ai_generated/chatgpt/car_design/aurelion_design_sheet.png.

What it does, in order (every LOD; LOD0 richest, LOD1-3 get the same shapes at a lower budget):
  1. paint surface: the paint corner normals are taken from a low-pass filtered copy of the shell (Taubin smoothing of the
     welded vertices with creases, panel gaps and boundaries locked), grouped by the original panels. The clearcoat then
     shows the designed curvature and none of the triangle-level wiggle, on the whole body and not on four patches.
  2. front end per the sheet: the old light blade (a strip cast across the hood) goes; a thin crisp blade follows the nose
     edge between two corner lamp clusters; a real recessed intake mouth under it (hole in the paint, bezel, dark tunnel with
     vanes); the old twin grilles go.
  3. lamps with depth: corner housing (dark bezel ring), inner reflector, LED stack, clear lens; tail lamps get a bezel, a
     recessed reflector, the lit bar and a clear lens.
  4. brakes: vented disc with drilled holes, hat, a modelled caliper (replaces the drum-like old disc).
  5. panel gaps: shallow dark seams (hood, doors, bumper, deck) as thin ribbons cast onto the paint.
  6. glass: the glass node keeps its material (M_Glass: alpha); the interior silhouette (dash hood, seats) is kept visible.
Run (Blender, headless):  blender.exe -b --factory-startup -P assets_src/vehicles/hero_reshape/aurelion_aaa.py -- [lod ...]
A GLB already done carries the glTF extra "aaa" on its body node and is skipped.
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

CAR = "bosfor_yildirim"
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
DARK = (0.025, 0.025, 0.028, 1.0)
WHITE = (1.0, 1.0, 1.0, 1.0)
COS35 = math.cos(math.radians(35.0))
FADE0, FADE1 = float(os.environ.get('AAA_F0', 0.03)), float(os.environ.get('AAA_F1', 0.12))


def sm(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


# ---------------------------------------------------------------- 1. paint surface

def lowpass_paint_normals(ob, radius=0.11, hard_deg=8.0, face_deg=40.0, big=0.0):
    """Paint corner normals by moving least squares: the normal at a paint corner is the plane normal (PCA) of the paint triangles
    within `radius` that lie on the same panel (face normal within face_deg of the corner's original normal), Gaussian weighted by
    distance and area. Independent of how the source tessellated the surface (the vertex-average normal of the coarse faceted shell
    wobbles), so the clearcoat shows the form. Corners of hard vertices (their faces' original corner normals disagree by more
    than hard_deg: panel edges, gaps, bevels) keep the original normal."""
    from mathutils.kdtree import KDTree
    me = ob.data
    n = len(me.vertices)
    co = np.empty(3 * n)
    me.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    names = [m.name if m else "" for m in me.materials]
    pmask = np.array([names[p.material_index].startswith("M_Paint") for p in me.polygons], dtype=bool)
    me.calc_loop_triangles()
    tri_v = np.array([t.vertices[:] for t in me.loop_triangles])
    tri_p = np.array([t.polygon_index for t in me.loop_triangles])
    tri_l = np.array([t.loops[:] for t in me.loop_triangles])
    cn = np.array([c.vector[:] for c in me.corner_normals])
    keep = pmask[tri_p]
    tri_v, tri_l = tri_v[keep], tri_l[keep]
    A, B, C = co[tri_v[:, 0]], co[tri_v[:, 1]], co[tri_v[:, 2]]
    fx = np.cross(B - A, C - A)
    area = 0.5 * np.linalg.norm(fx, axis=1)
    fn = fx / np.maximum(2 * area[:, None], 1e-12)
    ok = area > 1e-9
    cen = (A + B + C) / 3.0
    # sample every triangle at its centroid and at three points towards the corners: area-fair on large triangles
    samp = np.concatenate([cen, (2 * cen + A) / 3, (2 * cen + B) / 3, (2 * cen + C) / 3])
    sarea = np.concatenate([area] * 4) * 0.25
    sfn = np.concatenate([fn] * 4)
    sok = np.concatenate([ok] * 4)
    kd = KDTree(len(samp))
    for i, q in enumerate(samp):
        kd.insert(Vector(q), i)
    kd.balance()
    # corner groups: welded position + original normal (to 0.02)
    key = np.concatenate([np.round(co[tri_v[:, k]] / 1e-4), np.round(cn[tri_l[:, k]] * 50)], axis=1) if False else None
    cache = {}
    new = cn.copy()
    cos_face = math.cos(math.radians(face_deg))
    # hard vertices
    pkey = np.round(co / 1e-4).astype(np.int64)
    _, pid = np.unique(pkey, axis=0, return_inverse=True)
    pid = pid.reshape(-1)
    npid = pid.max() + 1
    ssum = np.zeros((npid, 3))
    for k in range(3):
        np.add.at(ssum, pid[tri_v[:, k]], cn[tri_l[:, k]])
    smean = ssum / np.maximum(np.linalg.norm(ssum, axis=1, keepdims=True), 1e-12)
    hard = np.zeros(npid, dtype=bool)
    for k in range(3):
        d = (cn[tri_l[:, k]] * smean[pid[tri_v[:, k]]]).sum(axis=1)
        np.logical_or.at(hard, pid[tri_v[:, k]], d < math.cos(math.radians(hard_deg)))
    # boundary vertices (open edges: openings, gaps) are hard too
    pt = pid[tri_v]
    ee = np.concatenate([pt[:, [0, 1]], pt[:, [1, 2]], pt[:, [2, 0]]])
    elo, ehi = np.minimum(ee[:, 0], ee[:, 1]), np.maximum(ee[:, 0], ee[:, 1])
    ekey = elo.astype(np.int64) * npid + ehi
    uq, inv, cnt = np.unique(ekey, return_inverse=True, return_counts=True)
    bnd = cnt[inv.reshape(-1)] == 1
    hard[elo[bnd]] = True
    hard[ehi[bnd]] = True
    wp = np.zeros((npid, 3))
    wp[pid] = co
    hv = np.where(hard)[0]
    kh = KDTree(len(hv))
    for i, q in enumerate(hv):
        kh.insert(Vector(wp[q]), i)
    kh.balance()
    done = 0
    for k in range(3):
        for t in range(len(tri_v)):
            v = tri_v[t, k]
            l = tri_l[t, k]
            if hard[pid[v]] or not ok[t]:
                continue
            nr = cn[l]
            ck = (int(pid[v]), int(round(nr[0] * 40)), int(round(nr[1] * 40)), int(round(nr[2] * 40)))
            r = cache.get(ck)
            if r is None:
                p0 = co[v]

                def pca(rad):
                    near = kd.find_range(Vector(p0), rad)
                    idx = np.array([i for _, i, _ in near], dtype=int)
                    dist = np.array([d for _, _, d in near])
                    m = sok[idx] & ((sfn[idx] * nr).sum(axis=1) >= cos_face)
                    idx, dist = idx[m], dist[m]
                    if len(idx) < 6:
                        return None
                    w = np.exp(-(dist / (rad * 0.5)) ** 2) * sarea[idx]
                    P = samp[idx]
                    mu = (P * w[:, None]).sum(axis=0) / w.sum()
                    X = (P - mu) * np.sqrt(w)[:, None]
                    ev, evec = np.linalg.eigh(X.T @ X)
                    # a nearly isotropic neighbourhood (tiny patch) says nothing
                    if ev[1] < 1e-9 or ev[0] > 0.2 * ev[1]:
                        return None
                    q = evec[:, 0]
                    return q if q @ nr >= 0 else -q
                r = pca(radius)
                if r is None:
                    r = nr
                elif big > 0:
                    rb = pca(big)
                    if rb is not None:
                        ang = math.degrees(math.acos(min(1.0, float(r @ rb))))
                        t = min(max((ang - 3.0) / 7.0, 0.0), 1.0)  # a real curvature (small and big radius disagree): keep the small
                        r = rb * (1 - t) + r * t
                        r = r / np.linalg.norm(r)
                dh = kh.find_n(Vector(co[v]), 1)[0][2] if len(hv) else 1.0
                tf = sm(FADE0, FADE1, dh)  # next to a panel edge the designed normals stay
                r = nr * (1 - tf) + r * tf
                r = r / np.linalg.norm(r)
                cache[ck] = r
            new[l] = r
            done += 1
    # door and sill: the source shell itself wobbles by a few mm, which no local fit hides. A low-order surface x = f(y, z) per side
    # is fitted to the flank vertices (outliers rejected) and its analytic normals replace the fitted ones inside the panel.
    flank_poly_normals(me, co, tri_v, tri_l, new, hard, pid, wp_get=lambda: wp, kh=kh, hv=hv)
    me.normals_split_custom_set([Vector(v) for v in new])
    me.update()
    return int(hard.sum()), done


FLANK = (0.78, -0.95, 0.40, 0.27, 0.72)  # |x| min, y min, y max, z min, z max (Blender car space, nose at -y)


def flank_poly_normals(me, co, tri_v, tri_l, new, hard, pid, wp_get, kh, hv, deg=5, feather=0.07):
    xm, y0, y1, z0, z1 = FLANK
    cnt = 0
    for sg in (-1.0, 1.0):
        sel = (sg * co[:, 0] > xm) & (co[:, 1] > y0) & (co[:, 1] < y1) & (co[:, 2] > z0) & (co[:, 2] < z1)
        # only vertices used by paint triangles
        used = np.zeros(len(co), dtype=bool)
        used[np.unique(tri_v)] = True
        sel &= used
        if sel.sum() < 200:
            continue
        Y, Z, X = co[sel, 1], co[sel, 2], co[sel, 0]
        yc, ys, zc, zs = (y0 + y1) / 2, (y1 - y0) / 2, (z0 + z1) / 2, (z1 - z0) / 2

        def basis(y, z):
            u, v = (y - yc) / ys, (z - zc) / zs
            cols, dcu, dcv = [], [], []
            for i in range(deg + 1):
                for j in range(deg + 1 - i):
                    cols.append(u ** i * v ** j)
                    dcu.append(i * u ** (i - 1) * v ** j if i else 0 * u)
                    dcv.append(j * u ** i * v ** (j - 1) if j else 0 * u)
            return np.stack(cols, 1), np.stack(dcu, 1) / ys, np.stack(dcv, 1) / zs
        M, _, _ = basis(Y, Z)
        w = np.ones(len(X))
        for _ in range(4):
            c = np.linalg.lstsq(M * w[:, None], X * w, rcond=None)[0]
            res = np.abs(M @ c - X)
            w = (res < 0.012).astype(float)
            if w.sum() < 100:
                break
        # apply to every paint corner inside the panel
        for k in range(3):
            v = tri_v[:, k]
            ok = sel[v]
            idx = np.where(ok)[0]
            if not len(idx):
                continue
            vv = v[idx]
            _, dy, dz = None, None, None
            Mb, du, dv = basis(co[vv, 1], co[vv, 2])
            fy, fz = du @ c, dv @ c
            nrm = np.stack([sg * np.ones(len(vv)), -sg * fy, -sg * fz], 1)
            nrm /= np.linalg.norm(nrm, axis=1, keepdims=True)
            # feather: distance to the box edge, and to hard vertices
            e = np.minimum.reduce([sg * co[vv, 0] - xm + 0.2, co[vv, 1] - y0, y1 - co[vv, 1], co[vv, 2] - z0, z1 - co[vv, 2]])
            wgt = np.clip(e / feather, 0, 1)
            for t_i, l in enumerate(tri_l[idx, k]):
                p0 = co[vv[t_i]]
                if abs(new[l][0]) < 0.5:
                    continue
                a = wgt[t_i]  # the source's many tiny dents count as hard edges here: the whole panel follows the surface
                r = new[l] * (1 - a) + nrm[t_i] * a
                new[l] = r / np.linalg.norm(r)
                cnt += 1
    print("[aaa] flank polynomial normals on %d corners" % cnt)



def flank_snap(ob, deg=5, feather=0.07, maxmove=0.02):
    """The door and sill of the source shell wobble by a few mm and carry a shallow rectangular dent: reflections show it. The flank
    vertices are pulled onto a smooth surface x = f(y, z) fitted per side (feathered at the panel box edge, nothing moves more than
    maxmove, so silhouettes and gaps stay)."""
    me = ob.data
    n = len(me.vertices)
    co = np.empty(3 * n)
    me.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    xm, y0, y1, z0, z1 = FLANK
    yc, ys, zc, zs = (y0 + y1) / 2, (y1 - y0) / 2, (z0 + z1) / 2, (z1 - z0) / 2

    def basis(y, z):
        u, v = (y - yc) / ys, (z - zc) / zs
        return np.stack([u ** i * v ** j for i in range(deg + 1) for j in range(deg + 1 - i)], 1)
    moved = 0
    for sg in (-1.0, 1.0):
        sel = (sg * co[:, 0] > xm) & (co[:, 1] > y0) & (co[:, 1] < y1) & (co[:, 2] > z0) & (co[:, 2] < z1)
        if sel.sum() < 200:
            continue
        M = basis(co[sel, 1], co[sel, 2])
        X = co[sel, 0]
        w = np.ones(len(X))
        for _ in range(4):
            c = np.linalg.lstsq(M * w[:, None], X * w, rcond=None)[0]
            w = (np.abs(M @ c - X) < 0.012).astype(float)
        f = M @ c
        e = np.minimum.reduce([sg * X - xm + 0.2, co[sel, 1] - y0, y1 - co[sel, 1], co[sel, 2] - z0, z1 - co[sel, 2]])
        a = np.clip(e / feather, 0, 1)
        d = np.clip(f - X, -maxmove, maxmove) * a
        co[np.where(sel)[0], 0] = X + d
        moved += int((np.abs(d) > 1e-4).sum())
    me.vertices.foreach_set("co", co.ravel())
    me.update()
    print("[aaa] flank snapped: %d vertices moved" % moved)


def noise_p99_of(ob):
    src = open(os.path.join(ROOT, "assets_src", "pipeline", "repaint_lod0.py"), encoding="utf-8").read()
    ns = {"__file__": "x"}
    exec(compile(src[:src.index("\ndef main():")], "repaint_lod0.py", "exec"), ns)
    return ns["noise_p99"]([ob])


# ---------------------------------------------------------------- shared helpers (same contracts as aurelion.py)

def mat(name):
    m = bpy.data.materials.get(name)
    return m if m is not None else bpy.data.materials.new(name)


def union_bvh(objs, skip=None):
    verts, polys = [], []
    for o in objs:
        base = len(verts)
        verts += [o.matrix_world @ v.co for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons
                  if skip is None or not skip(sum((verts[base + i] for i in p.vertices), Vector()) / len(p.vertices))]
    return BVHTree.FromPolygons(verts, polys)


def add_part(target, build, m_name, colour=WHITE, smooth=False):
    """Builds into a world-space bmesh and appends to target on its existing material slot; every colour attribute of the
    target gets `colour` on the new faces; the target's custom normals are kept and the new corners get their own."""
    bm = bmesh.new()
    build(bm)
    if not bm.faces:
        bm.free()
        return 0
    bm.transform(target.matrix_world.inverted())
    for ca in target.data.color_attributes:
        lay = bm.loops.layers.color.new(ca.name) if ca.domain == "CORNER" else bm.verts.layers.color.new(ca.name)
        if ca.domain == "CORNER":
            for f in bm.faces:
                for lp in f.loops:
                    lp[lay] = colour
        else:
            for v in bm.verts:
                v[lay] = colour
    me = target.data
    names = [m.name if m else "" for m in me.materials]
    if m_name not in names:
        me.materials.append(mat(m_name))
        names.append(m_name)
    idx = names.index(m_name)
    for f in bm.faces:
        f.material_index = idx
        f.smooth = smooth
    ntri = sum(len(f.verts) - 2 for f in bm.faces)
    tmp = bpy.data.meshes.new("tmp")
    bm.to_mesh(tmp)
    bm.free()
    keep_normals = me.has_custom_normals
    cn = [Vector(c.vector) for c in me.corner_normals] if keep_normals else []
    cn += [Vector(c.vector) for c in tmp.corner_normals]
    bm2 = bmesh.new()
    bm2.from_mesh(me)
    bm2.from_mesh(tmp)
    bm2.to_mesh(me)
    bm2.free()
    if keep_normals:
        me.normals_split_custom_set(cn)
    bpy.data.meshes.remove(tmp)
    return ntri


def clear_object(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=list(bm.verts), context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()


def delete_faces_where(ob, pred):
    """Deletes the faces whose world centre passes pred(centre, normal); returns the count."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    mw, mn = ob.matrix_world, ob.matrix_world.to_3x3()
    kill = [f for f in bm.faces if pred(mw @ f.calc_center_median(), (mn @ f.normal).normalized())]
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    return len(kill)


class Surf:
    """Rays along the car axis at (x, z): front (from -y) or rear (from +y). hit() -> (point, outward normal) or None."""

    def __init__(self, bvh, rear=False):
        self.bvh = bvh
        self.o = Vector((0, 5.0 if rear else -5.0, 0))
        self.d = Vector((0, -1.0 if rear else 1.0, 0))

    def hit(self, x, z):
        h, n, _, _ = self.bvh.ray_cast(Vector((x, self.o.y, z)), self.d, 12.0)
        if h is None:
            return None
        if n.dot(self.d) > 0:
            n = -n
        return h, n


def chaikin(pts, passes=3):
    for _ in range(passes):
        out = []
        for i in range(len(pts)):
            a, b = Vector(pts[i]), Vector(pts[(i + 1) % len(pts)])
            out += [a.lerp(b, 0.25), a.lerp(b, 0.75)]
        pts = out
    return [Vector(q) for q in pts]


def rrect(cx, cz, w, h, passes=3):
    return chaikin([(cx - w, cz - h), (cx + w, cz - h), (cx + w, cz + h), (cx - w, cz + h)], passes)


def offset2d(pts, d):
    """Closed counter-clockwise polygon moved outward by d (negative: inward), by vertex normals."""
    n = len(pts)
    out = []
    for i in range(n):
        a, b, c = Vector(pts[i - 1]), Vector(pts[i]), Vector(pts[(i + 1) % n])
        t = (c - a).normalized()
        out.append(Vector(b) + Vector((t.y, -t.x)) * d)
    return out


def ring(surf, pts, off, nc):
    out = []
    for q in pts:
        h = surf.hit(q.x, q.y)
        if h is None:
            return None
        out.append(h[0] + nc * off)
    return out


class Poly:
    """Polygons collected per part; emitted into a bmesh with shared vertices. Each polygon is oriented to `want`."""

    def __init__(self):
        self.polys = []

    def add(self, pts, want):
        n = Vector((0, 0, 0))
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            n += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
        c = sum(pts, Vector()) / len(pts)
        w = want(c) if callable(want) else want
        self.polys.append(list(pts) if n.dot(w) >= 0 else list(pts)[::-1])

    def bridge(self, a, b, want):
        for i in range(len(a)):
            j = (i + 1) % len(a)
            self.add([a[i], a[j], b[j], b[i]], want)

    def fan(self, loop, centre, want):
        for i in range(len(loop)):
            self.add([loop[i], loop[(i + 1) % len(loop)], centre], want)

    def emit(self, bm):
        vs = {}

        def v(p):
            k = (round(p.x * 1e5), round(p.y * 1e5), round(p.z * 1e5))
            if k not in vs:
                vs[k] = bm.verts.new(p)
            return vs[k]
        for pts in self.polys:
            try:
                bm.faces.new([v(p) for p in pts])
            except ValueError:
                pass

    def put(self, target, m_name, colour=WHITE, smooth=False):
        if not self.polys:
            return 0
        return add_part(target, self.emit, m_name, colour, smooth)


def sideways(c0):
    """want-function: away from the point c0 in the (x, z) plane of a lamp (walls facing outwards)."""
    return lambda c: Vector((c.x - c0.x, 0, c.z - c0.z))


def lamp_unit(surf, cx, cz, w, h, H, nc, trim_pl, refl_pl, led_pl, lens_pl, nled=3):
    """One lamp on the surface: bezel wall, rim, inner wall, reflector floor, LED stack, clear lens dome."""
    c3 = surf.hit(cx, cz)
    if c3 is None:
        return
    pc = Vector((cx, cz))
    o_pts = rrect(cx, cz, w, h)
    r_pts = offset2d(o_pts, -0.006)
    f_pts = offset2d(o_pts, -0.010)
    away = lambda c: Vector((c.x - c3[0].x, c.y - c3[0].y, c.z - c3[0].z)) - nc * (Vector((c.x - c3[0].x, c.y - c3[0].y, c.z - c3[0].z)) @ nc if False else 0)
    out = lambda c: (c - c3[0]) - nc * ((c - c3[0]).dot(nc))
    inn = lambda c: -((c - c3[0]) - nc * ((c - c3[0]).dot(nc)))
    A, A2 = ring(surf, o_pts, -0.002, nc), ring(surf, o_pts, H, nc)
    B2, F0 = ring(surf, r_pts, H, nc), ring(surf, f_pts, 0.0015, nc)
    if None in (A, A2, B2, F0):
        return
    trim_pl.bridge(A, A2, out)
    trim_pl.bridge(A2, B2, nc)
    trim_pl.bridge(B2, F0, inn)
    cen = c3[0] + nc * 0.0015
    refl_pl.fan(F0, cen, nc)
    # LED stack: small squares along the lamp's long axis
    if nled:
        for i in range(nled):
            zc = cz + (i - (nled - 1) / 2.0) * (2 * h * 0.62 / max(nled - 1, 1)) * (1 if nled > 1 else 0)
            sq = rrect(cx, zc, min(w, h) * 0.38, min(w, h) * 0.38, 1)
            R = ring(surf, sq, 0.0035, nc)
            C = surf.hit(cx, zc)
            if R is None or C is None:
                continue
            led_pl.fan(R, C[0] + nc * 0.0035, nc)
    # lens dome
    ks = (0.0, 0.5, 1.0)
    dome = []
    for kk in (1.0, 0.66, 0.33):
        pts = [pc + (q - pc) * (offset_scale(kk)) for q in offset2d(o_pts, -0.006)]
        dome.append(ring(surf, pts, H - 0.001 + 0.0045 * (1.0 - kk * kk), nc))
    if None in dome:
        return
    for a_, b_ in zip(dome, dome[1:]):
        lens_pl.bridge(a_, b_, nc)
    lens_pl.fan(dome[-1], c3[0] + nc * (H + 0.0035), nc)


def offset_scale(k):
    return k


def old_front_cleanup(o):
    """The light blade across the hood and its halves in the old housings, the two small grilles and the carbon bars in
    them: all go; the front end is rebuilt below."""
    if "lights_front" in o:
        clear_object(o["lights_front"])
    k = delete_faces_where(o["trim"], lambda c, n: c.y < -1.75 and 0.14 < c.z < 0.47 and abs(c.x) < 0.88)
    # the chrome reflectors and projector barrels of the old head lamps (they live in the "exhaust" node, M_Chrome) are the faceted
    # grey "glass" in the fender slits: they go, the slit becomes a vent
    k2 = delete_faces_where(o["exhaust"], lambda c, n: 0.40 < abs(c.x) < 0.95 and -2.1 < c.y < -1.2 and 0.38 < c.z < 0.80) if "exhaust" in o else 0
    # the old splitter: a stack of coplanar carbon slivers (z-fighting, flat normals) and the undertray under it; rebuilt as one clean plate
    # whatever else stands behind the open lower fascia (undertray, chrome, cabin edges) is what showed through the side intakes as
    # flat shards: it goes and a single closed matte panel closes the cavity (see backing_panel)
    for nm in ("underbody", "exhaust", "interior"):
        if nm in o:
            delete_faces_where(o[nm], lambda c, n: c.y < -1.7 and 0.10 < c.z < 0.50 and abs(c.x) < 0.97)
    delete_faces_where(o["trim"], lambda c, n: -1.9 < c.y < -1.3 and 0.10 < c.z < 0.40 and abs(c.x) < 0.66)  # old radiator slabs behind the fascia: they were the orange diagonals
    k3 = delete_faces_where(o["trim"], lambda c, n: c.y < -1.7 and c.z <= 0.14)
    k4 = delete_faces_where(o["underbody"], lambda c, n: c.y < -1.7) if "underbody" in o else 0
    print("[aaa] old front end: lights cleared, %d trim faces, %d old lamp chrome faces, %d splitter and %d undertray faces removed" % (k, k2, k3, k4))


MOUTH = None


def mouth_outline():
    """The intake mouth in the front view (x, z): wide letterbox, top edge sagging a little in the middle, slanted ends."""
    zt, zb = 0.286, 0.197
    pts = [(-0.50, zb), (0.50, zb), (0.60, zt + 0.006), (0.30, zt - 0.004), (-0.30, zt - 0.004), (-0.60, zt + 0.006)]
    pts = [Vector(q) for q in pts]
    out = chaikin([(q.x, q.y) for q in pts], 3)
    return out


def point_in_poly(x, z, pts):
    inside = False
    n = len(pts)
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        if (a.y > z) != (b.y > z) and x < (b.x - a.x) * (z - a.y) / (b.y - a.y) + a.x:
            inside = not inside
    return inside


def build_front(o, lod, bvh_full):
    """Blade, groove, mouth (bezel, tunnel, vanes), corner lamp units. Everything cast onto the original nose surface."""
    surf = Surf(bvh_full)
    trim_dark, trim_carbon, refl, led, lens = Poly(), Poly(), Poly(), Poly(), Poly()
    tunnel = Poly()
    nfwd = Vector((0, -1, 0))
    # light blade along the nose lip above the mouth: a dark groove with the blade in it
    xs = [(-0.64 + 1.28 * i / {0: 64, 1: 32, 2: 14, 3: 8}[lod]) for i in range({0: 64, 1: 32, 2: 14, 3: 8}[lod] + 1)]
    zb = lambda x: 0.336 + 0.034 * (abs(x) / 0.8) ** 2

    def strip(poly, half, off):
        prev = None
        for x in xs:
            a, b = surf.hit(x, zb(x) + half), surf.hit(x, zb(x) - half)
            if a is None or b is None:
                prev = None
                continue
            cur = (a[0] + a[1] * off, b[0] + b[1] * off, a[1])
            if prev is not None and (prev[0] - cur[0]).length < 0.08:
                poly.add([prev[0], prev[1], cur[1], cur[0]], cur[2])
            prev = cur
    strip(trim_dark, 0.0135, 0.0015)
    strip(led, 0.0048, 0.0040)
    # intake mouth
    mo = mouth_outline()
    # the intake is a gloss black panel in the nose paint at every LOD: a recessed cavity mirrored the room's light bars as white shards
    c3 = surf.hit(0.0, 0.26)
    inner = offset2d(mo, -0.006)
    I0, A = ring(surf, inner, 0.002, nfwd), ring(surf, offset2d(mo, 0.02), 0.0025, nfwd)
    if I0 and A:
        trim_dark.bridge(A, I0, nfwd)
        # the mouth panel: a dense grid that follows the nose (a fan of big flat triangles mirrored the room as one white parallelogram)
        ncol, nrow = (28, 7) if lod == 0 else (14, 4)
        xs = [-0.60 + 1.20 * i / ncol for i in range(ncol + 1)]
        grid = []
        for x in xs:
            zin = [z / 1000.0 for z in range(150, 340, 2) if point_in_poly(x, z / 1000.0, offset2d(mo, 0.001))]
            if not zin:
                grid.append(None)
                continue
            col = []
            for r in range(nrow + 1):
                z = min(zin) + (max(zin) - min(zin)) * r / nrow
                h = surf.hit(x, z)
                col.append(None if h is None else h[0] + h[1] * 0.002)
            grid.append(col if None not in col else None)
        for i in range(ncol):
            if grid[i] is None or grid[i + 1] is None:
                continue
            for r in range(nrow):
                tunnel.add([grid[i][r], grid[i + 1][r], grid[i + 1][r + 1], grid[i][r + 1]], nfwd)
    # corner lamp units
    for s in (-1.0, 1.0):
        cx, cz = s * 0.735, 0.392
        c3 = surf.hit(cx, cz)
        if c3 is None:
            continue
        nc = c3[1]
        lamp_unit(surf, cx, cz, 0.034, 0.052, 0.009, nc, trim_dark, refl, led, lens, nled=3 if lod < 2 else 1)
    return trim_dark, trim_carbon, refl, led, lens, tunnel


def hood_vents(o, lod):
    """The old head lamp slits on the fender crests are faceted dark glass (every triangle its own grey, flat normals). They
    become what the sheet shows there: smooth, deep-dark vent recesses with carbon louvre slats cast onto them."""
    trim = o["trim"]
    me = trim.data
    mw = trim.matrix_world
    names = [m.name if m else "" for m in me.materials]
    sel = [p.index for p in me.polygons if names[p.material_index] == "M_Trim"
           and 0.55 < abs((mw @ p.center).x) < 0.88 and -1.95 < (mw @ p.center).y < -1.45 and 0.43 < (mw @ p.center).z < 0.72
           and (mw.to_3x3() @ p.normal).z > 0.2]
    selset = set(sel)
    # Taubin over the selected faces' own vertices; a vertex that also touches an unselected face stays
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    verts = {v for fi in sel for v in bm.faces[fi].verts}
    inner = [v for v in verts if all(f.index in selset for f in v.link_faces) and not any(e.is_boundary for e in v.link_edges)]
    nb = {v: [e.other_vert(v) for e in v.link_edges] for v in inner}
    for _ in range(40):
        for lam in (0.5, -0.53):
            new = {v: v.co + lam * (sum((w.co for w in nb[v]), Vector()) / len(nb[v]) - v.co) for v in inner}
            for v, c in new.items():
                v.co = c
    bm.normal_update()
    vn = {v.index: v.normal.copy() for v in verts}
    # one uniform normal per side: the vent reads as a clean dark panel, no per-triangle shading
    flat_n = []
    for sg in (-1, 1):
        acc = Vector()
        for fi in sel:
            if (mw @ me.polygons[fi].center).x * sg > 0:
                acc += me.polygons[fi].normal * me.polygons[fi].area
        flat_n.append(acc.normalized() if acc.length > 0 else Vector((0, 0, 1)))
    for fi in sel:
        bm.faces[fi].smooth = True
    bm.to_mesh(me)
    cn = [Vector(c.vector) for c in me.corner_normals]
    for fi in sel:
        for li in me.polygons[fi].loop_indices:
            vi = me.loops[li].vertex_index
            if vi in vn:
                cn[li] = flat_n[0 if (mw @ me.polygons[fi].center).x < 0 else 1]
    me.normals_split_custom_set(cn)
    for ca in me.color_attributes:
        for fi in sel:
            for li in me.polygons[fi].loop_indices:
                if ca.domain == "CORNER":
                    ca.data[li].color = (0.012, 0.012, 0.014, 1.0)
                else:
                    ca.data[me.loops[li].vertex_index].color = (0.012, 0.012, 0.014, 1.0)
    me.update()
    # louvre slats, one set per side, cast onto the highest layer of the slit
    slat_pl = Poly()
    for sgn in (-1.0, 1.0):
        fs = [fi for fi in sel if (mw @ me.polygons[fi].center).x * sgn > 0]
        if len(fs) < 8:
            continue
        pts = [mw @ me.vertices[vi].co for fi in fs for vi in me.polygons[fi].vertices]
        xy = np.array([[q.x, q.y] for q in pts])
        mu = xy.mean(axis=0)
        w, V = np.linalg.eigh(np.cov((xy - mu).T))
        u, vv = V[:, 1], V[:, 0]
        pu, pv = (xy - mu) @ u, (xy - mu) @ vv
        verts_l, polys_l = [], []
        for fi in fs:
            b0 = len(verts_l)
            verts_l += [mw @ me.vertices[vi].co for vi in me.polygons[fi].vertices]
            polys_l.append([b0 + i for i in range(len(me.polygons[fi].vertices))])
        bv = BVHTree.FromPolygons(verts_l, polys_l)
        nsl = 5 if lod == 0 else 3
        for k in range(nsl):
            t = pu.min() + (pu.max() - pu.min()) * (0.25 + 0.5 * k / (nsl - 1))
            prev = None
            for j in range(0, 13):
                vq = pv.min() + (pv.max() - pv.min()) * (0.12 + 0.76 * j / 12.0)
                cur = []
                for du in (-0.0045, 0.0045):
                    q = mu + u * (t + du) + vv * vq
                    h = bv.ray_cast(Vector((q[0], q[1], 2.0)), Vector((0, 0, -1)), 5.0)
                    cur.append(None if h[0] is None else h[0] + Vector((0, 0, 0.004)))
                if prev is not None and None not in cur and None not in prev:
                    slat_pl.add([prev[0], prev[1], cur[1], cur[0]], Vector((0, 0, 1)))
                prev = cur
    carbon = "M_Carbon" if "M_Carbon" in names else "M_Trim"
    slat_pl.put(trim, carbon, WHITE if carbon == "M_Carbon" else DARK)
    print("[aaa] hood vents: %d faces recoloured and smoothed, %d slat faces" % (len(sel), len(slat_pl.polys)))


# ---------------------------------------------------------------- driver

def hull2d(pts):
    P = sorted(set((round(x, 5), round(z, 5)) for x, z in pts))
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for q in P:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], q) <= 0:
            lo.pop()
        lo.append(q)
    for q in reversed(P):
        while len(up) >= 2 and cross(up[-2], up[-1], q) <= 0:
            up.pop()
        up.append(q)
    return [Vector(q) for q in lo[:-1] + up[:-1]]  # counter-clockwise in (x, z)


def tail_lamps(o, lod):
    """Housing, lens and inner reflector for the tail lamps: the lit blocks of lights_rear stay as the inner light bar; a carbon
    housing rim stands around each one, and a clear lens dome closes it (M_Lens on the lights_rear node)."""
    if "lights_rear" not in o:
        return
    lr = o["lights_rear"]
    vs = [lr.matrix_world @ v.co for v in lr.data.vertices]
    if len(vs) < 20:
        return
    bvh_l = BVHTree.FromPolygons(vs, [list(p.vertices) for p in lr.data.polygons])
    bvh_p = union_bvh([o["body"], o["trim"]])
    sl, sp = Surf(bvh_l, rear=True), Surf(bvh_p, rear=True)
    back = Vector((0, 1, 0))
    carbon, lens, dark = Poly(), Poly(), Poly()

    def assembly(H, rim, top, dome, pas):
        H = chaikin(H, pas)
        cast = offset2d(H, -0.004)  # inside the block: the rays always hit the lit surface

        cx0 = sum(q.x for q in H) / len(H)
        cz0 = sum(q.y for q in H) / len(H)

        def lift(pl, off):
            ys = []
            for a in cast:
                h = None
                for k in (0.0, 0.25, 0.5, 0.75):  # a miss near a sharp corner: slide the ray towards the lamp centre
                    h = sl.hit(a.x + (cx0 - a.x) * k, a.y + (cz0 - a.y) * k)
                    if h is not None:
                        break
                ys.append(None if h is None else h[0].y)
            if all(y is None for y in ys):
                return None
            for i in range(len(ys)):
                if ys[i] is None:
                    ys[i] = next(ys[(i + d) % len(ys)] for d in range(1, len(ys)) if ys[(i + d) % len(ys)] is not None)
            return [Vector((b.x, y + off, b.y)) for y, b in zip(ys, pl)]
        inner_l = lift(offset2d(H, -0.002), 0.003)                 # lens edge, just proud of the lit block
        top_in = lift(offset2d(H, 0.0015), top)                     # housing rim inner edge
        base_in = lift(offset2d(H, 0.0015), -0.004)                 # inner wall goes down behind the lit block
        top_out = ring(sp, offset2d(H, rim), 0.006, back)           # housing meets the dark panel
        if None in (inner_l, top_in, top_out, base_in):
            print('[aaa] tail lamp ring missed', [n for n, r in (('inner', inner_l), ('top_in', top_in), ('top_out', top_out), ('base', base_in)) if r is None], len(H))
            return
        cx = sum(q.x for q in H) / len(H)
        cz = sum(q.y for q in H) / len(H)
        c = sl.hit(cx, cz)
        if c is None:
            return
        carbon.bridge(top_in, top_out, back)
        dark.bridge(top_in, base_in, lambda q: Vector((cx - q.x, 0, cz - q.z)))
        lens.bridge(inner_l, top_in, back)
        lens.fan(top_in, c[0] + back * dome, back)

    for sg in (-1.0, 1.0):
        pts = [(v.x, v.z) for v in vs if sg * v.x > 0.40 and v.z < 0.742 and v.y > 2.0]
        if len(pts) > 10:
            assembly(hull2d(pts), 0.018, 0.0085, 0.011, 1)
    barp = [(v.x, v.z) for v in vs if abs(v.x) < 0.66 and v.z >= 0.7375 and v.y > 2.0]
    if len(barp) > 10:
        x0, x1 = min(p[0] for p in barp), max(p[0] for p in barp)
        z0, z1 = min(p[1] for p in barp), max(p[1] for p in barp)
        assembly([Vector((x0, z0)), Vector((x1, z0)), Vector((x1, z1)), Vector((x0, z1))], 0.007, 0.004, 0.0055, 2)
    carbon_m = "M_Carbon" if "M_Carbon" in [m.name if m else "" for m in o["trim"].data.materials] else "M_Trim"
    carbon.put(o["trim"], carbon_m, WHITE if carbon_m == "M_Carbon" else DARK)
    dark.put(o["trim"], "M_Trim", (0.004, 0.004, 0.004, 1.0))
    n = lens.put(lr, "M_Lens", WHITE, smooth=True)
    print("[aaa] tail lamps: %d lens tris, %d housing faces" % (n, len(carbon.polys) + len(dark.polys)))


def brakes(o, lod):
    """Rebuilds the four brake nodes (LOD0): a vented disc with drilled slots, a hat, and a monobloc caliper with bolts that wraps
    the disc rim behind the spokes. Each node is cleared and rebuilt in place on its M_BrakeDisc slot (colours by vertex colour)."""
    total = 0
    N = 150  # segment count also pays for the wheel-rig triangle floor the wave 12 test guards
    for nm in ("brake_FL", "brake_FR", "brake_RL", "brake_RR"):
        if nm not in o:
            continue
        ob = o[nm]
        c = ob.matrix_world.translation.copy()
        sg = 1.0 if c.x > 0 else -1.0
        clear_object(ob)

        def P(t, r, th):
            return c + Vector((sg * t, r * math.cos(th), r * math.sin(th)))
        ux = Vector((sg, 0, 0))
        radial = lambda th: Vector((0, math.cos(th), math.sin(th)))
        steel, hat, vane, red, bolt, slot = Poly(), Poly(), Poly(), Poly(), Poly(), Poly()
        th = [2 * math.pi * i / N for i in range(N)]
        # friction rings: inner plate and outer plate (thickness 0.022 / 0.020), r 0.116..0.228
        for (t0, t1) in ((-0.052, -0.030), (-0.012, 0.008)):
            for i in range(N):
                a, b = th[i], th[(i + 1) % N]
                steel.add([P(t1, 0.116, a), P(t1, 0.116, b), P(t1, 0.228, b), P(t1, 0.228, a)], ux)
                steel.add([P(t0, 0.116, a), P(t0, 0.116, b), P(t0, 0.228, b), P(t0, 0.228, a)], -ux)
                steel.add([P(t0, 0.228, a), P(t0, 0.228, b), P(t1, 0.228, b), P(t1, 0.228, a)], radial((a + b) / 2))
        # ventilation vanes between the plates, 36 curved-less radial ribs
        for k in range(72):
            a = 2 * math.pi * k / 72
            for (r0, r1) in ((0.124, 0.222),):
                vane.add([P(-0.030, r0, a), P(-0.030, r1, a), P(-0.012, r1, a), P(-0.012, r0, a)], Vector((0, -math.sin(a), math.cos(a))))
                vane.add([P(-0.030, r0, a + 0.05), P(-0.030, r1, a + 0.05), P(-0.012, r1, a + 0.05), P(-0.012, r0, a + 0.05)], Vector((0, math.sin(a), -math.cos(a))))
        # drilled slots in the outer face: 48 dark slits slightly recessed
        for k in range(72):
            a = 2 * math.pi * (k + 0.5) / 72
            w = 0.018
            slot.add([P(0.0083, 0.140, a - w), P(0.0083, 0.140, a + w), P(0.0083, 0.215, a + w * 1.2), P(0.0083, 0.215, a - w * 1.2)], ux)
        # hat: bell from the inner plate to the hub, with a stepped top and 5 bolts
        for i in range(N):
            a, b = th[i], th[(i + 1) % N]
            hat.add([P(-0.052, 0.116, a), P(-0.052, 0.116, b), P(-0.060, 0.092, b), P(-0.060, 0.092, a)], radial((a + b) / 2))
            hat.add([P(-0.060, 0.092, a), P(-0.060, 0.092, b), P(0.008, 0.060, b), P(0.008, 0.060, a)], radial((a + b) / 2))
            hat.add([P(0.008, 0.060, a), P(0.008, 0.060, b), P(0.0083, 0.0, 0)], ux)
        # caliper: a C-profile (t, r) swept over +-17 degrees, centred 28 degrees above the axle behind it, with chamfered corners
        # C profile: bridge on top (r 0.234..0.250), inner leg t -0.070..-0.052, outer leg t 0.010..0.028, both down to r 0.152
        prof = [(-0.070, 0.152), (-0.070, 0.240), (-0.063, 0.250), (0.021, 0.250), (0.028, 0.240), (0.028, 0.152),
                (0.010, 0.152), (0.010, 0.234), (-0.052, 0.234), (-0.052, 0.152)]
        th0 = math.radians(28.0)
        steps = [th0 + math.radians(-17 + 34 * k / 16.0) for k in range(17)]
        for k in range(16):
            a, b = steps[k], steps[k + 1]
            ma = (a + b) / 2
            for i in range(len(prof)):
                (t0, r0), (t1, r1) = prof[i], prof[(i + 1) % len(prof)]
                mid = Vector((t0 + t1, r0 + r1, 0)) / 2
                # outward normal of the profile edge (profile is clockwise in (t, r)): rotate the edge direction
                dt, dr = t1 - t0, r1 - r0
                nt, nr_ = dr, -dt
                want = ux * nt + radial(ma) * nr_
                red.add([P(t0, r0, a), P(t0, r0, b), P(t1, r1, b), P(t1, r1, a)], want)
        # caliper end caps (the C-profile polygon, split into three convex quads)
        for th_e, sgn in ((steps[0], -1.0), (steps[-1], 1.0)):
            tang = Vector((0, -math.sin(th_e), math.cos(th_e))) * sgn
            red.add([P(-0.070, 0.152, th_e), P(-0.070, 0.240, th_e), P(-0.052, 0.240, th_e), P(-0.052, 0.152, th_e)], tang)
            red.add([P(-0.070, 0.240, th_e), P(-0.063, 0.250, th_e), P(0.021, 0.250, th_e), P(0.028, 0.240, th_e), P(0.010, 0.234, th_e), P(-0.052, 0.234, th_e)], tang)
            red.add([P(0.010, 0.152, th_e), P(0.010, 0.234, th_e), P(0.028, 0.240, th_e), P(0.028, 0.152, th_e)], tang)
        # four bolts on the outboard face of the caliper
        for k in range(4):
            a = th0 + math.radians(-11 + 22 * k / 3.0)
            r = 0.205 if k % 2 == 0 else 0.178
            for i in range(8):
                q0, q1 = 2 * math.pi * i / 8, 2 * math.pi * (i + 1) / 8
                cc = P(0.0285, r, a)
                e = lambda ang: cc + Vector((0, 0.0055 * math.cos(ang), 0.0055 * math.sin(ang)))
                bolt.add([cc + ux * 0.0035, e(q0) + ux * 0.0035, e(q1) + ux * 0.0035], ux)
        n = 0
        n += steel.put(ob, "M_BrakeDisc", (0.62, 0.62, 0.65, 1.0), smooth=True)
        n += vane.put(ob, "M_BrakeDisc", (0.12, 0.12, 0.13, 1.0))
        n += hat.put(ob, "M_BrakeDisc", (0.16, 0.16, 0.18, 1.0), smooth=True)
        n += slot.put(ob, "M_BrakeDisc", (0.02, 0.02, 0.02, 1.0))
        n += red.put(ob, "M_BrakeDisc", (0.72, 0.03, 0.03, 1.0))
        n += bolt.put(ob, "M_BrakeDisc", (0.7, 0.7, 0.72, 1.0))
        total += n
        print("[aaa] %s rebuilt: %d tris" % (nm, n))


def dp_keep(P, tol):
    """Douglas-Peucker on an (n, 3) polyline: indices to keep."""
    keep = {0, len(P) - 1}
    st = [(0, len(P) - 1)]
    while st:
        a, b = st.pop()
        if b <= a + 1:
            continue
        d = P[b] - P[a]
        L = np.linalg.norm(d)
        seg = P[a + 1:b] - P[a]
        dist = np.linalg.norm(seg, axis=1) if L < 1e-9 else np.linalg.norm(np.cross(seg, d / L), axis=1)
        k = int(np.argmax(dist))
        if dist[k] > tol:
            keep.add(a + 1 + k)
            st += [(a, a + 1 + k), (a + 1 + k, b)]
    return sorted(keep)


def seams(o, lod):
    """Panel gaps by geometry: the long open edges of the paint shell (door, hood, fender, bumper and deck cut lines) get a
    shallow dark ribbon, 7 mm wide and 1.2 mm proud, simplified to the curve within tol."""
    body = o["body"]
    me = body.data
    n = len(me.vertices)
    co = np.empty(3 * n)
    me.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    vn = np.empty(3 * n)
    me.vertices.foreach_get("normal", vn)
    vn = vn.reshape(n, 3)
    key = np.round(co / 1e-4).astype(np.int64)
    _, pid = np.unique(key, axis=0, return_inverse=True)
    pid = pid.reshape(-1)
    from collections import defaultdict
    cnt = defaultdict(int)
    for p in me.polygons:
        vs = [pid[i] for i in p.vertices]
        for i in range(len(vs)):
            a, b = vs[i], vs[(i + 1) % len(vs)]
            cnt[(min(a, b), max(a, b))] += 1
    bed = [e for e, c in cnt.items() if c == 1]
    adj = defaultdict(list)
    for a, b in bed:
        adj[a].append(b)
        adj[b].append(a)
    wp, wn = {}, {}
    for i, q in enumerate(pid):
        wp[q] = co[i]
        wn[q] = wn.get(q, np.zeros(3)) + vn[i]
    seen, chains = set(), []
    for a, b in bed:
        if (a, b) in seen:
            continue
        ch, cur, prev = [a, b], b, a
        seen.add((a, b))
        while True:
            nx = [m for m in adj[cur] if m != prev and (min(cur, m), max(cur, m)) not in seen]
            if not nx:
                break
            seen.add((min(cur, nx[0]), max(cur, nx[0])))
            ch.append(nx[0])
            prev, cur = cur, nx[0]
        chains.append(ch)
    tol = 0.0040 if lod == 0 else 0.006
    rib = Poly()
    used = 0
    for ch in chains:
        P = np.array([wp[i] for i in ch])
        L = np.linalg.norm(np.diff(P, axis=0), axis=1).sum()
        if not (3.0 <= L <= 7.0):  # door, hood, fender, bumper and deck lines; not the sill, arches or small cut-outs
            continue
        N = np.array([wn[i] / max(np.linalg.norm(wn[i]), 1e-9) for i in ch])
        keep = dp_keep(P, tol)
        P, N = P[keep], N[keep]
        left, right = [], []
        for i in range(len(P)):
            t = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]
            t /= max(np.linalg.norm(t), 1e-9)
            side = np.cross(N[i], t)
            side /= max(np.linalg.norm(side), 1e-9)
            c = P[i] + N[i] * 0.0012
            left.append(Vector(c + side * 0.0035))
            right.append(Vector(c - side * 0.0035))
        for i in range(len(P) - 1):
            nm = Vector(N[i] + N[i + 1])
            rib.add([left[i], left[i + 1], right[i + 1], right[i]], nm)
        used += 1
    t = rib.put(o["trim"], "M_Trim", (0.008, 0.008, 0.009, 1.0), smooth=False)
    print("[aaa] panel seams: %d lines, %d tris" % (used, t))


def interior_read(o, gain=2.4, cap=0.55):
    """The glass is the shared smoked tint (opacity capped by the car_look tests), so the interior has to read through it:
    the cabin vertex colours (seats, dash, wheel, trim) are lifted so the silhouettes show against the dark of the footwell."""
    ob = o.get("interior")
    if ob is None:
        return
    me = ob.data
    for ca in me.color_attributes:
        buf = np.empty(len(ca.data) * 4)
        ca.data.foreach_get("color", buf)
        buf = buf.reshape(-1, 4)
        buf[:, :3] = np.minimum(buf[:, :3] * gain, np.maximum(buf[:, :3], cap))
        ca.data.foreach_set("color", buf.ravel())
    me.update()
    print("[aaa] interior colours lifted x%.1f (cap %.2f)" % (gain, cap))


def chin_shade(o):
    """The sloped paint chin under the nose mirrors the room's light bars as one big white patch (nothing darker sits in front of it
    any more). Its paint shade multiplier falls to near black below the blade, smoothly, so it reads as a dark lower valance."""
    body = o["body"]
    me = body.data
    mw = body.matrix_world
    n = 0
    mouth_pts = [Vector(q) for q in offset2d(mouth_outline(), 0.004)]
    for p in me.polygons:
        for li in p.loop_indices:
            v = mw @ me.vertices[me.loops[li].vertex_index].co
            if v.y > -1.85 or abs(v.x) > 0.80:
                continue
            tz = min(max((0.33 - v.z) / 0.10, 0.0), 1.0)  # 0 at z .33 (the blade), 1 at z .23 and below
            if point_in_poly(v.x, v.z, mouth_pts):
                tz = 1.0
            tx = min(max((0.80 - abs(v.x)) / 0.12, 0.0), 1.0)
            k = tz * tx * (tz * 0.5 + 0.5)
            if k <= 0:
                continue
            g = 1.0 - 0.95 * min(k, 1.0)
            for ca in me.color_attributes:
                if ca.domain == "CORNER":
                    c0 = ca.data[li].color
                    ca.data[li].color = (c0[0] * g, c0[1] * g, c0[2] * g, 1.0)
                else:
                    vi = me.loops[li].vertex_index
                    c0 = ca.data[vi].color
                    ca.data[vi].color = (c0[0] * min(g, 1.0), c0[1] * min(g, 1.0), c0[2] * min(g, 1.0), 1.0)
            n += 1
    me.update()
    print("[aaa] chin shade: %d corners darkened" % n)


def splitter(o, lod):
    """One closed carbon plate under the nose: rounded plan outline, 12 mm thick, rolled edge, flat top and underside, outward
    normals, no coplanar sheets. Plan outline (x, y) follows the old splitter (x +-0.87, front y -2.39)."""
    pts = []
    n = 24 if lod == 0 else 12
    for k in range(n + 1):
        t = -1.0 + 2.0 * k / n
        x = 0.87 * t
        y = -2.39 + 0.40 * (abs(t) ** 2.6)  # flat across the middle, curling back at the corners
        pts.append((x, y))
    # close behind the nose: back edge hidden under the body
    pts += [(0.87, -1.80), (-0.87, -1.80)]
    zt, zb = 0.116, 0.100
    top = [Vector((x, y, zt)) for x, y in pts]
    bot = [Vector((x, y, zb)) for x, y in pts]
    carbon = Poly()
    up, down = Vector((0, 0, 1)), Vector((0, 0, -1))
    c = Vector((0, -2.1, zt))
    # the outline is convex: top and underside as fans from the centre
    carbon.fan(top, c, up)
    carbon.fan(bot, Vector((0, -2.1, zb)), down)
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        mid = (top[i] + top[j]) / 2
        carbon.add([top[i], top[j], bot[j], bot[i]], Vector((mid.x, mid.y + 2.1, 0)))
    # Two recessed carbon fins overlap the plate and the lower lip, including LOD2's open underside.
    for x in (-0.25, 0.25):
        center = Vector((x, -2.225, 0.15))
        for axis in range(3):
            u, v = (axis + 1) % 3, (axis + 2) % 3
            for side in (-1, 1):
                points = []
                for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    d = Vector((0, 0, 0))
                    d[axis], d[u], d[v] = side, a, b
                    points.append(center + Vector((d.x * 0.012, d.y * 0.035, d.z * 0.038)))
                carbon.add(points, lambda c: c - center)
    carbon.put(o["trim"], "M_Carbon", WHITE)  # the weave breaks up reflections; smooth satin or metal mirrored the room lights as white patches
    print("[aaa] splitter plate: %d faces" % len(carbon.polys))


def wing(o, lod):
    """The rear wing: the old flat sheet goes; a real aerofoil (cambered, 15 % thick, 8 degrees of incidence) spans the old
    width, closed by two end plates, carbon like the pylons that stay. Outward normals by construction."""
    k = delete_faces_where(o["trim"], lambda c, n: c.y > 1.9 and 0.985 < c.z < 1.085 and abs(c.x) < 0.97)
    half, chord, y0, z0, inc = 0.93, 0.34, 1.88, 1.0, math.radians(8.0)
    n = {0: 14, 1: 8}.get(lod, 5)
    up, lo = [], []
    for i in range(n + 1):
        t = (1.0 - math.cos(math.pi * i / n)) / 2.0  # cosine spacing: tight at the leading edge
        th = 5 * 0.15 * (0.2969 * math.sqrt(t) - 0.1260 * t - 0.3516 * t ** 2 + 0.2843 * t ** 3 - 0.1036 * t ** 4)
        cam = 4 * 0.04 * t * (1 - t)
        up.append((t, cam + th))
        lo.append((t, cam - th))
    def P(x, t, h):
        a, b = t * chord, h * chord
        return Vector((x, y0 + a * math.cos(inc) - b * math.sin(inc), z0 + a * math.sin(inc) + b * math.cos(inc)))
    loop = up + lo[::-1][1:-1]  # leading edge .. trailing edge .. back along the underside
    xs = [-half, 0.0, half]
    carbon = Poly()
    cen = lambda x: Vector((x, y0 + chord * 0.4 * math.cos(inc), z0 + chord * 0.4 * math.sin(inc)))
    for a in range(2):
        for i in range(len(loop)):
            j = (i + 1) % len(loop)
            q = [P(xs[a], *loop[i]), P(xs[a + 1], *loop[i]), P(xs[a + 1], *loop[j]), P(xs[a], *loop[j])]
            m = sum(q, Vector()) / 4.0
            carbon.add(q, m - cen(m.x))
    for sgn, x in ((-1.0, -half), (1.0, half)):  # the section closed at the tips (under the end plates)
        carbon.fan([P(x, *l) for l in loop], cen(x), Vector((sgn, 0, 0)))
    # end plates: 14 mm slabs, a rounded tip behind the trailing edge, a straight edge below
    for sgn in (-1.0, 1.0):
        xi, xo = sgn * (half + 0.001), sgn * (half + 0.015)
        pr = [P(0, -0.10, -0.05), P(0, 0.50, -0.07), P(0, 1.00, 0.00), P(0, 1.05, 0.14), P(0, 0.98, 0.26), P(0, 0.60, 0.27), P(0, 0.05, 0.19), P(0, -0.10, 0.08)]
        pi_ = [Vector((xi, v.y, v.z)) for v in pr]
        po_ = [Vector((xo, v.y, v.z)) for v in pr]
        c0 = sum(pi_, Vector()) / len(pi_)
        carbon.fan(pi_, c0, Vector((-sgn, 0, 0)))
        carbon.fan(po_, c0 + Vector((xo - xi, 0, 0)), Vector((sgn, 0, 0)))
        for i in range(len(pr)):
            j = (i + 1) % len(pr)
            m = (pi_[i] + pi_[j] + po_[i] + po_[j]) / 4.0
            carbon.add([pi_[i], pi_[j], po_[j], po_[i]], m - c0 - Vector((xo - xi, 0, 0)) / 2.0)
    n_tri = carbon.put(o["trim"], "M_Carbon", WHITE)
    print("[aaa] wing: %d old faces out, %d tris in" % (k, n_tri))


def reshape(o, lod):
    body = o["body"]
    if lod >= 3:  # the 1.5-3k triangle impostor LOD has no room for lamp units; it keeps its shape
        return True
    old_front_cleanup(o)
    bvh_full = union_bvh([body, o["trim"]])
    hood_vents(o, lod)
    splitter(o, lod)
    wing(o, lod)
    chin_shade(o)
    td, tc, rf, led, lens, tun = build_front(o, lod, bvh_full)
    td.put(o["body"], "M_Paint", (0.035, 0.035, 0.04, 1.0))
    tun.put(o["body"], "M_Paint", (0.035, 0.035, 0.04, 1.0))  # gloss black lacquer: satin trim mirrored the room as white patches
    rf.put(o["trim"], "M_Trim", (0.22, 0.22, 0.24, 1.0))
    carbon = "M_Carbon" if "M_Carbon" in [m.name if m else "" for m in o["trim"].data.materials] else "M_Trim"
    tc.put(o["trim"], carbon, WHITE if carbon == "M_Carbon" else DARK)
    led.put(o["lights_front"] if "lights_front" in o else o["trim"], "M_LightFront")
    lens.put(o["glass"], "M_Glass", WHITE, smooth=True)
    if lod <= 1:
        tail_lamps(o, lod)
    if lod == 0:
        brakes(o, lod)
    if lod <= 1:
        seams(o, lod)
    interior_read(o)
    flank_snap(body)
    before = noise_p99_of(body)
    nl, npid = lowpass_paint_normals(body, radius=float(os.environ.get('AAA_R', 0.11)), big=float(os.environ.get('AAA_BIG', 0)))
    print("[aaa] lod%d paint normals low-passed (%d locked of %d welded vertices); noise p99 %.1f -> %.1f" % (lod, nl, npid, before, noise_p99_of(body)))
    return True


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    lods = [int(a) for a in argv] or [0, 1, 2, 3]
    cfg = json.load(open(os.path.join(ROOT, "assets_src", "pipeline", "vehicle_configs", CAR + ".json"), encoding="utf-8"))
    outdir = os.environ.get("AAA_OUT") or os.path.join(ROOT, "game", "assets", "vehicles", CAR)
    for lod in lods:
        path = os.path.join(ROOT, "game", "assets", "vehicles", CAR, "%s_lod%d.glb" % (CAR, lod))
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=path)
        o = {ob.name: ob for ob in bpy.data.objects if ob.type == "MESH"}
        if o["body"].get("aaa") == 1:
            print("[aaa] skip lod%d: already applied" % lod)
            continue
        if o["body"].get("reshape") != 1:
            print("[aaa] lod%d: run aurelion.py first" % lod)
            continue
        print("[aaa] %s lod%d nodes %s" % (CAR, lod, sorted(o)))
        reshape(o, lod)
        o["body"]["aaa"] = 1
        bpy.ops.object.select_all(action="DESELECT")
        for ob in bpy.data.objects:
            ob.select_set(True)
        outp = os.path.join(outdir, "%s_lod%d.glb" % (CAR, lod))
        bpy.ops.export_scene.gltf(
            filepath=outp, export_format="GLB", use_selection=True, export_copyright=cfg["copyright"],
            export_materials="EXPORT", export_extras=True, export_apply=False, export_yup=True,
            export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        )
        print("[aaa] wrote", outp)


main()
