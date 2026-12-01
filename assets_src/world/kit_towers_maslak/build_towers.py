"""STREET EMPIRE - Maslak / Levent office tower kit (env-maslak-wharf lane).

blender.exe --background --factory-startup --python build_towers.py -- build

Six tower families x two variants = 12 GLBs `bld_mt_<family>_<a|b>` with LOD0/LOD1/LOD2 and a box collider, built with the
helpers of the existing building kit (assets_src/world/kit_buildings/build_buildings.py is imported, its own MODE is a no-op).
Only existing M_ material names are used, so MaterialLibrary needs no change. Blender Z up, front facade -Y, origin = centre
of the front facade at the pavement. Output: ./out (GLBs, textures/impostor_*, catalog.json, report.json).
"""
import importlib.util
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
KB_PATH = os.path.join(HERE, "..", "kit_buildings", "build_buildings.py")
_spec = importlib.util.spec_from_file_location("kb", KB_PATH)
kb = importlib.util.module_from_spec(_spec)
_argv = sys.argv
sys.argv = [_argv[0], "--", "none"]          # kit_buildings runs at import: MODE "none" does nothing
_spec.loader.exec_module(kb)
sys.argv = _argv

Builder, Face, fbox, quad_face, wall_decomp, emit_ops = kb.Builder, kb.Face, kb.fbox, kb.quad_face, kb.wall_decomp, kb.emit_ops
Vector, Z = kb.Vector, kb.Z
ONLY = [t for t in os.environ.get("TOWER_ONLY", "").split(",") if t]   # e.g. bld_mt_chamfer,bld_mt_twist: build just those into out_new
OUT = os.path.join(HERE, "out_new" if ONLY else "out")
SEED = 20261130

FLOOR = 3.9      # office floor to floor
PODIUM_GH = 5.2  # ground floor (lobby and shops)
PODIUM_FH = 4.2


# ----------------------------------------------------------------------------- glass ops
def glass_ops(f, rng, detail, nfl, fh, nb, p_lit, wall, spandrel=0.95, v_start=0.0, cool_p=0.6):
    """Curtain wall: per bay and floor one pane. Lit panes come in floors (a lit floor, a dark floor), like an office block."""
    ops = []
    bw = f.W / nb
    r = 0.16 if detail else 0.02
    for fl in range(nfl):
        vb = v_start + fl * fh
        p = rng.choice([0.04, 0.1, 0.25, 0.55, 0.85]) * p_lit / 0.35
        p = min(0.95, p)
        for bi in range(nb):
            t = kb.pick_tile(rng, p, cool_p=cool_p)
            ops.append(dict(kind="win", u0=bi * bw + 0.07, u1=(bi + 1) * bw - 0.07, v0=vb + spandrel, v1=vb + fh - 0.12,
                            r=r, glass="M_WindowAtlas", uv=kb.tile_uv(t), tile=t, wall=wall, bars=False, sill=False))
    return ops


def curtain(b, rng, lod, f, nfl, fh, bay_w, p_lit, wall, detail, style, v_start=0.0):
    """One curtain-wall face with mullions, optional vertical fins and floor bands. Returns window count."""
    nb = max(1, int(round(f.W / bay_w))) if lod == 0 else max(1, int(round(f.W / (bay_w * 3.0))))
    if not detail and lod == 0:
        nb = max(1, int(round(f.W / (bay_w * 1.0))))
    ops = glass_ops(f, rng, detail and lod == 0, nfl, fh, nb, p_lit, wall, spandrel=style.get("spandrel", 0.95), v_start=v_start)
    top = v_start + nfl * fh
    wall_decomp(b, f, ops, wall, wall, 0.0)
    emit_ops(b, f, ops, detail and lod == 0)
    if detail and lod == 0:
        bw = f.W / nb
        for k in range(nb + 1):
            u = k * bw
            fbox(b, f, max(0.0, u - 0.06), min(f.W, u + 0.06), v_start, top, -0.18, 0.0, "M_Frame")
            if style.get("fins"):
                fbox(b, f, max(0.0, u - 0.045), min(f.W, u + 0.045), v_start, top + style.get("fin_over", 0.0), -style["fins"], -0.1, style.get("fin_mat", "M_Metal_Painted"))
        if style.get("bands"):
            for fl in range(nfl + 1):
                vb = v_start + fl * fh
                fbox(b, f, 0.0, f.W, vb - 0.02, vb + style["bands"][0], -style["bands"][1], 0.0, style.get("band_mat", "M_Concrete_Smooth"))
        if style.get("louvres"):   # horizontal brise-soleil over every window row
            for fl in range(nfl):
                vb = v_start + fl * fh + fh - 0.12
                fbox(b, f, 0.0, f.W, vb, vb + 0.07, -style["louvres"], 0.0, "M_Metal_Painted")
    return len(ops)


def block(b, rng, lod, x0, x1, y0, y1, z0, nfl, fh, bay_w, p_lit, wall, style, plain_back=True):
    """Rectangular glass volume. Returns its top z."""
    W, D, H = x1 - x0, y1 - y0, nfl * fh
    faces = [("front", Face((x0, y0, z0), (1, 0, 0), (0, -1, 0), W, H)),
             ("right", Face((x1, y0, z0), (0, 1, 0), (1, 0, 0), D, H)),
             ("back", Face((x1, y1, z0), (-1, 0, 0), (0, 1, 0), W, H)),
             ("left", Face((x0, y1, z0), (0, -1, 0), (-1, 0, 0), D, H))]
    for name, f in faces:
        curtain(b, rng, lod, f, nfl, fh, bay_w, p_lit, wall, detail=(name != "back" or not plain_back), style=style)
    b.poly([(x0, y0, z0 + H), (x1, y0, z0 + H), (x1, y1, z0 + H), (x0, y1, z0 + H)], (0, 0, 1), "M_Roof_Bitumen")
    return z0 + H


