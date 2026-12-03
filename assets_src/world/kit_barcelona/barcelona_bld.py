"""Barcelona kit: Eixample blocks and chamfer (xamfra) corner buildings.

Blender metres, Z up, front facade faces -Y. A building is a CCW polygon of wall runs (bb.Face, any direction), each run
is either `styled` (shops, entresol, balconies, tribuna, cornice) or `plain` (party walls, back). lod 0 is the full model,
lod 1 is overlay quads (no holes, no reveals), lod 2 is built by lod2_hull().
"""
import math

from mathutils import Vector

import barcelona_detail as dt
import build_buildings as bb

Z = Vector((0.0, 0.0, 1.0))
GE, ENT, FH = 4.5, 2.9, 3.3          # ground (shop) floor, entresol, upper floor heights
ZF0 = GE + ENT                       # first main floor level (7.4)
K2 = 0.70710678


def lit_tile(rng, p=0.35):
    t = bb.pick_tile(rng, p)
    return t, bb.tile_uv(t)


def walls_of(pts, H):
    """CCW polygon points (Vector xy, z 0) -> list of bb.Face with outward normals."""
    faces = []
    n = len(pts)
    for i in range(n):
        p, q = pts[i], pts[(i + 1) % n]
        d = q - p
        A = d.normalized()
        N = Vector((A.y, -A.x, 0.0))
        faces.append(bb.Face(p, A, N, d.length, H))
    return faces


# ----------------------------------------------------------------------------- tribuna (projecting enclosed bay)
def tribuna(b, f, ua, ub, proj, S, rng, lod, nf, d=True):
    """Enclosed glazed bay over the main floors between u = ua and ub (plan: trapezoid, splayed 45 deg sides)."""
    trim, wall = S["trim"], S["wall"]
    plan = [(ua, 0.0), (ua + proj, proj), (ub - proj, proj), (ub, 0.0)]

    def P(pt, v):
        return f.P(pt[0], v, -pt[1])

    zb = ZF0 - 0.25
    zt = ZF0 + nf * FH - 0.1
    nrm = [(-f.A * K2 + f.N * K2), f.N, (f.A * K2 + f.N * K2)]
    b.poly([P(plan[0], zb), P(plan[3], zb), P(plan[2], zb), P(plan[1], zb)], -Z, trim)
    for k in range(3):
        a, c = plan[k], plan[k + 1]
        for i in range(nf):
            z0 = ZF0 + i * FH
            # apron (stone), glass, head band (stone), belt line
            b.poly([P(a, z0 - 0.2), P(c, z0 - 0.2), P(c, z0 + 0.65), P(a, z0 + 0.65)], nrm[k], trim)
            b.poly([P(a, z0 + 2.75), P(c, z0 + 2.75), P(c, z0 + FH - 0.2), P(a, z0 + FH - 0.2)], nrm[k], trim)
            seg_w = math.hypot(c[0] - a[0], c[1] - a[1])
            panes = max(1, int(round(seg_w / 1.5))) if d else 1
            for q in range(panes):
                t0, t1 = q / panes, (q + 1) / panes
                qa = (a[0] + (c[0] - a[0]) * t0, a[1] + (c[1] - a[1]) * t0)
                qc = (a[0] + (c[0] - a[0]) * t1, a[1] + (c[1] - a[1]) * t1)
                m = 0.0 if panes == 1 else (0.04 if q == 0 else 0.04)
                t, uv = lit_tile(rng)
                b.win_total += 1
                if t >= 16:
                    b.win_lit += 1
                gl = [P(qa, z0 + 0.65), P(qc, z0 + 0.65), P(qc, z0 + 2.75), P(qa, z0 + 2.75)]
                b.poly([g + nrm[k] * 0.02 for g in gl], nrm[k], "M_WindowAtlas", uv)
            if d:
                b.poly([P(a, z0 + 0.65) + nrm[k] * 0.045, P(c, z0 + 0.65) + nrm[k] * 0.045,
                        P(c, z0 + 0.72) + nrm[k] * 0.045, P(a, z0 + 0.72) + nrm[k] * 0.045], nrm[k], S["frame"])
        if d:   # belt cornice at the floor lines, proud of the panels
            for i in range(nf + 1):
                z0 = ZF0 + i * FH
                off = nrm[k] * 0.09
                b.poly([P(a, z0 - 0.26) + off, P(c, z0 - 0.26) + off, P(c, z0 - 0.04) + off, P(a, z0 - 0.04) + off], nrm[k], trim)
    # corner posts at the two front vertices
    for pt in plan[1:3]:
        w = f.P(pt[0], 0, -pt[1])
        b.prism(w.x, w.y, zb, 0.14, zt - zb + 0.1, 4, trim)
    # cap: stone cornice ring and a zinc roof
    e = 0.14
    cap = [P((plan[0][0] - e, plan[0][1]), zt + 0.3), P((plan[1][0] - e * 0.4, plan[1][1] + e), zt + 0.3),
           P((plan[2][0] + e * 0.4, plan[2][1] + e), zt + 0.3), P((plan[3][0] + e, plan[3][1]), zt + 0.3)]
    for k in range(3):
        a, c = plan[k], plan[k + 1]
        off = nrm[k] * 0.16
        b.poly([P(a, zt) + off, P(c, zt) + off, P(c, zt + 0.3) + off, P(a, zt + 0.3) + off], nrm[k], trim)
        b.poly([P(a, zt) + off, P(c, zt) + off, P(c, zt) , P(a, zt)], -Z, trim)
    b.poly(cap, Z, S.get("tribuna_roof", "M_Zinc_Roof"))
    if d:
        ap = (0.5 * (plan[1][0] + plan[2][0]), plan[1][1] * 0.6)
        for k in range(3):
            a, c = plan[k], plan[k + 1]
            ca = ((a[0] + ap[0]) / 2, (a[1] + ap[1]) / 2)
        # little crest above the front, reads against the sky
        sbox_front = (plan[1][0], plan[2][0])
        dt.sbox(b, f, sbox_front[0], sbox_front[1], zt + 0.3, zt + 0.55, -(proj + 0.14), -(proj - 0.14), trim, ("wall", "bot"))


