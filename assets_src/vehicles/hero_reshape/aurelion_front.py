"""Aurelion (bosfor_yildirim) front end, supervisor ruling 2026-12-14 (final production: car graphics first, a limited geometry
revision of the face, no remodel). Last "post" step of vehicle_configs/bosfor_yildirim.json, after aurelion_aaa.py; edits the
shipped LOD GLBs in place. Original design, nothing taken from a real car.

What was wrong (garage front, front 3/4): the head lamps were two matte dark patches on the fenders with nothing lit in them; the
light blade, the corner lamp units and the mouth panel of the aaa step were cast by rays along the car axis, and where a ray
passed through the open lower fascia their faces landed on the tail (stretched through the car); the fascia openings showed the
arch liners and loose inner panels; the splitter was a slab 10-13 cm ahead of the lip on two struts.

What this step does (LOD1 the same shapes at a lower budget; LOD2 keeps its keel closed, one vane on it; LOD3, the 2.4k
impostor, keeps its shell and gets the splitter plate and the lens):
  1. cleanup: every lit face, the corner lamp units, the gloss black add-ons on the nose paint (blade groove, mouth panel, lamp
     bezels), the louvre slats, the old splitter with its struts and the loose carbon bits at the lower corners go; the chin
     paint gets its body colour back (it frames the openings now).
  2. head lamps: the fender patch becomes a smoked glass lens (smooth normals from a fitted surface) over a dark housing, with
     three lit projector elements (a disc under the glass, a small hot core on it) and a thin daytime blade on its inboard edge
     (above the glass: full brightness).
  3. side intakes: a matte dark duct (back wall, ceiling, end walls, no floor that faces the camera) closes each opening
     11 cm behind the lip and carries carbon vanes that catch the light.
  4. centre intake: a real slot cut into the nose keel (clean cut, the paint around it is the frame), dark tunnel, the same vanes.
  5. splitter: a 10 mm carbon blade with a chamfered edge that follows the nose outline at a constant lead (front bound
     unchanged), end plates on the side edges that run to 5 cm ahead of the front tyres, and a carbon valance that joins it
     to the lip (no struts).
Run (Blender, headless):  blender.exe -b --factory-startup -P assets_src/vehicles/hero_reshape/aurelion_front.py -- [lod ...]
A GLB already done carries the glTF extra "front" on its body node and is skipped. FRONT_IN / FRONT_OUT (directories) redirect
the input and the output for previews.
"""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

CAR = "bosfor_yildirim"
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
WHITE = (1.0, 1.0, 1.0, 1.0)
BLACK = (0.02, 0.02, 0.022, 1.0)    # matte duct walls (vertex colours are sRGB bytes here, linear in the GLB)
HOUSING = (0.06, 0.06, 0.065, 1.0)  # lamp housing under the glass
FWD = Vector((0.0, -1.0, 0.0))      # Blender car space: nose at -y, z up
UP = Vector((0.0, 0.0, 1.0))
FRONT_Y = -2.39                     # front bound of the car (the old splitter's leading edge): unchanged
VENT_BOX = (0.50, 0.95, -2.00, -1.30, 0.43, 0.75)  # |x| min max, y min max, z min max: the fender lamp patch (aaa: hood_vents)
# half plan outline of the splitter's leading edge (|x|, y): the LOD0 nose silhouette moved forward to FRONT_Y, printed by the LOD0 run
SPLITTER_EDGE = [(0.0000, -2.3900), (0.0613, -2.3883), (0.1226, -2.3845), (0.1839, -2.3776), (0.2451, -2.3648), (0.3064, -2.3438),
                 (0.3677, -2.3190), (0.4290, -2.2958), (0.4903, -2.2714), (0.5516, -2.2387), (0.6129, -2.1960), (0.6741, -2.1512),
                 (0.7354, -2.1082), (0.7967, -2.0554), (0.8580, -1.9835)]
# right lamp cover in outline (inboard edge front to rear, outboard edge back to the front), printed by the LOD0 run
LENS_OUTLINE = [(0.574, -1.904, 0.463), (0.584, -1.861, 0.485), (0.616, -1.809, 0.519), (0.665, -1.755, 0.562), (0.717, -1.702, 0.603),
                (0.745, -1.638, 0.638), (0.771, -1.572, 0.666), (0.792, -1.520, 0.683), (0.825, -1.536, 0.666), (0.815, -1.593, 0.644),
                (0.799, -1.663, 0.613), (0.784, -1.734, 0.577), (0.752, -1.797, 0.547), (0.717, -1.858, 0.511), (0.689, -1.912, 0.476),
                (0.608, -1.920, 0.458)]


# ---------------------------------------------------------------- helpers (same contracts as aurelion_aaa.py)

def names_of(ob):
    return [m.name if m else "" for m in ob.data.materials]


def bvh_of(objs):
    verts, polys = [], []
    for ob in objs:
        base = len(verts)
        verts += [ob.matrix_world @ v.co for v in ob.data.vertices]
        polys += [[base + i for i in p.vertices] for p in ob.data.polygons]
    return BVHTree.FromPolygons(verts, polys)


