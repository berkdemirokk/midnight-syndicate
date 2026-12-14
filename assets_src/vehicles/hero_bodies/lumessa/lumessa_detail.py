"""Lumessa, third step (2026-12-14): the parts a player reads as "a real car" on the grid and beside him. Windows set into
the body (black seal, flat glass 12 mm under the paint, black B-pillar), rear glass and painted engine louvres, a lamp band
sunk into the tail, a bumper with its own volume and plate recess, a finned diffuser, shut lines of constant width.
Everything is placed by rays against the uncut body (Surf), so a change of the cage needs no edit here.
Plane of a part: 'x' = seen from the side (u, v) = (y, z), 'y' = seen from behind (x, z), 'z' = seen from above (x, y)."""
import math

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

from lumessa_parts import _fan, inside, nearest_on, resample, torus_n
from platform_parts import box, new_object, tube


class Surf:
    """The uncut body with smooth normals."""

    def __init__(self, body):
        me = body.data
        self.co = [v.co.copy() for v in me.vertices]
        self.no = [v.normal.copy() for v in me.vertices]
        self.polys = [tuple(p.vertices) for p in me.polygons]
        self.tree = BVHTree.FromPolygons(self.co, self.polys)

    def at(self, plane, side, u, v):
        """(point, outward unit normal) of the body at (u, v) seen along the plane's axis, or None."""
        o, d = {"x": ((4.0 * side, u, v), (-side, 0, 0)), "y": ((u, 6.0 * side, v), (0, -side, 0)),
                "z": ((u, v, 4.0), (0, 0, -1))}[plane]
        p, n, i, _ = self.tree.ray_cast(Vector(o), Vector(d))
        if p is None:
            return None
        ids = self.polys[i]
        w = poly_3d_calc([self.co[k] for k in ids], p)
        s = sum((self.no[k] * a for k, a in zip(ids, w)), Vector())
        s = s.normalized() if s.length > 1e-6 else n
        return p, (s if s.dot(Vector(d)) < 0.0 else -s)


def rounded(pts, r, n=6):
    """Closed polygon whose corners become arcs of about radius r (one number, or one per corner)."""
    out, m = [], len(pts)
    for i in range(m):
        a, b, c = (Vector(pts[(i + k) % m]) for k in (-1, 0, 1))
        rr = r[i] if isinstance(r, (list, tuple)) else r
        d0, d1 = (a - b), (c - b)
        half = 0.5 * d0.angle(d1)
        t = min(rr / math.tan(half), 0.48 * d0.length, 0.48 * d1.length)
        p0, p1 = b + d0.normalized() * t, b + d1.normalized() * t
        for k in range(n + 1):
            s = k / n
            out.append(tuple(p0 * (1 - s) ** 2 + b * 2 * s * (1 - s) + p1 * s * s))
    return out


def _uv(plane, co):
    return (co.y, co.z) if plane == "x" else (co.x, co.z) if plane == "y" else (co.x, co.y)


def _shrunk(poly, d):
    """The outline moved outward by d (inward for d < 0)."""
    n = len(poly)
    ccw = sum(poly[i][0] * poly[(i + 1) % n][1] - poly[(i + 1) % n][0] * poly[i][1] for i in range(n)) > 0.0
    out = []
    for i in range(n):
        tu, tv = poly[(i + 1) % n][0] - poly[i - 1][0], poly[(i + 1) % n][1] - poly[i - 1][1]
        ln = math.hypot(tu, tv) or 1.0
        s = d / ln if ccw else -d / ln
        out.append((poly[i][0] + tv * s, poly[i][1] - tu * s))
    return out