# ----------------------------------------------------------------------------- styled facade run
def styled_run(b, f, S, rng, lod, anchors, ctr, portal=None, trib=None, long_balc=False, shops=True):
    """Ground shops (+ portal), entresol, main floors with French windows and iron balconies, string courses.
    trib: (k0, k1) bay range taken by the tribuna. Returns nothing; anchors are appended as (name, pos, normal)."""
    d = lod == 0
    W = f.W
    nf = S["nf"]
    wall, base, trim, iron = S["wall"], S["base"], S["trim"], S["iron"]
    nb = max(2, int(round(W / S.get("bw", 3.4))))
    bw = W / nb
    ops = []
    r_shop = 0.5 if d else 0.05
    qoff = rng.randrange(4)
    tb = set(range(trib[0], trib[1] + 1)) if trib else set()
    # ---- openings
    for k in range(nb):
        uc = (k + 0.5) * bw
        if k == portal:
            ops.append(dict(kind="door", u0=uc - 1.05, u1=uc + 1.05, v0=0.0, v1=3.45, r=0.45 if d else 0.05,
                            glass="M_Wood_Dark", wall=base, frame="M_Wood_Dark", iron=iron))
        else:
            ops.append(dict(kind="shop", u0=k * bw + 0.5, u1=(k + 1) * bw - 0.5, v0=0.45, v1=3.5, r=r_shop,
                            glass="M_ShopGlass", wall=base, q=bb.shop_quad(qoff + k), frame="M_Frame"))
        # entresol
        t, uv = lit_tile(rng)
        ops.append(dict(kind="win", u0=uc - 0.55, u1=uc + 0.55, v0=5.25, v1=6.65, r=0.2 if d else 0.05, wall=wall, tile=t, uv=uv,
                        frame=S["frame"], mullion=False))
    floors = []
    for i in range(nf):
        z0 = ZF0 + i * FH
        ped = i in S.get("ped", [])
        v0, v1 = z0 + 0.12, z0 + (2.55 if ped else 2.7)
        for k in range(nb):
            if k in tb:
                continue
            uc = (k + 0.5) * bw
            t, uv = lit_tile(rng)
            ops.append(dict(kind="win", u0=uc - 0.58, u1=uc + 0.58, v0=v0, v1=v1, r=0.2 if d else 0.05, wall=wall, tile=t, uv=uv,
                            frame=S["frame"], ped=ped))
        floors.append((z0, v0, v1, ped))
    dt.decomp(b, f, ops, wall, base, GE + 0.0)
    for o in ops:
        if d:
            dt.emit_op(b, f, o)
        else:
            if o["kind"] == "win":
                b.win_total += 1
                if o["tile"] >= 16:
                    b.win_lit += 1
                dt.glass(b, f, o["u0"], o["u1"], o["v0"], o["v1"], 0.05, "M_WindowAtlas", o["uv"])
            elif o["kind"] == "shop":
                dt.glass(b, f, o["u0"], o["u1"], o["v0"], o["v1"], 0.05, "M_ShopGlass")
            else:
                dt.glass(b, f, o["u0"], o["u1"], o["v0"], o["v1"], 0.05, o["glass"])
    if not d:
        if trib:                                   # LOD1 tribuna: one proud block with a glass quad per floor
            ua, ub = trib[0] * bw + 0.25 + 0.95, (trib[1] + 1) * bw - 0.25 - 0.95
            pr = S.get("trib_proj", 0.95)
            dt.sbox(b, f, ua - 0.95, ub + 0.95, ZF0 - 0.25, ZF0 + nf * FH - 0.1, -pr, 0.0, S["wall"], ("wall", "bot"))
            for i in range(nf):
                t_, uv_ = lit_tile(rng)
                b.win_total += 1
                dt.glass(b, f, ua, ub, ZF0 + i * FH + 0.65, ZF0 + i * FH + 2.75, -pr - 0.02, "M_WindowAtlas", uv_)
        return _lod1_bands(b, f, S, nb, bw, anchors, ctr, floors, tb, long_balc, nf)
    # ---- ground floor: rustication on the piers, portal frame, fascia and sign anchors, cornisa
    segs = []
    cur = 0.0
    for o in sorted([o for o in ops if o["v0"] < 1.0], key=lambda o: o["u0"]):
        if o["u0"] > cur + 0.05:
            segs.append((cur, o["u0"]))
        cur = o["u1"]
    if cur < W - 0.05:
        segs.append((cur, W))
    for (ua, ub) in segs:
        for kk in range(1, 5):
            v = kk * 0.85
            dt.sbox(b, f, ua, ub, v, v + 0.08, -S.get("rust", 0.03), 0.0, base, ("wall", "left", "right"))
    for k in range(nb):
        uc = (k + 0.5) * bw
        if k == portal:
            dt.casing(b, f, uc - 1.05, uc + 1.05, 0.0, 3.45, trim, ped=True, proud=0.16)
            t, uv = lit_tile(rng)
            b.win_total += 1
            continue
        ua, ub = k * bw + 0.3, (k + 1) * bw - 0.3
        dt.sbox(b, f, ua, ub, 3.62, 4.38, -0.1, 0.0, "M_SignBand", ("wall", "bot"))
        dt.sbox(b, f, ua - 0.04, ub + 0.04, 3.55, 3.62, -0.14, 0.0, trim, ("wall", "left", "right"))
        dt.sbox(b, f, ua - 0.04, ub + 0.04, 4.38, 4.44, -0.14, 0.0, trim, ("wall", "left", "right"))
        ctr[0] += 1
        anchors.append(("anchor_sign_%02d" % ctr[0], f.P(0.5 * (ua + ub), 4.0, -0.1), f.N))
    dt.sbox(b, f, -0.05, W + 0.05, GE, GE + 0.25, -0.34, 0.0, trim, ("wall",))            # cornisa over the shopfronts
    dt.sbox(b, f, -0.05, W + 0.05, GE - 0.16, GE, -0.2, 0.0, trim, ("wall", "top"))
    # entresol surrounds with a Juliet rail
    for o in ops:
        if o["kind"] == "win" and o["v0"] == 5.25:
            dt.casing(b, f, o["u0"], o["u1"], o["v0"], o["v1"], trim, proud=0.08)
            dt.iron_rail(b, f, o["u0"] - 0.1, o["u1"] + 0.1, o["v0"] - 0.1, iron, spacing=0.34, h=0.85, t=-0.2)
    # ---- main floors
    for i, (z0, v0, v1, ped) in enumerate(floors):
        dt.sbox(b, f, 0.0, W, z0 - 0.22, z0 - 0.06, -0.07, 0.0, trim, ("wall",))   # string course
        proj = 0.75 if i == 0 else 0.55
        if long_balc and i == 0:
            ks = [k for k in range(nb) if k not in tb]
            ua, ub = ks[0] * bw + 0.25, (ks[-1] + 1) * bw - 0.25
            dt.balcony(b, f, ua, ub, v0, proj, trim, iron, ornate=True, side_bars=True)
        for k in range(nb):
            if k in tb:
                continue
            uc = (k + 0.5) * bw
            dt.casing(b, f, uc - 0.58, uc + 0.58, v0, v1, trim, ped=ped)
            if not (long_balc and i == 0):
                dt.balcony(b, f, uc - 0.9, uc + 0.9, v0, proj, trim, iron, ornate=(i % 2 == 0))
    for k in (0, nb):                                                                              # corner pilasters
        pass
    dt.sbox(b, f, 0.0, 0.42, 0.0, f.H, -0.07, 0.0, trim, ("wall", "bot"))
    dt.sbox(b, f, W - 0.42, W, 0.0, f.H, -0.07, 0.0, trim, ("wall", "bot"))
    if trib:
        pr = S.get("trib_proj", 0.95)
        tribuna(b, f, trib[0] * bw + 0.25, (trib[1] + 1) * bw - 0.25, pr, S, rng, lod, nf, d)


