"""STREET EMPIRE - Dolapdere / Balat narrow houses (bld_ddh_*): 3-4 storey row houses, timber or rendered, projecting cumba.

Run (Blender 5.3, deterministic, CPU only):
  blender.exe --background --factory-startup --python build_dd_houses.py -- build [id ...]
Writes out/: <id>.glb (LOD0, LOD1, LOD2 impostor, -colonly box), textures/ (impostor atlases), catalog.json, report.json,
materials.json (QA copy only, see below). KIT_OUT=<dir> redirects the output.

Dolapdere-only module (concept parity plan 2026-12-07, P1): it imports the modular Istanbul kit and the building kit as read-only
helper libraries and never changes them. Every material name already exists in a shipped materials.json
(kits/istanbul, kits/buildings, yildirim/kit), so the GLBs bind in the game without a MaterialLibrary change; out/materials.json
only copies those records for the Blender QA renders.

What a house is (Balat / Dolapdere vernacular, drawn from public street photography, nothing copied):
- a masonry ground floor (rubble stone, brick or render) with a small shop whose glass sits 0.7 m behind the wall (P6: >= 0.6 m),
  a roll-down shutter (open, half or closed), a sign band (anchor_sign_01) and a panelled street door;
- upper floors in painted timber boarding or worn render, with a projecting cumba (0.8-1.0 m) carried on carved timber consoles,
  tall sash windows with louvred shutters in moulded casings (>= 0.15 m relief), floor bands and corner boards;
- a hipped tile roof with a deep eave; downpipe, wall AC, a satellite dish, laundry lines on brackets and sagging cables.
LOD1 (Low preset 35-110 m) keeps the cumba, corbels, reveals, casings, bands, laundry and dish: the read survives Low.
Conventions as the other kits: Blender metres, Z up, front faces -Y, origin = centre of the front wall at the pavement.
Anchors: anchor_sign_01 (shop fascia), anchor_cable_01/02 (eave corners, for cables strung across the street by the layout).
"""
import json
import math
import os
import random
import sys

_argv = sys.argv
sys.argv = ["x", "--", "noop"]            # importing the modular kit must not rebuild it
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "kit_istanbul_modular"))
import bpy  # noqa: E402,F401
from mathutils import Vector  # noqa: E402
import build_modular as bm  # noqa: E402
sys.argv = _argv

bb, bi, idt, ddf = bm.bb, bm.bi, bm.idt, bm.dd_families
OUT = os.environ.get("KIT_OUT") or os.path.join(HERE, "out")
TEXD = os.path.join(OUT, "textures")
bi.OUT, bi.TEXD = OUT, TEXD
SEED = 20261207
Z = Vector((0.0, 0.0, 1.0))
CORBEL = "M_Wood_Yali_Dark"
TAGS = ["istanbul", "dolapdere", "balat", "row_house", "cumba", "timber", "shops", "laundry", "cables"]

