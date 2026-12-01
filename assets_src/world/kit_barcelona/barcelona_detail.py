"""Geometry helpers for the Barcelona kit (oriented to any wall direction, so chamfer facades work too).

Face frame (bb.Face): u along the wall, v up, t = depth INTO the wall (negative t is proud of the wall),
outward normal f.N, f.A along the wall, f.P(u, v, t) = O + A u + Z v - N t.
Everything here goes through bb.Builder.poly, so triangle counts are exact.
"""
import math

from mathutils import Vector

import build_buildings as bb

Z = Vector((0.0, 0.0, 1.0))


# ----------------------------------------------------------------------------- primitives
def fuv(f, p, n):
    d = p - f.O
    u = d.dot(f.A)
    t = -d.dot(f.N)
    if abs(n.z) > 0.5:
        return (u, t)
    if abs(n.dot(f.A)) > 0.7:
        return (t, p.z)
    return (u, p.z)


def fpoly(b, f, pts, n, mat, uvs=None):
    pts = [Vector(p) for p in pts]
    n = Vector(n).normalized()
    if uvs is None:
        uvs = [fuv(f, p, n) for p in pts]
    b.poly(pts, n, mat, uvs)


def sbox(b, f, u0, u1, v0, v1, t0, t1, mat, skip=("wall",), top=None):
    """Oriented box in the face frame. skip: faces not emitted (out, wall, left, right, top, bot). top: other mat for the top."""
    ta, tb = min(t0, t1), max(t0, t1)
    P = f.P
    N, A = f.N, f.A
    if "out" not in skip:
        fpoly(b, f, [P(u0, v0, ta), P(u1, v0, ta), P(u1, v1, ta), P(u0, v1, ta)], N, mat)
    if "wall" not in skip:
        fpoly(b, f, [P(u0, v0, tb), P(u1, v0, tb), P(u1, v1, tb), P(u0, v1, tb)], -N, mat)
    if "left" not in skip:
        fpoly(b, f, [P(u0, v0, ta), P(u0, v0, tb), P(u0, v1, tb), P(u0, v1, ta)], -A, mat)
    if "right" not in skip:
        fpoly(b, f, [P(u1, v0, ta), P(u1, v0, tb), P(u1, v1, tb), P(u1, v1, ta)], A, mat)
    if "top" not in skip:
        fpoly(b, f, [P(u0, v1, ta), P(u1, v1, ta), P(u1, v1, tb), P(u0, v1, tb)], Z, top or mat)
    if "bot" not in skip:
        fpoly(b, f, [P(u0, v0, ta), P(u1, v0, ta), P(u1, v0, tb), P(u0, v0, tb)], -Z, mat)


def bar(b, f, u, v0, v1, t, w, mat, skip=("top", "bot")):
    sbox(b, f, u - w / 2, u + w / 2, v0, v1, t - w / 2, t + w / 2, mat, skip)


def strip(b, f, p0, p1, w, t, mat):
    """Flat strip (2 tris) in the u-v plane at depth t, from p0 to p1 (u, v pairs). Double sided through the material."""
    du, dv = p1[0] - p0[0], p1[1] - p0[1]
    ln = math.hypot(du, dv)
    if ln < 1e-6:
        return
    pu, pv = -dv / ln * w / 2, du / ln * w / 2
    fpoly(b, f, [f.P(p0[0] - pu, p0[1] - pv, t), f.P(p1[0] - pu, p1[1] - pv, t),
                 f.P(p1[0] + pu, p1[1] + pv, t), f.P(p0[0] + pu, p0[1] + pv, t)], f.N, mat)


def ring(b, f, uc, vc, r, w, t, mat, n=8):
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        strip(b, f, (uc + r * math.cos(a0), vc + r * math.sin(a0)), (uc + r * math.cos(a1), vc + r * math.sin(a1)), w, t, mat)