def _lod1_bands(b, f, S, nb, bw, anchors, ctr, floors, tb, long_balc, nf):
    trim, iron = S["trim"], S["iron"]
    W = f.W
    dt.sbox(b, f, 0.0, W, GE, GE + 0.25, -0.3, 0.0, trim, ("wall", "left", "right", "bot"))
    for i, (z0, v0, v1, ped) in enumerate(floors):
        proj = 0.75 if i == 0 else 0.55
        dt.sbox(b, f, 0.0, W, v0 - 0.14, v0, -proj, 0.0, trim, ("wall", "left", "right", "bot"))
        dt.sbox(b, f, 0.0, W, v0, v0 + 1.0, -proj, -proj + 0.04, iron, ("wall", "left", "right", "top", "bot"))
    for k in range(nb):
        if k == S.get("_portal"):
            continue
        uc = (k + 0.5) * bw
        ctr[0] += 0
    if S.get("tribuna_l1"):
        pass


# ----------------------------------------------------------------------------- plain runs (party walls, back)
def plain_run(b, f, S, rng, lod, cols=None, rows=True, nfloors=None):
    d = lod == 0
    wall, base = S["wall"], S["base"]
    nf = S["nf"]
    cols = cols or max(2, int(round(f.W / 3.6)))
    cw = f.W / cols
    ops = []
    for k in range(cols):
        uc = (k + 0.5) * cw
        if cw < 2.2:
            continue
        rows_v = [(1.3, 2.7)] + [(5.2, 6.6)] + [(ZF0 + i * FH + 0.4, ZF0 + i * FH + 2.5) for i in range(nf)]
        for (v0, v1) in rows_v:
            t, uv = lit_tile(rng, 0.3)
            ops.append(dict(kind="win", u0=uc - 0.5, u1=uc + 0.5, v0=v0, v1=v1, r=0.14 if d else 0.04, wall=wall, tile=t, uv=uv,
                            frame=S["frame"] if d else None))
    dt.decomp(b, f, ops, wall, base, GE)
    for o in ops:
        if d:
            dt.emit_op(b, f, o)
            dt.sbox(b, f, o["u0"] - 0.08, o["u1"] + 0.08, o["v0"] - 0.1, o["v0"] - 0.02, -0.06, 0.0, S["trim"], ("wall", "left", "right", "bot"))
        else:
            b.win_total += 1
            if o["tile"] >= 16:
                b.win_lit += 1
            dt.glass(b, f, o["u0"], o["u1"], o["v0"], o["v1"], 0.04, "M_WindowAtlas", o["uv"])