def cut(body, surf, plane, side, poly):
    """Deletes the body faces inside the outline and pulls the ragged edge onto it (rim() covers it)."""
    edge = _shrunk(poly, 0.002)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bm.normal_update()
    uv = bm.loops.layers.uv["param"]

    def ours(f, c):
        n = f.normal
        return (c.x * side > 0.3 and abs(n.x) > 0.15) if plane == "x" else (c.y * side > 1.0 and n.y * side > 0.05) if plane == "y" else (c.z > 0.42 and n.z > 0.2)
    small = max(p[0] for p in edge) - min(p[0] for p in edge) < 0.25

    def near(faces):
        out = []
        for f in faces:
            c = f.calc_center_median()
            if ours(f, c):
                d = [math.dist(nearest_on(edge, *q), q) for q in [_uv(plane, c)] + [_uv(plane, v.co) for v in f.verts]]
                if min(d) < (0.02 if small else 0.05) or (small and any(inside(edge, *_uv(plane, v.co)) for v in f.verts)):
                    out.append(f)
        return out
    for _ in range(2 if small else 1):  # an opening beside an earlier one meets that one's many-sided faces: split them first
        bmesh.ops.triangulate(bm, faces=[f for f in near(bm.faces) if len(f.verts) > 4])
        bmesh.ops.subdivide_edges(bm, edges=list({e for f in near(bm.faces) for e in f.edges}), cuts=1, use_grid_fill=True)
    if small:
        bmesh.ops.triangulate(bm, faces=[f for f in near(bm.faces) if len(f.verts) > 4])
    bm.normal_update()
    gone = [f for f in bm.faces if ours(f, f.calc_center_median()) and inside(edge, *_uv(plane, f.calc_center_median()))]
    rim_v = {v for f in gone for v in f.verts}
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    on_edge = set()
    for v in rim_v:
        if v.is_valid and v.is_boundary:
            h = surf.at(plane, side, *nearest_on(edge, *_uv(plane, v.co)))
            if h and (h[0] - v.co).length < 0.12:
                v.co = h[0]
                on_edge.add(v)
    # slivers folded flat onto the edge would stand in the opening
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(v in on_edge for v in f.verts)], context="FACES")
    # a wall behind the cut: as an open border the collapse of the far LODs tore it, as a fold it holds
    wall = {}
    for e in [e for e in bm.edges if e.is_boundary and e.verts[0] in on_edge and e.verts[1] in on_edge]:
        f, (a, b) = e.link_faces[0], e.verts
        lp = next(q for q in f.loops if q.edge == e)
        a, b = lp.vert, lp.link_loop_next.vert
        for v in (a, b):
            if v not in wall:
                h = surf.at(plane, side, *_uv(plane, v.co))
                wall[v] = bm.verts.new(v.co - (h[1] if h else v.normal) * 0.015)
        g = bm.faces.new((b, a, wall[a], wall[b]))
        g.smooth = True
        e.smooth = False
        for q in g.loops:  # the wall keeps the cage parameter of its edge: split_region() reads it
            for r in q.vert.link_loops if q.vert in wall else ():
                if r.face is not g:
                    q[uv].uv = r[uv].uv
                    break
            else:
                q[uv].uv = lp[uv].uv
    bm.to_mesh(body.data)
    bm.free()


def rim(bm, surf, plane, side, poly, prof, step=0.02):
    """Sweeps a profile round the outline: prof = [(distance outside the outline, height over the paint, material slot)]."""
    pts = resample(poly, step)
    rows = []
    for d, h, _s in prof:
        row = []
        for u, v in _shrunk(pts, d):
            p = surf.at(plane, side, u, v)
            row.append(bm.verts.new(p[0] + p[1] * h) if p else None)
        rows.append(row)
    n = len(pts)
    ref = surf.at(plane, side, *pts[0])[1]
    fs = []
    for k in range(len(rows) - 1):
        for i in range(n):
            q = [rows[k][i], rows[k][(i + 1) % n], rows[k + 1][(i + 1) % n], rows[k + 1][i]]
            if all(q):
                f = bm.faces.new(q)
                f.material_index = prof[k][2]
                fs.append(f)
    fs[0].normal_update()
    if fs[0].normal.dot(ref) < 0.0:
        bmesh.ops.reverse_faces(bm, faces=fs)


def span(poly, u):
    """(lowest, highest) v of the outline at u, or None."""
    vs = []
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        if (a[0] - u) * (b[0] - u) <= 0.0 and a[0] != b[0]:
            vs.append(a[1] + (b[1] - a[1]) * (u - a[0]) / (b[0] - a[0]))
    return (min(vs), max(vs)) if len(vs) > 1 else None


def pane(bm, surf, plane, side, poly, h, slot, nu=20, nv=5):
    """A panel that fills the outline, h metres over the paint (negative = set in)."""
    lo, hi = min(p[0] for p in poly), max(p[0] for p in poly)
    cols = []
    for i in range(nu + 1):
        u = lo + (hi - lo) * (0.004 + 0.992 * (0.5 - 0.5 * math.cos(math.pi * i / nu)))
        s = span(poly, u)
        col = []
        for j in range(nv + 1):
            p = surf.at(plane, side, u, s[0] + (s[1] - s[0]) * j / nv) if s else None
            col.append(bm.verts.new(p[0] + p[1] * h) if p else None)
        cols.append(col)
    for i in range(nu):
        for j in range(nv):
            q = [cols[i][j], cols[i + 1][j], cols[i + 1][j + 1], cols[i][j + 1]]
            if all(q):
                f = bm.faces.new(q)
                f.material_index = slot
                f.normal_update()
                if f.normal.dot(surf.at(plane, side, *_uv(plane, f.calc_center_median()))[1]) < 0.0:
                    f.normal_flip()


