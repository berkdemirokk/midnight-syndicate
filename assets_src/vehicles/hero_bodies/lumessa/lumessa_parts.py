"""Lumessa's own exterior parts: front lamp slots and oval grille (cut into the nose), round quad tail rings, quad
exhausts in a recessed dark valance, side intake opening, roof / pillar split, closed door shut lines, interior.
Openings are real cuts: body faces inside an outline are deleted, the edge snaps onto the outline, a rolled paint lip is
swept over it and a dark tray closes it (cut_openings). Helpers (fascia_unit, rounded_rect, tube, Surface) come from
platform_parts.py; parts are placed by ray casts against the uncut body, so a change of the cage never needs a part edit."""
import math

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import platform_parts as PP
from platform_parts import fascia_unit, new_object, rounded_rect, tube


def circle(cx, cz, r, n=7):
    return rounded_rect(cx, cz, 2 * r, 2 * r, r, n=n)


# ------------------------------------------------------------------ region split (a rectangle of the cage parameter)
def split_region(body, zones, name, mat):
    """Faces whose (s, ring) parameter lies in a zone move to their own object (glass, dark roof)."""
    bm = bmesh.new()
    bm.from_mesh(body.data)
    uv = bm.loops.layers.uv["param"]
    pick = []
    for f in bm.faces:
        su = sum(lp[uv].uv.x for lp in f.loops) / len(f.loops)
        sv = sum(lp[uv].uv.y for lp in f.loops) / len(f.loops)
        if any(s0 <= su <= s1 and v0 <= sv <= v1 for (s0, s1, v0, v1) in zones):
            pick.append(f)
    gbm = bmesh.new()
    vmap = {}
    for f in pick:
        vs = []
        for v in f.verts:
            if v not in vmap:
                vmap[v] = gbm.verts.new(v.co)
            vs.append(vmap[v])
        gbm.faces.new(vs)
    bmesh.ops.delete(bm, geom=pick, context="FACES")
    bm.to_mesh(body.data)
    bm.free()
    return new_object(name, gbm, [mat])


# ------------------------------------------------------------------ smooth closed outline
def catmull_closed(pts, per=14):
    n = len(pts)
    out = []
    for i in range(n):
        p0, p1, p2, p3 = pts[(i - 1) % n], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        for k in range(per):
            t = k / per
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2 +
                                    (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3) for j in range(2)))
    return out


def inside(poly, y, z):
    c = False
    j = len(poly) - 1
    for i in range(len(poly)):
        yi, zi = poly[i]
        yj, zj = poly[j]
        if (zi > z) != (zj > z) and y < (yj - yi) * (z - zi) / (zj - zi) + yi:
            c = not c
        j = i
    return c


def nearest_on(poly, y, z):
    best, bp = 1e9, None
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        dy, dz = b[0] - a[0], b[1] - a[1]
        t = max(0.0, min(1.0, ((y - a[0]) * dy + (z - a[1]) * dz) / (dy * dy + dz * dz + 1e-12)))
        p = (a[0] + dy * t, a[1] + dz * t)
        d = math.hypot(p[0] - y, p[1] - z)
        if d < best:
            best, bp = d, p
    return bp


def _to3(axis, d, u, v):
    return Vector((d, u, v)) if axis == "x" else Vector((u, d, v))


def _area(poly):
    return 0.5 * sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1]
                     for i in range(len(poly)))


def resample(pts, step=0.012):
    """Closed polyline cut into pieces of at most `step`: even spacing for the lip rows (a Catmull spline over an uneven
    rounded-rectangle outline overshoots and tears the lip)."""
    out = []
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        n = max(1, int(math.ceil(math.hypot(b[0] - a[0], b[1] - a[1]) / step)))
        out += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]
    return out