# cumba: (u0, u1, first floor, proj) in metres from the left wall; it runs from that floor to the eave.
# ground: shop side "L"/"R" (door on the other side), shutter "open" / "half" / "closed".
# win: windows per upper floor on the cumba face; flush: windows on the flush wall beside it (floor list per side).
SPECS = [
    dict(id="bld_ddh", variant="a1", name="A1 three-storey timber house, oxblood boards, full-width cumba on corbels, bakkal under a half shutter",
         W=5.6, D=9.0, F=3, GH=3.5, FH=2.9, base="M_Stone_Dark", wall="M_Wood_Oxblood", side="M_Brick_Red", trim="M_Plaster_Cream",
         shutter="M_Paint_Shutter_Green", cumba=(0.0, 5.6, 1, 0.9), win=2, shop="L", state="half", shop_mat="M_Dd_ShutterGreen",
         laundry=[1], dish=True, ac=1, patches=2, cables=2),
    dict(id="bld_ddh", variant="a2", name="A2 four-storey timber house, dark boards, three-floor cumba, closed workshop shutter",
         W=6.4, D=10.0, F=4, GH=3.6, FH=2.85, base="M_Brick_Red", wall="M_Wood_Yali_Dark", side="M_Plaster_Apt_Faded",
         trim="M_Plaster_Cream", shutter="M_Paint_Shutter_Green", cumba=(0.0, 6.4, 1, 1.0), win=2, shop="R", state="closed",
         shop_mat="M_Dd_ShutterRust", laundry=[2, 3], dish=True, ac=1, patches=3, cables=2),
    dict(id="bld_ddh", variant="b1", name="B1 three-storey rendered house, rust render with brick showing, off-centre cumba, open shop",
         W=6.0, D=9.5, F=3, GH=3.4, FH=2.95, base="M_Stone_Dark", wall="M_Plaster_Apt_Rust", side="M_Brick_Red",
         trim="M_Concrete_Smooth", shutter="M_Paint_Door_Blue", cumba=(1.9, 5.6, 1, 0.85), win=2, flush=1, shop="L", state="open",
         shop_mat="M_Dd_ShutterGrey", laundry=[2], dish=False, ac=1, patches=4, cables=1),
    dict(id="bld_ddh", variant="b2", name="B2 four-storey rendered house, washed-green render, two-floor cumba on the left, shuttered shop",
         W=7.0, D=10.5, F=4, GH=3.5, FH=2.9, base="M_Brick_Red", wall="M_Plaster_Apt_Wash", side="M_Plaster_Apt_Faded",
         trim="M_Concrete_Smooth", shutter="M_Paint_Shutter_Green", cumba=(0.3, 4.2, 2, 0.95), win=2, flush=1, shop="R",
         state="half", shop_mat="M_Dd_ShutterBlue", laundry=[1, 3], dish=True, ac=2, patches=3, cables=2),
    dict(id="bld_ddh", variant="c1", name="C1 narrow three-storey house, brick lower floors, timber cumba on the top floor only",
         W=5.0, D=8.5, F=3, GH=3.4, FH=2.9, base="M_Brick_Red", wall="M_Wood_Oxblood", side="M_Brick_Red", lower="M_Brick_Red",
         trim="M_Plaster_Cream", shutter="M_Paint_Shutter_Green", cumba=(0.0, 5.0, 2, 0.8), win=2, flush=1, shop="L",
         state="closed", shop_mat="M_Dd_ShutterGrey", laundry=[1], dish=True, ac=1, patches=2, cables=2),
]


# ----------------------------------------------------------------------------- small pieces
def wire(b, p0, p1, r, mat):
    """Square-section rod from p0 to p1 (4 sides, 8 triangles): cables, ropes."""
    p0, p1 = Vector(p0), Vector(p1)
    d = (p1 - p0).normalized()
    a = d.cross(Z if abs(d.z) < 0.9 else Vector((1.0, 0.0, 0.0))).normalized() * r
    c = d.cross(a).normalized() * r
    ring = [a + c, a - c, -a - c, -a + c]
    for k in range(4):
        q0, q1 = ring[k], ring[(k + 1) % 4]
        n = (q0 + q1).normalized()
        b.poly([p0 + q0, p0 + q1, p1 + q1, p1 + q0], n, mat)


def sag_cable(b, f, u0, u1, v, t, sag, r, mat, n=8):
    pts = [f.P(u0 + (u1 - u0) * k / n, v - sag * 4.0 * (k / n) * (1.0 - k / n), t) for k in range(n + 1)]
    for p, q in zip(pts[:-1], pts[1:]):
        wire(b, p, q, r, mat)