def front_y(bvh, x, z):
    """y of the first surface seen from the front at (x, z), or None (also when the ray only meets the tail)."""
    h = bvh.ray_cast(Vector((x, -5.0, z)), Vector((0, 1, 0)), 12.0)[0]
    return h.y if h is not None and h.y < -1.5 else None


def down_z(bvh, x, y):
    h = bvh.ray_cast(Vector((x, y, 3.0)), Vector((0, 0, -1)), 6.0)[0]
    return h.z if h is not None and h.z > 0.25 else None


def add_part(target, build, m_name, colour=WHITE, smooth=False, normal_of=None):
    """Builds into a world-space bmesh and appends to target on its existing material slot; the target's custom normals are
    kept and the new corners get their own (normal_of(world position) when given)."""
    bm = bmesh.new()
    build(bm)
    if not bm.faces:
        bm.free()
        return 0
    mw = target.matrix_world
    bm.transform(mw.inverted())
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
    names = names_of(target)
    if m_name not in names:
        raise RuntimeError("%s has no %s slot: a new slot would be a new draw call" % (target.name, m_name))
    idx = names.index(m_name)
    for f in bm.faces:
        f.material_index = idx
        f.smooth = smooth or normal_of is not None
    ntri = sum(len(f.verts) - 2 for f in bm.faces)
    tmp = bpy.data.meshes.new("tmp")
    bm.to_mesh(tmp)
    bm.free()
    cn = [Vector(c.vector) for c in me.corner_normals]
    if normal_of is None:
        cn += [Vector(c.vector) for c in tmp.corner_normals]
    else:
        r = mw.to_3x3().inverted()
        cn += [(r @ normal_of(mw @ tmp.vertices[lp.vertex_index].co)).normalized() for lp in tmp.loops]
    bm2 = bmesh.new()
    bm2.from_mesh(me)
    bm2.from_mesh(tmp)
    bm2.to_mesh(me)
    bm2.free()
    me.normals_split_custom_set(cn)
    bpy.data.meshes.remove(tmp)
    return ntri


def delete_polys(ob, idx):
    if not idx:
        return 0
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in set(idx)], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    return len(set(idx))


def delete_faces_where(ob, pred):
    """pred(world centre, material name, world vertices) -> delete."""
    me, mw, names = ob.data, ob.matrix_world, names_of(ob)
    return delete_polys(ob, [p.index for p in me.polygons
                             if pred(mw @ p.center, names[p.material_index], [mw @ me.vertices[i].co for i in p.vertices])])


def islands(ob):
    """Connected parts of a mesh (vertices welded by position): dicts with faces, n, mats, lo, hi (world), ax (|x| min, max)."""
    me, mw = ob.data, ob.matrix_world
    co = [mw @ v.co for v in me.vertices]
    wid, ids = {}, []
    for c in co:
        ids.append(wid.setdefault((round(c.x, 4), round(c.y, 4), round(c.z, 4)), len(wid)))
    parent = list(range(len(wid)))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    for p in me.polygons:
        r = find(ids[p.vertices[0]])
        for v in p.vertices[1:]:
            q = find(ids[v])
            if q != r:
                parent[q] = r
    names = names_of(ob)
    out = {}
    for p in me.polygons:
        d = out.setdefault(find(ids[p.vertices[0]]), {"faces": [], "pts": [], "mats": set()})
        d["faces"].append(p.index)
        d["mats"].add(names[p.material_index])
        d["pts"] += [co[v][:] for v in p.vertices]
    for d in out.values():
        P = np.array(d.pop("pts"))
        d["lo"], d["hi"], d["n"] = P.min(0), P.max(0), len(d["faces"])
        d["ax"] = (np.abs(P[:, 0]).min(), np.abs(P[:, 0]).max())
    return list(out.values())


class Poly:
    """Polygons collected per part; emitted into a bmesh with shared vertices. Each polygon is oriented to `want`."""

    def __init__(self):
        self.polys = []

    def add(self, pts, want):
        n = Vector((0, 0, 0))
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            n += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
        if n.length < 1e-10:
            return
        c = sum(pts, Vector()) / len(pts)
        w = want(c) if callable(want) else want
        self.polys.append(list(pts) if n.dot(w) >= 0 else list(pts)[::-1])

    def bridge(self, a, b, want, closed=True):
        for i in range(len(a) if closed else len(a) - 1):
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

    def put(self, target, m_name, colour=WHITE, smooth=False, normal_of=None):
        if not self.polys:
            return 0
        return add_part(target, self.emit, m_name, colour, smooth, normal_of)


def point_in_poly(x, z, pts):
    inside = False
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        if (a[1] > z) != (b[1] > z) and x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0]:
            inside = not inside
    return inside


def box_strip(poly, sections):
    """A closed bar swept through `sections` (each a closed loop of points around the bar), capped at both ends."""
    for a, b in zip(sections, sections[1:]):
        mid = (sum(a, Vector()) / len(a) + sum(b, Vector()) / len(b)) / 2
        poly.bridge(a, b, lambda c, mid=mid: c - mid)
    for s, other in ((sections[0], sections[1]), (sections[-1], sections[-2])):
        poly.add(list(s), sum(s, Vector()) / len(s) - sum(other, Vector()) / len(other))


# ---------------------------------------------------------------- 1. cleanup