def reveal(b, f, u0, u1, v0, v1, r, mat):
    P = f.P
    fpoly(b, f, [P(u0, v0, 0), P(u0, v0, r), P(u0, v1, r), P(u0, v1, 0)], f.A, mat)
    fpoly(b, f, [P(u1, v0, 0), P(u1, v1, 0), P(u1, v1, r), P(u1, v0, r)], -f.A, mat)
    fpoly(b, f, [P(u0, v1, 0), P(u1, v1, 0), P(u1, v1, r), P(u0, v1, r)], -Z, mat)
    if v0 > 0.01:
        fpoly(b, f, [P(u0, v0, 0), P(u0, v0, r), P(u1, v0, r), P(u1, v0, 0)], Z, mat)


def glass(b, f, u0, u1, v0, v1, r, mat, uv=None):
    pts = [f.P(u0, v0, r), f.P(u1, v0, r), f.P(u1, v1, r), f.P(u0, v1, r)]
    b.poly(pts, f.N, mat, uv)


# ----------------------------------------------------------------------------- wall with holes
def decomp(b, f, ops, wall, base, gh, v_top=None):
    """Flat wall quads around the rectangular holes (ops carry u0 u1 v0 v1). Below gh the base material."""
    top = f.H if v_top is None else v_top
    vs = sorted(set([0.0, top] + [o["v0"] for o in ops] + [o["v1"] for o in ops if o["v1"] < top]))
    for va, vb in zip(vs[:-1], vs[1:]):
        if vb - va < 1e-4:
            continue
        mid = 0.5 * (va + vb)
        mat = base if mid < gh else wall
        band = sorted([o for o in ops if o["v0"] <= mid <= o["v1"]], key=lambda o: o["u0"])
        cur = 0.0
        for o in band:
            if o["u0"] > cur + 1e-4:
                _wq(b, f, cur, o["u0"], va, vb, mat)
            cur = max(cur, o["u1"])
        if cur < f.W - 1e-4:
            _wq(b, f, cur, f.W, va, vb, mat)


def _wq(b, f, u0, u1, v0, v1, mat):
    fpoly(b, f, [f.P(u0, v0, 0), f.P(u1, v0, 0), f.P(u1, v1, 0), f.P(u0, v1, 0)], f.N, mat)


# ----------------------------------------------------------------------------- openings
def arch_pts(um, vs, rad, n=8):
    return [(um + rad * math.cos(math.pi * (1 - k / n)), vs + rad * math.sin(math.pi * (1 - k / n))) for k in range(n + 1)]