def laundry_line(b, f, u0, u1, v, reach, rng, detail):
    """Two steel brackets out of the wall under a window, a rope between them and garments hanging from it."""
    for uu in (u0, u1 - 0.04):
        bb.fbox(b, f, uu, uu + 0.04, v - 0.04, v, -reach, 0.0, "M_Metal_Painted")
    bb.fbox(b, f, u0, u1, v - 0.03, v - 0.01, -reach, -reach + 0.02, "M_Frame")
    x = u0 + 0.12
    step = (0.08, 0.2) if detail else (0.25, 0.4)
    while x < u1 - 0.4:
        w = rng.uniform(0.3, 0.55)
        h = rng.uniform(0.4, 0.85)
        b.poly([f.P(x, v - 0.02 - h, -reach + 0.01), f.P(x + w, v - 0.02 - h, -reach + 0.01),
                f.P(x + w, v - 0.03, -reach + 0.01), f.P(x, v - 0.03, -reach + 0.01)], f.N, rng.choice(bm.CLOTH))
        x += w + rng.uniform(*step)


def corbels(b, f, u0, u1, vb, proj, detail):
    """Timber consoles under the cumba, one at each end and about every 1.4 m: a flat top under the soffit and a scooped
    quarter-ellipse underside from the tip (0.14 m deep) back to the wall (0.95 m down). The stacked boxes of the first
    version read as stair-stepped pixel blocks from the race camera (independent score 2026-12-08); the curve reads as a
    carved bracket on LOD0 (6 segments) and LOD1 (3)."""
    n = max(1, int(round((u1 - u0) / 1.4)))
    segs = 6 if detail else 3
    tip, drop, hw = 0.14, 0.95, 0.07
    # profile: (outward m, height under vb) from the wall to the tip
    prof = []
    for k in range(segs + 1):
        th = math.pi - (math.pi / 2) * k / segs
        x = 1.0 + math.cos(th)
        prof.append((proj * x, drop - (drop - tip) * math.sin(th)))
    for k in range(n + 1):
        uc = min(max(u0 + (u1 - u0) * k / n, u0 + 0.1), u1 - 0.1)
        ua, ub = uc - hw, uc + hw
        for (x0, d0), (x1, d1) in zip(prof[:-1], prof[1:]):
            for u, sgn in ((ua, -1.0), (ub, 1.0)):     # side faces, one trapezoid per segment
                b.poly([f.P(u, vb, -x0), f.P(u, vb, -x1), f.P(u, vb - d1, -x1), f.P(u, vb - d0, -x0)], f.A * sgn, CORBEL)
            # underside: faces down and out
            nrm = (f.N * (d0 - d1) - Vector((0.0, 0.0, 1.0)) * (x1 - x0)).normalized()
            b.poly([f.P(ua, vb - d0, -x0), f.P(ub, vb - d0, -x0), f.P(ub, vb - d1, -x1), f.P(ua, vb - d1, -x1)], nrm, CORBEL)
        xe, de = prof[-1]
        b.poly([f.P(ua, vb, -xe), f.P(ub, vb, -xe), f.P(ub, vb - de, -xe), f.P(ua, vb - de, -xe)], f.N, CORBEL)   # end grain


def windows(ops, rng, f, us, v0, v1, w, wall, detail, p=0.45):
    for uc in us:
        bi.win_op(ops, rng, uc - w / 2, uc + w / 2, v0, v1, wall, p, detail, shut=True)


def frames(b, f, ops, sp, detail):
    wins = [o for o in ops if o["kind"] == "win"]
    if detail:
        bi.win_frames(b, f, wins, sp["trim"], sp["shutter"], True)
        return
    ddf.lod1_frames(b, f, ops, sp["trim"])
    for j, o in enumerate(wins):                         # LOD1 shutter leaves, same open / closed / none rhythm as win_frames
        u0, u1, v0, v1 = o["u0"], o["u1"], o["v0"], o["v1"]
        if j % 3 == 0:
            bb.fbox(b, f, u0 - 0.15, u0 - 0.11, v0, v1, -0.45, 0.0, sp["shutter"])
        elif j % 3 == 1:
            w = 0.5 * (u1 - u0)
            bb.fbox(b, f, u0 - 0.12 - w, u0 - 0.12, v0, v1, -0.06, 0.0, sp["shutter"])
            bb.fbox(b, f, u1 + 0.12, u1 + 0.12 + w, v0, v1, -0.06, 0.0, sp["shutter"])