def cleanup(o, lod):
    body, trim = o["body"], o["trim"]
    n_lit = 0
    if "lights_front" in o:
        n_lit = len(o["lights_front"].data.polygons)
        delete_polys(o["lights_front"], list(range(n_lit)))
    n_lit += delete_faces_where(trim, lambda c, m, v: m == "M_LightFront")
    # nose paint: the gloss black add-ons (sRGB byte 0.035) go, the chin shade (down to 0.05 linear) becomes body colour again
    bm = bmesh.new()
    bm.from_mesh(body.data)
    lay = bm.loops.layers.color.active
    mw = body.matrix_world
    kill = [f for f in bm.faces if f.loops[0][lay][0] < 0.06]
    if lod == 2:  # the 2.9k-triangle shell keeps its dark chin and the gloss mouth panel on the keel; the strays and the old lamp bezels go
        keep = lambda f: all((mw @ v.co).y < -1.5 for v in f.verts) and abs((mw @ f.calc_center_median()).x) < 0.62 and (mw @ f.calc_center_median()).z < 0.315
        kill = [f for f in kill if not keep(f)]
    n_black = len(kill)
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    n_chin = 0
    for f in (bm.faces if lod <= 1 else []):
        for lp in f.loops:
            if lp[lay][0] < 0.999:
                w = mw @ lp.vert.co
                if w.y < -1.80 and abs(w.x) < 0.85:
                    lp[lay] = WHITE
                    n_chin += 1
    bm.to_mesh(body.data)
    bm.free()
    n_glass = delete_faces_where(o["glass"], lambda c, m, v: c.z < 0.47) if "glass" in o else 0  # corner lamp domes (and their halves on the tail)
    kill, lens = [], {}
    x0, x1, y0, y1, z0, z1 = VENT_BOX
    for d in islands(trim):
        lo, hi, (ax0, ax1) = d["lo"], d["hi"], d["ax"]
        in_vent = ax0 > x0 and ax1 < x1 and lo[1] > y0 and hi[1] < y1 and lo[2] > z0 and hi[2] < z1 and lo[0] * hi[0] > 0
        if d["mats"] == {"M_Trim"} and lo[2] > 0.33 and hi[2] < 0.46 and ax0 > 0.69 and ax1 < 0.79:
            kill += d["faces"]  # corner lamp reflectors
        elif d["mats"] == {"M_Carbon"} and lo[1] < -1.58 and hi[2] < 0.20:
            kill += d["faces"]  # old splitter, its struts, the loose plates and slivers at the lower corners
        elif d["mats"] == {"M_Carbon"} and in_vent:
            kill += d["faces"]  # louvre slats
        elif d["mats"] == {"M_Trim"} and d["n"] <= 8 and hi[1] < -1.6 and hi[2] < 0.47 and ax0 > 0.80:
            kill += d["faces"]  # stray bits at the corners
        elif d["mats"] == {"M_Trim"} and in_vent:
            lens.setdefault(1 if lo[0] > 0 else -1, []).append(d)
    lens_tris = {}
    me, mw = trim.data, trim.matrix_world
    for s, ds in lens.items():
        ds.sort(key=lambda d: -d["n"])  # the cover is the densest part; the others are the old inner layers
        lens_tris[s] = [[mw @ me.vertices[i].co for i in me.polygons[fi].vertices] for fi in ds[0]["faces"]]
        kill += ds[0]["faces"]
        if lod <= 1:  # the old inner layers of the lamp: a clean housing replaces them
            for d in ds[1:]:
                kill += d["faces"]
    for s in (-1, 1):  # a coarse LOD has the patch welded to other trim: the up-facing dark faces in the lamp box (the aaa rule)
        if len(lens_tris.get(s, [])) < 6:
            fs = [p.index for p in me.polygons if names_of(trim)[p.material_index] == "M_Trim" and (mw @ p.center).x * s > x0
                  and abs((mw @ p.center).x) < x1 and y0 < (mw @ p.center).y < y1 and z0 < (mw @ p.center).z < z1 and (mw.to_3x3() @ p.normal).z > 0.2]
            if fs:
                lens_tris[s] = [[mw @ me.vertices[i].co for i in me.polygons[fi].vertices] for fi in fs]
                kill += fs
    n_trim = delete_polys(trim, kill)
    n_under = 0
    if "underbody" in o:
        n_under = delete_polys(o["underbody"], [fi for d in islands(o["underbody"]) if d["n"] <= 8 and d["hi"][1] < -1.6 for fi in d["faces"]])
    print("[front] cleanup lod%d: %d lit, %d gloss black paint, %d chin corners to body colour, %d lamp dome, %d trim, %d underbody faces; lens tris %s"
          % (lod, n_lit, n_black, n_chin, n_glass, n_trim, n_under, {s: len(t) for s, t in lens_tris.items()}))
    return lens_tris


# ---------------------------------------------------------------- 2. head lamps