def cornice_run(b, f, S, ext0, ext1, consoles, lod, bw=None, nb=None):
    """Cornice at the top of a wall run (consoles on styled runs). Extended by ext at the ends so corners close."""
    H1 = f.H
    trim = S["trim"]
    W = f.W
    if lod == 0:
        if consoles:
            for k in range(nb + 1):
                u = k * bw
                dt.sbox(b, f, max(-0.0, u - 0.14), min(W, u + 0.14), H1 - 0.62, H1, -0.5, 0.0, trim, ("wall",))
        if S.get("frieze"):
            dt.sbox(b, f, 0.0, W, H1 - 1.2, H1 - 0.7, -0.04, 0.0, "M_Trencadis", ("wall", "left", "right", "top", "bot"))
        dt.sbox(b, f, -ext0, W + ext1, H1, H1 + 0.28, -0.8, 0.0, trim, ("wall",))
        dt.sbox(b, f, -ext0 + 0.1, W + ext1 - 0.1, H1 + 0.28, H1 + 0.45, -0.62, 0.0, trim, ("wall",))
    else:
        dt.sbox(b, f, -ext0, W + ext1, H1, H1 + 0.45, -0.75, 0.0, trim, ("wall", "left", "right"))


# ----------------------------------------------------------------------------- crowns
def deck(b, pts, z, mat="M_Roof_Bitumen"):
    b.poly([Vector((p.x, p.y, z)) for p in pts], Z, mat)


