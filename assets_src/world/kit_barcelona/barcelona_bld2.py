"""Barcelona kit: white Mediterranean coastal houses and the seaside villa."""
import math

from mathutils import Vector

import barcelona_bld as B
import barcelona_detail as dt
import build_buildings as bb

Z = Vector((0.0, 0.0, 1.0))
lit_tile = B.lit_tile


# ----------------------------------------------------------------------------- small parts
def pot(b, f, u, v, rng, t=-0.22):
    """Terracotta pot with a foliage dome on a sill or on the pavement."""
    dt.sbox(b, f, u - 0.13, u + 0.13, v, v + 0.24, t - 0.13, t + 0.13, "M_Terracotta", ("bot",))
    c = f.P(u, v + 0.24, -t)
    dt.dome(b, c.x, c.y, c.z, 0.24, "M_Foliage", seg=6, rings=2, squash=0.8)


def shutters(b, f, o, mat, mode, d=True):
    """Louvre shutters beside a window: closed leaves flat on the wall (mode 0), one open leaf (1), both open (2)."""
    u0, u1, v0, v1 = o["u0"], o["u1"], o["v0"], o["v1"]
    w = 0.5 * (u1 - u0)
    if mode == 0:
        for (ua, ub) in ((u0 - 0.05 - w, u0 - 0.05), (u1 + 0.05, u1 + 0.05 + w)):
            dt.sbox(b, f, ua, ub, v0, v1, -0.05, 0.0, mat, ("wall", "left", "right", "top", "bot"))
            if d:
                for k in range(5):
                    vv = v0 + (v1 - v0) * (k + 0.5) / 5
                    dt.sbox(b, f, ua + 0.04, ub - 0.04, vv - 0.025, vv + 0.025, -0.085, -0.05, mat, ("wall", "left", "right", "bot"))
    else:
        for (ua, sgn) in ((u0 - 0.05, -1), (u1 + 0.05, 1)):
            if mode == 1 and sgn > 0:
                dt.sbox(b, f, u1 + 0.05, u1 + 0.05 + w, v0, v1, -0.05, 0.0, mat, ("wall", "left", "right", "top", "bot"))
                continue
            dt.sbox(b, f, ua - 0.015, ua + 0.015, v0, v1, -0.5, 0.0, mat, ("wall", "bot"))