def emit_op(b, f, o, S=None):
    """Reveal, glass and frame of one opening. kinds: win, shop, door, arch (rect hole up to the crown + spandrels)."""
    u0, u1, v0, v1, r = o["u0"], o["u1"], o["v0"], o["v1"], o["r"]
    wm = o["wall"]
    kind = o["kind"]
    if kind != "arch":
        reveal(b, f, u0, u1, v0, v1, r, wm)
    if kind == "win":
        b.win_total += 1
        if o.get("tile", 0) >= 16:
            b.win_lit += 1
        b.reveal_min = min(b.reveal_min, r)
        glass(b, f, u0, u1, v0, v1, r, "M_WindowAtlas", o["uv"])
        if o.get("frame"):
            fm = o["frame"]
            um = 0.5 * (u0 + u1)
            if o.get("mullion", True):
                sbox(b, f, um - 0.025, um + 0.025, v0, v1, r - 0.07, r, fm, ("wall", "top", "bot"))
            vt = v1 - 0.55 if (v1 - v0) > 1.6 else 0.5 * (v0 + v1)
            sbox(b, f, u0, u1, vt - 0.025, vt + 0.025, r - 0.07, r, fm, ("wall", "left", "right", "top", "bot"))
            sbox(b, f, u0, u1, v1 - 0.06, v1, r - 0.07, r, fm, ("wall", "left", "right", "bot"))
    elif kind == "shop":
        glass(b, f, u0, u1, v0, v1, r, "M_ShopGlass")
        pts = [f.P(u0 + 0.06, v0 + 0.06, r + 0.45), f.P(u1 - 0.06, v0 + 0.06, r + 0.45),
               f.P(u1 - 0.06, v1 - 0.06, r + 0.45), f.P(u0 + 0.06, v1 - 0.06, r + 0.45)]
        qu, qv = o.get("q", (0.0, 0.0))
        b.poly(pts, f.N, "M_ShopInterior", [(qu + 0.01, qv + 0.01), (qu + 0.49, qv + 0.01), (qu + 0.49, qv + 0.49), (qu + 0.01, qv + 0.49)])
        fm = o.get("frame", "M_Frame")
        w = 0.07
        sbox(b, f, u0, u1, v0, v0 + w, r - 0.07, r, fm, ("wall", "left", "right", "bot"))
        sbox(b, f, u0, u1, v1 - w - 0.3, v1 - 0.3 + 0.0, r - 0.07, r, fm, ("wall", "left", "right", "bot"))   # transom line
        sbox(b, f, u0, u0 + w, v0, v1, r - 0.07, r, fm, ("wall", "top", "bot"))
        sbox(b, f, u1 - w, u1, v0, v1, r - 0.07, r, fm, ("wall", "top", "bot"))
        um = 0.5 * (u0 + u1)
        sbox(b, f, um - 0.035, um + 0.035, v0, v1, r - 0.07, r, fm, ("wall", "top", "bot"))
    elif kind == "door":
        leaf = o["glass"]
        glass(b, f, u0, u1, v0, v1, r, leaf)
        um = 0.5 * (u0 + u1)
        fm = o.get("frame", "M_Frame")
        sbox(b, f, um - 0.04, um + 0.04, v0, v1, r - 0.06, r, fm, ("wall", "top", "bot"))
        for vr in (v0 + 0.35 * (v1 - v0), v0 + 0.62 * (v1 - v0)):
            sbox(b, f, u0, u1, vr, vr + 0.07, r - 0.05, r, fm, ("wall", "left", "right", "top", "bot"))
        iron = o.get("iron", "M_Iron_Forged")
        n = max(3, int((u1 - u0) / 0.2))
        for k in range(n + 1):
            u = u0 + 0.1 + k * (u1 - u0 - 0.2) / n
            bar(b, f, u, v0 + 0.62 * (v1 - v0) + 0.07, v1 - 0.12, r - 0.09, 0.025, iron)
    elif kind == "arch":
        rad = 0.5 * (u1 - u0)
        vs = o["vs"]
        um = 0.5 * (u0 + u1)
        n = 8
        ap = arch_pts(um, vs, rad, n)
        # the hole is rectangular up to v1 = vs + rad: spandrels close the corners flush with the wall
        h2 = n // 2
        for side in (0, 1):
            cu = u0 if side == 0 else u1
            rng_k = range(0, h2) if side == 0 else range(h2, n)
            for k in rng_k:
                fpoly(b, f, [f.P(cu, vs + rad, 0), f.P(ap[k][0], ap[k][1], 0), f.P(ap[k + 1][0], ap[k + 1][1], 0)], f.N, wm)
        # reveal: straight jambs and arched soffit
        fpoly(b, f, [f.P(u0, v0, 0), f.P(u0, v0, r), f.P(u0, vs, r), f.P(u0, vs, 0)], f.A, wm)
        fpoly(b, f, [f.P(u1, v0, 0), f.P(u1, vs, 0), f.P(u1, vs, r), f.P(u1, v0, r)], -f.A, wm)
        for k in range(n):
            a, c = ap[k], ap[k + 1]
            mid = ((a[0] + c[0]) / 2 - um, (a[1] + c[1]) / 2 - vs)
            nrm = (-f.A * mid[0] + (-Z) * mid[1]).normalized()
            fpoly(b, f, [f.P(a[0], a[1], 0), f.P(a[0], a[1], r), f.P(c[0], c[1], r), f.P(c[0], c[1], 0)], nrm, wm)
        # leaf (glass or door) in the arch shape
        uvp = [(u1, v0), (u0, v0)] if False else None
        pl = [(u0, v0), (u1, v0)] + [(p[0], p[1]) for p in ap[::-1]]
        pts = [f.P(p[0], p[1], r) for p in pl]
        uvs = None
        if o.get("uv"):
            q = o["uv"]                       # BL, BR, TR, TL of an atlas tile
            top = vs + rad
            uvs = []
            for (pu, pv) in pl:
                fu = (pu - u0) / (u1 - u0)
                fv = (pv - v0) / (top - v0)
                uvs.append((q[0][0] + (q[1][0] - q[0][0]) * fu, q[0][1] + (q[3][1] - q[0][1]) * fv))
        b.poly(pts, f.N, o["glass"], uvs)
        if o.get("grille"):
            iron = o.get("iron", "M_Iron_Forged")
            nb_ = max(3, int((u1 - u0) / 0.2))
            for k in range(nb_ + 1):
                u = u0 + 0.06 + k * (u1 - u0 - 0.12) / nb_
                top = vs + math.sqrt(max(rad * rad - (u - um) ** 2, 0.0)) - 0.05
                bar(b, f, u, o.get("grille_v0", v0), top, r - 0.06, 0.02, iron)
            sbox(b, f, u0, u1, o.get("grille_v0", v0) + 0.02, o.get("grille_v0", v0) + 0.06, r - 0.08, r - 0.04, iron, ("wall", "left", "right", "top", "bot"))
        # stone / paint frame on the arch edge
        if o.get("edge"):
            for k in range(n):
                a, c = ap[k], ap[k + 1]
                a2 = (um + (a[0] - um) * 1.12, vs + (a[1] - vs) * 1.12)
                c2 = (um + (c[0] - um) * 1.12, vs + (c[1] - vs) * 1.12)
                fpoly(b, f, [f.P(a[0], a[1], -0.03), f.P(a2[0], a2[1], -0.03), f.P(c2[0], c2[1], -0.03), f.P(c[0], c[1], -0.03)], f.N, o["edge"])