def strip(bm, surf, plane, side, pts, hw, h, slot, closed=False, step=0.02, passes=0):
    """A band of constant width along a line on the paint, its corners mitred: a shut line."""
    pts = [tuple(p) for p in pts]
    if closed:
        pts = resample(pts, step)
    else:
        pts = resample(pts, step)[: -max(1, math.ceil(math.dist(pts[-1], pts[0]) / step))] + [pts[-1]]
    n = len(pts)
    hit = [surf.at(plane, side, *p) for p in pts]
    rows = []
    for i in range(n):
        if hit[i] is None:
            rows.append(None)
            continue
        a, b = hit[(i - 1) % n if closed else max(0, i - 1)], hit[(i + 1) % n if closed else min(n - 1, i + 1)]
        if a is None or b is None or (b[0] - a[0]).length < 1e-6:
            rows.append(None)
            continue
        p, nor = hit[i]
        up = nor.cross(b[0] - a[0]).normalized()
        rows.append([bm.verts.new(p + up * s * hw + nor * h) for s in (-1.0, 1.0)])
    for i in range(n if closed else n - 1):
        a, b = rows[i], rows[(i + 1) % n]
        if a and b:
            f = bm.faces.new((a[0], b[0], b[1], a[1]))
            f.material_index = slot
            f.normal_update()
            if f.normal.dot(hit[i][1]) < 0.0:
                f.normal_flip()


def mirrored(half):
    """The +x half of an outline from the centre line round to the centre line -> the closed outline."""
    return list(half) + [(-x, v) for x, v in reversed(half) if x > 1e-6]


# dr, height, slot 0 = seal. The seal stands 4 mm proud, turns in and ends under the glass.
SEAL = [(0.010, 0.0004, 0), (0.008, 0.0035, 0), (0.001, 0.0040, 0), (-0.004, 0.0015, 0), (-0.008, -0.010, 0), (-0.026, -0.0125, 0)]


def build_windows(body, surf, cfg, mats):
    d = cfg["detail"]
    glass, seal, gap = bmesh.new(), bmesh.new(), []
    w = d["window"]
    poly = rounded(w["pts"], w["r"])
    for side in (1.0, -1.0):
        cut(body, surf, "x", side, resample(poly, 0.012))
        rim(seal, surf, "x", side, poly, SEAL)
        pane(glass, surf, "x", side, _shrunk(resample(poly, 0.012), -0.014), -0.011, 0, 26, 5)
        # the black pillar between door glass and quarter glass, flush with the glass, with a thin gap in its middle
        (y0, y1, hw) = w["pillar"]
        sp0, sp1 = span(poly, y0)[0], span(poly, y1)[1]
        strip(seal, surf, "x", side, [(y0, sp0 + 0.004), (y1, sp1 - 0.004)], hw, -0.006, 0)
    r = d["rear_glass"]
    poly = rounded(mirrored(r["half"]), r["r"])
    cut(body, surf, "z", 1.0, resample(poly, 0.012))
    rim(seal, surf, "z", 1.0, poly, SEAL)
    pane(glass, surf, "z", 1.0, _shrunk(resample(poly, 0.012), -0.014), -0.011, 0, 18, 5)
    return [new_object("Glass_Sides", glass, [mats["M_Glass"]]), new_object("Window_Seal", seal, [mats["Seal"]])]


def build_louvres(body, surf, cfg, mats):
    """The engine cover behind the rear glass: an opening with a dark floor and painted slats that rise towards the tail."""
    d = cfg["detail"]["louvres"]
    poly = rounded(mirrored(d["half"]), d["r"])
    cut(body, surf, "z", 1.0, resample(poly, 0.012))
    bm, pb = bmesh.new(), bmesh.new()
    rim(bm, surf, "z", 1.0, poly, [(0.007, 0.0004, 0), (0.005, 0.0025, 0), (0.0, 0.0025, 0), (-0.004, -0.001, 0), (-0.006, -0.055, 0)])
    pane(bm, surf, "z", 1.0, _shrunk(resample(poly, 0.012), -0.004), -0.054, 1, 12, 1)
    y0, y1 = min(p[1] for p in poly), max(p[1] for p in poly)
    n = d["slats"]
    pitch = (y1 - y0 - 0.02) / n
    sw = [(q[1], q[0]) for q in poly]  # half width of the opening at a given y
    prof = [(0.00, -0.040), (0.35, -0.018), (0.70, 0.002), (0.76, 0.003), (0.78, -0.001), (0.78, -0.014), (0.70, -0.018)]
    for k in range(n):
        ya = y0 + 0.012 + pitch * k
        rows = []
        for t, h in prof:
            y = ya + pitch * t
            s = span(sw, min(max(y, y0 + 0.004), y1 - 0.004))
            hx = s[1] - 0.004
            row = []
            for i in range(13):
                p = surf.at("z", 1.0, hx * (i / 6.0 - 1.0), y)
                row.append(pb.verts.new(p[0] + p[1] * h))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for i in range(12):
                pb.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    return [new_object("Louvre_Frame", bm, [mats["Seal"], mats["Valance"]]), new_object("Louvres", pb, [mats["Slat"]])]


WRAP_X, WRAP_Y = 0.62, 1.80  # past |x| 0.62 the bumper's columns turn round this point, so it runs on to the rear wheel arch