def front_crown(b, f, S, rng, lod, bw, nb, zdeck):
    """Balustrade or wavy parapet or pediment on the front cornice."""
    W = f.W
    top = S.get("crown", "balustrade")
    trim = S["trim"]
    if lod == 1:
        dt.sbox(b, f, -0.2, W + 0.2, zdeck, zdeck + 0.9, -0.5, -0.3, trim, ("wall", "bot"))
        return
    if top == "balustrade":
        dt.terrace_rail(b, f, -0.15, W + 0.15, zdeck, trim, trim, spacing=0.56, h=0.95, t=-0.42)
    elif top == "wavy":
        n = 8 * nb
        t0, t1 = -0.5, -0.28
        zb = zdeck
        prev = None
        for i in range(n + 1):
            u = -0.15 + i * (W + 0.3) / n
            hump = abs(math.sin(math.pi * (u / bw))) ** 0.6
            h = 0.7 + 1.0 * hump
            if prev is not None:
                (u_a, h_a) = prev
                dt.fpoly(b, f, [f.P(u_a, zb, t0), f.P(u, zb, t0), f.P(u, zb + h, t0), f.P(u_a, zb + h_a, t0)], f.N, S["wall"])
                dt.fpoly(b, f, [f.P(u_a, zb + h_a, t0), f.P(u, zb + h, t0), f.P(u, zb + h, t1), f.P(u_a, zb + h_a, t1)], Z, trim)
            prev = (u, h)
        dt.sbox(b, f, -0.15, W + 0.15, zb, zb + 0.4, -0.54, -0.3, "M_Trencadis", ("wall", "left", "right", "top", "bot"))
    elif top == "pediment":
        dt.terrace_rail(b, f, -0.15, W + 0.15, zdeck, trim, trim, spacing=0.9, h=0.8, t=-0.42, w=0.2)
        uc = W / 2
        pw = 5.0
        pts = [(uc - pw / 2, zdeck), (uc + pw / 2, zdeck), (uc + pw / 2, zdeck + 1.5), (uc, zdeck + 3.1), (uc - pw / 2, zdeck + 1.5)]
        dt.extrude_poly(b, f, pts, -0.5, -0.05, S["wall"])
        dt.sbox(b, f, uc - pw / 2 - 0.15, uc + pw / 2 + 0.15, zdeck + 1.5, zdeck + 1.62, -0.62, -0.02, trim, ("wall",))
        dt.ring(b, f, uc, zdeck + 1.45, 0.45, 0.1, -0.56, trim, 10)
        b.poly([f.P(uc - 0.4, zdeck + 1.1, -0.53), f.P(uc + 0.4, zdeck + 1.1, -0.53), f.P(uc + 0.4, zdeck + 1.8, -0.53), f.P(uc - 0.4, zdeck + 1.8, -0.53)], f.N, "M_Frame")