def head_lamps(o, lod, lens_tris):
    glass, housing, floor, lit = Poly(), Poly(), Poly(), Poly()
    fits = []
    can_light = "lights_front" in o or "M_LightFront" in names_of(o["trim"])
    for s in (-1, 1):
        tris = lens_tris.get(s)
        if not tris or len(tris) < 6:  # LOD2 and LOD3 have a hole in the paint there: the lens is the LOD0 outline as a fan
            ring = [Vector((s * x, y, z)) for x, y, z in LENS_OUTLINE[::(2 if lod >= 3 else 1)]]
            cen = sum(ring, Vector()) / len(ring)
            tris = [[cen, ring[i], ring[(i + 1) % len(ring)]] for i in range(len(ring))]
        P = np.array([p[:] for t in tris for p in t])
        mu, sc = P.mean(0), P.std(0) + 1e-9
        ux, uy = (P[:, 0] - mu[0]) / sc[0], (P[:, 1] - mu[1]) / sc[1]
        deg = 3 if len(np.unique(P.round(4), axis=0)) >= 30 else 1
        terms = [(i, j) for i in range(deg + 1) for j in range(deg + 1 - i)]
        coef = np.linalg.lstsq(np.stack([ux ** i * uy ** j for i, j in terms], 1), P[:, 2], rcond=None)[0]

        def f(x, y, mu=mu, sc=sc, terms=terms, coef=coef):
            a, b = (x - mu[0]) / sc[0], (y - mu[1]) / sc[1]
            z = sum(c * a ** i * b ** j for c, (i, j) in zip(coef, terms))
            dx = sum(c * i * a ** (i - 1) * b ** j for c, (i, j) in zip(coef, terms) if i) / sc[0]
            dy = sum(c * j * a ** i * b ** (j - 1) for c, (i, j) in zip(coef, terms) if j) / sc[1]
            return z, Vector((-dx, -dy, 1.0)).normalized()
        fits.append((s, f))
        # the lens keeps its outline and vertices (it meets the paint there); the housing is the same surface 22 mm lower
        depth = 0.022
        edges = {}
        for t in tris:
            glass.add(list(t), UP)
            for a, b in ((0, 1), (1, 2), (2, 0)):
                k = tuple(sorted(((round(t[a].x, 4), round(t[a].y, 4), round(t[a].z, 4)), (round(t[b].x, 4), round(t[b].y, 4), round(t[b].z, 4)))))
                edges.setdefault(k, []).append((t[a], t[b]))
        cen = Vector(mu)
        bnd = [e[0] for e in edges.values() if len(e) == 1]
        low = lambda p: p - f(p.x, p.y)[1] * depth
        for t in tris:
            floor.add([low(p) for p in t], UP)
        if lod <= 2:
            for a, b in bnd:
                housing.add([a, b, low(b), low(a)], lambda c: cen - c)
        if not can_light:
            continue
        # lamp axes in plan: u along the lamp (to the rear), v across it (inboard)
        xy = P[:, :2] - mu[:2]
        _, V = np.linalg.eigh(np.cov(xy.T))
        u = V[:, 1] if V[1, 1] > 0 else -V[:, 1]
        v = np.array([-u[1], u[0]])
        if v[0] * s > 0:
            v = -v
        B = np.array([(a + (b - a) * k / 6.0)[:2] for a, b in bnd for k in range(7)]) - mu[:2]
        bu, bv = B @ u, B @ v
        L0, L1 = bu.min(), bu.max()
        nseg = {0: 18, 1: 9, 2: 4}[lod]
        us = [L0 + (L1 - L0) * (0.07 + 0.86 * i / nseg) for i in range(nseg + 1)]
        win = (L1 - L0) / nseg * 0.75
        hi = np.array([bv[np.abs(bu - t) < win].max() if (np.abs(bu - t) < win).any() else np.nan for t in us])
        lo = np.array([bv[np.abs(bu - t) < win].min() if (np.abs(bu - t) < win).any() else np.nan for t in us])
        ok = ~np.isnan(hi)
        hi, lo = np.interp(us, np.array(us)[ok], hi[ok]), np.interp(us, np.array(us)[ok], lo[ok])
        for _ in range(2):
            hi[1:-1] = (hi[:-2] + 2 * hi[1:-1] + hi[2:]) / 4
            lo[1:-1] = (lo[:-2] + 2 * lo[1:-1] + lo[2:]) / 4

        def at(t, q, off, mu=mu, u=u, v=v, f=f):
            x, y = mu[0] + u[0] * t + v[0] * q, mu[1] + u[1] * t + v[1] * q
            z, n = f(x, y)
            return Vector((x, y, z)) + n * off
        if lod == 0 and s == 1:  # the source of LENS_OUTLINE (paste it there when the LOD0 lamp patch changes)
            fr = (0.03, 0.12, 0.25, 0.40, 0.55, 0.70, 0.85, 0.97)
            ex = [(L0 + (L1 - L0) * a, bv[np.abs(bu - (L0 + (L1 - L0) * a)) < (L1 - L0) * 0.04]) for a in fr]
            pts = [at(t, q.max(), 0.002) for t, q in ex] + [at(t, q.min(), 0.002) for t, q in ex[::-1]]
            print("[front] LENS_OUTLINE = [" + ", ".join("(%.3f, %.3f, %.3f)" % p[:] for p in pts) + "]")
        # daytime blade: on the glass, along the inboard edge, tapering to both tips
        prev = None
        for i, t in enumerate(us):
            hw = 0.0016 + 0.0034 * math.sin(math.pi * i / nseg) ** 0.6
            vc = hi[i] - 0.011 - hw
            cur = (at(t, vc + hw, 0.0032), at(t, vc - hw, 0.0032)) if vc - hw > lo[i] + 0.004 else None
            if prev is not None and cur is not None:
                lit.add([prev[0], prev[1], cur[1], cur[0]], UP)
            prev = cur
        # projector elements under the glass, on the centre line of the lamp
        for a in ((0.30, 0.52, 0.73) if lod <= 1 else (0.5,)):
            t = L0 + (L1 - L0) * a
            i = int(np.argmin(np.abs(np.array(us) - t)))
            r = min(0.023 if lod <= 1 else 0.032, 0.30 * (hi[i] - lo[i]))
            if r < 0.008:
                continue
            c = at(t, (hi[i] + lo[i]) / 2 - 0.006, -0.012)
            n = f(c.x, c.y)[1]
            t1 = (Vector((u[0], u[1], 0.0)) - n * n.dot(Vector((u[0], u[1], 0.0)))).normalized()
            t2 = n.cross(t1)
            ng = {0: 12, 1: 8, 2: 6}[lod]
            lit.fan([c + (t1 * math.cos(2 * math.pi * k / ng) + t2 * math.sin(2 * math.pi * k / ng)) * r for k in range(ng)], c, n)
            if lod <= 1:  # the hot core of each projector sits on the glass (full brightness); the dimmer ring under the glass gives the depth
                c2 = c + n * 0.0152
                lit.fan([c2 + (t1 * math.cos(2 * math.pi * k / ng) + t2 * math.sin(2 * math.pi * k / ng)) * r * 0.42 for k in range(ng)], c2, n)

    def normal_of(p):
        return min(fits, key=lambda sf: abs(sf[0] * 0.7 - p.x))[1](p.x, p.y)[1]
    n_lens = glass.put(o["glass"], "M_Glass", WHITE, normal_of=normal_of)
    n_house = housing.put(o["trim"], "M_Trim", HOUSING) + floor.put(o["trim"], "M_Trim", HOUSING, normal_of=normal_of)
    n_lit = lit.put(o["lights_front"] if "lights_front" in o else o["trim"], "M_LightFront") if can_light else 0
    print("[front] head lamps lod%d: %d lens, %d housing, %d lit tris" % (lod, n_lens, n_house, n_lit))