def _wrap_at(surf, t, z):
    """Body point and horizontal outward normal at t: |t| <= WRAP_X is x on the tail, beyond it WRAP_X + turned angle (radians)."""
    s = 1.0 if t >= 0.0 else -1.0
    a = max(0.0, abs(t) - WRAP_X)
    d = Vector((s * math.sin(a), math.cos(a), 0.0))
    o = Vector((t if a == 0.0 else s * WRAP_X, WRAP_Y, z))
    p, n, i, _ = surf.tree.ray_cast(o + d * 3.0, -d)
    if p is None:
        return None
    ids = surf.polys[i]
    n = sum((surf.no[k] * w for k, w in zip(ids, poly_3d_calc([surf.co[k] for k in ids], p))), Vector())
    n = n if n.dot(d) > 0.0 else -n
    n.z = 0.0
    return p, (n.normalized() + d).normalized()


def _grid(bm, surf, xs, zs, push, slot, z_low=0.0):
    """A panel round the tail: the body surface at (t, z) (see _wrap_at) moved push(t, z) metres out. Below z_low
    it drops straight down (the hull turns under the car there)."""
    g = [[None] * len(zs) for _ in xs]
    for i, x in enumerate(xs):
        for j, z in enumerate(zs):
            p = _wrap_at(surf, x, max(z, z_low))
            if p:
                g[i][j] = bm.verts.new(Vector((p[0].x, p[0].y, z)) + (p[1] if abs(x) > WRAP_X else Vector((0, 1, 0)).lerp(p[1], smooth(0.35, WRAP_X, abs(x)))) * push(x, z, i, j))
    for i in range(len(xs) - 1):
        for j in range(len(zs) - 1):
            q = [g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]]
            if all(q):
                bm.faces.new(q).material_index = slot


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def build_tail(body, surf, cfg, mats):
    d = cfg["detail"]["tail"]
    objs = []
    # ---- lamp band: a black recess across the tail, four round lamps in it, a mesh between them
    bx, bz0, bz1, br = d["band"]
    poly = rounded([(-bx, bz0), (bx, bz0), (bx, bz1), (-bx, bz1)], br, 8)
    cut(body, surf, "y", 1.0, resample(poly, 0.012))
    bm = bmesh.new()  # 0 seal, 1 floor, 2 mesh bars, 3 satin
    rim(bm, surf, "y", 1.0, poly, [(0.008, 0.0004, 0), (0.006, 0.0030, 0), (0.0, 0.0034, 0), (-0.004, 0.001, 0), (-0.006, -0.045, 0)], 0.025)
    pane(bm, surf, "y", 1.0, _shrunk(resample(poly, 0.012), -0.004), -0.042, 1, 16, 1)
    bar_x = d["ring_x"][0] - d["ring_r"][0] - 0.03
    n = 8
    for k in range(n):  # upright cooling fins between the lamps, 12 mm behind the paint, on a cross bar
        x = 0.105 + (bar_x - 0.105) * (k + 0.75) / n
        for s in (-1.0, 1.0):
            strip(bm, surf, "y", 1.0, [(s * x, bz0 + 0.006), (s * x, bz1 - 0.006)], 0.0055, -0.013, 2, step=0.06)
    for s in (-1.0, 1.0):
        strip(bm, surf, "y", 1.0, [(s * 0.105, 0.5 * (bz0 + bz1)), (s * bar_x, 0.5 * (bz0 + bz1))], 0.007, -0.020, 3, step=0.06)
    cp = rounded([(-0.105, bz0 + 0.01), (0.105, bz0 + 0.01), (0.105, bz1 - 0.01), (-0.105, bz1 - 0.01)], 0.02, 3)
    pane(bm, surf, "y", 1.0, cp, -0.008, 3, 8, 3)  # the badge sits on this plate
    objs.append(new_object("Tail_Band", bm, [mats["Seal"], mats["Valance"], mats["Mesh"], mats["Satin"]]))

    bm, ch = bmesh.new(), bmesh.new()
    ang = [2 * math.pi * k / 28 for k in range(28)]
    for side in (1.0, -1.0):
        for cx, r in zip(d["ring_x"], d["ring_r"]):
            o, nor = surf.at("y", 1.0, side * cx, d["ring_z"])
            nor = (nor + Vector((0, 1.6, 0))).normalized()  # the lamps look back, not along the rounded corner
            u = Vector((0, 0, 1)).cross(nor).normalized()
            v = nor.cross(u).normalized()

            def ring(rad, h, m=bm):
                return [m.verts.new(o + u * rad * math.cos(a) + v * rad * math.sin(a) + nor * h) for a in ang]
            # metal bezel, then a dark funnel down to a red lens with the glowing tube standing in it
            _fan(ch, [ring(r + 0.004, -0.044, ch), ring(r + 0.004, -0.004, ch), ring(r - 0.001, 0.001, ch), ring(r - 0.007, -0.003, ch), ring(r - 0.009, -0.012, ch)], 0, nor, close=False)
            _fan(bm, [ring(r - 0.008, -0.010), ring(r - 0.016, -0.032)], 1, nor, close=False)
            _fan(bm, [ring(r - 0.016, -0.032), ring(r * 0.40, -0.030)], 3, nor, close=False)
            _fan(bm, [ring(r * 0.40, -0.030), ring(r * 0.36, -0.018), ring(r * 0.20, -0.014)], 1, nor, close=True)
            torus_n(bm, o - nor * 0.023, u, v, nor, r * 0.63, r * 0.145, 0, nu=28, m=8)
            _fan(bm, [ring(r * 0.95, -0.002)[::2]], 2, nor, close=True)  # LOD2 stand-in, dropped nearer
    objs.append(new_object("Lamp_Rear", bm, [mats["M_LightRear"], mats["M_Trim"], mats["M_LightRearDisc"], mats["LampBowl"]]))
    objs.append(new_object("Lamp_Bezel", ch, [mats["M_Chrome"]]))

    # ---- bumper: a body-coloured volume below the band with a shelf on top and a recess for the plate
    z0, z1, out, hx = d["bumper"]
    pw, ph, pz = d["plate"]
    rx, rz0, rz1 = 0.5 * pw + 0.026, pz - 0.5 * ph - 0.016, pz + 0.5 * ph + 0.016

    def lin(a, b, m):
        return [a + (b - a) * k / m for k in range(m + 1)]
    hid = bmesh.new()  # the body behind bumper and diffuser is never seen, and its far LODs came through the panels
    hid.from_mesh(body.data)
    bmesh.ops.delete(hid, geom=[f for f in hid.faces if all(v.co.y > 1.868 and v.co.z < z1 - 0.012 for v in f.verts)], context="FACES")
    hid.to_mesh(body.data)
    hid.free()
    half = lin(0.0, rx - 0.012, 4) + [rx, rx + 0.006] + lin(rx + 0.03, hx - 0.06, 20) + [hx - 0.03, hx - 0.012, hx]
    xs = [-x for x in reversed(half[1:])] + half
    zs = [z0, z0 + 0.0005, z0 + 0.006, z0 + 0.016, rz0 - 0.030, rz0 - 0.006, rz0, rz0 + 0.012, pz, rz1 - 0.012, rz1, rz1 + 0.006, z1 - 0.026, z1 - 0.014, z1 - 0.005, z1]
    assert zs == sorted(zs), "bumper rows out of order: plate against shelf"
    prof = {0: -0.03, 1: out * 0.80, 2: out * 0.93, 3: out, len(zs) - 4: out * 1.0, len(zs) - 3: out * 0.93, len(zs) - 2: out * 0.72, len(zs) - 1: -0.004}

    def push(x, z, i, j):
        end = 1.0 - 0.72 * smooth(WRAP_X, hx, abs(x))  # thins out round the corner, a 12 mm step is left at the arch
        if abs(x) > hx - 0.02:
            end *= (hx - abs(x)) / 0.02
        h = prof.get(j, out)
        # a slight fold: the face is fullest at the height of the plate's lower edge
        if 3 < j < len(zs) - 4:
            h += 0.007 * (1.0 - min(1.0, abs(z - rz0) / 0.11))
        if abs(x) < rx + 0.001 and rz0 - 1e-6 <= z <= rz1 + 1e-6:
            h = 0.002
        return h * end - 0.004 * (1.0 - end)
    bm = bmesh.new()
    _grid(bm, surf, xs, zs, push, 0)
    for f in bm.faces:  # crisp steps at the recess and the shelf
        for e in f.edges:
            if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > math.radians(40):
                e.smooth = False
    objs.append(new_object("Bumper", bm, [mats["BumperPaint"]]))
    bm = bmesh.new()  # LOD2 only: the same volume without the plate recess, which the collapse tore open
    far = {0: -0.02, 1: out * 0.9, 2: out, 3: out * 0.95, 4: -0.004}
    _grid(bm, surf, lin(-hx, hx, 18), [z0, z0 + 0.008, rz0, z1 - 0.012, z1], lambda x, z, i, j: far[j] * (1.0 - 0.72 * smooth(WRAP_X, hx, abs(x))), 0)
    objs.append(new_object("Bumper_Far", bm, [mats["BumperFar"]]))

    bm = bmesh.new()
    _grid(bm, surf, [x * (rx - 0.004) / 4 for x in range(-4, 5)], [rz0 + 0.004, pz, rz1 - 0.004], lambda *_: 0.004, 1)
    _grid(bm, surf, lin(-0.5 * pw, 0.5 * pw, 10), [pz - 0.5 * ph, pz, pz + 0.5 * ph], lambda *_: 0.012, 0)
    plate = new_object("Plate", bm, [mats["M_Plate"], mats["Frame"]])
    me = plate.data
    uvl = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            uvl.data[li].uv = ((co.x + 0.5 * pw) / pw, (co.z - (pz - 0.5 * ph)) / ph) if p.material_index == 0 else (0.0, 0.0)
    objs.append(plate)

    # ---- diffuser: a dark panel under the bumper that runs forward under the car, fins, exhausts in it
    dz0, dx = d["diffuser"]
    bm = bmesh.new()
    _grid(bm, surf, lin(-dx, dx, 28), [dz0 + 0.026, dz0 + 0.0601, z0 - 0.04, z0 + 0.004], lambda *_: 0.016, 0, dz0 + 0.06)
    valance = new_object("Valance", bm, [mats["Valance"]])
    bm = bmesh.new()
    ys = surf.at("y", 1.0, 0.0, z0 - 0.06)[0].y

    def y_at(x):
        return surf.at("y", 1.0, x, z0 - 0.06)[0].y
    nx = 26
    lip = []
    for i in range(nx + 1):  # the blade: a satin lip under the panel, then the tray that rises to it from under the car
        t = -dx + 2.0 * dx * i / nx
        p, n = _wrap_at(surf, t, dz0 + 0.06)
        k = 1.0 - 0.6 * smooth(WRAP_X, dx, abs(t))
        lip.append([bm.verts.new((p.x + n.x * a * k, p.y + (n.y * a * k if a > -0.1 else a), z)) for a, z in ((0.0, dz0 + 0.034), (out + 0.006, dz0 + 0.024), (out + 0.010, dz0 + 0.016), (out + 0.004, dz0 + 0.006), (-0.36, dz0 - 0.030))])
    for a, b in zip(lip, lip[1:]):
        for k in range(4):
            bm.faces.new((b[k], a[k], a[k + 1], b[k + 1])).material_index = 0
    for x in d["fins"]:
        y = y_at(x)
        side_pts = [(y - 0.02, z0 + 0.002), (y + out * 0.9, z0 + 0.002), (y + out + 0.020, dz0 + 0.02), (y + out + 0.012, dz0 - 0.012), (y - 0.25, dz0 - 0.035), (y - 0.25, dz0)]
        sl = [[bm.verts.new((x + s * 0.006, a, b)) for a, b in side_pts] for s in (-1.0, 1.0)]
        m = len(side_pts)
        fs = [bm.faces.new(sl[0]), bm.faces.new(list(reversed(sl[1])))] + [bm.faces.new((sl[0][i], sl[1][i], sl[1][(i + 1) % m], sl[0][(i + 1) % m])) for i in range(m)]
        bmesh.ops.recalc_face_normals(bm, faces=fs)
        for f in fs:
            f.material_index = 1
    objs += [valance, new_object("Diffuser", bm, [mats["Satin"], mats["Mesh"]], smooth=False)]
    bm = bmesh.new()
    er, ez = d["exhaust_r"], d["exhaust_z"]
    for side in (1.0, -1.0):
        for cx in d["exhaust_x"]:
            tube(bm, (side * cx, y_at(side * cx) - 0.06, ez), 0.06 + out + 0.014, er, er - 0.007, 0, 1, n=28, sign=1.0)
    objs.append(new_object("Exhaust", bm, [mats["M_Chrome"], mats["Pipe"]]))
    print("TAIL y at the plate %.3f" % ys)
    return objs