def solid_parapet(b, f, S, ext0, ext1, zdeck, t=-0.3):
    dt.sbox(b, f, -ext0, f.W + ext1, zdeck, zdeck + 0.8, t - 0.15, t + 0.15, S["trim"], ("bot",))


def roof_clutter(b, W, D, z, y0, rng, tank=True):
    for _ in range(rng.randint(2, 4)):
        cx = rng.uniform(-W / 2 + 2.0, W / 2 - 2.0)
        cy = rng.uniform(y0 + 2.0, D - 2.0)
        dt.chimney(b, cx, cy, z, rng.uniform(0.9, 1.7), "M_Plaster_Cream")
    if tank:
        b.prism(W / 2 - 2.5, D - 3.0, z, 1.0, 1.6, 8, "M_Metal_Grey")
    b.box((-W / 2 + 1.5, D - 4.5, z), (-W / 2 + 3.7, D - 3.0, z + 2.4), "M_Plaster_Cream", top="M_Roof_Bitumen")   # stair head


# ----------------------------------------------------------------------------- Eixample block
def build_eixample(sp, lod, rng):
    S = sp["S"]
    b = bb.Builder()
    W, D, nf = sp["W"], sp["D"], S["nf"]
    H1 = ZF0 + nf * FH
    pts = [Vector((-W / 2, 0, 0)), Vector((W / 2, 0, 0)), Vector((W / 2, D, 0)), Vector((-W / 2, D, 0))]
    front, right, back, left = walls_of(pts, H1)
    anchors, ctr = [], [0]
    nb = max(2, int(round(W / S.get("bw", 3.4))))
    bw = W / nb
    tr = S.get("tribuna")
    trib = None
    if tr:
        trib = (nb - 2, nb - 1) if tr == "r" else (0, 1)
    styled_run(b, front, S, rng, lod, anchors, ctr, portal=S["portal"] if S["portal"] >= 0 else None, trib=trib,
               long_balc=S.get("long_balc", False))
    for f in (right, left):
        plain_run(b, f, S, rng, lod, cols=max(2, int(round(D / 3.8))))
    plain_run(b, back, S, rng, lod, cols=max(3, int(round(W / 3.4))))
    ext = 0.8
    cornice_run(b, front, S, ext, ext, True, lod, bw, nb)
    cornice_run(b, right, S, 0.0, 0.0, False, lod)
    cornice_run(b, left, S, 0.0, 0.0, False, lod)
    cornice_run(b, back, S, 0.0, 0.0, False, lod)
    zdeck = H1 + 0.45
    deck(b, pts, zdeck)
    front_crown(b, front, S, rng, lod, bw, nb, zdeck)
    for f in (right, left, back):
        solid_parapet(b, f, S, 0.0, 0.0, zdeck, -0.3)
    top_z = zdeck
    if S.get("attic"):
        sb, ah = 1.9, 2.8
        a_pts = [Vector((-W / 2, sb, 0)), Vector((W / 2, sb, 0)), Vector((W / 2, D - 0.8, 0)), Vector((-W / 2, D - 0.8, 0))]
        afs = walls_of([Vector((p.x, p.y, zdeck)) for p in a_pts], ah)
        aS = dict(S, nf=0)
        for k, af in enumerate(afs):
            ops = []
            if k in (0, 2) and True:
                nba = max(3, int(round(af.W / 3.4)))
                aw = af.W / nba
                for j in range(nba):
                    uc = (j + 0.5) * aw
                    t, uv = lit_tile(rng)
                    ops.append(dict(kind="win", u0=uc - 0.55, u1=uc + 0.55, v0=0.1, v1=2.35, r=0.2 if lod == 0 else 0.05, wall=S["wall"], tile=t, uv=uv,
                                    frame=S["frame"] if lod == 0 else None, mullion=True))
            dt.decomp(b, af, ops, S["wall"], S["wall"], 0.0)
            for o in ops:
                if lod == 0:
                    dt.emit_op(b, af, o)
                    dt.casing(b, af, o["u0"], o["u1"], o["v0"], o["v1"], S["trim"], proud=0.08)
                else:
                    b.win_total += 1
                    dt.glass(b, af, o["u0"], o["u1"], o["v0"], o["v1"], 0.04, "M_WindowAtlas", o["uv"])
            dt.sbox(b, af, -0.3 if k == 0 else 0.0, af.W + (0.3 if k == 0 else 0.0), ah, ah + 0.3, -0.5, 0.0, S["trim"], ("wall",))
        b.poly([Vector((p.x, p.y, zdeck + ah + 0.3)) for p in a_pts], Z, "M_Roof_Bitumen")
        top_z = zdeck + ah + 0.3
        if lod == 0:
            dt.iron_rail(b, front, 0.6, W - 0.6, zdeck, S["iron"], spacing=0.45, h=0.0 + 0.9, t=-(sb - 0.2)) if False else None
        if lod == 0:
            roof_clutter(b, W, D, top_z, sb + 1.5, rng)
    elif lod == 0:
        roof_clutter(b, W, D, zdeck, 1.5, rng, tank=False)
    b.anchors = [(n, p, nrm) for (n, p, nrm) in anchors]
    return b