# ---------------------------------------------------------------- 3. side intakes

DUCT_X = (0.235, 0.80)   # stations of the duct; the opening itself is about 0.28 .. 0.76
DUCT_D = 0.11            # depth behind the lip
DUCT_LOW = 0.112         # the ducts go down into the splitter plate (its top is at 0.114)


def lip_y(bvh, x):
    """The lower lip (front ray at its height); the nose plan curve where a ray finds nothing."""
    for z in (0.188, 0.180, 0.195):
        y = front_y(bvh, x, z)
        if y is not None and y < -1.6:
            return y
    return -2.29 + 0.5 * x * x


def side_intakes(o, lod, bvh):
    """bvh: the body after the openings were cleared."""
    nst = {0: 14, 1: 8, 2: 4}[lod]
    nvane = 2 if lod <= 1 else 1
    duct, vanes = Poly(), Poly()
    for s in (-1.0, 1.0):
        prof, tops = [], []
        for i in range(nst + 1):
            ax = DUCT_X[0] + (DUCT_X[1] - DUCT_X[0]) * i / nst
            x = s * ax
            yl = lip_y(bvh, x)
            in_open = 0.29 < ax < 0.745
            ze = 0.188
            while in_open and ze < 0.230 and (front_y(bvh, x, ze + 0.002) or 9) < yl + 0.03:
                ze += 0.002
            zf = min(ze, 0.212) - 0.005
            y0 = (front_y(bvh, x, zf) or yl) + 0.003
            yb = yl + DUCT_D
            zr, yr = 0.30, None
            while zr < 0.44:
                yr = front_y(bvh, x, zr)
                if yr is not None and yr < yl + 0.03:
                    break
                zr += 0.002
            if yr is None or yr >= yl + 0.03:
                zr, yr = 0.34, yl - 0.04
            zc = max((down_z(bvh, x, yb) or (zr + 0.03)) - 0.004, zr + 0.004)
            # no floor that faces the camera: a matte floor seen at a grazing angle mirrors the room's light bars as a white stripe
            # (reflection probes know nothing of the duct around it). Behind the lip the duct drops at 52 degrees to the splitter's
            # top (hidden from any camera below that), so the eye meets the back wall or the carbon weave of the splitter.
            prof.append([Vector((x, y0, zf)), Vector((x, y0 + 0.06, DUCT_LOW)), Vector((x, yb, DUCT_LOW)), Vector((x, yb, zc)), Vector((x, yr + 0.002, zr + 0.001))])
            if in_open:
                tops.append((ax, zr, zf))
        axis = lambda c: Vector((c.x, lip_y(bvh, c.x) + 0.05, 0.275)) - c
        for a, b in zip(prof, prof[1:]):
            duct.bridge(a, b, axis, closed=False)
        duct.add(prof[0], Vector((s, 0, 0)))
        duct.add(prof[-1], Vector((-s, 0, 0)))
        # vanes: straight carbon blades at thirds of the opening; the opening's top edge rises towards the corner
        A = np.array(tops)
        kz, bz = np.polyfit(A[:, 0], A[:, 1], 1) if len(A) >= 2 else (0.0, 0.34)
        zfl = float(np.median(A[:, 2])) if len(A) else 0.205
        for k in range(1, nvane + 1):
            secs = []
            for i in range(nst + 1):
                ax = 0.25 + (0.775 - 0.25) * i / nst
                x = s * ax
                zt = min(max(kz * min(max(ax, 0.30), 0.74) + bz, 0.32), 0.40)
                z = zfl + (zt - zfl) * k / (nvane + 1.0)
                yl = lip_y(bvh, x) + 0.016
                secs.append([Vector((x, yl, z + 0.0035)), Vector((x, yl + 0.055, z + 0.0155)), Vector((x, yl + 0.055, z + 0.0085)), Vector((x, yl, z - 0.0035))])
            box_strip(vanes, secs)
        print("[front]   side %+d: opening top z = %.3f %+.3f |x|, floor %.3f" % (s, bz, kz, zfl))
    nd = duct.put(o["trim"], "M_Trim", BLACK)
    nv = vanes.put(o["trim"], "M_Carbon", WHITE, smooth=True)
    print("[front] side intakes lod%d: %d duct, %d vane tris" % (lod, nd, nv))