def build_head_lamps(body, surf, cfg, mats):
    """Swept lamps let into the nose, seen from above: a black bowl with two projectors in metal rings and a lit blade along
    the front edge (the car's light signature)."""
    d = cfg["detail"]["head_lamp"]
    bm, ch = bmesh.new(), bmesh.new()  # 0 lit, 1 seal, 2 bowl, 3 satin
    for side in (1.0, -1.0):
        poly = rounded([(side * x, y) for x, y in d["pts"]], d["r"], 8)
        cut(body, surf, "z", 1.0, resample(poly, 0.010))
        rim(bm, surf, "z", 1.0, poly, [(0.008, 0.0004, 1), (0.006, 0.0025, 1), (0.0, 0.0025, 1), (-0.004, -0.001, 1), (-0.006, -0.045, 1)], 0.014)
        pane(bm, surf, "z", 1.0, _shrunk(resample(poly, 0.010), -0.004), -0.042, 2, 14, 2)
        strip(bm, surf, "z", 1.0, [(side * x, y) for x, y in d["blade"]], 0.0065, -0.004, 0, step=0.02)
        strip(bm, surf, "z", 1.0, [(side * x, y + 0.002) for x, y in d["blade"]], 0.012, -0.010, 3, step=0.02)
        for x, y, r in d["projectors"]:
            o, n = surf.at("z", 1.0, side * x, y)
            ax = (n + Vector((0, -1.5, 0.15))).normalized()  # they look ahead, out of the sloping nose
            o = o - n * 0.026
            u = Vector((0, 0, 1)).cross(ax).normalized()
            v = ax.cross(u).normalized()

            def ring(rad, h, m):
                return [m.verts.new(o + u * rad * math.cos(a) + v * rad * math.sin(a) + ax * h) for a in [2 * math.pi * k / 20 for k in range(20)]]
            _fan(ch, [ring(r, -0.030, ch), ring(r, 0.008, ch), ring(r - 0.003, 0.012, ch), ring(r - 0.007, 0.004, ch)], 0, ax, close=False)
            _fan(bm, [ring(r - 0.006, 0.003, bm), ring(r * 0.5, 0.010, bm)], 0, ax, close=True)
    nose = bmesh.new()  # brake ducts at the corners, a dark splitter under the mouth
    f = cfg["detail"]["nose"]
    for side in (1.0, -1.0):
        poly = rounded([(side * x, z) for x, z in f["duct"]], f["duct_r"], 5)
        cut(body, surf, "y", -1.0, resample(poly, 0.010))
        rim(nose, surf, "y", -1.0, poly, [(0.008, 0.0004, 0), (0.006, 0.0025, 0), (0.0, 0.0025, 0), (-0.004, -0.001, 0), (-0.006, -0.05, 0)], 0.016)
        pane(nose, surf, "y", -1.0, _shrunk(resample(poly, 0.010), -0.004), -0.046, 1, 8, 1)
        z0, z1 = min(p[1] for p in poly), max(p[1] for p in poly)
        xs = [p[0] for p in poly]
        for k in (1, 2):
            strip(nose, surf, "y", -1.0, [(min(xs) + 0.006, z0 + (z1 - z0) * k / 3), (max(xs) - 0.006, z0 + (z1 - z0) * k / 3)], 0.004, -0.016, 2, step=0.03)
    hx, sz, out = f["splitter"]
    rows = []
    for i in range(23):
        x = -hx + 2.0 * hx * i / 22
        p = surf.at("y", -1.0, x, sz + 0.02)
        n = Vector((p[1].x, p[1].y, 0.0)).normalized()
        rows.append([nose.verts.new((p[0].x + n.x * a, p[0].y + n.y * a, z)) for a, z in ((-0.02, sz + 0.016), (out, sz + 0.010), (out + 0.003, sz + 0.004), (out, sz - 0.002), (-0.10, sz - 0.004))])
    for a, b in zip(rows, rows[1:]):
        for k in range(4):
            nose.faces.new((b[k], a[k], a[k + 1], b[k + 1])).material_index = 3
    bmesh.ops.recalc_face_normals(nose, faces=[f for f in nose.faces if f.material_index == 3])
    nose_ob = new_object("Nose_Trim", nose, [mats["Seal"], mats["Valance"], mats["Mesh"], mats["Satin"]])
    return [nose_ob, new_object("Lamp_Front", bm, [mats["M_LightFront"], mats["Seal"], mats["Valance"], mats["Satin"]]), new_object("Lamp_Front_Ring", ch, [mats["M_Chrome"]])]