# ----------------------------------------------------------------------------- stone casing, pediments
def casing(b, f, u0, u1, v0, v1, trim, ped=False, proud=0.1):
    sbox(b, f, u0 - 0.17, u0, v0, v1, -proud, 0.0, trim, ("wall", "bot"))
    sbox(b, f, u1, u1 + 0.17, v0, v1, -proud, 0.0, trim, ("wall", "bot"))
    sbox(b, f, u0 - 0.22, u1 + 0.22, v1, v1 + 0.18, -proud - 0.05, 0.0, trim, ("wall", "left", "right"))
    sbox(b, f, u0 - 0.3, u1 + 0.3, v1 + 0.18, v1 + 0.28, -proud - 0.12, 0.0, trim, ("wall", "left", "right"))
    if ped:
        um = 0.5 * (u0 + u1)
        vb = v1 + 0.28
        ap = vb + 0.4
        t = -proud - 0.12
        fpoly(b, f, [f.P(u0 - 0.3, vb, t), f.P(u1 + 0.3, vb, t), f.P(um, ap, t)], f.N, trim)
        tmid = t * 0.5
        sl = (Vector((0, 0, 0)) + f.A * -(ap - vb) + Z * ((u1 - u0 + 0.6) / 2)).normalized()
        fpoly(b, f, [f.P(u0 - 0.3, vb, t), f.P(um, ap, t), f.P(um, ap, 0.0), f.P(u0 - 0.3, vb, 0.0)], (-f.A * (ap - vb) + Z * ((u1 - u0 + 0.6) / 2)), trim)
        fpoly(b, f, [f.P(u1 + 0.3, vb, t), f.P(um, ap, t), f.P(um, ap, 0.0), f.P(u1 + 0.3, vb, 0.0)], (f.A * (ap - vb) + Z * ((u1 - u0 + 0.6) / 2)), trim)
        # the tympanum reads as a small dark inset
        fpoly(b, f, [f.P(u0 + 0.05, vb, t - 0.01), f.P(u1 - 0.05, vb, t - 0.01), f.P(um, ap - 0.13, t - 0.01)], f.N, "M_Frame")