# ----------------------------------------------------------------------------- the house
def build_house(sp, lod, rng):
    b = bb.Builder()
    detail = lod == 0
    W, D, F, GH, FH = sp["W"], sp["D"], sp["F"], sp["GH"], sp["FH"]
    zs = [0.0] + [GH + i * FH for i in range(F - 1)]
    ze = GH + (F - 1) * FH
    faces = bm.faces_of(W, D, ze)
    front = faces["front"]
    wall, trim, base = sp["wall"], sp["trim"], sp["base"]
    ca, cb, cf, P = sp["cumba"]
    vb = zs[cf] - 0.1                                     # cumba floor sits on the slab of its first storey
    full = ca <= 0.05 and cb >= W - 0.05

    # ---- front wall: ground floor shop and door, flush windows beside the cumba (or below it)
    ops = []
    dw = 1.1
    if sp["shop"] == "L":
        su0, su1, du = 0.45, W - dw - 0.75, W - dw - 0.4
    else:
        su0, su1, du = dw + 0.75, W - 0.45, 0.4
    OH = GH - 0.75
    ops.append(dict(kind="shop", u0=su0, u1=su1, v0=0.12, v1=OH, r=0.7, glass="M_ShopGlass", wall=base, interior=True,
                    q=bb.shop_quad(rng.randrange(4))))
    door = dict(kind="door", u0=du, u1=du + dw, v0=0.0, v1=2.45, r=0.3 if detail else 0.2, glass="M_Paint_Door_Blue", wall=base)
    ops.append(door)
    lower = sp.get("lower", wall)
    for fl in range(1, F):
        v0, v1 = zs[fl] + 0.75, zs[fl] + FH - 0.45
        if fl < cf:                                       # storeys under a top-floor cumba: windows across the whole front
            windows(ops, rng, front, [W * (k + 0.5) / sp["win"] for k in range(sp["win"])], v0, v1, 0.85, lower, detail)
        else:
            if ca > 1.2:
                windows(ops, rng, front, [ca / 2.0], v0, v1, 0.8, wall, detail)
            if W - cb > 1.2:
                windows(ops, rng, front, [(cb + W) / 2.0], v0, v1, 0.8, wall, detail)
    if not detail:
        ddf.lod1_deepen(ops)
    # wall material: base under the ground floor head, "lower" for storeys under a top-floor cumba, wall above
    bb.wall_decomp(b, front, ops, wall if cf == 1 else lower, base, GH)
    bb.emit_ops(b, front, ops, True)                      # reveals on both LODs: the shop recess and the window depth read on Low
    frames(b, front, ops, sp, detail)
    for o in ops:
        if o["kind"] == "door" and detail:
            idt.door_panels(b, front, o, trim)
    # sign band, door head, plinth, belt course over the masonry
    bb.fbox(b, front, su0 - 0.12, su1 + 0.12, OH + 0.08, GH - 0.18, -0.1, 0.0, "M_SignBand")
    if detail:
        b.anchor("anchor_sign_01", front.P(0.5 * (su0 + su1), OH + 0.4, -0.12), front.N)
        bb.fbox(b, front, door["u0"] - 0.14, door["u1"] + 0.14, door["v1"], door["v1"] + 0.16, -0.12, 0.0, trim)
        bb.fbox(b, front, 0.0, W, 0.0, 0.22, -0.07, 0.0, "M_Concrete_Stained")
        for uu in (su0 - 0.12, su1):
            bb.fbox(b, front, uu, uu + 0.12, 0.0, OH + 0.08, -0.1, 0.0, trim)
        idt.lantern(b, front, door["u1"] + 0.22, 2.0, "M_Metal_Painted")
    bb.fbox(b, front, -0.04, W + 0.04, GH - 0.18, GH + 0.02, -0.14, 0.0, trim)
    if detail and "Stone" in base:                          # rubble-stone ground floor: coursed blocks around the openings
        cur = 0.0
        for (a, c) in sorted((o["u0"] - 0.12, o["u1"] + 0.12) for o in ops if o["v0"] < 1.0) + [(W, W)]:
            if a - cur > 0.15:
                bm.rusticate(b, front, cur, a, 0.24, GH - 0.2, base, course=0.38, proud=0.04)
            cur = max(cur, c)
    state = sp["state"]
    if state != "open":
        bm.roll_shutter(b, front, su0, su1, OH, 1.55 if state == "half" else 0.12, sp["shop_mat"], detail)
    else:
        bb.fbox(b, front, su0, su1, OH - 0.42, OH, 0.04, 0.36, sp["shop_mat"])          # rolled-up housing only
    for fl in range(2, cf + 1) if cf > 1 else ():
        bb.fbox(b, front, -0.03, W + 0.03, zs[fl] - 0.12, zs[fl] + 0.06, -0.1, 0.0, trim)

    # ---- the cumba: a box carried out over the pavement from storey cf to the eave
    fc = bb.Face((-W / 2 + ca, -P, vb), (1, 0, 0), (0, -1, 0), cb - ca, ze - vb)
    cw = cb - ca
    cops = []
    for fl in range(cf, F):
        v0, v1 = zs[fl] - vb + 0.72, zs[fl] - vb + FH - 0.42
        n = sp["win"]
        windows(cops, rng, fc, [cw * (k + 0.5) / n for k in range(n)], v0, v1, min(0.85, cw / n - 0.55), wall, detail, p=0.5)
    if not detail:
        ddf.lod1_deepen(cops)
    bb.wall_decomp(b, fc, cops, wall, wall, 0.0)
    if detail and "Wood" in wall:                         # clapboard courses proud of the boarding, cut around the casings
        idt.siding(b, fc, [(o["u0"] - 0.15, o["u1"] + 0.15, o["v0"] - 0.15, o["v1"] + 0.28) for o in cops], cb - ca, 0.32,
                   ze - vb - 0.32, wall, course=0.34, margin=0.0, t0=-0.025)
    bb.emit_ops(b, fc, cops, True)
    frames(b, fc, cops, sp, detail)
    x0, x1 = -W / 2 + ca, -W / 2 + cb
    for x, nx in ((x0, -1.0), (x1, 1.0)):                 # return walls of the box
        b.poly([(x, -P, vb), (x, 0.0, vb), (x, 0.0, ze), (x, -P, ze)], (nx, 0, 0), wall)
    b.poly([(x0, -P, vb), (x1, -P, vb), (x1, 0.0, vb), (x0, 0.0, vb)], -Z, CORBEL)          # soffit
    corbels(b, front, ca, cb, vb, P, detail)
    H = ze - vb
    bb.fbox(b, fc, -0.04, cw + 0.04, 0.0, 0.3, -0.08, 0.0, trim)                            # apron board
    bb.fbox(b, fc, -0.05, cw + 0.05, H - 0.3, H, -0.1, 0.0, trim)                           # frieze under the eave
    for fl in range(cf + 1, F):
        bb.fbox(b, fc, -0.03, cw + 0.03, zs[fl] - vb - 0.1, zs[fl] - vb + 0.1, -0.07, 0.0, trim)   # floor band
    for uu in (0.0, cw - 0.16):
        bb.fbox(b, fc, uu, uu + 0.16, 0.0, H, -0.05, 0.0, trim)                            # corner boards
    if detail and "Wood" not in wall:                       # rendered cumba: stone quoins and a dentil course under the frieze
        for side_u in (0.0, cw):
            v, k = 0.35, 0
            while v < H - 0.45:
                h, wq = (0.42, 0.42) if k % 2 == 0 else (0.3, 0.26)
                ua = side_u if side_u == 0.0 else side_u - wq
                bb.fbox(b, fc, ua, ua + wq, v, min(v + h, H - 0.4), -0.08, 0.0, trim)
                v += h + 0.04
                k += 1
        u = 0.25
        while u < cw - 0.25:
            bb.fbox(b, fc, u, u + 0.12, H - 0.42, H - 0.3, -0.16, -0.1, trim)
            u += 0.32
    if detail and cw > 2.5:                                 # boarded pilaster between the windows
        bb.fbox(b, fc, cw / 2 - 0.07, cw / 2 + 0.07, 0.3, H - 0.3, -0.04, 0.0, trim)

    # ---- sides (party walls) and back
    for name in ("left", "right"):
        bb.wall_decomp(b, faces[name], [], sp["side"], sp["side"], 0.0)
    fbk = faces["back"]
    bops = bi.plain_ops(rng, fbk, False, [1.0] + [z + 0.75 for z in zs[1:]], max(1, int(W / 3.0)), sp["side"], 0.35, 0.8, FH - 1.2)
    bb.wall_decomp(b, fbk, bops, sp["side"], sp["side"], 0.0)
    bb.emit_ops(b, fbk, bops, False)

    # ---- roof: hipped tiles over the house; it covers the cumba when the cumba is full width
    y0 = -P if full else 0.0
    zr = bi.hip_roof(b, -W / 2, W / 2, y0, D, ze, 26, 0.5, 0.25, 0.35, "M_Roof_Tile", trim, detail)
    if not full:                                           # lean-to tiles over a part-width cumba, eave board
        b.poly([(x0 - 0.1, -P - 0.35, ze + 0.02), (x1 + 0.1, -P - 0.35, ze + 0.02), (x1 + 0.1, 0.0, ze + 0.38), (x0 - 0.1, 0.0, ze + 0.38)],
               (0, -0.5, 1), "M_Roof_Tile")
        bb.fbox(b, fc, -0.1, cw + 0.1, H - 0.02, H + 0.08, -0.37, 0.0, trim)
    if detail:
        bi.chimney(b, W * 0.25, D * 0.6, ze + 0.4, zr - ze + 0.5)

    # ---- dressing that reads from the race camera
    for fl in sp["laundry"]:                               # line at sill height, garments hang over the band below the windows
        v = zs[fl] + 0.62
        if fl >= cf:
            laundry_line(b, front, ca + 0.25, cb - 0.25, v, P + 0.5, rng, detail)
        else:
            laundry_line(b, front, 0.3, W - 0.3, v, 0.55, rng, detail)
    if sp["dish"]:
        bm.tilted_dish(b, x1 - 0.5 if full else x0 + 0.5, -P - 0.12, ze - 0.55, 0.34, rng)
    for k in range(sp["ac"]):
        if ca > 1.2 and k == 0:
            bm.ac_wall(b, front, 0.25, zs[cf] + 0.2)
        else:
            fl = min(F - 1, cf + k)
            bm.ac_wall(b, fc, cw * 0.5 - 0.41, zs[fl] - vb + 0.12)
    if detail:
        idt.downpipe(b, front, W - 0.16 if sp["shop"] == "L" else 0.07, 0.12, ze - 0.1, "M_Metal_Painted")
        for k in range(sp["patches"]):                         # replaced boards / flaked render showing brick
            mat = "M_Wood_Yali_Dark" if "Wood" in wall else "M_Brick_Red"
            uc = rng.uniform(0.6, cw - 0.6)
            vc = rng.uniform(0.5, H - 0.6)
            ddf.wall_patch(b, fc, uc, vc, rng.uniform(0.25, 0.5), rng.uniform(0.3, 0.7), mat, rng)
        if "Wood" not in wall:
            for uu in (0.4, cw - 0.5):
                ddf.streak(b, fc, uu, H - 0.35, rng.uniform(1.4, 2.6), 0.08, "M_Concrete_Stained")
        for k in range(sp["cables"]):                          # service cables sagging across the front, a drop to the meter
            v = GH + 0.25 + 0.18 * k
            sag_cable(b, front, -0.1, W + 0.1, v, -0.06 - 0.03 * k, 0.22 + 0.1 * k, 0.012, "M_Frame")
        wire(b, front.P(0.3, GH + 0.2, -0.06), front.P(0.3, 1.6, -0.06), 0.014, "M_Frame")
        bb.fbox(b, front, 0.18, 0.48, 1.25, 1.65, -0.14, 0.0, "M_Metal_Painted")           # meter box
        b.anchor("anchor_cable_01", front.P(0.05, ze - 0.2, -P), front.N)
        b.anchor("anchor_cable_02", front.P(W - 0.05, ze - 0.2, -P), front.N)
    return b, ze