# ----------------------------------------------------------------------------- chamfer corner (xamfra)
def xamfra_pts(Wc, Lw, Dw):
    a = Lw * K2
    P0 = Vector((-(Wc / 2 + a), a, 0))
    P1 = Vector((-Wc / 2, 0, 0))
    P2 = Vector((Wc / 2, 0, 0))
    P3 = Vector((Wc / 2 + a, a, 0))
    P4 = P3 + Vector((-K2, K2, 0)) * Dw
    P5 = P0 + Vector((K2, K2, 0)) * Dw
    return [P0, P1, P2, P3, P4, P5]


def build_xamfra(sp, lod, rng):
    S = sp["S"]
    b = bb.Builder()
    nf = S["nf"]
    H1 = ZF0 + nf * FH
    pts = xamfra_pts(sp["Wc"], sp["Lw"], sp["Dw"])
    fcs = walls_of(pts, H1)          # 0 left wing, 1 chamfer, 2 right wing, 3 party R, 4 back, 5 party L
    anchors, ctr = [], [0]
    nbc = max(3, int(round(sp["Wc"] / S.get("bw", 3.4))))
    trib = None
    if S.get("tribuna") == "c":
        trib = (nbc // 2 - 1, nbc // 2) if nbc % 2 == 0 else (nbc // 2 - 1, nbc // 2 + 1)
    # wings first so the numbering of sign anchors follows left wing, chamfer, right wing
    styled_run(b, fcs[0], S, rng, lod, anchors, ctr, portal=None, long_balc=False)
    styled_run(b, fcs[1], S, rng, lod, anchors, ctr, portal=S.get("portal"), trib=trib, long_balc=S.get("long_balc", False))
    styled_run(b, fcs[2], S, rng, lod, anchors, ctr, portal=None, long_balc=False)
    for k in (3, 5):
        plain_run(b, fcs[k], S, rng, lod, cols=max(2, int(round(fcs[k].W / 3.8))))
    plain_run(b, fcs[4], S, rng, lod, cols=max(2, int(round(fcs[4].W / 3.4))))
    e_mitre = 0.45
    for k, f in enumerate(fcs):
        styled = k in (0, 1, 2)
        nb_ = max(2, int(round(f.W / S.get("bw", 3.4))))
        e0 = e_mitre if k in (1, 2, 0, 5) else 0.0
        cornice_run(b, f, S, 0.35 if k in (0, 1, 2) else 0.0, 0.35 if k in (0, 1, 2) else 0.0, styled, lod, f.W / nb_, nb_)
    zdeck = H1 + 0.45
    deck(b, pts, zdeck)
    for k in (0, 1, 2):
        f = fcs[k]
        nb_ = max(2, int(round(f.W / S.get("bw", 3.4))))
        front_crown(b, f, dict(S, crown="balustrade"), rng, lod, f.W / nb_, nb_, zdeck)
    for k in (3, 4, 5):
        solid_parapet(b, fcs[k], S, 0.0, 0.0, zdeck, -0.3)
    # corner crown: octagonal drum with a dome (the xamfra "torreta")
    cy = 4.4
    r = 2.7
    if lod == 0:
        ring0 = dt.drum(b, 0.0, cy, zdeck, r, 3.0, 8, S["wall"])
        for kk in range(8):
            a0, a1 = ring0[kk], ring0[(kk + 1) % 8]
            mid = (a0 + a1) / 2
            nrm = Vector((mid.x, mid.y - cy, 0)).normalized()
            t, uv = lit_tile(rng, 0.2)
            cu = mid + nrm * 0.03
            tang = (a1 - a0).normalized()
            gl = [cu - tang * 0.55 + Vector((0, 0, 0.55)), cu + tang * 0.55 + Vector((0, 0, 0.55)), cu + tang * 0.55 + Vector((0, 0, 2.3)), cu - tang * 0.55 + Vector((0, 0, 2.3))]
            b.poly(gl, nrm, "M_WindowAtlas", uv)
            fr = [cu - tang * 0.62 + Vector((0, 0, 0.5)), cu + tang * 0.62 + Vector((0, 0, 0.5)), cu + tang * 0.62 + Vector((0, 0, 2.38)), cu - tang * 0.62 + Vector((0, 0, 2.38))]
            b.poly([g + nrm * 0.015 for g in fr], nrm, S["trim"])
        b.prism(0.0, cy, zdeck + 3.0, r + 0.35, 0.3, 8, S["trim"])
        dt.dome(b, 0.0, cy, zdeck + 3.3, r + 0.2, S.get("dome", "M_Zinc_Roof"), seg=8, rings=3, squash=1.1)
        b.prism(0.0, cy, zdeck + 3.3 + (r + 0.2) * 1.1 - 0.1, 0.16, 1.0, 6, S["iron"])
        b.prism(0.0, cy, zdeck + 3.3 + (r + 0.2) * 1.1 + 0.9, 0.3, 0.3, 6, S["trim"])
        roof_clutter(b, 20, sp["Dw"] * K2 + sp["Lw"] * K2, zdeck, 9.0, rng, tank=False) if False else None
    else:
        b.prism(0.0, cy, zdeck, r, 3.0, 8, S["wall"])
        dt.dome(b, 0.0, cy, zdeck + 3.0, r + 0.2, S.get("dome", "M_Zinc_Roof"), seg=8, rings=2, squash=1.1)
    b.anchors = [(n, p, nrm) for (n, p, nrm) in anchors]
    return b


# ----------------------------------------------------------------------------- LOD2 hull
def lod2_hull(pts, boxes_extra, H, W_total, nfl):
    """Closed hull: wall quads mapped to the impostor atlas quadrants by orientation, roof patch. pts CCW."""
    b = bb.Builder()
    mat = "M_ImpostorAtlas"
    e = 0.004
    quad = {"front": (0.0, 0.5, 0.5, 1.0), "back": (0.5, 1.0, 0.5, 1.0), "left": (0.0, 0.5, 0.0, 0.5), "right": (0.5, 1.0, 0.0, 0.5)}
    patch = [(0.006, 0.006), (0.02, 0.006), (0.02, 0.02), (0.006, 0.02)]

    def uvq(name, h):
        u0, u1, v0, v1 = quad[name]
        vt = v0 + (v1 - v0) * min(1.0, h)
        return [(u0 + e, v0 + e), (u1 - e, v0 + e), (u1 - e, vt - e), (u0 + e, vt - e)]

    def hull(poly, z0, z1, hn):
        n = len(poly)
        for i in range(n):
            p, q = poly[i], poly[(i + 1) % n]
            dvec = q - p
            if dvec.length < 0.3:
                continue
            nn = Vector((dvec.y, -dvec.x, 0)).normalized()
            if nn.y < -0.35:
                nm = "front"
            elif nn.y > 0.35:
                nm = "back"
            elif nn.x < 0:
                nm = "left"
            else:
                nm = "right"
            uv = uvq(nm, hn)
            if nm in ("front",):
                pass
            b.poly([Vector((p.x, p.y, z0)), Vector((q.x, q.y, z0)), Vector((q.x, q.y, z1)), Vector((p.x, p.y, z1))], nn, mat, uv)
        b.poly([Vector((p.x, p.y, z1)) for p in poly], Z, mat, [patch[i % 4] for i in range(n)])

    hull(pts, 0.0, H, 1.0)
    for (poly, z0, z1) in boxes_extra:
        hull(poly, z0, z1, 1.0)
    return b