# ----------------------------------------------------------------------------- wrought iron balcony (fer forgé)
def balcony(b, f, u0, u1, v0, proj, slab, iron, ornate=True, side_bars=True, corbel=True, lod_cheap=False):
    """Slab (top at v0) with corbels, 3-sided railing: top rail, mid rail on the front, thick bars, ring medallions."""
    sbox(b, f, u0, u1, v0 - 0.14, v0, -proj, 0.0, slab, ("wall",))
    if lod_cheap:
        return
    if corbel:
        for uu in (u0 + 0.06, u1 - 0.26):
            sbox(b, f, uu, uu + 0.2, v0 - 0.52, v0 - 0.14, -proj * 0.85, 0.0, slab, ("wall", "top", "bot"))
    tf = -(proj - 0.05)
    rh = 1.0
    wd = u1 - u0
    sbox(b, f, u0, u1, v0 + rh - 0.05, v0 + rh, tf - 0.025, tf + 0.025, iron, ("left", "right", "wall", "bot"))
    sbox(b, f, u0, u0 + 0.05, v0 + rh - 0.05, v0 + rh, tf, -0.02, iron, ("wall", "out", "bot"))
    sbox(b, f, u1 - 0.05, u1, v0 + rh - 0.05, v0 + rh, tf, -0.02, iron, ("wall", "out", "bot"))
    sbox(b, f, u0 + 0.03, u1 - 0.03, v0 + 0.2, v0 + 0.25, tf - 0.015, tf + 0.015, iron, ("wall", "left", "right", "top", "bot"))
    n = max(3, int(round((wd - 0.1) / 0.27)))
    for k in range(n + 1):
        u = u0 + 0.05 + k * (wd - 0.1) / n
        bar(b, f, u, v0, v0 + rh - 0.05, tf, 0.03, iron)
    if side_bars:
        for u in (u0 + 0.025, u1 - 0.025):
            sbox(b, f, u - 0.015, u + 0.015, v0 + rh - 0.05, v0 + rh, tf, -0.02, iron, ("wall", "left", "right", "bot"))
            for tt in (tf * 0.55,):
                bar(b, f, u, v0, v0 + rh - 0.05, tt, 0.03, iron)
    if ornate:
        k = 2 if wd > 2.6 else 1
        for i in range(k):
            ring(b, f, u0 + wd * (i + 0.5) / k, v0 + 0.62, 0.17, 0.03, tf - 0.04, iron, 8)


def terrace_rail(b, f, u0, u1, z0, mat_post, mat_rail, spacing=0.55, h=0.9, t=-0.2, w=0.16):
    """Stone balustrade: posts, base rail and top rail along u."""
    n = max(2, int(round((u1 - u0) / spacing)))
    sbox(b, f, u0, u1, z0, z0 + 0.12, t - 0.12, t + 0.12, mat_rail, ("wall", "left", "right", "bot"))
    for k in range(n + 1):
        u = u0 + k * (u1 - u0) / n
        sbox(b, f, u - w / 2, u + w / 2, z0 + 0.12, z0 + h - 0.1, t - w / 2, t + w / 2, mat_post, ("top", "bot"))
    sbox(b, f, u0, u1, z0 + h - 0.1, z0 + h, t - 0.14, t + 0.14, mat_rail, ("wall", "bot"))


def iron_rail(b, f, u0, u1, z0, iron, spacing=0.42, h=1.0, t=-0.1):
    n = max(2, int(round((u1 - u0) / spacing)))
    sbox(b, f, u0, u1, z0 + h - 0.05, z0 + h, t - 0.03, t + 0.03, iron, ("wall", "left", "right", "bot"))
    sbox(b, f, u0, u1, z0 + 0.1, z0 + 0.15, t - 0.03, t + 0.03, iron, ("wall", "left", "right", "top", "bot"))
    for k in range(n + 1):
        u = u0 + 0.03 + k * (u1 - u0 - 0.06) / n
        bar(b, f, u, z0, z0 + h - 0.05, t, 0.035, iron)
    for k in range(n):
        ring(b, f, u0 + 0.03 + (k + 0.5) * (u1 - u0 - 0.06) / n, z0 + 0.6, 0.12, 0.025, t - 0.03, iron, 6)