def cut_openings(ob, specs, mats, turn_n=24):
    """Cut openings into the body. specs: list of dict(axis 'x' (side flank, outline in (y, z)) or 'y' (nose / tail, outline
    in (x, z)); side +-1 (the +x / +y face, or -x / -y); pts closed control points; depth tray depth in metres).
    Body faces whose centre lies inside the outline are deleted, the ragged boundary snaps onto the outline (depth kept on
    the original surface by a ray), a rolled lip (as the wheel arches) covers the edge and a dark tray closes the opening.
    Returns (lip object, tray object) to be joined / mapped by the caller."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for sp in specs:
        sp["dense"] = resample(sp["pts"]) if sp.get("linear") else catmull_closed(sp["pts"], per=sp.get("per", 10))
    # faces are 4-6 cm at subd level 2: split the ones at an outline once more so a small opening (a lamp slot) gets a
    # smooth edge. The cut is flat (the points stay on the surface), only the edge loops get denser.
    near = []
    for f in bm.faces:
        c = f.calc_center_median()
        for sp in specs:
            ax, sd = sp["axis"], sp["side"]
            if ax == "x":
                ok, uu, vv = c.x * sd > 0.3 and abs(f.normal.x) > 0.2, c.y, c.z
            else:
                ok, uu, vv = c.y * sd > 1.0 and f.normal.y * sd > 0.2, c.x, c.z
            if ok:
                q = nearest_on(sp["dense"], uu, vv)
                if math.hypot(q[0] - uu, q[1] - vv) < 0.045 or inside(sp["dense"], uu, vv):
                    near.append(f)
                    break
    bmesh.ops.subdivide_edges(bm, edges=list({e for f in near for e in f.edges}), cuts=1, use_grid_fill=True)
    bm.normal_update()
    bvh = BVHTree.FromBMesh(bm)

    def surf_d(sp, u, v):
        ax, sd = sp["axis"], sp["side"]
        h = bvh.ray_cast(_to3(ax, 6.0 * sd, u, v), _to3(ax, -sd, 0.0, 0.0), 12.0)
        if h[0] is None:
            return None
        return h[0].x if ax == "x" else h[0].y

    def surf_hit(sp, u, v):
        """(depth, outward unit normal, point) of the original surface at (u, v) seen along the axis, or None."""
        ax, sd = sp["axis"], sp["side"]
        h = bvh.ray_cast(_to3(ax, 6.0 * sd, u, v), _to3(ax, -sd, 0.0, 0.0), 12.0)
        if h[0] is None:
            return None
        nor = h[1].normalized()
        if (nor.x if ax == "x" else nor.y) * sd < 0.0:
            nor = -nor
        return (h[0].x if ax == "x" else h[0].y), nor, h[0].copy()

    def face_ok(sp, f, c):
        ax, sd = sp["axis"], sp["side"]
        if ax == "x":
            return c.x * sd > 0.3 and abs(f.normal.x) > 0.25 and inside(sp["dense"], c.y, c.z)
        return c.y * sd > 1.0 and f.normal.y * sd > 0.25 and inside(sp["dense"], c.x, c.z)

    gone, hole = [], set()
    for f in bm.faces:
        c = f.calc_center_median()
        if any(face_ok(sp, f, c) for sp in specs):
            gone.append(f)
    for f in gone:
        hole.update(f.verts)
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    for v in list(hole):
        if not v.is_valid or not v.is_boundary:
            continue
        best, bsp, bp = 0.10, None, None
        for sp in specs:
            ax, sd = sp["axis"], sp["side"]
            dv = v.co.x if ax == "x" else v.co.y
            if dv * sd < (0.3 if ax == "x" else 1.0):
                continue
            uu, vv = (v.co.y, v.co.z) if ax == "x" else (v.co.x, v.co.z)
            q = nearest_on(sp["dense"], uu, vv)
            d = math.hypot(q[0] - uu, q[1] - vv)
            if d < best:
                best, bsp, bp = d, sp, q
        if bsp is not None:
            d = surf_d(bsp, bp[0], bp[1])
            if d is not None:
                v.co = _to3(bsp["axis"], d, bp[0], bp[1])
    bm.to_mesh(ob.data)
    bm.free()

    roll = [(0.040, 0.0015), (0.026, 0.0035), (0.014, 0.0045)]
    for k in range(turn_n):
        a = (k + 1) / turn_n * math.pi * 0.5
        roll.append((0.002 - 0.012 * math.sin(a), 0.0045 - 0.012 * (1.0 - math.cos(a))))
    lip_bm, tray_bm = bmesh.new(), bmesh.new()
    for sp in specs:
        wall = sp.get("wall", 0.05)
        sroll = roll + [(-0.010, -wall)]
        ax, sd, poly = sp["axis"], sp["side"], sp["dense"]
        n = len(poly)
        ccw = _area(poly) > 0.0
        rows, inner = [], []
        cu = sum(p[0] for p in poly) / n
        cv = sum(p[1] for p in poly) / n
        fallback = 0.9 * sd if ax == "x" else 2.0 * sd
        for i in range(n):
            pu, pv = poly[i]
            qu, qv = poly[(i - 1) % n]
            ru, rv = poly[(i + 1) % n]
            tu, tv = ru - qu, rv - qv
            ln = math.hypot(tu, tv) or 1.0
            nu, nv = (tv / ln, -tu / ln) if ccw else (-tv / ln, tu / ln)  # outward
            he = surf_hit(sp, pu, pv)
            d_edge = he[0] if he is not None else fallback
            n_edge = he[1] if he is not None else _to3(ax, sd, 0.0, 0.0)
            row = []
            for (dr, dx) in sroll:
                u2, v2 = pu + nu * dr, pv + nv * dr
                if dx <= -0.015:  # the inner end of the roll: straight into the opening along the axis
                    row.append(lip_bm.verts.new(_to3(ax, d_edge + sd * dx, u2, v2)))
                    continue
                if dr > 0.0:
                    hh = surf_hit(sp, u2, v2)
                    if hh is not None:  # offset along the surface normal: a nose corner is steep to the axis
                        row.append(lip_bm.verts.new(hh[2] + hh[1] * dx))
                        continue
                row.append(lip_bm.verts.new(_to3(ax, d_edge, u2, v2) + n_edge * dx))
            rows.append(row)
            inner.append((d_edge - sd * wall, pu - nu * 0.010, pv - nv * 0.010))
        a0, a1, a3 = rows[0][0].co, rows[1][0].co, rows[0][1].co
        c3 = (a1 - a0).cross(a3 - a0)
        flip = (c3.x if ax == "x" else c3.y) * sd < 0.0
        for i in range(n):
            j = (i + 1) % n
            for k in range(len(sroll) - 1):
                vs = [rows[i][k], rows[j][k], rows[j][k + 1], rows[i][k + 1]]
                lip_bm.faces.new(list(reversed(vs)) if flip else vs)
        depth = sp.get("depth", 0.16)
        step = max(1, n // 70)  # the tray is dark and deep: a coarse copy of the outline is enough
        inner = inner[::step]
        n = len(inner)
        rings = [[tray_bm.verts.new(_to3(ax, d, u, v)) for (d, u, v) in inner]]
        for (sc, dd) in ((0.93, 0.5), (0.80, 1.0)):
            rings.append([tray_bm.verts.new(_to3(ax, inner[i][0] - sd * depth * dd, cu + (inner[i][1] - cu) * sc,
                                                 cv + (inner[i][2] - cv) * sc)) for i in range(n)])
        floor = tray_bm.faces.new(rings[-1])
        floor.normal_update()
        tflip = (floor.normal.x if ax == "x" else floor.normal.y) * sd < 0.0
        if tflip:
            tray_bm.faces.remove(floor)
            tray_bm.faces.new(list(reversed(rings[-1])))
        for a in range(len(rings) - 1):
            for i in range(n):
                j = (i + 1) % n
                vs = [rings[a][i], rings[a][j], rings[a + 1][j], rings[a + 1][i]]
                tray_bm.faces.new(vs if tflip else list(reversed(vs)))
    lip = new_object("cut_lip", lip_bm, [])
    tray = new_object("Intake", tray_bm, [mats["Grille"]], smooth=False)
    return lip, tray


def surface_patch(bm, surf, sign, cx, cz, hx, hz, d, slot, shape="rect", nu=28, nv=8, skirt=0.004):
    """A dark panel that follows the nose/tail surface: an nu x nv grid (a rectangle, or an ellipse by the square-to-disc
    map) ray cast onto the body and offset d metres out. The border drops skirt metres under the surface."""
    grid = []
    for j in range(nv + 1):
        row = []
        for i in range(nu + 1):
            u, v = 2.0 * i / nu - 1.0, 2.0 * j / nv - 1.0
            if shape == "ellipse":
                u, v = u * math.sqrt(max(0.0, 1.0 - v * v * 0.5)), v * math.sqrt(max(0.0, 1.0 - u * u * 0.5))
            elif shape == "squircle":  # square -> superellipse |u|^4 + |v|^4 = 1: a rounded rectangle with soft corners
                k = max(abs(u), abs(v)) / ((u ** 4 + v ** 4) ** 0.25 or 1.0)
                u, v = u * k, v * k
            x, z = cx + u * hx, cz + v * hz
            loc, _n = surf.front(x, z, sign)
            if loc is None:
                row.append(None)
                continue
            border = i in (0, nu) or j in (0, nv)
            row.append(bm.verts.new((x, loc.y + sign * (d - (skirt if border else 0.0)), z)))
        grid.append(row)
    for j in range(nv):
        for i in range(nu):
            q = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
            if any(p is None for p in q):
                continue
            f = bm.faces.new(q if sign < 0 else list(reversed(q)))
            f.material_index = slot


def ellipse_pts(cx, cz, hx, hz, n=20, power=2.0):
    """Closed superellipse control points (x, z), counter-clockwise."""
    out = []
    for k in range(n):
        a = 2.0 * math.pi * k / n
        ca, sa = math.cos(a), math.sin(a)
        out.append((cx + hx * math.copysign(abs(ca) ** (2.0 / power), ca), cz + hz * math.copysign(abs(sa) ** (2.0 / power), sa)))
    return out


def capsule(p0, p1, r, n=5):
    """Closed outline (x, z) of a stadium from p0 to p1 with end radius r, counter-clockwise."""
    a0 = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
    pts = []
    for c, start in ((p1, -0.5), (p0, 0.5)):
        for k in range(n + 1):
            a = a0 + (start + k / n) * math.pi
            pts.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a)))
    return pts


def opening_specs(P):
    """Three kinds of cut: side scallop (both flanks), front lamp housings, grille. The tail valance is a panel, not a cut."""
    z = P.p
    specs = []
    for sd in (1.0, -1.0):
        specs.append(dict(axis="x", side=sd, pts=z["intake"], depth=z.get("intake_depth", 0.14)))
    if z["front"].get("blade_flush"):  # no cut: the blade lamp is a flush insert laid on the unbroken nose (build_front)
        pass
    elif "blade" in z["front"]:  # a slim slanted housing: [x inner, z inner, x outer, z outer, radius], the lit strips sit in it
        x0, z0, x1, z1, r = z["front"]["blade"]
        for sd in (1.0, -1.0):
            specs.append(dict(axis="y", side=-1.0, pts=capsule((sd * x0, z0), (sd * x1, z1), r), depth=0.012, wall=0.014, linear=True))
    else:
        sx, sw, sz0, sz1 = z["front"]["slot"]
        for sd in (1.0, -1.0):  # one black pill per side: a shallow housing, the three lenses sit in it (build_front)
            specs.append(dict(axis="y", side=-1.0, pts=rounded_rect(sd * sx, 0.5 * (sz0 + sz1), sw, sz1 - sz0, 0.5 * sw, n=5),
                              depth=0.012, wall=0.014, linear=True))
    gx, gz0, gz1 = z["front"]["grille"]
    specs.append(dict(axis="y", side=-1.0, pts=ellipse_pts(0.0, 0.5 * (gz0 + gz1), gx, 0.5 * (gz1 - gz0), 28, z["front"].get("grille_power", 2.6)),
                      depth=0.06, per=6))
    return specs


def blade_patch(bm, surf, p0, p1, t0, t1, hh, d, slot):
    """A lit strip that follows the nose inside a slanted housing: a grid from t0 to t1 of the axis p0 -> p1 (x, z), hh
    metres to each side of it, ray cast onto the body and set d metres off it (negative = sunk in)."""
    ax, az = p1[0] - p0[0], p1[1] - p0[1]
    ln = math.hypot(ax, az)
    nu = max(2, int(round(ln * (t1 - t0) / 0.03)))
    rows = []
    for v in (-1.0, 0.0, 1.0):
        row = []
        for i in range(nu + 1):
            t = t0 + (t1 - t0) * i / nu
            x, zz = p0[0] + ax * t - az / ln * v * hh, p0[1] + az * t + ax / ln * v * hh
            loc, _n = surf.front(x, zz, -1.0)
            row.append(bm.verts.new((x, loc.y - d, zz)) if loc is not None else None)
        rows.append(row)
    for j in range(2):
        for i in range(nu):
            q = [rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]]
            if all(q):
                bm.faces.new(q).material_index = slot


def flush_strip(bm, surf, p0, p1, t0, t1, hh, lift, slot, cap=0.0, skirt=0.0, step=0.006, rows=4):
    """A panel laid on the unbroken nose: a grid from t0 to t1 of the axis p0 -> p1 (x, z), hh metres to each side of it,
    set `lift` metres off the surface along its normal (blade_patch moves along Y: on the sloping bonnet that is half the
    distance and a pocket cut along Y is 8 cm deep seen from above). cap > 0: stadium ends of that radius beyond the axis
    ends. skirt > 0: the border drops that far under the paint, so the edge is sealed."""
    ax, az = p1[0] - p0[0], p1[1] - p0[1]
    ln = math.hypot(ax, az)
    ux, uz = ax / ln, az / ln
    a0, a1 = t0 * ln - 0.97 * cap, t1 * ln + 0.97 * cap
    n = max(2, int(math.ceil((a1 - a0) / step)))
    grid = []
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        e = max(0.0, -a, a - ln)
        h = hh * math.sqrt(max(1.0 - (e / cap) ** 2, 0.0)) if cap else hh
        col = []
        for j in range(rows + 1):
            v = (2.0 * j / rows - 1.0) * h
            loc, nor = surf.front(p0[0] + ux * a - uz * v, p0[1] + uz * a + ux * v, -1.0)
            if loc is None:
                col.append(None)
                continue
            edge = skirt > 0.0 and (i in (0, n) or j in (0, rows))
            col.append(bm.verts.new(loc + (nor if nor.y < 0.0 else -nor) * (-skirt if edge else lift)))
        grid.append(col)
    for i in range(n):
        for j in range(rows):
            q = [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
            if all(q):
                f = bm.faces.new(q)
                f.material_index = slot
                f.normal_update()
                if f.normal.y > 0.0:
                    f.normal_flip()


def smooth_normal(surf, x, z, sign, d=0.04):
    """Outward unit normal of the nose (sign -1) or tail (+1) at (x, z) from four neighbouring ray hits (the BVH face
    normal is flat per 2 cm face; this one is the local plane)."""
    pts = {}
    for k, (dx, dz) in {"l": (-d, 0.0), "r": (d, 0.0), "d": (0.0, -d), "u": (0.0, d)}.items():
        loc, _n = surf.front(x + dx, z + dz, sign)
        if loc is None:
            return None
        pts[k] = loc
    n = (pts["r"] - pts["l"]).cross(pts["u"] - pts["d"])
    if n.length < 1e-9:
        return None
    n.normalize()
    return n if n.y * sign > 0.0 else -n


def plate_frame(surf, x, z, sign):
    """(origin on the surface, u horizontal, v up-ish, n outward) at (x, z) of the nose / tail."""
    loc, _n = surf.front(x, z, sign)
    if loc is None:
        return None
    n = smooth_normal(surf, x, z, sign) or Vector((0.0, float(sign), 0.0))
    u = Vector((0.0, 0.0, 1.0)).cross(n).normalized()
    v = n.cross(u).normalized()
    return loc.copy(), u, v, n


def _fan(bm, loops, slot, n_out, close=True):
    """Quads between consecutive loops (equal length), then a cap face; every face turned to point along n_out."""
    fs = []
    for a, b in zip(loops, loops[1:]):
        n = len(a)
        for i in range(n):
            j = (i + 1) % n
            fs.append(bm.faces.new((a[i], a[j], b[j], b[i])))
    if close:
        fs.append(bm.faces.new(loops[-1]))
    for f in fs:
        f.material_index = slot
        f.normal_update()
        if f.normal.dot(n_out) < 0.0:
            f.normal_flip()
    return fs


def lens_unit(bm, fr, w, h, r, recess, lens_slot, bezel_slot, bez_w=0.19):
    """A rounded-square lamp lens facing along the surface normal: a thin dark bezel ring and a gently domed lens, the
    whole unit sunk `recess` metres under the surface (so it sits inside the housing pill)."""
    o, u, v, n = fr
    c = o - n * recess

    def loop(scale_w, scale_h, rr, off):
        pts = rounded_rect(0.0, 0.0, w * scale_w, h * scale_h, rr, n=3)
        return [bm.verts.new(c + u * a + v * b + n * off) for (a, b) in pts]
    bez = loop(1.0 + bez_w * 0.065 / w, 1.0 + bez_w * 0.065 / h, r + 0.008, -0.003)  # thin dark rim, ~12 mm whatever the lens size
    l0 = loop(1.0, 1.0, r, 0.0)
    l1 = loop(0.76, 0.76, r * 0.8, 0.004)
    l2 = loop(0.40, 0.40, r * 0.5, 0.0058)
    _fan(bm, [bez, l0], bezel_slot, n, close=False)
    _fan(bm, [l0, l1, l2], lens_slot, n, close=True)


def build_front(surf, P, mats):
    """Three equal rounded-square lenses (all lit) in one black pill housing at each corner, an oval grille with a fine mesh."""
    z = P.p["front"]
    bm = bmesh.new()
    if z.get("no_lamps"):  # lumessa_detail.build_head_lamps makes them
        pass
    elif "blade" in z:  # a long running-light strip and a short main beam in each slanted housing
        x0, z0, x1, z1, r = z["blade"]
        fl = z.get("blade_flush")  # [bezel lift, lit lift, lit half height, bezel end length, bezel skirt]: a dark capsule and the lit strips, flush on the paint
        for side in (1.0, -1.0):
            if fl:
                flush_strip(bm, surf, (side * x0, z0), (side * x1, z1), 0.0, 1.0, r, fl[0], 1, cap=fl[3] if len(fl) > 3 else r, skirt=fl[4] if len(fl) > 4 else 0.0008)
            for t0, t1 in z.get("blade_lit", ((0.02, 0.60), (0.69, 0.98))):
                if fl:
                    flush_strip(bm, surf, (side * x0, z0), (side * x1, z1), t0, t1, fl[2], fl[1], 0)
                else:
                    blade_patch(bm, surf, (side * x0, z0), (side * x1, z1), t0, t1, r * 0.42, -0.006, 0)
    else:
        sx, sw, sz0, sz1 = z["slot"]
        zc = 0.5 * (sz0 + sz1)
        for side in (1.0, -1.0):
            # one round projector over a slim vertical blade (a lit signature), not a column of identical bubbles
            for (cz, w_, h_, r_) in ((sz1 - 0.085, 0.078, 0.078, 0.036), (zc - 0.07, 0.032, 0.185, 0.014)):
                fr = plate_frame(surf, side * sx, cz, -1.0)
                if fr is None:
                    continue
                lens_unit(bm, fr, w_, h_, r_, z.get("recess", 0.012), 0, 1)
    lamps = None if z.get("no_lamps") else new_object("Lamp_Front", bm, [mats["M_LightFront"], mats["M_Trim"]])

    bm = bmesh.new()
    gx, gz0, gz1 = z["grille"]
    gcz, ghz = 0.5 * (gz0 + gz1), 0.5 * (gz1 - gz0)
    # the mesh: a dark floor, then a dense grid of fine bars in a lighter metal grey, all under the paint lip
    surface_patch(bm, surf, -1.0, 0.0, gcz, gx * 0.97, ghz * 0.9, -0.040, 0, "ellipse", 44, 10)
    nv, nh = z.get("dividers", 5), z.get("slats", 9)  # nine horizontal slats and four dividers: a louvre, not a sieve
    pw = z.get("grille_power", 2.0)  # the opening's superellipse: the bars end on it

    def chord(t):
        return max(0.02, 1.0 - abs(t) ** pw) ** (1.0 / pw)
    for k in range(1, nv):
        bx = (-1.0 + 2.0 * k / nv) * gx * 0.9
        half = ghz * 0.86 * chord(bx / (gx * 0.97))
        surface_patch(bm, surf, -1.0, bx, gcz, 0.0035, half, -0.036, 1, "rect", 1, 6, 0.0)
    for k in range(nh):
        bz = gcz + (-1.0 + 2.0 * (k + 0.5) / nh) * ghz * 0.82
        half = gx * 0.93 * chord((bz - gcz) / (ghz * 0.97))
        surface_patch(bm, surf, -1.0, 0.0, bz, half, z.get("slat_h", 0.0065), -0.030, 1, "rect", 28, 1, 0.0)
    grille = new_object("Grille", bm, [mats["Grille"], mats["Mesh"]])
    return [o for o in (lamps, grille) if o]


def torus_n(bm, c, u, v, n, R, r, slot, nu=20, m=6):
    """Torus about the axis n (a ring seen from outside), centre c, major radius R, tube radius r."""
    vs = []
    for i in range(nu):
        a = 2 * math.pi * i / nu
        row = []
        for j in range(m):
            b = 2 * math.pi * j / m
            rad = R + r * math.cos(b)
            row.append(bm.verts.new(c + u * (rad * math.cos(a)) + v * (rad * math.sin(a)) + n * (r * math.sin(b))))
        vs.append(row)
    fs = []
    for i in range(nu):
        for j in range(m):
            f = bm.faces.new([vs[i][j], vs[(i + 1) % nu][j], vs[(i + 1) % nu][(j + 1) % m], vs[i][(j + 1) % m]])
            f.material_index = slot
            fs.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=fs)


def build_rear(surf, P, mats):
    """Four glowing rings (flush in dark housings), plate recess, a closed dark lower valance panel with fins and four
    quad exhaust tips set flush in it."""
    z = P.p["rear"]
    bm = bmesh.new()
    r = z["ring_r"]
    for side in (1.0, -1.0):
        for cx in z["ring_x"]:
            fr = plate_frame(surf, side * cx, z["ring_z"], 1.0)
            if fr is None:
                continue
            o, u, v, n = fr
            hl = [[bm.verts.new(o + u * (r + 0.016) * math.cos(a) + v * (r + 0.016) * math.sin(a) + n * off)
                   for a in [2 * math.pi * k / 24 for k in range(24)]] for off in (-0.004, 0.0015)]
            _fan(bm, [hl[0], hl[1]], 1, n, close=False)
            disc = [bm.verts.new(o + u * (r + 0.016) * 0.97 * math.cos(a) + v * (r + 0.016) * 0.97 * math.sin(a) + n * 0.002)
                    for a in [2 * math.pi * k / 24 for k in range(24)]]
            _fan(bm, [hl[1], disc], 1, n, close=True)
            torus_n(bm, o + n * 0.002, u, v, n, r * 0.80, r * 0.17, 0)  # the glowing ring, tube 0.17 r
            # LOD2 stand-in (slot 2, dropped at LOD0 / LOD1): a flat glowing disc inside the ring, hidden by the housing there
            ld = [bm.verts.new(o + u * r * 0.95 * math.cos(a) + v * r * 0.95 * math.sin(a) + n * 0.0035)
                  for a in [2 * math.pi * k / 16 for k in range(16)]]
            _fan(bm, [ld], 2, n, close=True)
    lamps = new_object("Lamp_Rear", bm, [mats["M_LightRear"], mats["M_Trim"], mats["M_LightRearDisc"]])

    bm = bmesh.new()
    pw, ph, pz = z["plate"]
    # frame (dark) and plate face are grids ray cast onto the curved tail: a flat n-gon was pierced by the tail's plan curve
    surface_patch(bm, surf, 1.0, 0.0, pz, 0.5 * pw + 0.012, 0.5 * ph + 0.012, 0.0025, 1, "rect", 20, 4, 0.006)
    surface_patch(bm, surf, 1.0, 0.0, pz, 0.5 * pw, 0.5 * ph, 0.0045, 0, "rect", 20, 4, 0.0)
    plate = new_object("Plate", bm, [mats["M_Plate"], mats["Frame"]])
    me = plate.data
    uvl = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            uvl.data[li].uv = ((co.x + 0.5 * pw) / pw, (co.z - (pz - 0.5 * ph)) / ph) if p.material_index == 0 else (0.0, 0.0)

    # the lower valance: a closed dark panel on the tail (rounded-rectangle patch), three fins, tips flush in it
    bm = bmesh.new()
    vx, vz0, vz1 = z["valance"]
    zc = 0.5 * (vz0 + vz1)
    surface_patch(bm, surf, 1.0, 0.0, zc, vx, 0.5 * (vz1 - vz0), 0.0025, 0, "squircle", 48, 10, 0.012)
    valance = new_object("Valance", bm, [mats["Valance"]])
    bm = bmesh.new()
    fd = z.get("fin_depth", 0.010)  # how far the strakes stand off the valance (the 10 mm ones read as sticks)
    for fx in z.get("fins", (-0.24, 0.0, 0.24)):
        loc, _ = surf.front(fx, zc - 0.02, 1.0)
        y = (loc.y if loc else 2.0) + 0.0025 + 0.5 * fd
        PP.box(bm, (fx, y, zc - 0.02), (0.012, fd, vz1 - vz0 - 0.07), 0)
    diffuser = new_object("Diffuser", bm, [mats["Mesh"]], smooth=False)

    bm = bmesh.new()
    ex, ez, er = z["exhaust"]
    for side in (1.0, -1.0):
        for cx in (ex, ex + 2.0 * er + 0.02):
            loc, _ = surf.front(side * cx, ez, 1.0)
            ys = (loc.y if loc else 2.0)
            tube(bm, (side * cx, ys - 0.10, ez), 0.10 + 0.010, er, er - 0.006, 0, 1, n=28, sign=1.0)
    exhaust = new_object("Exhaust", bm, [mats["M_Chrome"], mats["Pipe"]])
    return [lamps, plate, valance, diffuser, exhaust]


def _stalk(bm, a, b, r, slot, n=8):
    """Thin round rod from a to b."""
    d = (b - a)
    ax = d.normalized()
    t = Vector((0.0, 0.0, 1.0)) if abs(ax.z) < 0.9 else Vector((1.0, 0.0, 0.0))
    u = ax.cross(t).normalized()
    w = ax.cross(u).normalized()
    rings = [[bm.verts.new(p + u * (r * math.cos(2 * math.pi * k / n)) + w * (r * math.sin(2 * math.pi * k / n)))
              for k in range(n)] for p in (a, b)]
    _fan(bm, rings, slot, ax, close=False)
    for k in range(n):  # closed ends are hidden inside the body and the cap
        pass


def _pod(bm, c, r, slot, p=0.55, u=18, v=10, taper=0.0):
    """Superellipsoid (signed power p < 1 squares the ellipsoid off): a mirror pod, not a ball. taper narrows the
    -y (front) end in z so the pod reads as a wedge facing back. Built on a cube sphere (u // 3 cuts a cube edge): a
    UV sphere's pole fans were most of the paint-noise vertices of the mirrors."""
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=2.0)
    bmesh.ops.subdivide_edges(tmp, edges=tmp.edges[:], cuts=max(2, u // 3), use_grid_fill=True)
    m = {}
    for vt in tmp.verts:
        q = vt.co.normalized()
        x, y, z = (math.copysign(abs(k) ** p, k) for k in q)
        z *= 1.0 - taper * 0.5 * (1.0 - y)  # linear in y: a kink here was paint noise
        m[vt] = bm.verts.new((c[0] + x * r[0], c[1] + y * r[1], c[2] + z * r[2]))
    for f in tmp.faces:
        bm.faces.new([m[vt] for vt in f.verts]).material_index = slot
    tmp.free()


def build_mirrors(surf, P, mats):
    """Body-coloured oval pods on a short dark blade arm from the door top, a dark glass face looking back
    (the old egg caps on wire stalks read as lollipops)."""
    m = P.p["mirror"]
    bm = bmesh.new()
    for side in (1.0, -1.0):
        loc, _ = surf.side(m["y"] + 0.06, m["z"] - 0.03, side)
        x = loc.x if loc else side * 0.85
        foot = Vector((x - side * 0.012, m["y"] + 0.06, m["z"] - 0.03))
        pod = Vector((x + side * 0.095, m["y"] + 0.03, m["z"] + 0.035))
        mid = (foot + pod) * 0.5
        _pod(bm, (foot.x, foot.y, foot.z), (0.035, 0.07, 0.016), 1, p=0.9, u=12, v=8)  # dark foot on the door
        _pod(bm, (mid.x, mid.y + 0.01, mid.z), (abs(pod.x - foot.x) * 0.5 + 0.01, 0.030, 0.011), 1, p=0.9, u=12, v=8)  # dark blade arm
        PP.ellipsoid(bm, (pod.x, pod.y, pod.z), (0.078, 0.052, 0.034), 0, u=20, v=12)  # body-coloured oval pod (a plain ellipsoid: the squared pods were paint noise)
        _pod(bm, (pod.x, pod.y + 0.040, pod.z), (0.057, 0.014, 0.031), 1, p=0.6, u=12, v=8)  # dark glass face
    return new_object("Mirrors", bm, [mats["M_Paint"], mats["M_Trim"]])


def _ribbon(bm, pos, hw=0.0026):
    """A dark ribbon 2 hw wide through pos: a list of (point just off the surface, surface normal)."""
    for (a, na), (b, _nb) in zip(pos, pos[1:]):
        if (b - a).length < 1e-6:
            continue
        up = na.cross(b - a).normalized() * hw
        fc = bm.faces.new([bm.verts.new(a - up), bm.verts.new(b - up), bm.verts.new(b + up), bm.verts.new(a + up)])
        fc.normal_update()
        if fc.normal.dot(na) < 0.0:
            fc.normal_flip()


def _round_loop(dense, passes=5, step=0.012):
    """Closed polyline with its corners rounded (a moving average, radius a few cm), then (step > 0) cut into pieces of
    at most step metres: a ribbon laid on longer chords dips under a crisp shoulder line."""
    for _ in range(passes):
        dense = [((dense[i - 1][0] + 2.0 * dense[i][0] + dense[(i + 1) % len(dense)][0]) * 0.25,
                  (dense[i - 1][1] + 2.0 * dense[i][1] + dense[(i + 1) % len(dense)][1]) * 0.25) for i in range(len(dense))]
    return resample(dense, step) if step else dense


def build_gaps(surf, P, mats, loop_pts, top_loops=(), lift=0.0015):
    """Shut lines: thin dark ribbons of constant width laid `lift` metres off the surface. loop_pts: one closed door line per
    flank, a polyline of (y, z) seen from the side; a point whose z is the string 'belt' follows the beltline under the
    glass (z_belt - 0.03). top_loops: closed lines seen from above (bonnet, boot lid), each the +x half as (x, y) points
    from the centre line at the front to the centre line at the rear; the other half is its mirror."""
    bm = bmesh.new()
    f_belt = P.f["z_belt"]
    for side in (1.0, -1.0):
        dense = []
        pts = list(loop_pts) + [loop_pts[0]]
        for a, b in zip(pts, pts[1:]):
            if a[1] == "belt" and b[1] == "belt":
                m = 24
                for k in range(m):
                    y = a[0] + (b[0] - a[0]) * k / m
                    s = (y - (P.yc - 0.5 * P.L)) / P.L
                    dense.append((y, f_belt(s) - 0.03))
                continue
            za = a[1] if a[1] != "belt" else f_belt((a[0] - (P.yc - 0.5 * P.L)) / P.L) - 0.03
            zb = b[1] if b[1] != "belt" else f_belt((b[0] - (P.yc - 0.5 * P.L)) / P.L) - 0.03
            dense += [(a[0] + (b[0] - a[0]) * k / 10.0, za + (zb - za) * k / 10.0) for k in range(10)]
        pos = []
        for (y, z) in _round_loop(dense, step=0.012 if top_loops else 0.0):  # no top_loops = the first body: its coarser door line
            loc, nor = surf.side(y, z, side)
            if loc is not None:
                pos.append((loc + nor * lift, nor if nor.x * side > 0.0 else -nor))
        _ribbon(bm, pos + pos[:1])
    for half in top_loops:
        dense = []
        pts = [tuple(q) for q in half] + [(-q[0], q[1]) for q in reversed(half[1:-1])]
        for a, b in zip(pts, pts[1:] + pts[:1]):
            dense += [(a[0] + (b[0] - a[0]) * k / 10.0, a[1] + (b[1] - a[1]) * k / 10.0) for k in range(10)]
        pos = []
        for (x, y) in _round_loop(dense):
            loc, nor = surf.hit((x, y, 3.0), (0.0, 0.0, -1.0))
            if loc is not None:
                pos.append((loc + (nor if nor.z > 0.0 else -nor) * lift, nor if nor.z > 0.0 else -nor))
        _ribbon(bm, pos + pos[:1])
    return new_object("Gaps", bm, [mats["Gap"]])


def _blob(bm, c, r, slot, tilt=0.0, u=14, v=10):
    """Ellipsoid with radii r = (x, y, z), pitched about X by tilt radians (seat backs lean)."""
    tmp = bmesh.new()
    bmesh.ops.create_uvsphere(tmp, u_segments=u, v_segments=v, radius=1.0)
    ca, sa = math.cos(tilt), math.sin(tilt)
    m = {}
    for vt in tmp.verts:
        x, y, z = vt.co.x * r[0], vt.co.y * r[1], vt.co.z * r[2]
        m[vt] = bm.verts.new((c[0] + x, c[1] + y * ca - z * sa, c[2] + y * sa + z * ca))
    for f in tmp.faces:
        bm.faces.new([m[vt] for vt in f.verts]).material_index = slot
    tmp.free()


def _wheel_ring(bm, c, R, r, tilt, slot, n=28, m=8):
    """Steering wheel rim: a smooth torus whose axis is the car's Y axis pitched by tilt (the wheel faces the driver)."""
    ca, sa = math.cos(tilt), math.sin(tilt)
    vs = []
    for i in range(n):
        a = 2 * math.pi * i / n
        row = []
        for j in range(m):
            b = 2 * math.pi * j / m
            rad = R + r * math.cos(b)
            lx, ly, lz = rad * math.cos(a), r * math.sin(b), rad * math.sin(a)
            row.append(bm.verts.new((c[0] + lx, c[1] + ly * ca - lz * sa, c[2] + ly * sa + lz * ca)))
        vs.append(row)
    fs = []
    for i in range(n):
        for j in range(m):
            f = bm.faces.new([vs[i][j], vs[(i + 1) % n][j], vs[(i + 1) % n][(j + 1) % m], vs[i][(j + 1) % m]])
            f.material_index = slot
            fs.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=fs)


def build_intake_fins(surf, P, mats):
    """Fine horizontal slats across each side intake, a little inside the lip, near black: the scoop reads as
    a matte mesh-filled duct, not a glossy hole."""
    bm = bmesh.new()
    poly = catmull_closed([tuple(p) for p in P.p["intake"]], per=10)
    ys = [p[0] for p in poly]
    zs = [p[1] for p in poly]
    z = min(zs) + 0.012
    while z < max(zs) - 0.008:
        xs = [y for y in [min(ys) + 0.004 * k for k in range(int((max(ys) - min(ys)) / 0.004) + 1)] if inside(poly, y, z)]
        if len(xs) > 4:
            y0, y1 = xs[0] + 0.012, xs[-1] - 0.012
            if y1 - y0 > 0.03:
                for side in (1.0, -1.0):
                    loc, _ = surf.side(0.5 * (y0 + y1), z, side)
                    if loc is not None:
                        PP.box(bm, (loc.x - side * 0.045, 0.5 * (y0 + y1), z), (0.012, y1 - y0, 0.007), 0)
        z += 0.026
    return new_object("Intake_Fins", bm, [mats["Grille"]], smooth=False)  # dark slats: the scoop reads as a deep dark duct (sheet)


def double_glass(glass, mats, offset=0.014):
    """A second pane 14 mm inside every side / rear window face (all but the windscreen): two 70 % tints make the
    interior a dim shape behind a reflective window instead of a see-through opening."""
    bm = bmesh.new()
    bm.from_mesh(glass.data)
    bm.normal_update()
    new = bmesh.new()
    vmap = {}
    for f in bm.faces:
        if f.normal.y < -0.35:
            continue
        vs = []
        for v in f.verts:
            if v not in vmap:
                vmap[v] = new.verts.new(v.co - v.normal * offset)
            vs.append(vmap[v])
        new.faces.new(vs)
    bm.free()
    inner = new_object("Glass_Inner", new, [mats["M_Glass"]])
    return inner


def build_interior(P, mats):
    """Dark cabin seen through the glass: floor, dash hood, console, two bucket seats (cushion, back, wings, headrest),
    steering wheel (torus rim, hub, two spokes, column)."""
    c = P.p["interior"]
    L = P.L
    y0, y1 = P.yc - 0.5 * L + c["s"][0] * L, P.yc - 0.5 * L + c["s"][1] * L
    zf = c["floor_z"]
    bm = bmesh.new()
    PP.box(bm, (0.0, 0.5 * (y0 + y1), zf), (1.30, y1 - y0, 0.02), 0)
    _blob(bm, (0.0, y0 + 0.12, zf + 0.50), (0.68, 0.17, 0.09), 0)  # dash hood
    _blob(bm, (0.0, y0 + 0.16, zf + 0.32), (0.62, 0.12, 0.17), 0)
    _blob(bm, (0.0, 0.5 * (y0 + y1) + 0.05, zf + 0.12), (0.10, 0.46, 0.12), 0)  # console
    for sx in (-0.34, 0.34):
        sy = y0 + c["seat_y"]
        _blob(bm, (sx, sy, zf + 0.10), (0.23, 0.27, 0.07), 1)  # cushion
        _blob(bm, (sx, sy + 0.30, zf + 0.33), (0.23, 0.06, 0.25), 1, tilt=math.radians(-18))  # back
        for wx in (-0.17, 0.17):  # bolsters
            _blob(bm, (sx + wx, sy + 0.27, zf + 0.30), (0.06, 0.08, 0.20), 1, tilt=math.radians(-18))
        _blob(bm, (sx, sy + 0.36, zf + 0.56), (0.14, 0.045, 0.10), 1, tilt=math.radians(-18))  # headrest, wide, no ball
    yb = y0 + c["seat_y"] + c.get("bulkhead", 0.60)  # closed rear bulkhead behind the seats, stepped in to clear the glass
    PP.box(bm, (0.0, yb, zf + 0.35), (1.36, 0.03, 0.70), 0)
    bt = c.get("bulkhead_top", zf + 0.94)  # top of the narrow upper bulkhead: under the roof, never through it
    PP.box(bm, (0.0, yb, 0.5 * (zf + 0.70 + bt)), (1.12, 0.03, bt - zf - 0.70), 0)
    ye = y1 + 0.6 if "shelf_tail_gap" not in c else P.yc + 0.5 * L - c["shelf_tail_gap"]  # shelf_tail_gap: run it to the tail (no view past it to the lamps)
    PP.box(bm, (0.0, 0.5 * (yb + ye), c.get("shelf_z", 1.0)), (c.get("shelf_w", 1.02), ye - yb, 0.02), 0)  # parcel shelf under the rear glass (shelf_w: wide enough that the side glass never looks past it into the tail)
    wx, wy, wz = 0.34, y0 + 0.33, zf + 0.56
    tilt = math.radians(-28)
    _wheel_ring(bm, (wx, wy, wz), 0.17, 0.014, tilt, 0)
    _blob(bm, (wx, wy, wz), (0.040, 0.03, 0.040), 0, tilt=tilt, u=10, v=6)  # hub
    for ang in (0.0, 180.0, 270.0):  # spokes
        a = math.radians(ang)
        for t in (0.35, 0.65, 0.9):
            lx, lz = 0.17 * t * math.cos(a), 0.17 * t * math.sin(a)
            _blob(bm, (wx + lx, wy - lz * math.sin(tilt), wz + lz * math.cos(tilt)), (0.016, 0.013, 0.016), 0, u=6, v=4)
    return new_object("Interior", bm, [mats["M_Interior"], mats["Leather"]], smooth=True)