# ----------------------------------------------------------------------------- export
def write_qa_materials(used):
    """QA copy of the records the Blender renders need; the game binds these names from the shipped kit files."""
    src = {}
    for p in ("kit_istanbul_modular/out/materials.json", "../../game/assets/world/kits/istanbul/materials.json",
              "../../game/assets/world/kits/buildings/materials.json"):
        path = os.path.join(HERE, "..", p)
        if os.path.isfile(path):
            for k, v in json.load(open(path, encoding="utf-8"))["materials"].items():
                src.setdefault(k, v)
    mats = {k: src[k] for k in sorted(used) if k in src}
    with open(os.path.join(OUT, "materials.json"), "w", newline="\n") as fh:
        json.dump({"coords": "godot_y_up", "generator": "build_dd_houses.py", "materials": mats,
                   "notes": "QA copy for render_modular.py only. Not loaded by the game: every name is bound from the shipped kit files."},
                  fh, indent=1)


def build_all(only):
    os.makedirs(TEXD, exist_ok=True)
    bm.register_slots()
    cat = {"coords": "godot_y_up", "generator": "build_dd_houses.py", "seed": SEED, "kit": "dd_houses",
           "source": "assets_src/world/kit_dd_houses/build_dd_houses.py", "buildings": [], "items": []}
    rep = {"buildings": {}}
    used = set()
    for idx, sp in enumerate(SPECS, start=1):
        name = "%s_%s" % (sp["id"], sp["variant"])
        if only and name not in only:
            continue
        l0, ze = build_house(sp, 0, random.Random(SEED + idx))
        l1, _ = build_house(sp, 1, random.Random(SEED + idx))
        spv = dict(sp, storeys=sp["F"])
        ib, ie = bb.impostor_atlas(random.Random(SEED + idx * 13), dict(storeys=sp["F"], W=sp["W"], D=sp["D"]), dict(wall=sp["wall"]))
        bb.write_png(os.path.join(TEXD, "impostor_%s_basecolor.png" % name), ib)
        bb.write_png(os.path.join(TEXD, "impostor_%s_emissive.png" % name), ie)
        l2 = bi.lod2_boxes([(-sp["W"] / 2, sp["W"] / 2, ze, ze)], sp["D"], "flat")
        used.update(bi.export_building(name, sp["id"], sp["variant"], "townhouse", {0: l0, 1: l1, 2: l2}, None, spv, None, TAGS, cat, rep))
    write_qa_materials(used)
    for v in rep["buildings"].values():                    # townhouses are small: LOD0 budget 2000-12000 (the apartman kit uses 3000)
        v["lod0_in_budget"] = 2000 <= v["lod0"] <= 12000
    rep["summary"] = dict(buildings=len(cat["buildings"]), all_lod1_ok=all(v["lod1_ok"] for v in rep["buildings"].values()),
                          all_lod0_in_budget=all(v["lod0_in_budget"] for v in rep["buildings"].values()))
    with open(os.path.join(OUT, "catalog.json"), "w", newline="\n") as fh:
        json.dump(cat, fh, indent=1)
    with open(os.path.join(OUT, "report.json"), "w", newline="\n") as fh:
        json.dump(rep, fh, indent=1)
    print("SUMMARY", json.dumps(rep["summary"]))


if "--" in _argv and _argv[_argv.index("--") + 1:][:1] == ["build"]:
    build_all(_argv[_argv.index("--") + 2:])