# ----------------------------------------------------------------------------- roofs and misc solids
def hip_roof(b, x0, x1, y0, y1, ze, rise, ov, mat, fascia=None, soffit=None):
    """Hipped roof over the rectangle, eave at ze, overhang ov. Ridge along the long side."""
    xl, xr, yf, yb = x0 - ov, x1 + ov, y0 - ov, y1 + ov
    W, D = xr - xl, yb - yf
    short = min(W, D)
    ridge_half = max(0.0, (max(W, D) - short)) / 2
    zr = ze + rise
    cx, cy = (xl + xr) / 2, (yf + yb) / 2
    if W >= D:
        R0, R1 = (cx - ridge_half, cy, zr), (cx + ridge_half, cy, zr)
    else:
        R0, R1 = (cx, cy - ridge_half, zr), (cx, cy + ridge_half, zr)
    c = [(xl, yf, ze), (xr, yf, ze), (xr, yb, ze), (xl, yb, ze)]
    R0, R1 = Vector(R0), Vector(R1)
    if W >= D:
        slopes = [([c[0], c[1], R1, R0]), ([c[1], c[2], R1]), ([c[2], c[3], R0, R1]), ([c[3], c[0], R0])]
    else:
        slopes = [([c[0], c[1], R1, R0]), ([c[1], c[2], R1]), ([c[2], c[3], R1, R0]), ([c[3], c[0], R0])]
        slopes = [[c[0], c[1], R0], [c[1], c[2], R1, R0], [c[2], c[3], R1], [c[3], c[0], R0, R1]]
    for poly in slopes:
        pts = [Vector(p) for p in poly]
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        if n.z < 0:
            n = -n
        b.poly(pts, n, mat)
    if soffit:
        b.poly([(xl, yf, ze), (xr, yf, ze), (xr, yb, ze), (xl, yb, ze)], (0, 0, -1), soffit)
    if fascia:
        for (a, c_) in ((c[0], c[1]), (c[1], c[2]), (c[2], c[3]), (c[3], c[0])):
            d = Vector(c_) - Vector(a)
            nrm = Vector((d.y, -d.x, 0)).normalized()
            b.poly([Vector(a) + Vector((0, 0, -0.18)), Vector(c_) + Vector((0, 0, -0.18)), c_, a], nrm, fascia)


def gable_roof_x(b, x0, x1, y0, y1, ze, rise, ovf, ovb, ovs, mat, wall):
    """Gable roof, ridge along X, gable ends toward +-X. Front eave overhang ovf (-Y), back ovb, sides ovs."""
    yf, yb = y0 - ovf, y1 + ovb
    ym = 0.5 * (y0 + y1)
    zr = ze + rise * ((ym - yf) / (ym - y0)) if ym > y0 else ze + rise
    xl, xr = x0 - ovs, x1 + ovs
    rise_f = rise * (ym - yf) / (ym - y0)
    b.poly([(xl, yf, ze - rise_f * 0.0), (xr, yf, ze), (xr, ym, ze + rise_f), (xl, ym, ze + rise_f)], (0, -rise_f, ym - yf), mat)
    rise_b = rise_f * (yb - ym) / (ym - yf)
    b.poly([(xr, yb, ze), (xl, yb, ze), (xl, ym, ze + rise_f), (xr, ym, ze + rise_f)], (0, rise_b, yb - ym), mat)
    # gable walls (triangles) at x0 and x1
    b.poly([(x0, y0, ze), (x0, y1, ze), (x0, ym, ze + rise)], (-1, 0, 0), wall)
    b.poly([(x1, y0, ze), (x1, y1, ze), (x1, ym, ze + rise)], (1, 0, 0), wall)
    return ze + rise_f