def build_lines(surf, cfg, mats, windscreen):
    """Shut lines (constant 6.5 mm), the windscreen seal, the door handles and the dark sill blade."""
    bm = bmesh.new()
    for ln in cfg["detail"]["lines"]:
        plane, hw = ln["plane"], ln.get("hw", 0.0033)
        for side in ((1.0, -1.0) if plane == "x" else (1.0,)):
            if ln.get("half"):
                pts = rounded(mirrored(ln["half"]), ln["r"])
                strip(bm, surf, plane, side, pts, hw, 0.0022, 0, closed=True, step=0.016)
                continue
            p = ln["pts"]
            r = ln.get("r", 0.05)
            pts = [tuple(p[0])] + [q for k in range(1, len(p) - 1) for q in rounded([p[k - 1], p[k], p[k + 1]], r, 8)[9:18]] + [tuple(p[-1])]
            strip(bm, surf, plane, side, pts, hw, 0.0022, 0, step=0.016)
    gaps = new_object("Gaps", bm, [mats["Gap"]])
    bm = bmesh.new()
    hy, hz, hl, hh = cfg["detail"]["handle"]
    for side in (1.0, -1.0):
        poly = rounded([(hy - hl, hz - hh), (hy + hl, hz - hh + 0.004), (hy + hl, hz + hh + 0.004), (hy - hl, hz + hh)], hh * 0.9, 4)
        pane(bm, surf, "x", side, poly, 0.0022, 0, 14, 2)
        y0, y1, z0, z1 = cfg["detail"]["sill"]
        sill = [[], []]
        for k in range(25):
            y = y0 + (y1 - y0) * k / 24
            rows = []
            for z, h in ((z1, -0.002), (z1 - 0.004, 0.010), (z1 * 0.6 + z0 * 0.4, 0.012), (z1 * 0.25 + z0 * 0.75, 0.016), (z0, 0.020), (z0 - 0.004, -0.03)):
                p = surf.at("x", side, y, max(z, z0 + 0.037))
                rows.append(bm.verts.new((p[0].x + side * h, y, z)) if p else None)
            sill.append(rows)
        for a, b in zip(sill[2:], sill[3:]):
            for j in range(5):
                q = [a[j], b[j], b[j + 1], a[j + 1]]
                if all(q):
                    f = bm.faces.new(q)
                    f.material_index = 1
                    f.normal_update()
                    if f.normal.x * side < 0.0 and abs(f.normal.x) > 0.1:
                        f.normal_flip()
    # windscreen: a black band over the cut between glass and paint
    wb = bmesh.new()
    wb.from_mesh(windscreen.data)
    edges = [e for e in wb.edges if e.is_boundary]
    nxt = {}
    for e in edges:
        for a, b in (e.verts, reversed(e.verts)):
            nxt.setdefault(a, []).append(b)
    loop = [edges[0].verts[0]]
    prev = None
    while True:
        c = [v for v in nxt[loop[-1]] if v is not prev]
        prev = loop[-1]
        if not c or c[0] is loop[0]:
            break
        loop.append(c[0])
    pts = [v.co.copy() for v in loop]
    n = len(pts)
    rows = []
    for i, p in enumerate(pts):
        loc, nor, _f, _d = surf.tree.find_nearest(p)
        nor = nor if nor.z > 0 else -nor
        t = (pts[(i + 1) % n] - pts[i - 1]).normalized()
        up = nor.cross(t).normalized()
        rows.append([bm.verts.new(p + up * s * 0.011 + nor * 0.003) for s in (-1.0, 1.0)])
    for i in range(n):
        a, b = rows[i], rows[(i + 1) % n]
        f = bm.faces.new((a[0], b[0], b[1], a[1]))
        f.material_index = 2
        f.normal_update()
        if f.normal.z < 0.0:
            f.normal_flip()
    wb.free()
    return [gaps, new_object("Side_Trim", bm, [mats["Gap"], mats["Satin"], mats["Seal"]])]