# ---------------------------------------------------------------- 4. centre intake

def centre_intake(o, lod, bvh):
    """A slot cut into the keel face: four clean cuts through the paint, the faces inside go; tunnel and vanes behind it."""
    body = o["body"]
    xk = 0.10
    while xk < 0.40 and (front_y(bvh, xk + 0.005, 0.26) or 9) < -2.20:
        xk += 0.005
    wt, z0, z1 = xk - 0.050, 0.224, 0.300
    wb = wt - 0.032
    if wt < 0.09:
        print("[front] centre intake lod%d: keel too narrow (%.3f), left closed" % (lod, xk))
        return
    if lod >= 2:  # closed keel: one carbon vane on the gloss panel stands for the slot
        vane = Poly()
        zv = (z0 + z1) / 2
        yv = (front_y(bvh, 0.006, zv) or -2.32) - 0.004
        box_strip(vane, [[Vector((x, yv, zv + 0.004)), Vector((x, yv + 0.012, zv + 0.004)), Vector((x, yv + 0.012, zv - 0.004)), Vector((x, yv, zv - 0.004))] for x in (-wb, 0.0, wb)])
        print("[front] centre intake lod%d: keel closed, %d vane tris" % (lod, vane.put(o["trim"], "M_Carbon", WHITE)))
        return
    outline = [(-wb, z0), (wb, z0), (wt, z1), (-wt, z1)]
    mw = body.matrix_world
    inv, rot = mw.inverted(), mw.to_3x3()
    me = body.data
    me.calc_loop_triangles()
    near = lambda c: abs(c.x) < wt + 0.12 and c.y < -2.10 and 0.14 < c.z < 0.39
    old = [([mw @ me.vertices[v].co for v in t.vertices], [Vector(me.corner_normals[l].vector) for l in t.loops])
           for t in me.loop_triangles if near(mw @ me.polygons[t.polygon_index].center)]
    old_bvh = BVHTree.FromPolygons([p for tri, _ in old for p in tri], [[3 * i, 3 * i + 1, 3 * i + 2] for i in range(len(old))])
    bm = bmesh.new()
    bm.from_mesh(body.data)

    def keel_faces():
        out = []
        for f in bm.faces:
            c = mw @ f.calc_center_median()
            if abs(c.x) < wt + 0.08 and c.y < -2.15 and 0.16 < c.z < 0.37 and (rot @ f.normal).y < -0.3:
                out.append(f)
        return out
    for i in range(4):
        a, b = outline[i], outline[(i + 1) % 4]
        no = Vector((-(b[1] - a[1]), 0.0, b[0] - a[0])).normalized()
        fs = keel_faces()
        geom = list({v for f in fs for v in f.verts}) + list({e for f in fs for e in f.edges}) + fs
        bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-6, plane_co=inv @ Vector((a[0], 0.0, a[1])), plane_no=rot.inverted().transposed() @ no)
    kill = [f for f in keel_faces() if point_in_poly((mw @ f.calc_center_median()).x, (mw @ f.calc_center_median()).z, outline)]
    n_kill = len(kill)
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(body.data)
    bm.free()
    # the cuts interpolate the stored normals badly: every corner near the keel takes the old surface's normal at its place
    cn = [Vector(c.vector) for c in me.corner_normals]
    for p in me.polygons:
        pc = mw @ p.center
        if not near(pc):
            continue
        for li in p.loop_indices:
            w = mw @ me.vertices[me.loops[li].vertex_index].co
            loc, _, idx, dist = old_bvh.find_nearest(w + (pc - w) * 0.03)
            if idx is None or dist > 0.004:
                continue
            tri, nrm = old[idx]
            wts = poly_3d_calc(tri, loc)
            cn[li] = (nrm[0] * wts[0] + nrm[1] * wts[1] + nrm[2] * wts[2]).normalized()
    me.normals_split_custom_set(cn)
    # tunnel: the ring follows the keel face along the cut
    step = {0: 0.03, 1: 0.05, 2: 0.10}[lod]
    ring = []
    for i in range(4):
        a, b = Vector(outline[i]), Vector(outline[(i + 1) % 4])
        n = max(1, int(math.ceil((b - a).length / step)))
        ring += [a + (b - a) * k / n for k in range(n)]
    cz = (z0 + z1) / 2
    yface = front_y(bvh, 0.0, cz) or -2.32
    R0 = [Vector((q.x, front_y(bvh, q.x, q.y) or yface, q.y)) for q in ring]
    depth = 0.10
    # the walls flare out behind the paint edge (the eye meets the back wall only, see side_intakes); the bottom drops to the splitter
    R1 = [Vector((p.x * 1.06, p.y + depth - (0.03 if p.z < cz else 0.0), DUCT_LOW + (p.z - z0) / (z1 - z0) * (0.312 - DUCT_LOW))) for p in R0]
    tun = Poly()
    tun.bridge(R0, R1, lambda c: Vector((-c.x, 0.0, cz - c.z)))
    tun.fan(R1, Vector((0.0, yface + depth, (DUCT_LOW + 0.312) / 2)), FWD)
    vanes = Poly()
    nvane = 2 if lod <= 1 else 1
    for k in range(1, nvane + 1):
        z = z0 + (z1 - z0) * k / (nvane + 1.0)
        w = wb + (wt - wb) * (z - z0) / (z1 - z0) + 0.004
        nx = {0: 6, 1: 3, 2: 1}[lod]
        secs = []
        for i in range(nx + 1):
            x = -w + 2 * w * i / nx
            yl = (front_y(bvh, x * 0.96, z) or yface) + 0.016
            secs.append([Vector((x, yl, z + 0.003)), Vector((x, yl + 0.05, z + 0.013)), Vector((x, yl + 0.05, z + 0.007)), Vector((x, yl, z - 0.003))])
        box_strip(vanes, secs)
    nt = tun.put(o["trim"], "M_Trim", BLACK)
    nv = vanes.put(o["trim"], "M_Carbon", WHITE, smooth=True)
    print("[front] centre intake lod%d: keel half width %.3f, slot %.3f/%.3f x %.3f-%.3f, %d paint faces out, %d tunnel, %d vane tris"
          % (lod, xk, wb, wt, z0, z1, n_kill, nt, nv))