def chimney(b, x, y, z, h, mat, cap="M_Concrete_Smooth", w=0.7):
    b.box((x - w / 2, y - w / 2 * 0.8, z), (x + w / 2, y + w / 2 * 0.8, z + h), mat)
    b.box((x - w / 2 - 0.08, y - w / 2 * 0.8 - 0.08, z + h), (x + w / 2 + 0.08, y + w / 2 * 0.8 + 0.08, z + h + 0.12), cap)


def dome(b, cx, cy, z0, r, mat, seg=8, rings=3, squash=1.0):
    pts = []
    for j in range(rings + 1):
        ph = (math.pi / 2) * j / rings
        pts.append([Vector((cx + r * math.cos(ph) * math.cos(2 * math.pi * i / seg),
                            cy + r * math.cos(ph) * math.sin(2 * math.pi * i / seg),
                            z0 + r * squash * math.sin(ph))) for i in range(seg)])
    for j in range(rings):
        for i in range(seg):
            i2 = (i + 1) % seg
            quad = [pts[j][i], pts[j][i2], pts[j + 1][i2], pts[j + 1][i]]
            c = sum(quad, Vector((0, 0, 0))) / 4
            nrm = Vector((c.x - cx, c.y - cy, (c.z - z0) * 0.6))
            if j + 1 == rings:
                quad = [pts[j][i], pts[j][i2], pts[j + 1][0]]
            b.poly(quad, nrm, mat)


def pyramid(b, cx, cy, z0, hw, hd, h, mat, ov=0.0):
    c = [(cx - hw - ov, cy - hd - ov, z0), (cx + hw + ov, cy - hd - ov, z0), (cx + hw + ov, cy + hd + ov, z0), (cx - hw - ov, cy + hd + ov, z0)]
    ap = Vector((cx, cy, z0 + h))
    for k in range(4):
        a, c2 = Vector(c[k]), Vector(c[(k + 1) % 4])
        n = (c2 - a).cross(ap - a)
        b.poly([a, c2, ap], n if n.z >= 0 else -n, mat)
    b.poly([c[0], c[1], c[2], c[3]], (0, 0, -1), mat)


def drum(b, cx, cy, z0, r, h, n, mat, uvs=True):
    """n-sided prism, side faces only plus a top cap; returns ring top points."""
    ring0 = [Vector((cx + r * math.cos(2 * math.pi * (k + 0.5) / n), cy + r * math.sin(2 * math.pi * (k + 0.5) / n), z0)) for k in range(n)]
    for k in range(n):
        k1 = (k + 1) % n
        a = 2 * math.pi * (k + 1.0) / n
        mid = (ring0[k] + ring0[k1]) / 2
        nrm = Vector((mid.x - cx, mid.y - cy, 0))
        b.poly([ring0[k], ring0[k1], ring0[k1] + Vector((0, 0, h)), ring0[k] + Vector((0, 0, h))], nrm, mat)
    b.poly([p + Vector((0, 0, h)) for p in ring0], (0, 0, 1), mat)
    return ring0


def extrude_poly(b, f, uvpts, t0, t1, mat, skip_back=True):
    """Convex polygon given as (u, v) pairs, extruded between depths t0 (front) and t1 (back)."""
    ta, tb = min(t0, t1), max(t0, t1)
    fpoly(b, f, [f.P(u, v, ta) for u, v in uvpts], f.N, mat)
    n = len(uvpts)
    for k in range(n):
        (ua, va), (uc, vc) = uvpts[k], uvpts[(k + 1) % n]
        du, dv = uc - ua, vc - va
        if abs(du) < 1e-6 and va == 0.0 and vc == 0.0:
            continue
        nrm = f.A * dv - Z * du if False else (f.A * (-dv) + Z * du)
        nrm = -nrm if True else nrm
        # outward normal of an edge walking CCW seen from the front: rotate (du, dv) by -90
        nrm = f.A * dv + Z * (-du)
        if va == vc == min(v for _, v in uvpts):
            continue
        fpoly(b, f, [f.P(ua, va, ta), f.P(uc, vc, ta), f.P(uc, vc, tb), f.P(ua, va, tb)], nrm, mat)