def drum(b, rng, lod, cx, cy, R, n, z0, nfl, fh, bay_w, p_lit, wall, style):
    """Faceted round tower: n facets, each its own curtain face; rings of metal at every `ring` floors."""
    H = nfl * fh
    pts = [(cx + R * math.cos(2 * math.pi * k / n), cy + R * math.sin(2 * math.pi * k / n)) for k in range(n)]
    for k in range(n):
        p0, p1 = pts[k], pts[(k + 1) % n]
        a = (p1[0] - p0[0], p1[1] - p0[1])
        w = math.hypot(*a)
        A = (a[0] / w, a[1] / w, 0.0)
        N = (A[1], -A[0], 0.0)                       # A x Z = outward for a counter-clockwise ring
        f = Face((p0[0], p0[1], z0), A, N, w, H)
        facing_street = N[1] < 0.35                  # normal towards -Y (the road) or sideways
        curtain(b, rng, lod, f, nfl, fh, bay_w, p_lit, wall, detail=facing_street, style=style)
        if lod == 0 and style.get("ring"):
            for fl in range(0, nfl + 1, style["ring"]):
                vb = fl * fh
                quad_face(b, f, 0.0, w, vb - 0.1, vb + 0.5, -0.28, "M_Metal_Painted")
                b.poly([f.P(0, vb + 0.5, -0.28), f.P(w, vb + 0.5, -0.28), f.P(w, vb + 0.5, 0), f.P(0, vb + 0.5, 0)], Z, "M_Metal_Painted")
                b.poly([f.P(0, vb - 0.1, 0), f.P(w, vb - 0.1, 0), f.P(w, vb - 0.1, -0.28), f.P(0, vb - 0.1, -0.28)], -Z, "M_Metal_Painted")
    b.poly([(p[0], p[1], z0 + H) for p in pts], (0, 0, 1), "M_Roof_Bitumen")
    return z0 + H