# ---------------------------------------------------------------- 5. splitter

def splitter(o, lod, bvh, valance=True):
    """bvh: the body. Plan outline: the nose silhouette moved forward by a constant lead (FRONT_Y at the centre line)."""
    n = {0: 28, 1: 14, 2: 8, 3: 6}[lod]
    xe, yback, zt, zb = 0.858, -1.80, 0.114, 0.104
    xr, yr = 0.900, -1.70  # rear corners: the side edges follow the bumper corner to 5 cm ahead of the tyre (its front is at -1.65)
    axs = [xe * i / (n // 2) for i in range(n // 2 + 1)]
    sil = []
    for ax in axs:
        ys = [front_y(bvh, sx * max(ax, 0.006), 0.17 + 0.0125 * k) for k in range(21) for sx in (-1, 1)]  # never on the mirror seam
        ys = [y for y in ys if y is not None]
        sil.append(min(ys) if ys else None)
    for i in range(len(sil)):
        if sil[i] is None:
            sil[i] = sil[i - 1] if i else -2.33
    for i in range(1, len(sil)):
        sil[i] = max(sil[i], sil[i - 1])  # the nose only sweeps back towards the corners
    smooth = list(sil)
    for i in range(1, len(sil) - 1):
        smooth[i] = (sil[i - 1] + 2 * sil[i] + sil[i + 1]) / 4
    lead = smooth[0] - FRONT_Y
    half = [(ax, min(y - lead, yback - 0.10)) for ax, y in zip(axs, smooth)]
    if lod == 0:  # the source of SPLITTER_EDGE (paste it there when the LOD0 nose changes)
        print("[front] SPLITTER_EDGE = [" + ", ".join("(%.4f, %.4f)" % q for q in half) + "]")
    half = [(ax, float(np.interp(ax, [q[0] for q in SPLITTER_EDGE], [q[1] for q in SPLITTER_EDGE]))) for ax in axs]  # the same outline at every LOD
    edge = [(-ax, y) for ax, y in half[:0:-1]] + half  # left tip .. centre .. right tip
    carbon, edge_pl, val_pl = Poly(), Poly(), Poly()
    out = lambda c: Vector((c.x, c.y + 2.05, 0))
    top_in = [Vector((x, y + 0.009, zt)) for x, y in edge] + [Vector((xr, yr, zt)), Vector((-xr, yr, zt))]
    top_out = [Vector((x, y, zt - 0.004)) for x, y in edge]
    bot = [Vector((x, y, zb)) for x, y in edge] + [Vector((xr, yr, zb)), Vector((-xr, yr, zb))]
    carbon.fan(top_in, Vector((0, -2.05, zt)), UP)
    carbon.fan(bot, Vector((0, -2.05, zb)), -UP)
    ne = len(edge)
    for i in range(ne - 1):
        edge_pl.add([top_in[i], top_in[i + 1], top_out[i + 1], top_out[i]], Vector((0, -0.4, 1)))
        edge_pl.add([top_out[i], top_out[i + 1], bot[i + 1], bot[i]], out)
    for i in (ne - 1, ne, ne + 1):  # tips and back edge closed
        j = (i + 1) % (ne + 2)
        carbon.add([top_in[i], top_in[j], bot[j], bot[i]], out)
    carbon.add([top_in[0], top_out[0], bot[0]], Vector((-1, 0, 0)))
    carbon.add([top_in[ne - 1], top_out[ne - 1], bot[ne - 1]], Vector((1, 0, 0)))
    if lod <= 2:
        ytip = half[-1][1]
        xl = lambda y: xe + (xr - xe) * (y - ytip) / (yr - ytip)  # the plate stands on the side edge
        for s in (-1.0, 1.0):  # end plates: 12 mm fins on the side edges, raked at both ends; they also hide the under-tray's edge ahead of the tyre
            pr = [(ytip + 0.004, zb), (yr - 0.005, zb), (yr - 0.005, 0.160), (yr - 0.045, 0.205), (yback - 0.035, 0.205), (ytip + 0.03, 0.150), (ytip + 0.004, 0.132)]
            pi_, po_ = [Vector((s * (xl(y) - 0.012), y, z)) for y, z in pr], [Vector((s * xl(y), y, z)) for y, z in pr]
            carbon.add(pi_, Vector((-s, 0, 0)))
            carbon.add(po_, Vector((s, 0, 0)))
            mid = (sum(pi_, Vector()) / len(pi_) + sum(po_, Vector()) / len(po_)) / 2
            carbon.bridge(pi_, po_, lambda c, mid=mid: c - mid)
    if valance and lod <= 2:
        prev = None
        for i in range(n + 1):
            x = -0.80 + 1.60 * i / n
            yv = lip_y(bvh, x) + 0.010
            cur = (Vector((x, yv, 0.196)), Vector((x, yv - 0.014, zt - 0.001)))
            if prev is not None:
                val_pl.add([prev[0], cur[0], cur[1], prev[1]], FWD)
            prev = cur
    has_carbon = "M_Carbon" in names_of(o["trim"])
    nt = sum(pl.put(o["trim"], "M_Carbon" if has_carbon else "M_Trim", WHITE if has_carbon else BLACK, smooth=sm)
             for pl, sm in ((carbon, False), (edge_pl, True), (val_pl, True)))
    print("[front] splitter lod%d: lead %.3f, tip y %.3f, %d tris" % (lod, lead, half[-1][1], nt))


# ---------------------------------------------------------------- driver

def revise(o, lod):
    if lod >= 3:
        # the impostor has no lamp or intake parts; only the splitter follows (it is the car's front outline)
        k = delete_faces_where(o["trim"], lambda c, m, v: c.y < -1.75 and c.z < 0.135 and abs(c.x) < 0.90)
        print("[front] lod3: %d old splitter faces out" % k)
        splitter(o, lod, bvh_of([o["body"]]), valance=False)
        head_lamps(o, lod, {})
        return
    lens_tris = cleanup(o, lod)
    bvh = bvh_of([o["body"]])
    head_lamps(o, lod, lens_tris)
    side_intakes(o, lod, bvh)
    centre_intake(o, lod, bvh)
    splitter(o, lod, bvh_of([o["body"]]))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    lods = [int(a) for a in argv] or [0, 1, 2, 3]
    cfg = json.load(open(os.path.join(ROOT, "assets_src", "pipeline", "vehicle_configs", CAR + ".json"), encoding="utf-8"))
    shipped = os.path.join(ROOT, "game", "assets", "vehicles", CAR)
    indir, outdir = os.environ.get("FRONT_IN") or shipped, os.environ.get("FRONT_OUT") or shipped
    for lod in lods:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=os.path.join(indir, "%s_lod%d.glb" % (CAR, lod)))
        o = {ob.name: ob for ob in bpy.data.objects if ob.type == "MESH"}
        if o["body"].get("front") == 1:
            print("[front] skip lod%d: already applied" % lod)
            continue
        if lod < 3 and o["body"].get("aaa") != 1:
            print("[front] lod%d: run aurelion_aaa.py first" % lod)
            continue
        before = {nm: len(ob.data.polygons) for nm, ob in o.items()}
        revise(o, lod)
        o["body"]["front"] = 1
        print("[front] lod%d faces: %s" % (lod, {nm: (before[nm], len(ob.data.polygons)) for nm, ob in o.items() if before[nm] != len(ob.data.polygons)}))
        bpy.ops.object.select_all(action="DESELECT")
        for ob in bpy.data.objects:
            ob.select_set(True)
        outp = os.path.join(outdir, "%s_lod%d.glb" % (CAR, lod))
        bpy.ops.export_scene.gltf(
            filepath=outp, export_format="GLB", use_selection=True, export_copyright=cfg["copyright"],
            export_materials="EXPORT", export_extras=True, export_apply=False, export_yup=True,
            export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        )
        print("[front] wrote", outp)


main()