# ----------------------------------------------------------------------------- white Mediterranean houses
def build_med(sp, lod, rng):
    S = sp["S"]
    b = bb.Builder()
    d = lod == 0
    W, D = sp["W"], sp["D"]
    gh, uh, nfl = S["gh"], S["uh"], S["nfl"]
    H = gh + (nfl - 1) * uh
    wall, trim, sh, iron = S["wall"], S["trim"], S["shut"], S["iron"]
    pts = [Vector((-W / 2, 0, 0)), Vector((W / 2, 0, 0)), Vector((W / 2, D, 0)), Vector((-W / 2, D, 0))]
    front, right, back, left = B.walls_of(pts, H)
    anchors = []
    # ---- front
    ops = []
    r_ = 0.28 if d else 0.05
    nb = S["bays"]
    bw = W / nb
    if S["ground"] == "arches":
        for k in range(nb):
            uc = (k + 0.5) * bw
            if k == S["door_bay"]:
                ops.append(dict(kind="arch", u0=uc - 0.7, u1=uc + 0.7, v0=0.0, vs=1.95, v1=1.95 + 0.7, r=r_, wall=wall,
                                glass="M_Paint_Shutter_Blue", grille=False, edge=None, uv=None, steps=True))
            else:
                ops.append(dict(kind="arch", u0=uc - 0.6, u1=uc + 0.6, v0=0.95, vs=2.0, v1=2.0 + 0.6, r=r_, wall=wall,
                                glass="M_Frame", grille=True, grille_v0=0.95, iron=iron, edge=None, uv=None))
    else:   # loggia: deep arches
        for k in range(nb):
            uc = (k + 0.5) * bw
            leaf = "M_Paint_Shutter_Blue" if k == S["door_bay"] else "M_Frame"
            ops.append(dict(kind="arch", u0=uc - 1.35, u1=uc + 1.35, v0=0.0, vs=2.15, v1=2.15 + 1.35, r=1.7 if d else 0.05, wall=wall,
                            glass=leaf, grille=False, edge=None, uv=None))
    for fl in range(1, nfl):
        vb = gh + (fl - 1) * uh
        for k in range(nb):
            uc = (k + 0.5) * bw
            t, uv = lit_tile(rng, 0.4)
            french = (fl == S.get("balc_floor") and k == S.get("balc_bay", nb // 2))
            ops.append(dict(kind="win", u0=uc - 0.5, u1=uc + 0.5, v0=vb + (0.15 if french else 0.7), v1=vb + 2.1, r=0.22 if d else 0.05,
                            wall=wall, tile=t, uv=uv, frame=sh if d else None, french=french, fl=fl))
    dt.decomp(b, front, ops, wall, wall, 0.0)
    for o in ops:
        if d:
            dt.emit_op(b, front, o)
        elif o["kind"] == "win":
            b.win_total += 1
            dt.glass(b, front, o["u0"], o["u1"], o["v0"], o["v1"], 0.05, "M_WindowAtlas", o["uv"])
        else:
            dt.glass(b, front, o["u0"], o["u1"], o["v0"], o["v0"] + (o["vs"] - o["v0"]) + 0.2, 0.05, o["glass"])
    if d:
        j = 0
        for o in ops:
            if o["kind"] == "win":
                dt.sbox(b, front, o["u0"] - 0.12, o["u1"] + 0.12, o["v0"] - 0.1, o["v0"] - 0.02, -0.1, 0.0, wall, ("wall", "left", "right", "bot"))
                if o["fl"] in S.get("shut_floors", [1, 2, 3]):
                    shutters(b, front, o, sh, (j % 3), True)
                    j += 1
                if o.get("french"):
                    dt.balcony(b, front, o["u0"] - 0.35, o["u1"] + 0.35, o["v0"], 0.6, wall, iron, ornate=True)
                elif S.get("sill_pots") and rng.random() < 0.5:
                    pot(b, front, 0.5 * (o["u0"] + o["u1"]), o["v0"], rng)
            elif o["kind"] == "arch" and o.get("steps"):
                uc = 0.5 * (o["u0"] + o["u1"])
                dt.sbox(b, front, uc - 1.0, uc + 1.0, 0.0, 0.14, -0.7, 0.0, "M_Stone_Grey", ("wall",))
                dt.sbox(b, front, uc - 0.85, uc + 0.85, 0.0, 0.28, -0.4, 0.0, "M_Stone_Grey", ("wall",))
                pot(b, front, uc - 1.2, 0.0, rng, t=-0.3)
                pot(b, front, uc + 1.2, 0.0, rng, t=-0.3)
        if S.get("dado"):
            dt.sbox(b, front, 0.0, W, 0.0, 0.5, -0.03, 0.0, S["dado"], ("wall", "left", "right", "bot"))
        if S["ground"] != "arches":
            # pier capitals on the loggia and a string course
            for k in range(nb + 1):
                u = k * bw
                dt.sbox(b, front, max(0, u - 0.4), min(W, u + 0.4), 2.9, 3.05, -0.12, 0.0, wall, ("wall",))
        dt.sbox(b, front, -0.05, W + 0.05, gh - 0.1, gh + 0.05, -0.1, 0.0, wall, ("wall",))
    for f in (right, left):
        _plain(b, f, S, rng, lod, 2)
    _plain(b, back, S, rng, lod, nb)
    ex = 0.0
    dop = [o for o in ops if o["kind"] == "arch"][S["door_bay"]]
    b.anchors = [("anchor_sign_01", front.P(0.5 * (dop["u0"] + dop["u1"]), dop["v1"] + 0.3, -0.05), front.N)]
    roof = S["roof"]
    if roof == "hip":
        ze = H
        dt.hip_roof(b, -W / 2, W / 2, 0.0, D, ze, S["rise"], 0.55, "M_Roof_Tile", fascia=wall, soffit=wall)
        if d:
            dt.chimney(b, W / 2 - 2.2, D * 0.55, ze + 1.2, 1.5, "M_Plaster_White", cap="M_Terracotta")
            dt.chimney(b, -W / 2 + 2.0, D * 0.45, ze + 1.2, 1.4, "M_Plaster_White", cap="M_Terracotta")
        top = ze
    else:
        # roof terrace: parapet with merlons, pergola, stair head, water tank
        B.deck(b, pts, H, "M_Roof_Bitumen")
        for f in (front, right, back, left):
            dt.sbox(b, f, -0.15, f.W + 0.15, H, H + 1.0, -0.25, 0.05, wall, ("bot",))
        if d:
            for k in range(7):
                u = 0.5 + k * (W - 1.0) / 6
                dt.sbox(b, front, u - 0.2, u + 0.2, H + 1.0, H + 1.28, -0.22, 0.02, wall, ("bot",))
            px0, px1, py0, py1 = -W / 2 + 1.2, -W / 2 + 6.0, 4.0, 8.0
            for (x, y) in ((px0, py0), (px1, py0), (px0, py1), (px1, py1)):
                b.box((x - 0.07, y - 0.07, H), (x + 0.07, y + 0.07, H + 2.3), "M_Wood_Slat")
            for y in (py0, py1):
                b.box((px0 - 0.1, y - 0.07, H + 2.3), (px1 + 0.1, y + 0.07, H + 2.45), "M_Wood_Slat")
            for k in range(9):
                x = px0 + k * (px1 - px0) / 8
                b.box((x - 0.04, py0 - 0.2, H + 2.45), (x + 0.04, py1 + 0.2, H + 2.52), "M_Wood_Slat")
            b.box((W / 2 - 3.6, D - 3.6, H), (W / 2 - 1.2, D - 1.0, H + 2.6), wall, top="M_Roof_Bitumen")
            dt.pyramid(b, W / 2 - 2.4, D - 2.3, H + 2.6, 1.2, 1.3, 0.9, "M_Roof_Tile", ov=0.25)
            b.prism(W / 2 - 4.6, 3.0, H, 0.8, 1.3, 8, "M_Zinc_Roof")
        top = H + 1.0
    return b


def _plain(b, f, S, rng, lod, cols):
    d = lod == 0
    cw = f.W / cols
    gh, uh, nfl = S["gh"], S["uh"], S["nfl"]
    ops = []
    for k in range(cols):
        uc = (k + 0.5) * cw
        if cw < 2.0:
            continue
        rows = [(1.0, 2.3)] + [(gh + (fl - 1) * uh + 0.7, gh + (fl - 1) * uh + 2.1) for fl in range(1, nfl)]
        for (v0, v1) in rows:
            t, uv = lit_tile(rng, 0.35)
            ops.append(dict(kind="win", u0=uc - 0.45, u1=uc + 0.45, v0=v0, v1=v1, r=0.16 if d else 0.04, wall=S["wall"], tile=t, uv=uv,
                            frame=S["shut"] if d else None))
    dt.decomp(b, f, ops, S["wall"], S["wall"], 0.0)
    for o in ops:
        if d:
            dt.emit_op(b, f, o)
            shutters(b, f, o, S["shut"], 0, False)
        else:
            b.win_total += 1
            dt.glass(b, f, o["u0"], o["u1"], o["v0"], o["v1"], 0.04, "M_WindowAtlas", o["uv"])


# ----------------------------------------------------------------------------- villa
def build_villa(sp, lod, rng):
    S = sp["S"]
    b = bb.Builder()
    d = lod == 0
    wall, trim, iron = S["wall"], S["trim"], S["iron"]
    GW, GD = sp["GW"], sp["GD"]               # plot width and total depth
    HW, HD, y0 = sp["HW"], sp["HD"], sp["y0"]  # house width, depth, front line
    h0, h1, h2 = 4.0, 3.7, 3.4
    H = h0 + h1 + h2
    x0 = -HW / 2
    # house body with the tower at the front-left corner
    tw = 3.8
    pts = [Vector((x0, y0, 0)), Vector((x0 + HW, y0, 0)), Vector((x0 + HW, y0 + HD, 0)), Vector((x0, y0 + HD, 0))]
    front, right, back, left = B.walls_of(pts, H)
    # ---- front: ground floor (door + windows + porch columns), first (french door onto the terrace) and second floors
    ops = []
    r_ = 0.3 if d else 0.05
    cols = [(0.5 * HW, "door")]
    nb = 5
    bw = (HW - tw) / (nb - 0)
    ua0 = tw
    for k in range(nb):
        uc = ua0 + (k + 0.5) * (HW - tw) / nb
        if k == nb // 2:
            ops.append(dict(kind="arch", u0=uc - 0.75, u1=uc + 0.75, v0=0.0, vs=2.3, v1=2.3 + 0.75, r=r_, wall=wall, glass="M_Wood_Dark",
                            grille=True, iron=iron, grille_v0=1.2, edge=None, uv=None))
        else:
            ops.append(dict(kind="arch", u0=uc - 0.6, u1=uc + 0.6, v0=0.7, vs=2.3, v1=2.3 + 0.6, r=r_, wall=wall, glass="M_Frame",
                            grille=True, iron=iron, grille_v0=0.7, edge=None, uv=None))
        for fl, vb in ((1, h0), (2, h0 + h1)):
            t, uv = lit_tile(rng, 0.4)
            if fl == 1 and k == nb // 2:
                ops.append(dict(kind="win", u0=uc - 0.65, u1=uc + 0.65, v0=vb + 0.1, v1=vb + 2.9, r=0.22 if d else 0.05, wall=wall, tile=t, uv=uv,
                                frame=S["frame"] if d else None))
            else:
                ops.append(dict(kind="win", u0=uc - 0.55, u1=uc + 0.55, v0=vb + (0.2 if fl == 1 else 0.7), v1=vb + 2.8, r=0.22 if d else 0.05, wall=wall, tile=t, uv=uv,
                                frame=S["frame"] if d else None, fl=fl))
    dt.decomp(b, front, ops, wall, S["base"], 0.0)
    for o in ops:
        if d:
            dt.emit_op(b, front, o)
        elif o["kind"] == "win":
            b.win_total += 1
            dt.glass(b, front, o["u0"], o["u1"], o["v0"], o["v1"], 0.05, "M_WindowAtlas", o["uv"])
        else:
            dt.glass(b, front, o["u0"], o["u1"], o["v0"], o["vs"] + 0.2, 0.05, o["glass"])
    ucp = ua0 + 0.5 * (HW - tw)                       # porch centre
    if d:
        for o in ops:
            if o["kind"] == "win" and o.get("fl") == 2:
                dt.casing(b, front, o["u0"], o["u1"], o["v0"], o["v1"], trim, proud=0.1)
            if o["kind"] == "win" and o["v0"] < h0 + 0.15 and o["v0"] > h0:
                dt.casing(b, front, o["u0"], o["u1"], o["v0"], o["v1"], trim, ped=True, proud=0.1)
            if o["kind"] == "win" and o.get("fl") == 1 and o["v0"] > h0 + 0.15:
                dt.casing(b, front, o["u0"], o["u1"], o["v0"], o["v1"], trim, proud=0.1)
        for z in (h0, h0 + h1):
            dt.sbox(b, front, 0.0, HW, z - 0.22, z - 0.04, -0.1, 0.0, trim, ("wall", "left", "right"))
    # porch: 4 columns, entablature, terrace slab with balustrade
    pw, pp = 6.6, 2.5
    pu0, pu1 = ucp - pw / 2, ucp + pw / 2
    zb = h0 - 0.35
    dt.sbox(b, front, pu0, pu1, zb, h0, -pp, 0.0, trim, ("wall",))
    for k in range(4):
        u = pu0 + 0.35 + k * (pw - 0.7) / 3
        c = front.P(u, 0, -(pp - 0.35))
        b.prism(c.x, c.y, 0.25, 0.2, zb - 0.25, 8 if d else 6, trim)
        if d:
            b.prism(c.x, c.y, 0.0, 0.3, 0.25, 4, trim)
            b.prism(c.x, c.y, zb - 0.1, 0.27, 0.1, 4, trim)
    dt.terrace_rail(b, front, pu0, pu1, h0, trim, trim, spacing=0.5 if d else 1.2, h=1.0, t=-(pp - 0.15))
    for sd in (0, 1):
        pass
    if d:
        # steps
        for k in range(3):
            dt.sbox(b, front, ucp - 1.6 + k * 0.2, ucp + 1.6 - k * 0.2, 0.0, 0.16 * (3 - k) * 0.6 + 0.0, -(pp + 0.9 - k * 0.3), -(pp - 0.3), "M_Stone_Grey", ("wall",))
    # ---- sides, back
    for f in (right, back):
        _plain_villa(b, f, S, rng, lod, 4 if f is right else 4, h0, h1, h2)
    # left side: tower attaches at the front corner, remaining left wall plain
    _plain_villa(b, left, S, rng, lod, 3, h0, h1, h2, skip_front=tw)
    # ---- eave, roof
    for f in (front, right, back, left):
        dt.sbox(b, f, -0.3, f.W + 0.3, H, H + 0.5, -0.75, 0.0, trim, ("wall",)) if d else dt.sbox(b, f, -0.3, f.W + 0.3, H, H + 0.45, -0.7, 0.0, trim, ("wall", "left", "right"))
    dt.hip_roof(b, x0 + tw * 0.0, x0 + HW, y0, y0 + HD, H + 0.5, 3.2, 0.3, "M_Roof_Tile", fascia=trim)
    if d:
        dt.chimney(b, x0 + HW - 2.0, y0 + HD * 0.5, H + 2.0, 1.5, "M_Plaster_Cream", cap="M_Terracotta")
        dt.chimney(b, x0 + tw + 2.0, y0 + HD * 0.4, H + 2.2, 1.3, "M_Plaster_Cream", cap="M_Terracotta")
    # central gablet with a round window
    uc = ucp
    pts_g = [(uc - 2.6, H + 0.5), (uc + 2.6, H + 0.5), (uc, H + 3.0)]
    dt.extrude_poly(b, front, pts_g, -0.55, 0.9, wall)
    if d:
        dt.ring(b, front, uc, H + 1.25, 0.45, 0.12, -0.57, trim, 10)
        b.poly([front.P(uc - 0.38, H + 0.9, -0.56), front.P(uc + 0.38, H + 0.9, -0.56), front.P(uc + 0.38, H + 1.6, -0.56), front.P(uc - 0.38, H + 0.9 + 0.7, -0.56)], front.N, "M_WindowAtlas", bb.tile_uv(20))
    # ---- tower
    tpts = [Vector((x0 - 0.5, y0 - 0.9, 0)), Vector((x0 + tw, y0 - 0.9, 0)), Vector((x0 + tw, y0 + tw, 0)), Vector((x0 - 0.5, y0 + tw, 0))]
    th = H + 3.2 + 2.2
    tfs = B.walls_of(tpts, th)
    tf, tr, tb, tl = tfs
    for k, f in enumerate(tfs):
        ops = []
        if k in (0, 3):
            for (vb, vh) in ((1.3, 2.6), (h0 + 0.5, 2.3), (h0 + h1 + 0.4, 2.4)):
                t, uv = lit_tile(rng, 0.4)
                ops.append(dict(kind="arch", u0=f.W / 2 - 0.5, u1=f.W / 2 + 0.5, v0=vb, vs=vb + vh - 0.5, v1=vb + vh, r=0.3 if d else 0.05, wall=wall,
                                glass="M_WindowAtlas", uv=bb.tile_uv(t), grille=False, edge=trim if d else None))
            # belvedere: open arched loggia
            ops.append(dict(kind="arch", u0=f.W / 2 - 0.6, u1=f.W / 2 + 0.6, v0=H + 0.6, vs=H + 2.2, v1=H + 2.8, r=0.6 if d else 0.05, wall=wall,
                            glass="M_Frame", grille=False, edge=trim if d else None, uv=None))
        elif k in (1, 2):
            t, uv = lit_tile(rng, 0.4)
            ops.append(dict(kind="win", u0=f.W / 2 - 0.4, u1=f.W / 2 + 0.4, v0=h0 + h1 + 0.6, v1=h0 + h1 + 2.2, r=0.2 if d else 0.05, wall=wall,
                            tile=t, uv=uv, frame=S["frame"] if d else None)) if False else None
            ops = []
        dt.decomp(b, f, ops, wall, S["base"] if k == 0 else wall, 0.0)
        for o in ops:
            if d:
                dt.emit_op(b, f, o)
            else:
                dt.glass(b, f, o["u0"], o["u1"], o["v0"], o["vs"] + 0.2, 0.05, o["glass"], o.get("uv"))
        if d:
            for z in (h0, h0 + h1, H):
                dt.sbox(b, f, -0.1, f.W + 0.1, z - 0.2, z, -0.12, 0.0, trim, ("wall", "left", "right"))
        dt.sbox(b, f, -0.25, f.W + 0.25, th, th + 0.3, -0.55, 0.0, trim, ("wall",))
    tcx, tcy = x0 + (tw - 0.5) / 2, y0 + (tw - 0.9) / 2
    b.poly([Vector((x0 - 0.5, y0 - 0.9, th + 0.3)), Vector((x0 + tw, y0 - 0.9, th + 0.3)), Vector((x0 + tw, y0 + tw, th + 0.3)), Vector((x0 - 0.5, y0 + tw, th + 0.3))], Z, "M_Ceramic_Green")
    dt.pyramid(b, tcx, tcy, th + 0.3, (tw + 0.5) / 2, (tw + 0.9) / 2, 3.6, "M_Ceramic_Green", ov=0.55)
    if d:
        b.prism(tcx, tcy, th + 3.9, 0.07, 1.6, 6, iron)
        b.prism(tcx, tcy, th + 3.0, 0.25, 0.28, 8, trim)
        dt.sbox(b, tf, -0.15, tf.W + 0.15, 0.0, 0.8, -0.1, 0.0, S["base"], ("wall",))
    # ---- garden: wall with iron fence, gate piers, hedge, path
    gx0, gx1 = -GW / 2, GW / 2
    gf = [bb.Face((gx0, 0, 0), (1, 0, 0), (0, -1, 0), GW, 1.1),
          bb.Face((gx1, 0, 0), (0, 1, 0), (1, 0, 0), GD, 1.1),
          bb.Face((gx1, GD, 0), (-1, 0, 0), (0, 1, 0), GW, 1.1),
          bb.Face((gx0, GD, 0), (0, -1, 0), (-1, 0, 0), GD, 1.1)]
    gate_u = GW / 2
    gw = 3.4
    f = gf[0]
    for (ua, ub) in ((0.0, gate_u - gw / 2), (gate_u + gw / 2, GW)):
        dt.sbox(b, f, ua, ub, 0.0, 0.75, -0.18, 0.18, "M_Stone_Eixample", ("bot",))
        n = max(2, int((ub - ua) / 3.0))
        if d:
            dt.iron_rail(b, f, ua + 0.2, ub - 0.2, 0.75, iron, spacing=0.4, h=0.9, t=0.0)
        else:
            dt.sbox(b, f, ua, ub, 0.75, 1.5, -0.03, 0.03, iron, ("wall", "left", "right", "top", "bot"))
        for kk in range(n + 1):
            u = ua + kk * (ub - ua) / n
            dt.sbox(b, f, u - 0.25, u + 0.25, 0.0, 1.75, -0.28, 0.28, "M_Stone_Eixample", ("bot",))
    for u in (gate_u - gw / 2, gate_u + gw / 2):
        dt.sbox(b, f, u - 0.32, u + 0.32, 0.0, 2.2, -0.32, 0.32, "M_Stone_Eixample", ("bot",))
        if d:
            c = f.P(u, 2.2 + 0.2, 0)
            dt.dome(b, c.x, c.y, 2.2, 0.26, "M_Stone_Eixample", seg=8, rings=3)
    for ff in gf[1:]:
        dt.sbox(b, ff, 0.0, ff.W, 0.0, 0.9 if d else 1.0, -0.18, 0.18, "M_Stone_Eixample", ("bot",))
    # path and hedges (dome clumps)
    b.poly([(gate_u - 1.5 - GW / 2, 0.2, 0.02), (gate_u + 1.5 - GW / 2 - 0.0, 0.2, 0.02), (ucp + x0 + 1.4, y0 - 1.0, 0.02), (ucp + x0 - 1.4, y0 - 1.0, 0.02)],
           Z, "M_Stone_Grey") if False else None
    if d:
        for xx in (gx0 + 1.6, gx0 + 3.2, gx1 - 1.6, gx1 - 3.2, gx0 + 5.0, gx1 - 5.0):
            dt.dome(b, xx, 1.6, 0.0, 0.8, "M_Foliage", seg=7, rings=2, squash=0.9)
    b.anchors = [("anchor_sign_01", gf[0].P(gate_u, 2.55, -0.0), gf[0].N)]
    return b


def _plain_villa(b, f, S, rng, lod, cols, h0, h1, h2, skip_front=0.0):
    d = lod == 0
    cw = f.W / cols
    ops = []
    for k in range(cols):
        uc = (k + 0.5) * cw
        if skip_front and uc > f.W - skip_front - 0.8:
            continue
        for (v0, v1) in ((1.0, 2.8), (h0 + 0.6, h0 + 2.9), (h0 + h1 + 0.6, h0 + h1 + 2.8)):
            t, uv = lit_tile(rng, 0.35)
            ops.append(dict(kind="win", u0=uc - 0.55, u1=uc + 0.55, v0=v0, v1=v1, r=0.2 if d else 0.04, wall=S["wall"], tile=t, uv=uv,
                            frame=S["frame"] if d else None))
    dt.decomp(b, f, ops, S["wall"], S["base"], 0.0)
    for o in ops:
        if d:
            dt.emit_op(b, f, o)
            dt.casing(b, f, o["u0"], o["u1"], o["v0"], o["v1"], S["trim"], proud=0.08)
        else:
            b.win_total += 1
            dt.glass(b, f, o["u0"], o["u1"], o["v0"], o["v1"], 0.04, "M_WindowAtlas", o["uv"])