# ----------------------------------------------------------------------------- podium with real ground floor
def podium(b, rng, lod, W, D, nfl_upper, wall, base, style, lobby_w=9.0, shops_side=2, anchors=True):
    """Ground floor 5.2 m (lobby with double doors, glazed transom, canopy, retail cells either side), then ribbon glazing floors."""
    detail = lod == 0
    gh, fh = PODIUM_GH, PODIUM_FH
    Hp = gh + nfl_upper * fh
    f = Face((-W / 2, 0, 0), (1, 0, 0), (0, -1, 0), W, Hp)
    r = 0.35 if detail else 0.05
    ops = []
    cu = W / 2
    lw = lobby_w
    dw = 1.25
    ops.append(dict(kind="shop", u0=cu - lw / 2, u1=cu - dw, v0=0.35, v1=gh - 0.45, r=r, glass="M_ShopGlass", wall=base, interior=True, q=kb.shop_quad(rng.randrange(4))))
    ops.append(dict(kind="shop", u0=cu + dw, u1=cu + lw / 2, v0=0.35, v1=gh - 0.45, r=r, glass="M_ShopGlass", wall=base, interior=True, q=kb.shop_quad(rng.randrange(4))))
    for u0, u1 in ((cu - dw, cu), (cu, cu + dw)):
        ops.append(dict(kind="door", u0=u0 + 0.04, u1=u1 - 0.04, v0=0.0, v1=2.5, r=r, glass="M_Frame", wall=base))
        ops.append(dict(kind="shop", u0=u0 + 0.04, u1=u1 - 0.04, v0=2.6, v1=gh - 0.45, r=r, glass="M_ShopGlass", wall=base, interior=True, q=kb.shop_quad(rng.randrange(4))))
    sign_cells = []
    side_w = (W - lw) / 2
    if side_w > 3.2:
        n = max(1, min(shops_side, int(side_w // 4.0)))
        cw = side_w / n
        for sgn in (-1, 1):
            for k in range(n):
                a = (cu - lw / 2 - side_w + k * cw) if sgn < 0 else (cu + lw / 2 + k * cw)
                e = a + cw
                ops.append(dict(kind="door", u0=a + 0.25, u1=a + 1.15, v0=0.0, v1=2.35, r=r, glass="M_Metal_Painted", wall=base))
                ops.append(dict(kind="shop", u0=a + 1.35, u1=e - 0.3, v0=0.5, v1=3.1, r=0.5 if detail else 0.1, glass="M_ShopGlass", wall=base,
                                interior=True, q=kb.shop_quad(rng.randrange(4))))
                sign_cells.append((a, e))
    # upper podium floors: ribbon glazing
    nb = max(3, int(round(W / 3.2)))
    ops += glass_ops(f, rng, detail, nfl_upper, fh, nb if detail else max(2, nb // 3), 0.3, wall, spandrel=1.15, v_start=gh)
    wall_decomp(b, f, ops, wall, base, gh)
    emit_ops(b, f, ops, detail)
    if detail:
        # entrance canopy (stays inside the 1.45 m the layout reserves), columns, signage fascia over the shops
        fbox(b, f, cu - lw / 2 - 0.6, cu + lw / 2 + 0.6, gh - 0.42, gh - 0.05, -1.3, 0.0, "M_Concrete_Smooth")
        fbox(b, f, cu - lw / 2 - 0.6, cu + lw / 2 + 0.6, gh - 0.46, gh - 0.42, -1.3, -0.1, "M_Metal_Painted")
        for u in (cu - lw / 2 - 0.4, cu + lw / 2 + 0.4):
            fbox(b, f, u - 0.12, u + 0.12, 0.0, gh - 0.42, -1.15, -0.9, "M_Metal_Painted")
        for a, e in sign_cells:
            fbox(b, f, a, e, 3.2, 4.1, -0.15, 0.0, "M_SignBand")
            if anchors:
                b.anchor("anchor_sign_%02d" % (len(b.anchors) + 1), f.P(0.5 * (a + e), 3.65, -0.2), f.N)
        for k in range(nb + 1):
            u = k * W / nb
            fbox(b, f, max(0.0, u - 0.1), min(W, u + 0.1), gh, Hp, -0.16, 0.0, "M_Frame")
        for fl in range(nfl_upper + 1):
            vb = gh + fl * fh
            fbox(b, f, 0.0, W, vb - 0.03, vb + 0.5, -0.2, 0.0, "M_Concrete_Smooth")
    # side and back walls: door, punched windows
    for name, fc in (("right", Face((W / 2, 0, 0), (0, 1, 0), (1, 0, 0), D, Hp)),
                     ("back", Face((W / 2, D, 0), (-1, 0, 0), (0, 1, 0), W, Hp)),
                     ("left", Face((-W / 2, D, 0), (0, -1, 0), (-1, 0, 0), D, Hp))):
        sops = kb.street_ops(fc, rng, detail and name != "back", "side", 0, 4, gh, fh, nfl_upper + 1, wall, base)
        wall_decomp(b, fc, sops, wall, base, gh)
        emit_ops(b, fc, sops, detail and name != "back")
    b.poly([(-W / 2, 0, Hp), (W / 2, 0, Hp), (W / 2, D, Hp), (-W / 2, D, Hp)], (0, 0, 1), "M_Roof_Bitumen")
    return Hp


# ----------------------------------------------------------------------------- roofs
def roof_kit(b, rng, lod, x0, x1, y0, y1, z, screen=True, mast=True, bmu=True):
    """Plant screen with louvres, a window-cleaning gantry, antenna with an aircraft light. LOD0 only."""
    if lod != 0:
        return
    W, D = x1 - x0, y1 - y0
    if screen and W > 8 and D > 8:
        sx0, sx1, sy0, sy1 = x0 + 1.5, x1 - 1.5, y0 + 1.5, y1 - 1.5
        h = 3.2
        fbox_w = [(sx0, sy0, sx1, sy0 + 0.25), (sx0, sy1 - 0.25, sx1, sy1), (sx0, sy0, sx0 + 0.25, sy1), (sx1 - 0.25, sy0, sx1, sy1)]
        for ax, ay, bx, by in fbox_w:
            b.box((ax, ay, z), (bx, by, z + h), "M_Metal_Corrugated")
            b.box((ax - 0.05, ay - 0.05, z + h), (bx + 0.05, by + 0.05, z + h + 0.18), "M_Metal_Painted")
        b.box((sx0 + 2.5, sy0 + 3.0, z), (sx0 + 7.5, sy0 + 6.0, z + 2.0), "M_Metal_Painted")
    if bmu:
        bx = x1 - 3.0
        b.box((bx - 0.6, y0 + 1.0, z), (bx + 0.6, y0 + 1.3, z + 2.4), "M_Metal_Painted")
        b.box((bx - 0.2, y0 - 0.1, z + 2.2), (bx + 0.2, y0 + 3.0, z + 2.5), "M_Metal_Painted")
    if mast:
        mx, my = (x0 + x1) / 2 + rng.uniform(-1, 1), (y0 + y1) / 2
        h = rng.uniform(9.0, 16.0)
        b.box((mx - 0.18, my - 0.18, z), (mx + 0.18, my + 0.18, z + h), "M_Metal_Painted")
        b.box((mx - 0.3, my - 0.3, z + h), (mx + 0.3, my + 0.3, z + h + 0.55), "M_Aircraft_Red")


# ----------------------------------------------------------------------------- LOD2 hull
def lod2_hull(boxes, drums=()):
    b = Builder()
    mat = "M_ImpostorAtlas"
    quad = {"front": (0.0, 0.5, 0.5, 1.0), "back": (0.5, 1.0, 0.5, 1.0), "left": (0.0, 0.5, 0.0, 0.5), "right": (0.5, 1.0, 0.0, 0.5)}
    e = 0.004

    def uvq(name):
        u0, u1, v0, v1 = quad[name]
        return [(u0 + e, v0 + e), (u1 - e, v0 + e), (u1 - e, v1 - e), (u0 + e, v1 - e)]

    for (x0, x1, y0, y1, z0, z1) in boxes:
        b.poly([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, -1, 0), mat, uvq("front"))
        b.poly([(x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)], (0, 1, 0), mat, uvq("back"))
        b.poly([(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)], (-1, 0, 0), mat, uvq("left"))
        b.poly([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (1, 0, 0), mat, uvq("right"))
        b.poly([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1), mat, [(0.006, 0.006), (0.02, 0.006), (0.02, 0.02), (0.006, 0.02)])
    if boxes:   # skyline read: the tallest volume carries a mechanical crown and an antenna mast, so a far tower is not a bare box
        x0, x1, y0, y1, z0, z1 = max(boxes, key=lambda bx: bx[5])
        if z1 > 100.0 and (x1 - x0) > 8.0 and (y1 - y0) > 8.0:
            patch = [(0.006, 0.006), (0.02, 0.006), (0.02, 0.02), (0.006, 0.02)]
            for (a0, a1, b0, b1, c0, c1, cap) in ((x0 + 1.5, x1 - 1.5, y0 + 1.5, y1 - 1.5, z1, z1 + 4.0, True),
                                                  (0.5 * (x0 + x1) - 0.3, 0.5 * (x0 + x1) + 0.3, 0.5 * (y0 + y1) - 0.3, 0.5 * (y0 + y1) + 0.3, z1 + 4.0, z1 + 16.0, False)):
                for pts, nn in (([(a0, b0, c0), (a1, b0, c0), (a1, b0, c1), (a0, b0, c1)], (0, -1, 0)),
                                ([(a1, b1, c0), (a0, b1, c0), (a0, b1, c1), (a1, b1, c1)], (0, 1, 0)),
                                ([(a0, b1, c0), (a0, b0, c0), (a0, b0, c1), (a0, b1, c1)], (-1, 0, 0)),
                                ([(a1, b0, c0), (a1, b1, c0), (a1, b1, c1), (a1, b0, c1)], (1, 0, 0)),
                                ([(a0, b0, c1), (a1, b0, c1), (a1, b1, c1), (a0, b1, c1)], (0, 0, 1))):
                    if nn == (0, 0, 1) and not cap:
                        continue   # the mast's tip is invisible from the street: no cap, 2 triangles less
                    b.poly(pts, nn, mat, patch)
    for (cx, cy, R, n, z0, z1) in drums:
        names = ["front", "right", "back", "left"]
        pts = [(cx + R * math.cos(2 * math.pi * k / n), cy + R * math.sin(2 * math.pi * k / n)) for k in range(n)]
        for k in range(n):
            p0, p1 = pts[k], pts[(k + 1) % n]
            a = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
            nn = (math.sin(a), -math.cos(a), 0)
            nm = names[int(((math.degrees(math.atan2(nn[1], nn[0])) + 360.0 + 45.0) % 360.0) // 90) % 4]
            nm = {"front": "right", "right": "back", "back": "left", "left": "front"}[nm]   # atan2 sector -> face of the atlas
            b.poly([(p0[0], p0[1], z0), (p1[0], p1[1], z0), (p1[0], p1[1], z1), (p0[0], p0[1], z1)], nn, mat, uvq(nm))
        b.poly([(p[0], p[1], z1) for p in pts], (0, 0, 1), mat, [(0.006, 0.006)] * n)
    return b


# ----------------------------------------------------------------------------- tower families
def t_slab(sp, vr, lod, rng):
    """01 slab: wide podium, one tall fin-wall slab set back, plant screen."""
    b = Builder()
    W, D = sp["W"], sp["D"]
    Hp = podium(b, rng, lod, W, D, 3, vr["podium"], vr["base"], vr)
    tw, td, y0 = sp["tw"], sp["td"], sp["ty"]
    top = block(b, rng, lod, -tw / 2, tw / 2, y0, y0 + td, Hp, sp["floors"], FLOOR, 3.0, 0.4, vr["wall"], vr)
    roof_kit(b, rng, lod, -tw / 2, tw / 2, y0, y0 + td, top)
    vol = [(-W / 2, W / 2, 0.0, D, 0.0, Hp), (-tw / 2, tw / 2, y0, y0 + td, Hp, top)]
    return b, vol, [], top


def t_stepped(sp, vr, lod, rng):
    """02 stepped: three shafts, each smaller, planted terraces on the setbacks."""
    b = Builder()
    W, D = sp["W"], sp["D"]
    Hp = podium(b, rng, lod, W, D, 3, vr["podium"], vr["base"], vr, lobby_w=10.0)
    vol = [(-W / 2, W / 2, 0.0, D, 0.0, Hp)]
    z = Hp
    for (tw, td, y0, nfl) in sp["steps"]:
        top = block(b, rng, lod, -tw / 2, tw / 2, y0, y0 + td, z, nfl, FLOOR, 3.0, 0.38, vr["wall"], vr)
        vol.append((-tw / 2, tw / 2, y0, y0 + td, z, top))
        if lod == 0:   # terrace: parapet and planters on the roof below
            b.box((-tw / 2 - 0.4, y0 - 0.4, z), (tw / 2 + 0.4, y0 + td + 0.4, z + 0.5), "M_Concrete_Smooth", top="M_Roof_Bitumen")
        z = top
    last = vol[-1]
    roof_kit(b, rng, lod, last[0], last[1], last[2], last[3], z)
    return b, vol, [], z


def t_sloped(sp, vr, lod, rng):
    """03 slender tower with a sloped metal crown."""
    b = Builder()
    W, D = sp["W"], sp["D"]
    Hp = podium(b, rng, lod, W, D, 2, vr["podium"], vr["base"], vr, lobby_w=8.0, shops_side=1)
    tw, td, y0 = sp["tw"], sp["td"], sp["ty"]
    top = block(b, rng, lod, -tw / 2, tw / 2, y0, y0 + td, Hp, sp["floors"], FLOOR, 2.8, 0.4, vr["wall"], vr)
    x0, x1, y1 = -tw / 2, tw / 2, y0 + td
    hi, lo = 8.0, 1.2
    # sloped roof: low at the back, high over the front; side gables and a front blade wall in painted metal
    b.poly([(x0, y0, top + hi), (x1, y0, top + hi), (x1, y1, top + lo), (x0, y1, top + lo)], (0, -0.3, 1), "M_Metal_Painted",
           [(0, 0), (tw, 0), (tw, td), (0, td)])
    b.poly([(x1, y0, top), (x1, y1, top), (x1, y1, top + lo), (x1, y0, top + hi)], (1, 0, 0), "M_Metal_Painted",
           [(y0, top), (y1, top), (y1, top + lo), (y0, top + hi)])
    b.poly([(x0, y1, top), (x0, y0, top), (x0, y0, top + hi), (x0, y1, top + lo)], (-1, 0, 0), "M_Metal_Painted",
           [(y1, top), (y0, top), (y0, top + hi), (y1, top + lo)])
    b.poly([(x1, y0, top), (x0, y0, top), (x0, y0, top + hi), (x1, y0, top + hi)], (0, -1, 0), "M_Frame",
           [(0, 0), (tw, 0), (tw, hi), (0, hi)])
    b.poly([(x0, y1, top), (x1, y1, top), (x1, y1, top + lo), (x0, y1, top + lo)], (0, 1, 0), "M_Metal_Painted",
           [(0, 0), (tw, 0), (tw, lo), (0, lo)])
    if lod == 0:
        for k in range(1, 6):   # slot lines in the front blade
            fbox(b, Face((x1, y0, top), (-1, 0, 0), (0, -1, 0), tw, hi), 0.15, tw - 0.15, k * hi / 6 - 0.04, k * hi / 6 + 0.04, -0.06, 0.0, "M_Metal_Painted")
        b.box((-0.15, y0 + td * 0.5 - 0.15, top + 5.0), (0.15, y0 + td * 0.5 + 0.15, top + 5.0 + 11.0), "M_Metal_Painted")
        b.box((-0.25, y0 + td * 0.5 - 0.25, top + 16.0), (0.25, y0 + td * 0.5 + 0.25, top + 16.5), "M_Aircraft_Red")
    vol = [(-W / 2, W / 2, 0.0, D, 0.0, Hp), (x0, x1, y0, y1, Hp, top + 2.0)]
    return b, vol, [], top + hi


def t_drum(sp, vr, lod, rng):
    """04 drum: 14-sided glass cylinder on a rectangular podium, metal rings every few floors."""
    b = Builder()
    W, D = sp["W"], sp["D"]
    Hp = podium(b, rng, lod, W, D, 3, vr["podium"], vr["base"], vr, lobby_w=9.0)
    R, n = sp["R"], (14 if lod == 0 else 8)   # fewer facets in LOD1 (kit rule: LOD1 <= 30 % of LOD0)
    cx, cy = 0.0, sp["cy"]
    top = drum(b, rng, lod, cx, cy, R, n, Hp, sp["floors"], FLOOR, 2.8, 0.38, vr["wall"], vr)
    if lod == 0:   # crown ring and a lighter cap
        pts = [(cx + (R + 0.35) * math.cos(2 * math.pi * k / n), cy + (R + 0.35) * math.sin(2 * math.pi * k / n)) for k in range(n)]
        for k in range(n):
            p0, p1 = pts[k], pts[(k + 1) % n]
            a = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
            nn = (math.sin(a), -math.cos(a), 0)
            b.poly([(p0[0], p0[1], top), (p1[0], p1[1], top), (p1[0], p1[1], top + 2.4), (p0[0], p0[1], top + 2.4)], nn, "M_Metal_Painted")
        b.poly([(p[0], p[1], top + 2.4) for p in pts], (0, 0, 1), "M_Roof_Bitumen")
        roof_kit(b, rng, lod, cx - R * 0.6, cx + R * 0.6, cy - R * 0.6, cy + R * 0.6, top + 2.4, screen=False, bmu=False)
    vol = [(-W / 2, W / 2, 0.0, D, 0.0, Hp)]
    return b, vol, [(cx, cy, R, n, Hp, top + 2.4)], top


def t_twin(sp, vr, lod, rng):
    """05 twin blocks: two towers of different height on one podium, glazed link bridge between them."""
    b = Builder()
    W, D = sp["W"], sp["D"]
    Hp = podium(b, rng, lod, W, D, 3, vr["podium"], vr["base"], vr, lobby_w=10.0)
    wa, wb, gap = sp["wa"], sp["wb"], sp["gap"]
    xa0 = -(wa + gap + wb) / 2
    xa1 = xa0 + wa
    xb0 = xa1 + gap
    xb1 = xb0 + wb
    y0, td = sp["ty"], sp["td"]
    ta = block(b, rng, lod, xa0, xa1, y0, y0 + td, Hp, sp["fa"], FLOOR, 3.0, 0.4, vr["wall"], vr)
    tb = block(b, rng, lod, xb0, xb1, y0, y0 + td, Hp, sp["fb"], FLOOR, 3.0, 0.4, vr["wall2"], vr)
    if lod == 0:   # link bridge
        zl = Hp + 9 * FLOOR
        b.box((xa1, y0 + 2.0, zl), (xb0, y0 + td - 2.0, zl + 2 * FLOOR - 0.6), "M_Frame", top="M_Metal_Painted")
        for k in range(3):
            zz = zl + 0.9 + k * 1.1
            b.box((xa1, y0 + 1.95, zz), (xb0, y0 + 2.05, zz + 0.7), "M_CeilingStrip")
    roof_kit(b, rng, lod, xa0, xa1, y0, y0 + td, ta, bmu=False)
    roof_kit(b, rng, lod, xb0, xb1, y0, y0 + td, tb, screen=False)
    vol = [(-W / 2, W / 2, 0.0, D, 0.0, Hp), (xa0, xa1, y0, y0 + td, Hp, ta), (xb0, xb1, y0, y0 + td, Hp, tb)]
    return b, vol, [], max(ta, tb)


def t_mid(sp, vr, lod, rng):
    """06 mid-rise office: punched stone-panel facade with deep reveals and sun louvres, shorter, wide."""
    b = Builder()
    W, D, S = sp["W"], sp["D"], sp["floors"]
    gh, fh = PODIUM_GH, 3.8
    H = gh + (S - 1) * fh
    detail = lod == 0
    f = Face((-W / 2, 0, 0), (1, 0, 0), (0, -1, 0), W, H)
    wall, base = vr["wall"], vr["base"]
    nb = max(4, int(round(W / 3.4)))
    ops = []
    cu = W / 2
    r = 0.35 if detail else 0.05
    ops.append(dict(kind="shop", u0=cu - 4.2, u1=cu - 1.25, v0=0.35, v1=gh - 0.45, r=r, glass="M_ShopGlass", wall=base, interior=True, q=kb.shop_quad(rng.randrange(4))))
    ops.append(dict(kind="shop", u0=cu + 1.25, u1=cu + 4.2, v0=0.35, v1=gh - 0.45, r=r, glass="M_ShopGlass", wall=base, interior=True, q=kb.shop_quad(rng.randrange(4))))
    for u0, u1 in ((cu - 1.25, cu), (cu, cu + 1.25)):
        ops.append(dict(kind="door", u0=u0 + 0.04, u1=u1 - 0.04, v0=0.0, v1=2.5, r=r, glass="M_Frame", wall=base))
        ops.append(dict(kind="shop", u0=u0 + 0.04, u1=u1 - 0.04, v0=2.6, v1=gh - 0.45, r=r, glass="M_ShopGlass", wall=base, interior=True, q=kb.shop_quad(rng.randrange(4))))
    sc = []
    for a, e in ((0.0, cu - 4.6), (cu + 4.6, W)):
        if e - a > 3.5:
            ops.append(dict(kind="shop", u0=a + 0.8, u1=e - 0.5, v0=0.5, v1=3.1, r=0.45 if detail else 0.1, glass="M_ShopGlass", wall=base, interior=True, q=kb.shop_quad(rng.randrange(4))))
            sc.append((a, e))
    bw = W / nb
    for fl in range(1, S):
        vb = gh + (fl - 1) * fh
        pf = min(0.95, rng.choice([0.04, 0.1, 0.25, 0.55, 0.85]))
        for bi in range(nb):
            t = kb.pick_tile(rng, pf, cool_p=0.5)
            cu2 = (bi + 0.5) * bw
            ops.append(dict(kind="win", u0=cu2 - 0.95, u1=cu2 + 0.95, v0=vb + 0.8, v1=vb + 2.75, r=0.34 if detail else 0.05, glass="M_WindowAtlas",
                            uv=kb.tile_uv(t), tile=t, wall=wall, bars=False, sill=bool(detail)))
    wall_decomp(b, f, ops, wall, base, gh)
    emit_ops(b, f, ops, detail)
    if detail:
        fbox(b, f, cu - 5.0, cu + 5.0, gh - 0.42, gh - 0.05, -1.3, 0.0, "M_Concrete_Smooth")
        for fl in range(1, S):
            vb = gh + (fl - 1) * fh + 2.75
            fbox(b, f, 0.0, W, vb, vb + 0.08, -0.5, 0.0, "M_Metal_Painted")   # sun louvre over each window row
        for a, e in sc:
            fbox(b, f, a, e, 3.2, 4.1, -0.15, 0.0, "M_SignBand")
            b.anchor("anchor_sign_%02d" % (len(b.anchors) + 1), f.P(0.5 * (a + e), 3.65, -0.2), f.N)
    for name, fc in (("right", Face((W / 2, 0, 0), (0, 1, 0), (1, 0, 0), D, H)), ("back", Face((W / 2, D, 0), (-1, 0, 0), (0, 1, 0), W, H)),
                     ("left", Face((-W / 2, D, 0), (0, -1, 0), (-1, 0, 0), D, H))):
        sops = kb.street_ops(fc, rng, detail and name != "back", "side", 0, 4, gh, fh, S, wall, base)
        wall_decomp(b, fc, sops, wall, base, gh)
        emit_ops(b, fc, sops, detail and name != "back")
    b.poly([(-W / 2, 0, H), (W / 2, 0, H), (W / 2, D, H), (-W / 2, D, H)], (0, 0, 1), "M_Roof_Bitumen")
    b.box((-W / 2 - 0.3, -0.3, H), (W / 2 + 0.3, D + 0.3, H + 0.5), "M_Concrete_Smooth", top="M_Roof_Bitumen")
    if lod == 0:   # low plant only: the engine's LED crown strip is built at the bounding box, so it must sit on this parapet
        for k in range(3):
            x = -W / 2 + 5.0 + k * 9.0
            b.box((x, D * 0.4, H + 0.5), (x + 4.0, D * 0.4 + 3.0, H + 1.9), "M_Metal_Painted")
    return b, [(-W / 2, W / 2, 0.0, D, 0.0, H + 0.5)], [], H


# ----------------------------------------------------------------------------- ship-city lane B: two more archetypes
def prism_faces(b, rng, lod, pts, z0, nfl, fh, bay_w, p_lit, wall, style, street_n=0.35):
    """Curtain walls on every edge of a counter-clockwise plan polygon. Returns the top z."""
    H = nfl * fh
    n = len(pts)
    for k in range(n):
        p0, p1 = pts[k], pts[(k + 1) % n]
        ax, ay = p1[0] - p0[0], p1[1] - p0[1]
        w = math.hypot(ax, ay)
        if w < 0.5:
            continue
        A = (ax / w, ay / w, 0.0)
        N = (A[1], -A[0], 0.0)
        f = Face((p0[0], p0[1], z0), A, N, w, H)
        if lod == 1 and w < 6.0 and nfl % 2 == 0:   # LOD1: the narrow cut corners get panes two floors tall (half the windows, same height)
            curtain(b, rng, lod, f, nfl // 2, fh * 2.0, bay_w, p_lit, wall, detail=False, style=style)
        else:
            curtain(b, rng, lod, f, nfl, fh, bay_w, p_lit, wall, detail=(N[1] < street_n and w >= 6.0), style=style)   # no mullions or deep reveals on the narrow cut corners
    return z0 + H


def t_chamfer(sp, vr, lod, rng):
    """07 chamfer: glass shaft with 45 degree cut corners (eight curtain faces) and vertical fins, a stepped crown with a blade."""
    b = Builder()
    W, D = sp["W"], sp["D"]
    Hp = podium(b, rng, lod, W, D, 3, vr["podium"], vr["base"], vr, lobby_w=9.0)
    tw, td, y0, c = sp["tw"], sp["td"], sp["ty"], sp["c"]
    x0, x1, y1 = -tw / 2, tw / 2, y0 + td
    plan = [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]
    top = prism_faces(b, rng, lod, plan, Hp, sp["floors"], FLOOR, 2.7, 0.4, vr["wall"], vr)
    b.poly([(p[0], p[1], top) for p in plan], (0, 0, 1), "M_Roof_Bitumen")
    # crown: a three floor setback octagon in painted metal with a slot band, then the plant
    k = 2.2
    cp = [(x0 + k + c * 0.7, y0 + k), (x1 - k - c * 0.7, y0 + k), (x1 - k, y0 + k + c * 0.7), (x1 - k, y1 - k - c * 0.7),
          (x1 - k - c * 0.7, y1 - k), (x0 + k + c * 0.7, y1 - k), (x0 + k, y1 - k - c * 0.7), (x0 + k, y0 + k + c * 0.7)]
    for i in range(len(cp)):
        p0, p1 = cp[i], cp[(i + 1) % len(cp)]
        ax, ay = p1[0] - p0[0], p1[1] - p0[1]
        w = math.hypot(ax, ay)
        A = (ax / w, ay / w, 0.0)
        N = (A[1], -A[0], 0.0)
        quad_face(b, Face((p0[0], p0[1], top), A, N, w, 3 * FLOOR), 0.0, w, 0.0, 3 * FLOOR, 0.0, "M_Metal_Painted")
        if lod == 0:
            quad_face(b, Face((p0[0], p0[1], top), A, N, w, 3 * FLOOR), 0.4, w - 0.4, FLOOR * 1.2, FLOOR * 1.2 + 0.7, -0.05, "M_Frame")
    ztop = top + 3 * FLOOR
    b.poly([(p[0], p[1], ztop) for p in cp], (0, 0, 1), "M_Roof_Bitumen")
    if lod == 0:
        b.box((-0.2, y0 + td / 2 - 0.2, ztop), (0.2, y0 + td / 2 + 0.2, ztop + 14.0), "M_Metal_Painted")
        b.box((-0.3, y0 + td / 2 - 0.3, ztop + 14.0), (0.3, y0 + td / 2 + 0.3, ztop + 14.6), "M_Aircraft_Red")
    vol = [(-W / 2, W / 2, 0.0, D, 0.0, Hp), (x0, x1, y0, y1, Hp, top + 3 * FLOOR)]
    return b, vol, [], ztop


def t_twist(sp, vr, lod, rng):
    """08 twist: the shaft is stacked storeys-blocks of equal plan, each turned a few degrees from the one below, so the corners
    spiral and every block overhangs a ledge. Rectangular podium and canopy below."""
    b = Builder()
    W, D = sp["W"], sp["D"]
    Hp = podium(b, rng, lod, W, D, 3, vr["podium"], vr["base"], vr, lobby_w=9.0)
    tw, td, y0 = sp["tw"], sp["td"], sp["ty"]
    cx, cy = 0.0, y0 + td / 2
    z = Hp
    vol = [(-W / 2, W / 2, 0.0, D, 0.0, Hp)]
    segs = sp["segs"]
    for sgi in range(segs):
        ang = math.radians(sp["rot"] * sgi)
        ca, sa = math.cos(ang), math.sin(ang)
        pts = []
        for (px, py) in ((-tw / 2, -td / 2), (tw / 2, -td / 2), (tw / 2, td / 2), (-tw / 2, td / 2)):
            pts.append((cx + px * ca - py * sa, cy + px * sa + py * ca))
        top = prism_faces(b, rng, lod, pts, z, sp["seg_floors"], FLOOR, 3.0, 0.4, vr["wall"], vr)
        b.poly([(p[0], p[1], top) for p in pts], (0, 0, 1), "M_Roof_Bitumen")
        if lod == 0:   # a slim metal ledge band where the block turns
            ring = [(cx + (px * 1.012) * ca - (py * 1.012) * sa, cy + (px * 1.012) * sa + (py * 1.012) * ca) for (px, py) in ((-tw / 2, -td / 2), (tw / 2, -td / 2), (tw / 2, td / 2), (-tw / 2, td / 2))]
            for i in range(4):
                p0, p1 = ring[i], ring[(i + 1) % 4]
                ax, ay = p1[0] - p0[0], p1[1] - p0[1]
                w = math.hypot(ax, ay)
                A = (ax / w, ay / w, 0.0)
                N = (A[1], -A[0], 0.0)
                quad_face(b, Face((p0[0], p0[1], z), A, N, w, 0.7), 0.0, w, 0.0, 0.7, -0.12, "M_Metal_Painted")
        half = 0.5 * max(tw, td) * (abs(ca) + abs(sa)) * 0.92
        vol.append((cx - half, cx + half, cy - half, cy + half, z, top))
        z = top
    roof_kit(b, rng, lod, cx - tw * 0.35, cx + tw * 0.35, cy - td * 0.35, cy + td * 0.35, z, screen=False)
    # LOD2 hull: the turn is invisible from afar, so the shaft is two boxes (lower and upper half), not one per block
    if len(vol) > 3:
        shaft = vol[1:]
        half = len(shaft) // 2
        merged = []
        for grp in (shaft[:half], shaft[half:]):
            merged.append((min(g[0] for g in grp), max(g[1] for g in grp), min(g[2] for g in grp), max(g[3] for g in grp), grp[0][4], grp[-1][5]))
        vol = [vol[0]] + merged
    return b, vol, [], z


# ----------------------------------------------------------------------------- specs
FAMILIES = [
    dict(id="bld_mt_slab", fn=t_slab, kind="tower", tags=["maslak", "office", "fin_wall", "podium"],
         a=dict(W=36.0, D=30.0, tw=30.0, td=20.0, ty=7.0, floors=26, storeys=30,
                vr=dict(wall="M_Metal_Painted", podium="M_Concrete_Panels", base="M_Concrete_Smooth", fins=0.5, fin_over=0.0, spandrel=1.0)),
         b=dict(W=32.0, D=28.0, tw=26.0, td=18.0, ty=6.0, floors=32, storeys=36,
                vr=dict(wall="M_Concrete_Smooth", podium="M_Concrete_Smooth", base="M_Concrete_Stained", bands=(0.4, 0.3), spandrel=1.0)),
         c=dict(W=28.0, D=26.0, tw=22.0, td=16.0, ty=5.0, floors=22, storeys=26,
                vr=dict(wall="M_Metal_Painted", podium="M_Concrete_Panels", base="M_Concrete_Smooth", fins=0.35, spandrel=1.1))),
    dict(id="bld_mt_stepped", fn=t_stepped, kind="tower", tags=["maslak", "office", "setback", "terraces"],
         a=dict(W=34.0, D=32.0, steps=[(28.0, 24.0, 5.0, 14), (20.0, 18.0, 8.0, 10), (12.0, 12.0, 11.0, 5)], storeys=32,
                vr=dict(wall="M_Metal_Painted", podium="M_Concrete_Stained", base="M_Concrete_Smooth", bands=(0.35, 0.25), spandrel=0.95)),
         b=dict(W=30.0, D=30.0, steps=[(26.0, 22.0, 4.0, 18), (16.0, 14.0, 8.0, 8)], storeys=29,
                vr=dict(wall="M_Concrete_Smooth", podium="M_Concrete_Panels", base="M_Concrete_Stained", fins=0.35, spandrel=1.1)),
         c=dict(W=26.0, D=26.0, steps=[(22.0, 20.0, 3.0, 12), (14.0, 12.0, 6.0, 6)], storeys=21,
                vr=dict(wall="M_Metal_Painted", podium="M_Concrete_Smooth", base="M_Concrete_Stained", bands=(0.3, 0.2), spandrel=1.0))),
    dict(id="bld_mt_sloped", fn=t_sloped, kind="tower", tags=["maslak", "office", "slender", "sloped_crown"],
         a=dict(W=26.0, D=26.0, tw=19.0, td=19.0, ty=5.0, floors=30, storeys=32,
                vr=dict(wall="M_Metal_Painted", podium="M_Concrete_Smooth", base="M_Concrete_Stained", fins=0.4, fin_over=0.0, spandrel=1.0)),
         b=dict(W=24.0, D=24.0, tw=17.0, td=17.0, ty=4.0, floors=24, storeys=26,
                vr=dict(wall="M_Concrete_Smooth", podium="M_Concrete_Panels", base="M_Concrete_Stained", bands=(0.35, 0.22), spandrel=1.0)),
         c=dict(W=22.0, D=24.0, tw=15.0, td=15.0, ty=4.0, floors=20, storeys=22,
                vr=dict(wall="M_Metal_Painted", podium="M_Concrete_Smooth", base="M_Concrete_Stained", fins=0.35, spandrel=1.0))),
    dict(id="bld_mt_drum", fn=t_drum, kind="tower", tags=["maslak", "office", "round", "rings"],
         a=dict(W=34.0, D=34.0, R=12.0, cy=18.0, floors=26, storeys=29,
                vr=dict(wall="M_Metal_Painted", podium="M_Concrete_Smooth", base="M_Concrete_Stained", ring=4, spandrel=1.0)),
         b=dict(W=30.0, D=30.0, R=10.0, cy=16.0, floors=20, storeys=23,
                vr=dict(wall="M_Concrete_Smooth", podium="M_Concrete_Panels", base="M_Concrete_Stained", ring=5, spandrel=1.0)),
         c=dict(W=26.0, D=26.0, R=9.0, cy=14.0, floors=16, storeys=19,
                vr=dict(wall="M_Metal_Painted", podium="M_Concrete_Smooth", base="M_Concrete_Stained", ring=4, spandrel=1.0))),
    dict(id="bld_mt_twin", fn=t_twin, kind="tower", tags=["maslak", "office", "twin", "link_bridge"],
         a=dict(W=44.0, D=30.0, wa=17.0, wb=19.0, gap=4.0, ty=5.0, td=22.0, fa=26, fb=20, storeys=30,
                vr=dict(wall="M_Metal_Painted", wall2="M_Concrete_Smooth", podium="M_Concrete_Stained", base="M_Concrete_Smooth", bands=(0.3, 0.2), spandrel=1.0)),
         b=dict(W=40.0, D=28.0, wa=15.0, wb=17.0, gap=4.0, ty=4.0, td=20.0, fa=18, fb=24, storeys=28,
                vr=dict(wall="M_Concrete_Smooth", wall2="M_Metal_Painted", podium="M_Concrete_Panels", base="M_Concrete_Stained", fins=0.35, spandrel=1.0))),
    dict(id="bld_mt_mid", fn=t_mid, kind="mid", tags=["maslak", "office", "midrise", "punched"],
         a=dict(W=40.0, D=22.0, floors=11, storeys=11,
                vr=dict(wall="M_Concrete_Panels", podium="M_Concrete_Panels", base="M_Concrete_Stained")),
         b=dict(W=34.0, D=24.0, floors=15, storeys=15,
                vr=dict(wall="M_Plaster_Beige", podium="M_Concrete_Smooth", base="M_Concrete_Stained")),
         c=dict(W=26.0, D=22.0, floors=9, storeys=9,
                vr=dict(wall="M_Brick_Painted", podium="M_Concrete_Smooth", base="M_Concrete_Stained"))),
    dict(id="bld_mt_chamfer", fn=t_chamfer, kind="tower", tags=["maslak", "office", "chamfered", "fins"],
         a=dict(W=32.0, D=28.0, tw=24.0, td=20.0, ty=4.0, c=4.0, floors=30, storeys=34,
                vr=dict(wall="M_Metal_Painted", podium="M_Concrete_Smooth", base="M_Concrete_Stained", fins=0.45, spandrel=1.0)),
         b=dict(W=28.0, D=26.0, tw=20.0, td=18.0, ty=4.0, c=3.5, floors=24, storeys=28,
                vr=dict(wall="M_Concrete_Smooth", podium="M_Concrete_Panels", base="M_Concrete_Stained", bands=(0.35, 0.22), spandrel=1.0))),
    dict(id="bld_mt_twist", fn=t_twist, kind="tower", tags=["maslak", "office", "twisted", "ledges"],
         a=dict(W=30.0, D=28.0, tw=20.0, td=20.0, ty=4.0, segs=7, seg_floors=4, rot=4.0, storeys=32,
                vr=dict(wall="M_Metal_Painted", podium="M_Concrete_Smooth", base="M_Concrete_Stained", fins=0.35, spandrel=1.0)),
         b=dict(W=26.0, D=26.0, tw=17.0, td=17.0, ty=4.0, segs=6, seg_floors=4, rot=5.0, storeys=27,
                vr=dict(wall="M_Concrete_Smooth", podium="M_Concrete_Panels", base="M_Concrete_Stained", bands=(0.3, 0.2), spandrel=1.0))),
]


def main():
    os.makedirs(os.path.join(OUT, "textures"), exist_ok=True)
    cat = {"coords": "godot_y_up", "generator": "build_towers.py", "seed": SEED, "kit": "maslak_towers", "buildings": []}
    rep = {"buildings": {}}
    idx = 0
    for fam in FAMILIES:
        for vk in [k for k in ("a", "b", "c") if k in fam]:
            idx += 1
            if ONLY and fam["id"] not in ONLY:
                continue
            sp = dict(fam[vk])
            vr = sp.pop("vr")
            name = "%s_%s" % (fam["id"], vk)
            kb.clear_scene()
            root = kb.bpy.data.objects.new(name, None)
            kb.bpy.context.scene.collection.objects.link(root)
            lods, vol, drums = {}, None, []
            for lod in (0, 1):
                bl, vol, drums, top = fam["fn"](sp, vr, lod, random.Random(SEED + idx * 97 + lod))
                lods[lod] = bl
            hull_boxes = [(v[0], v[1], v[2], v[3], v[4], v[5]) for v in vol]
            wall_for_imp = dict(wall=vr["wall"])
            sp_imp = dict(storeys=sp["storeys"], W=max(v[1] - v[0] for v in vol) if vol else 20.0, D=max(v[3] - v[2] for v in vol) if vol else 20.0)
            ib, ie = kb.impostor_atlas(random.Random(SEED + idx * 131), sp_imp, wall_for_imp)
            kb.write_png(os.path.join(OUT, "textures", "impostor_%s_basecolor.png" % name), ib)
            kb.write_png(os.path.join(OUT, "textures", "impostor_%s_emissive.png" % name), ie)
            lods[2] = lod2_hull(hull_boxes, drums)
            objs, tri = [], {}
            for lod in (0, 1, 2):
                objs.append(kb.mesh_object("LOD%d" % lod, lods[lod], root))
                tri["LOD%d" % lod] = lods[lod].total_tris()
            (x0, x1), (y0, y1), (z0, z1) = kb.bounds(lods[0])
            objs.append(kb.mesh_object(name + "-colonly", kb._box_builder((x0, y0, z0), (x1, y1, z1)), root))
            anchors = []
            for an, p, n in lods[0].anchors:
                e = kb.bpy.data.objects.new(an, None)
                e.empty_display_size = 0.4
                e.location = p
                e.parent = root
                kb.bpy.context.scene.collection.objects.link(e)
                objs.append(e)
                anchors.append(dict(name=an, position=kb.to_godot(p), normal=kb.to_godot(n)))
            kb.export_glb(os.path.join(OUT, name + ".glb"), root, objs)
            mats = sorted(set(sum([list(lods[i].parts.keys()) for i in (0, 1, 2)], [])))
            cat["buildings"].append(dict(
                id=name, type=fam["id"], variant=vk, file=name + ".glb", district="maslak", tags=fam["tags"], storeys=sp["storeys"],
                width=round(x1 - x0, 3), depth=round(y1 - y0, 3), height=round(z1 - z0, 3), tris=tri, materials=mats,
                impostor_textures=["textures/impostor_%s_basecolor.png" % name, "textures/impostor_%s_emissive.png" % name],
                anchors=anchors,
                collider=dict(name=name + "-colonly", type="box", size=[round(x1 - x0, 3), round(z1 - z0, 3), round(y1 - y0, 3)],
                              center=kb.to_godot(Vector((0.5 * (x0 + x1), 0.5 * (y0 + y1), 0.5 * (z0 + z1)))))))
            rep["buildings"][name] = dict(tris=tri, lod1_ratio=round(tri["LOD1"] / max(1, tri["LOD0"]), 3), height_m=round(z1 - z0, 1),
                                          footprint=[round(x1 - x0, 1), round(y1 - y0, 1)], anchors=len(anchors),
                                          windows=lods[0].win_total)
            print("BUILT", name, tri, "h", round(z1 - z0, 1), "fp", round(x1 - x0, 1), round(y1 - y0, 1))
    json.dump(cat, open(os.path.join(OUT, "catalog.json"), "w"), indent=1)
    json.dump(rep, open(os.path.join(OUT, "report.json"), "w"), indent=1)


main()