def build_liner(body, cfg, mats):
    """Dark inside of roof and pillars: the body's cabin faces turned round, 22 mm inside. Without it the player looks
    through the side glass at the back of the paint, which the engine does not draw."""
    y0, y1, z0 = cfg["detail"]["liner"]
    src, bm, vmap = bmesh.new(), bmesh.new(), {}
    src.from_mesh(body.data)
    src.normal_update()
    for f in src.faces:
        if all(y0 < v.co.y < y1 and v.co.z > z0 for v in f.verts):
            for v in f.verts:
                if v not in vmap:
                    vmap[v] = bm.verts.new(v.co - v.normal * 0.022)
            bm.faces.new([vmap[v] for v in reversed(f.verts)])
    src.free()
    ob = new_object("Cabin_Liner", bm, [mats["M_Interior"]])
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = 0.25
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
        bpy.ops.object.modifier_apply(modifier=m.name)
    return ob


def build_mirrors(surf, cfg, mats):
    """Painted shell with flat faces and a rolled edge, a mirror glass inside its rear frame, one slim arm from the door."""
    m = cfg["mirror"]
    bm = bmesh.new()
    for side in (1.0, -1.0):
        foot = surf.at("x", side, m["y"] + 0.05, m["z"])[0]
        cx, cy, cz = foot.x + side * 0.137, m["y"] + 0.02, m["z"] + 0.075

        def ring(y, w, h, dx=0.0, dz=0.0, n=20):
            out = []
            for k in range(n):
                a = 2 * math.pi * k / n
                c, s = math.cos(a), math.sin(a)
                x, z = w * math.copysign(abs(c) ** 0.55, c), h * math.copysign(abs(s) ** 0.55, s)
                z *= 1.0 - 0.16 * (x / w)  # slimmer at the outer end
                out.append(bm.verts.new((cx + side * (x + dx), cy + y - 0.12 * (x + dx), cz + z + dz)))
            return out
        shell = [ring(-0.058, 0.030, 0.013, -0.012), ring(-0.048, 0.055, 0.025, -0.006), ring(-0.022, 0.076, 0.035), ring(0.012, 0.083, 0.039), ring(0.034, 0.083, 0.039), ring(0.038, 0.079, 0.035)]
        back = Vector((0, 1, 0))
        fs = []
        for a, b in zip(shell, shell[1:]):
            for i in range(20):
                fs.append(bm.faces.new((a[i], a[(i + 1) % 20], b[(i + 1) % 20], b[i])))
        fs.append(bm.faces.new(shell[0]))
        bmesh.ops.recalc_face_normals(bm, faces=fs)
        if sum(f.normal.dot(f.calc_center_median() - Vector((cx, cy, cz))) for f in fs) < 0:
            bmesh.ops.reverse_faces(bm, faces=fs)
        _fan(bm, [shell[-1], ring(0.028, 0.073, 0.030)], 1, back, close=False)
        _fan(bm, [ring(0.029, 0.072, 0.029)], 2, back, close=True)
        arm = [Vector((foot.x - side * 0.02, cy + 0.02, m["z"] + 0.004)), Vector((foot.x + side * 0.035, cy + 0.012, m["z"] + 0.020)), Vector((cx - side * 0.03, cy, cz - 0.030))]
        prev = None
        for p in arm:
            r = [bm.verts.new(p + Vector((0, 0.034 * math.cos(a), 0.008 * math.sin(a)))) for a in [2 * math.pi * k / 10 for k in range(10)]]
            if prev:
                q = [bm.faces.new((prev[i], prev[(i + 1) % 10], r[(i + 1) % 10], r[i])) for i in range(10)]
                bmesh.ops.recalc_face_normals(bm, faces=q)
                for f in q:
                    f.material_index = 1
            prev = r
    return new_object("Mirrors", bm, [mats["M_Paint"], mats["M_Trim"], mats["MirrorGlass"]])
