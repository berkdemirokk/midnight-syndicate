"""Dolapdere identity pieces (bld_dd_f4, bld_dd_f5, bld_dd_g3): the auto-repair workshop dressing (oily forecourt, hand-painted sign
panel), the metalworks / warehouse frontage (family "metal") and the tyre-shop dressing of the narrow stone block.

Imported by build_modular.py (registers itself as `build_modular`, as city_families.py does). Same conventions: Blender metres, Z up,
front facade faces -Y, origin = centre of the front facade at the pavement; bb.Face(u across, v up, t depth, negative = outward).
Everything that stands in front of the facade stays within 1.3 m (the collider and the layout canopy reach), existing material slots only.
"""
import math

from mathutils import Vector

import build_modular as bm

bb, bi, idt = bm.bb, bm.bi, bm.idt
Z = Vector((0.0, 0.0, 1.0))
PAINT_BLUE, PAINT_RED, PAINT_OCHRE, PAINT_WHITE = "M_Paint_Door_Blue", "M_Awning_Red", "M_Apt_AwningOchre", "M_Dd_ClothWhite"


# ----------------------------------------------------------------------------- shared small pieces
def disc(b, f, uc, vc, r, t, mat, n=14, r_in=0.0):
    """Flat disc (or ring when r_in > 0) on a face at depth t, facing the street."""
    P = f.P
    if r_in <= 0.0:
        b.poly([P(uc + r * math.cos(2 * math.pi * k / n), vc + r * math.sin(2 * math.pi * k / n), t) for k in range(n)], f.N, mat)
        return
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        b.poly([P(uc + r * math.cos(a0), vc + r * math.sin(a0), t), P(uc + r * math.cos(a1), vc + r * math.sin(a1), t),
                P(uc + r_in * math.cos(a1), vc + r_in * math.sin(a1), t), P(uc + r_in * math.cos(a0), vc + r_in * math.sin(a0), t)], f.N, mat)


def wheel(b, f, uc, vc, r, t0, t1, n=12):
    """Standing wheel with its axle along the face normal: tyre drum (side quads), tread face ring, steel rim disc and hub."""
    P = f.P
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        am = 0.5 * (a0 + a1)
        nrm = f.A * math.cos(am) + Z * math.sin(am)
        b.poly([P(uc + r * math.cos(a0), vc + r * math.sin(a0), t0), P(uc + r * math.cos(a1), vc + r * math.sin(a1), t0),
                P(uc + r * math.cos(a1), vc + r * math.sin(a1), t1), P(uc + r * math.cos(a0), vc + r * math.sin(a0), t1)], nrm, "M_Dd_Tyre")
    disc(b, f, uc, vc, r, t0, "M_Dd_Tyre", n, r_in=0.62 * r)
    disc(b, f, uc, vc, 0.62 * r, t0 - 0.01, "M_Dd_ShutterGrey", n)
    disc(b, f, uc, vc, 0.2 * r, t0 - 0.02, "M_Frame", 6)


def wall_patch(b, f, uc, vc, ru, rv, mat, rng, t=-0.025, n=7):
    """Irregular patch laid on a wall (flaked render showing brick, damp stain, soot): an n-gon with jittered radii, a hair proud of the wall."""
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        j = rng.uniform(0.62, 1.18)
        pts.append(f.P(uc + math.cos(a) * ru * j, vc + math.sin(a) * rv * j, t))
    b.poly(pts, f.N, mat)


def streak(b, f, u, v_top, length, w, mat, t=-0.022):
    """Vertical run-off stain: a tapering strip hanging from v_top."""
    b.poly([f.P(u - w, v_top, t), f.P(u + w, v_top, t), f.P(u + 0.35 * w, v_top - length, t), f.P(u - 0.35 * w, v_top - length, t)], f.N, mat)


def tyre_pile(b, x, y, n, rng, r=0.32):
    """Stack of n tyres, lightly staggered (the Dolapdere tyre_stack, 8 sides)."""
    bm.tyre_stack(b, x, y, n, rng, r)


def ibeam(b, f, u0, u1, v, t0, t1, mat="M_Frame"):
    """Steel I-beam along u: bottom flange, web, top flange (three boxes)."""
    tm = 0.5 * (t0 + t1)
    bb.fbox(b, f, u0, u1, v, v + 0.03, t0, t1, mat)
    bb.fbox(b, f, u0, u1, v + 0.03, v + 0.2, tm - 0.015, tm + 0.015, mat)
    bb.fbox(b, f, u0, u1, v + 0.2, v + 0.23, t0, t1, mat)


# ----------------------------------------------------------------------------- LOD1 relief (Low preset 35-110 m)
# On the Low preset every Dolapdere block past 35 m is its LOD1. It used to set the panes 4-5 cm into the wall with no jamb faces and
# the shutters 2 cm in, so the street read as painted boxes. These keep LOD1 cheap (no new materials, about +25 triangles an opening)
# but give every front opening real reveals, a head and a sill, so the sun and the street lights draw a shadow line around it.
LOD1_DEPTH = {"win": 0.15, "door": 0.22, "shop": 0.32}


def lod1_deepen(ops):
    """Front ops of a LOD1 face: deepen the openings (call before emit_ops, then emit with detail=True so the jambs are drawn)."""
    for o in ops:
        d = LOD1_DEPTH.get(o["kind"])
        if d is not None:
            o["r"] = max(o.get("r", 0.0), d)


def lod1_frames(b, f, ops, trim, sill=True):
    """Head and sill of every LOD1 front window (two boxes), the mullion of the wide ones, and a lintel over each door and shop.
    sill=False for the seven-storey 1970s block, whose LOD1 has to stay under 30 % of its LOD0 (the kit report's lod1_ok)."""
    for o in ops:
        u0, u1, v0, v1 = o["u0"], o["u1"], o["v0"], o["v1"]
        if o["kind"] == "win":
            bb.fbox(b, f, u0 - 0.12, u1 + 0.12, v1, v1 + 0.16, -0.1, 0.0, trim)
            if sill:
                bb.fbox(b, f, u0 - 0.1, u1 + 0.1, v0 - 0.1, v0, -0.12, 0.0, trim)
            if u1 - u0 > 1.4:
                um = 0.5 * (u0 + u1)
                bb.fbox(b, f, um - 0.03, um + 0.03, v0, v1, o["r"] - 0.06, o["r"], trim)
        elif o["kind"] in ("door", "shop") and v1 < 4.0:
            bb.fbox(b, f, u0 - 0.1, u1 + 0.1, v1, v1 + 0.14, -0.08, 0.0, trim)


# ----------------------------------------------------------------------------- f4: auto-repair workshop (hand-painted sign panel, oily forecourt)
def painted_panel(b, f, u0, u1, v0, v1, detail, rng):
    """Hand-painted board on the raised parapet: ochre field in a blue border, a red band, a painted wheel and a crossed spanner pair (no
    letters: the named neon box signs come from the anchors), flaked paint, rust run-offs, two gooseneck lamps. Weathered, not clean."""
    um, vm = 0.5 * (u0 + u1), 0.5 * (v0 + v1)
    bb.fbox(b, f, u0 - 0.1, u1 + 0.1, v0 - 0.1, v1 + 0.1, -0.1, 0.0, "M_Frame")                 # steel angle frame carrying the board
    b.poly([f.P(u0, v0, -0.104), f.P(u1, v0, -0.104), f.P(u1, v1, -0.104), f.P(u0, v1, -0.104)], f.N, PAINT_OCHRE)
    bd = 0.16
    for (a, c, d, e) in ((u0, u1, v0, v0 + bd), (u0, u1, v1 - bd, v1), (u0, u0 + bd, v0, v1), (u1 - bd, u1, v0, v1)):
        b.poly([f.P(a, d, -0.108), f.P(c, d, -0.108), f.P(c, e, -0.108), f.P(a, e, -0.108)], f.N, PAINT_BLUE)
    b.poly([f.P(u0 + bd, v0 + bd + 0.18, -0.114), f.P(u1 - bd, v0 + bd + 0.18, -0.114), f.P(u1 - bd, v0 + bd + 0.5, -0.114),
            f.P(u0 + bd, v0 + bd + 0.5, -0.114)], f.N, PAINT_RED)                             # red band along the foot
    wu = u0 + 0.28 * (u1 - u0)
    disc(b, f, wu, vm + 0.12, 0.62, -0.12, "M_Dd_Tyre", 14)                                       # painted wheel: tyre, rim, hub, bolts
    disc(b, f, wu, vm + 0.12, 0.4, -0.126, PAINT_WHITE, 14)
    disc(b, f, wu, vm + 0.12, 0.13, -0.132, "M_Dd_Tyre", 8)
    for k in range(5):
        a = 2 * math.pi * k / 5
        disc(b, f, wu + 0.26 * math.cos(a), vm + 0.12 + 0.26 * math.sin(a), 0.035, -0.134, "M_Dd_Tyre", 5)
    for sgn in (-1.0, 1.0):                                                                       # crossed spanners to the right of the wheel
        cu, cv = u0 + 0.62 * (u1 - u0), vm + 0.12
        dx, dy = 0.62 * sgn, 0.5
        nx, ny = 0.05 * dy / math.hypot(dx, dy), 0.05 * dx / math.hypot(dx, dy)
        b.poly([f.P(cu - dx - nx, cv - dy + ny, -0.12), f.P(cu + dx - nx, cv + dy + ny, -0.12), f.P(cu + dx + nx, cv + dy - ny, -0.12),
                f.P(cu - dx + nx, cv - dy - ny, -0.12)], f.N, "M_Frame")
        disc(b, f, cu + dx, cv + dy, 0.12, -0.121, "M_Frame", 6, r_in=0.05)
    for (uu, vv, d) in ((u0, v1, (1, -1)), (u1, v1, (-1, -1)), (u1, v0, (-1, 1)), (u0 + 3.1, v1, (1, -1)), (u1 - 2.6, v0, (-1, 1))):
        a, c = rng.uniform(0.2, 0.36), rng.uniform(0.14, 0.28)                                       # chipped paint at the border: bare render
        b.poly([f.P(uu, vv, -0.14), f.P(uu + d[0] * a, vv, -0.14), f.P(uu + d[0] * a * 0.4, vv + d[1] * c, -0.14)], f.N, "M_Plaster_Apt_Faded")
    if detail:
        for uu in (u0 + 1.4, um - 0.2, u1 - 2.1, u1 - 0.9):
            streak(b, f, uu, v1 - bd, rng.uniform(0.7, 1.35), 0.05, "M_Dd_ShutterRust", t=-0.136)  # rust run-off from the frame bolts
        for uu in (u0 + 0.35, u1 - 0.35):
            for vv in (v0 + 0.3, v1 - 0.3):
                b.prism(f.P(uu, 0, 0).x, f.P(0, 0, -0.14).y, f.P(0, vv, 0).z, 0.03, 0.03, 5, "M_Frame")
        for uu in (u0 + 1.2, u1 - 1.2):                                                               # gooseneck lamps over the board
            bb.fbox(b, f, uu - 0.04, uu + 0.04, v1 + 0.1, v1 + 0.22, -0.2, 0.0, "M_Frame")
            bb.fbox(b, f, uu - 0.02, uu + 0.02, v1 + 0.2, v1 + 0.26, -0.55, -0.2, "M_Frame")
            bb.fbox(b, f, uu - 0.14, uu + 0.14, v1 + 0.04, v1 + 0.2, -0.7, -0.5, "M_Metal_Painted")


def forecourt(b, f, sp, bay_u, W, rng):
    """Oily forecourt of an open bay: tyre tracks running from the shutter to the kerb, a fat oil pool, tyre stacks, a drum pair on a pallet,
    a compressor, a pavement A-board. All of it within 1.3 m of the facade."""
    P = f.P
    wx = lambda u: P(u, 0, 0).x
    for k, (u0, u1) in enumerate(bay_u):
        cu = 0.5 * (u0 + u1)
        for du in (-0.7, 0.7):                                                                     # tyre tracks
            xa, xb = wx(cu + du) - 0.12, wx(cu + du) + 0.12
            b.poly([(xa, -0.02, 0.058), (xb, -0.02, 0.058), (xb + 0.05, -1.28, 0.058), (xa + 0.05, -1.28, 0.058)], Z, "M_Dd_Tyre")
        bm.blotch(b, wx(cu) - 0.2, -0.55, 0.06, 1.55, 0.42, "M_Dd_Oil", rng, n=10)
        bm.blotch(b, wx(cu) + 0.9, -0.95, 0.06, 0.4, 0.24, "M_Dd_Oil", rng)
        bm.blotch(b, wx(cu) - 1.4, -0.9, 0.06, 0.3, 0.2, "M_Dd_Oil", rng)
    xl = P(0.35, 0, 0).x
    tyre_pile(b, xl + 0.1, -0.62, 7, rng)
    tyre_pile(b, xl + 0.8, -0.55, 5, rng)
    tyre_pile(b, xl + 0.45, -1.05, 3, rng, r=0.3)
    xr = P(W - 0.75, 0, 0).x
    b.box((xr - 0.5, -0.95, 0.05), (xr + 0.5, -0.1, 0.17), "M_Wood_Planks")                          # pallet with two drums
    bm.oil_drum(b, xr - 0.2, -0.52, 0.17, "M_Dd_DrumBlue")
    bm.oil_drum(b, xr + 0.22, -0.55, 0.17, "M_Dd_ShutterRust")
    xm = P(0.5 * W, 0, 0).x
    b.box((xm - 0.35, -0.8, 0.05), (xm + 0.35, -0.3, 0.12), "M_Frame")                                # compressor on a skid
    b.prism(xm - 0.12, -0.55, 0.12, 0.21, 0.62, 8, "M_Dd_ShelfRed")
    b.prism(xm + 0.18, -0.55, 0.12, 0.13, 0.4, 8, "M_Dd_ShelfRed")
    b.box((xm - 0.3, -0.7, 0.74), (xm + 0.3, -0.4, 0.84), "M_Frame")
    ab = P(0.5 * W - 2.3, 0, 0).x                                                                    # A-board with a painted face
    for dx in (-0.24, 0.24):
        b.poly([(ab + dx, -1.1, 0.05), (ab + dx, -0.82, 0.05), (ab + 0.5 * dx, -0.95, 1.0)], (1, 0, 0), "M_Frame")
    b.poly([(ab - 0.3, -1.12, 0.1), (ab + 0.3, -1.12, 0.1), (ab + 0.2, -0.98, 0.95), (ab - 0.2, -0.98, 0.95)], (0, -1, 0.15), PAINT_RED)
    b.poly([(ab - 0.26, -1.125, 0.55), (ab + 0.26, -1.125, 0.55), (ab + 0.22, -1.11, 0.82), (ab - 0.22, -1.11, 0.82)], (0, -1, 0.15), PAINT_WHITE)


# ----------------------------------------------------------------------------- g3: tyre shop dressing of the narrow stone block
def tyre_shop(b, f, sp, geo, rng):
    """Ground-floor tyre shop: a wall of hung tyres either side of the shop opening, two tyre towers on the pavement edge, a tyre on a
    bracket as the shop sign, a compressor and a hand pump. Standing wheels use the wheel() drum (tyre, rim, hub)."""
    for (a, c, kind) in geo:
        if kind != "lastik":
            continue
        for uu in (a + 0.28, c - 0.28):                                                           # tyre towers on the pavement edge
            n = 6 if uu < 0.5 * (a + c) else 8
            x = f.P(uu, 0, 0).x
            tyre_pile(b, x, -0.62, n, rng)
        r = 0.33
        for row, v in enumerate((0.38, 0.38 + 0.66, 0.38 + 1.32)):                                 # hung wall of wheels on a rail, right of the opening
            for col in range(3 if row < 2 else 2):
                wheel(b, f, c - 0.9 - col * 0.7, v + 0.0, r, -0.34, -0.12, n=10)
        bb.fbox(b, f, c - 3.0, c - 0.45, 0.0, 0.06, -0.4, -0.05, "M_Frame")
        bb.fbox(b, f, c - 3.0, c - 2.95, 0.0, 2.4, -0.42, -0.36, "M_Frame")
        bb.fbox(b, f, c - 0.5, c - 0.45, 0.0, 2.4, -0.42, -0.36, "M_Frame")
        for v in (0.7, 1.36, 2.02):
            bb.fbox(b, f, c - 3.0, c - 0.45, v - 0.02, v + 0.02, -0.44, -0.38, "M_Frame")
        um = 0.5 * (a + c)
        x = f.P(um, 0, 0).x
        b.box((x - 0.25, -0.85, 0.05), (x + 0.25, -0.3, 0.55), "M_Dd_ShelfRed")                       # compressor + hose coil
        b.prism(x, -0.55, 0.55, 0.15, 0.25, 8, "M_Frame")
        bm.blotch(b, x + 0.3, -0.7, 0.06, 0.8, 0.3, "M_Dd_Oil", rng)
    # the tyre sign: a big wheel on a wall bracket at the pier beside the fascia, readable from down the street
    su = geo[0][1] + 0.1 if geo else 0.5 * sp["W"]
    su = min(su, sp["W"] - 0.95)
    bb.fbox(b, f, su - 0.04, su + 0.04, 3.35, 3.4, -0.62, 0.0, "M_Frame")
    wheel(b, f, su, 3.5, 0.56, -0.82, -0.58, n=14)


# ----------------------------------------------------------------------------- f5: metalworks / warehouse frontage
def metal_interior(b, f, u0, u1, OH, rng, depth=6.5):
    """Seen through the open sliding door: floor with scale and oil, lit ceiling, steel profile racks, welding bench with a glowing weld,
    gas bottles chained to the wall, a stack of sheet steel on a pallet, an overhead crane beam with a chain hoist."""
    P = f.P
    cu = 0.5 * (u0 + u1)
    b.poly([P(u0, 0.02, 0), P(u1, 0.02, 0), P(u1, 0.02, depth), P(u0, 0.02, depth)], Z, "M_Concrete_Smooth")
    b.poly([P(u0, OH, 0), P(u0, OH, depth), P(u1, OH, depth), P(u1, OH, 0)], -Z, "M_Concrete_Stained")
    b.poly([P(u0, 0.02, depth), P(u1, 0.02, depth), P(u1, OH, depth), P(u0, OH, depth)], f.N, "M_Concrete_Stained")
    b.poly([P(u0, 0.02, 0), P(u0, 0.02, depth), P(u0, OH, depth), P(u0, OH, 0)], f.A, "M_Concrete_Stained")
    b.poly([P(u1, 0.02, 0), P(u1, 0.02, depth), P(u1, OH, depth), P(u1, OH, 0)], -f.A, "M_Concrete_Stained")
    wx = lambda u: P(u, 0, 0).x
    bm.blotch(b, wx(cu + 0.4), 2.6, 0.03, 1.3, 0.9, "M_Dd_Oil", rng, n=9)
    bm.blotch(b, wx(cu - 1.0), 4.2, 0.03, 0.6, 0.5, "M_Metal_Rusty", rng)
    for tt in (1.6, 4.0):
        bb.fbox(b, f, cu - 1.0, cu + 1.0, OH - 0.2, OH - 0.1, tt, tt + 0.14, "M_CeilingStrip")
    # steel profile racks against the left wall: uprights, arms, bars of different lengths
    for tt in (1.0, 3.0, 5.0):
        bb.fbox(b, f, u0 + 0.05, u0 + 0.12, 0.02, 2.6, tt, tt + 0.07, "M_Dd_ShelfBlue")
        for vv in (0.5, 1.2, 1.9):
            bb.fbox(b, f, u0 + 0.05, u0 + 0.75, vv, vv + 0.05, tt, tt + 0.07, "M_Dd_ShelfBlue")
    for vv in (0.55, 1.25, 1.95):
        for k in range(rng.randrange(3, 5)):
            tt = 1.05 + 0.18 * k + 0.0
            bb.fbox(b, f, u0 + 0.12 + 0.05 * (k % 3), u0 + 0.17 + 0.05 * (k % 3), vv, vv + 0.06, tt, tt + rng.uniform(1.3, 3.7), "M_Metal_Rusty")
    # welding bench with vise and the weld glow
    bb.fbox(b, f, cu - 0.2, cu + 1.6, 0.86, 0.92, 3.0, 4.0, "M_Metal_Painted")
    for uu in (cu - 0.15, cu + 1.5):
        for tt in (3.05, 3.9):
            bb.fbox(b, f, uu, uu + 0.07, 0.0, 0.86, tt, tt + 0.07, "M_Frame")
    bb.fbox(b, f, cu + 0.1, cu + 0.4, 0.92, 1.04, 3.3, 3.55, "M_Frame")                                # vise
    bb.fbox(b, f, cu + 0.7, cu + 0.95, 0.92, 0.96, 3.4, 3.65, "M_Lamp_Warm")                           # glowing weld seam
    bb.fbox(b, f, cu + 0.1, cu + 0.4, 1.05, 1.15, 3.5, 3.55, "M_Metal_Rusty")
    # gas bottles chained to the right wall
    for k, mat in enumerate(("M_Dd_ShelfRed", "M_Dd_DrumBlue", "M_Dd_ShelfRed")):
        bm_x = wx(u1 - 0.3)
        b.prism(bm_x, 1.5 + k * 0.36, 0.02, 0.14, 1.25, 8, mat)
        b.prism(bm_x, 1.5 + k * 0.36, 1.27, 0.07, 0.12, 6, "M_Frame")
    bb.fbox(b, f, u1 - 0.55, u1 - 0.0, 0.7, 0.74, 1.3, 2.4, "M_Frame")                                 # restraint chain rail
    # sheet steel on a pallet
    bb.fbox(b, f, cu - 1.5, cu - 0.2, 0.0, 0.14, 4.6, 6.0, "M_Wood_Planks")
    for k in range(5):
        bb.fbox(b, f, cu - 1.45, cu - 0.25, 0.14 + 0.05 * k, 0.18 + 0.05 * k, 4.62 + 0.02 * k, 5.95, "M_Dd_ShutterGrey")
    # crane beam and chain hoist
    ibeam(b, f, u0, u1, OH - 0.62, 2.2, 2.45, "M_Frame")
    bb.fbox(b, f, cu - 0.2, cu + 0.2, OH - 0.9, OH - 0.62, 2.1, 2.55, "M_Dd_LiftYellow")
    bb.fbox(b, f, cu - 0.015, cu + 0.015, OH - 1.9, OH - 0.9, 2.31, 2.34, "M_Frame")
    bb.fbox(b, f, cu - 0.08, cu + 0.08, OH - 2.15, OH - 1.9, 2.25, 2.4, "M_Frame")


def sliding_door(b, f, u0, u1, OH, open_frac, detail):
    """Steel sliding door on an overhead rail: a corrugated leaf hung from carriages, slid across the right part of the opening, the rail
    running on past the opening on brackets. Leaf is a plain plate (plus ribs in detail) in rust-streaked grey."""
    w = u1 - u0
    lu0 = u0 + open_frac * w
    ex = u1 + 1.9                                                                                    # rail runs on to the right
    ibeam(b, f, u0 - 0.2, ex, OH + 0.12, 0.2, 0.45, "M_Frame")
    for uu in (u0 + 0.5, 0.5 * (u0 + ex), ex - 0.3):
        bb.fbox(b, f, uu, uu + 0.07, OH - 0.1, OH + 0.14, 0.0, 0.3, "M_Frame")
    leaf = (lu0, ex - 0.2 if ex - 0.2 > lu0 + 0.5 else lu0 + 0.5)
    leaf = (lu0, u1 + 1.1)
    mat = "M_Dd_ShutterGrey"
    tl = 0.3                                                                                         # leaf plane: proud of the wall
    b.poly([f.P(leaf[0], 0.05, -tl), f.P(leaf[1], 0.05, -tl), f.P(leaf[1], OH + 0.1, -tl), f.P(leaf[0], OH + 0.1, -tl)], f.N, mat)
    if detail:
        v = 0.25
        while v < OH:
            bb.fbox(b, f, leaf[0] + 0.05, leaf[1] - 0.05, v, v + 0.05, -tl - 0.05, -tl, mat)
            v += 0.3
        bb.fbox(b, f, leaf[0], leaf[1], 0.0, 0.14, -tl - 0.07, -tl + 0.03, "M_Frame")
        bb.fbox(b, f, leaf[0], leaf[0] + 0.1, 0.0, OH + 0.1, -tl - 0.08, -tl, "M_Frame")              # leading stile with handle
        bb.fbox(b, f, leaf[0] + 0.12, leaf[0] + 0.2, 1.0, 1.3, -tl - 0.14, -tl - 0.07, "M_Frame")
        for uu in (leaf[0] + 0.4, leaf[1] - 0.4):                                                      # carriages
            bb.fbox(b, f, uu, uu + 0.07, OH + 0.0, OH + 0.12, -tl - 0.02, -tl + 0.1, "M_Frame")
        for k in range(3):                                                                              # rust streaks off the rail
            streak(b, f, leaf[0] + 0.6 + k * 1.1, OH, 0.9, 0.05, "M_Metal_Rusty", t=-tl - 0.02)


def build_metal(sp, lod, rng):
    """F5: metalworks. Hall with a half-open sliding steel door (interior with racks, welding bench, crane), a loading dock with a roller
    door and a corrugated canopy, an office door and windows; brick above a stained render plinth with exposed-brick flaking; sawtooth
    roof (glazed faces toward the street), chimney stack, turbine vents. LOD1 drops the interior and the small stuff."""
    b = bb.Builder()
    detail = lod == 0
    W, D, GH = sp["W"], sp["D"], sp["GH"]
    wall, trim, base = sp["wall"], sp["trim"], sp["base"]
    ze = GH
    HW = sp["HW"]                                                       # hall width (u 0..HW), the rest is the dock / office part
    OH = 4.4
    DO0, DO1 = 2.9, HW - 1.5
    JB = 0.38                                                           # door jamb pilaster width
    faces = bm.faces_of(W, D, ze)
    f0 = faces["front"]
    DK0, DK1 = W - 4.3, W - 0.1
    for name, fc in faces.items():
        ops = []
        dface = detail and name == "front"
        if name == "front":
            if detail:
                ops.append(dict(kind="open", u0=DO0, u1=DO1, v0=0.0, v1=OH, r=0.0, wall=base))
            else:
                ops.append(dict(kind="door", u0=DO0, u1=DO1, v0=0.0, v1=OH, r=0.3, glass="M_Dd_ShutterGrey", wall=base))
            ops.append(dict(kind="door", u0=0.95, u1=2.1, v0=0.0, v1=2.3, r=0.25 if detail else 0.05, glass=PAINT_BLUE, wall=base))     # office door
            bi.win_op(ops, rng, 0.8, 2.25, 3.0, 4.4, wall, 0.4, dface)                                  # office window above it
            ops.append(dict(kind="door", u0=DK0 + 0.4, u1=W - 0.5, v0=1.15, v1=3.9, r=0.3 if detail else 0.05, glass="M_Dd_ShutterRust", wall=base))
            bi.win_op(ops, rng, DO1 + 0.55, HW - 0.35, 3.0, 4.4, wall, 0.5, dface)
        elif name in ("left", "right"):
            nb = max(3, int(round(fc.W / 4.2)))
            for k in range(nb):
                cu = (k + 0.5) * fc.W / nb
                bi.win_op(ops, rng, cu - 0.7, cu + 0.7, 4.0, 5.2, wall, 0.5, False)
        else:
            ops.append(dict(kind="door", u0=fc.W * 0.5 - 1.2, u1=fc.W * 0.5 + 1.2, v0=0.0, v1=3.2, r=0.2 if detail else 0.05, glass="M_Dd_ShutterGrey", wall=base))
        bb.wall_decomp(b, fc, ops, wall, base, 2.7 if name == "front" else 1.6)
        lod1_front = not detail and name == "front"
        if lod1_front:
            lod1_deepen(ops)
        bb.emit_ops(b, fc, ops, dface or lod1_front)
        if lod1_front:
            lod1_frames(b, fc, ops, trim)
            bb.fbox(b, fc, -0.05, fc.W + 0.05, ze - 0.28, ze, -0.14, 0.0, trim)                          # eaves course
        if detail:
            bm.win_frames_lite(b, fc, ops, trim, surround=(name == "front"))
            bb.fbox(b, fc, -0.05, fc.W + 0.05, ze - 0.28, ze, -0.14, 0.0, trim)                          # eaves course
    # ---- front dressing: concrete quoins, door jambs, lintel, plinth, fascias
    CS = "M_Concrete_Stained"
    for (a, c, top) in ((0.0, 0.3, ze), (HW - 0.1, HW + 0.2, ze), (DO0 - JB, DO0, OH + 0.5), (DO1, DO1 + JB, OH + 0.5)):
        bb.fbox(b, f0, a, c, 0.0, top, -0.14, 0.0, CS)
    bb.fbox(b, f0, DO0 - JB, DO1 + JB, OH, OH + 0.5, -0.16, 0.0, CS)                               # lintel beam
    bb.fbox(b, f0, 0.0, W, 0.0, 0.18, -0.12, 0.0, "M_Concrete_Smooth")                              # plinth
    bb.fbox(b, f0, DO0 - JB, DO1 + JB, OH + 0.5, OH + 1.15, -0.1, 0.0, "M_SignBand")                # fascia band over the hall door
    bb.fbox(b, f0, HW + 0.3, W - 0.2, 4.75, 5.8, -0.1, 0.0, "M_SignBand")                           # fascia over the dock canopy
    if lod == 0:
        b.anchor("anchor_sign_01", f0.P(0.5 * (DO0 + DO1), OH + 0.5 + 0.08, -0.12), f0.N)
        b.anchor("anchor_sign_02", f0.P(HW + 1.85, 4.82, -0.12), f0.N)
    sliding_door(b, f0, DO0, DO1, OH, 0.42, detail)
    if detail:
        metal_interior(b, f0, DO0, DO1, OH, rng)
    bm.roll_shutter(b, f0, DK0 + 0.4, W - 0.5, 3.9, 1.15 + 0.12, "M_Dd_ShutterRust", detail)        # dock roller door, closed
    # loading dock platform with steps, bumpers and a corrugated canopy on posts
    bb.fbox(b, f0, DK0, DK1, 0.0, 1.15, -1.25, 0.0, CS, top="M_Concrete_Smooth")
    for uu in (DK0 + 0.5, DK1 - 0.9):
        bb.fbox(b, f0, uu, uu + 0.4, 0.3, 0.75, -1.3, -1.25, "M_Dd_Tyre")                           # dock bumpers
    if detail:
        for k in range(3):
            bb.fbox(b, f0, DK0 - 0.9, DK0, 0.0, 0.38 * (k + 1), -0.4 - 0.28 * (2 - k), 0.0, "M_Concrete_Smooth")
        bb.fbox(b, f0, DK0 - 0.9, DK0 - 0.86, 1.15, 2.0, -1.0, -0.4, "M_Metal_Painted")              # stair rail
        bb.fbox(b, f0, DK0 - 0.9, DK0, 1.95, 2.0, -1.0, -0.4, "M_Metal_Painted")
    cz = 4.35
    b.poly([f0.P(DK0 - 0.1, cz, -1.3), f0.P(DK1, cz, -1.3), f0.P(DK1, cz + 0.35, 0.0), f0.P(DK0 - 0.1, cz + 0.35, 0.0)], Z, "M_Dd_RoofCorrug")
    b.poly([f0.P(DK0 - 0.1, cz - 0.06, -1.3), f0.P(DK1, cz - 0.06, -1.3), f0.P(DK1, cz + 0.29, 0.0), f0.P(DK0 - 0.1, cz + 0.29, 0.0)], -Z, "M_Metal_Rusty")
    for uu in (DK0 - 0.05, DK1 - 0.1):
        bb.fbox(b, f0, uu, uu + 0.1, 1.15, cz - 0.03, -1.3, -1.2, "M_Frame")
    if detail:
        bb.fbox(b, f0, DK0 - 0.1, DK1, cz - 0.1, cz, -1.3, -1.25, "M_Frame")
        # exposed brick through the render plinth, flaked render on the brick, soot and damp streaks (brick above, stained render below)
        for (uu, vv, ru, rv) in ((0.5, 1.2, 0.3, 0.5), (2.35, 2.0, 0.25, 0.3), (DO1 + 0.9, 1.5, 0.3, 0.45), (HW + 0.7, 2.2, 0.35, 0.3),
                                 (W - 0.7, 3.0, 0.3, 0.4)):
            wall_patch(b, f0, uu, vv, ru, rv, "M_Brick_Red", rng)                                  # brick showing through flaked render
        for (uu, vv, ru, rv) in ((0.6, 5.2, 0.4, 0.4), (2.5, 4.6, 0.25, 0.3), (DO1 + 1.0, 5.3, 0.4, 0.3), (W - 0.7, 5.3, 0.3, 0.3)):
            wall_patch(b, f0, uu, vv, ru, rv, "M_Plaster_Apt_Faded", rng)                          # render still hanging on the brick
        for uu in (0.5, 2.4, 2.65, DO1 + 0.7, DO1 + 1.2, HW + 0.9, W - 0.9):
            streak(b, f0, uu, ze - 0.3, rng.uniform(1.4, 2.8), rng.uniform(0.07, 0.14), CS)         # damp / soot run-off from the eaves
        bb.fbox(b, f0, 0.0, W, 2.62, 2.72, -0.05, 0.0, "M_Concrete_Smooth")                         # render edge / damp-proof course
        idt.downpipe(b, f0, HW + 0.02, 0.18, ze - 0.3, "M_Metal_Painted")
        idt.downpipe(b, f0, 0.35, 0.18, ze - 0.3, "M_Metal_Painted")
        idt.lantern(b, f0, 2.5, 2.5, "M_Metal_Painted")
        # gantry arm out over the pavement above the hall door with a chain hoist and hook
        bb.fbox(b, f0, DO0 + 1.6, DO0 + 1.72, OH + 1.2, OH + 1.5, -1.25, 0.0, "M_Frame")
        bb.fbox(b, f0, DO0 + 1.45, DO0 + 1.87, OH + 1.05, OH + 1.2, -1.25, -0.95, "M_Dd_LiftYellow")
        bb.fbox(b, f0, DO0 + 1.65, DO0 + 1.67, OH + 0.25, OH + 1.05, -1.12, -1.1, "M_Frame")
        bb.fbox(b, f0, DO0 + 1.6, DO0 + 1.72, OH + 0.1, OH + 0.25, -1.2, -1.04, "M_Frame")
        # gas bottles chained to the wall right of the office door, a fire barrel and long steel bars on trestles on the apron
        for k, mat in enumerate(("M_Dd_ShelfRed", "M_Dd_DrumBlue", "M_Dd_ShelfRed")):
            b.prism(f0.P(DO1 + JB + 0.2 + 0.3 * k, 0, 0).x, -0.3, 0.18, 0.13, 1.2, 8, mat)
        bb.fbox(b, f0, DO1 + JB + 0.05, HW - 0.15, 1.0, 1.06, -0.4, 0.0, "M_Frame")
        bm.oil_drum(b, f0.P(0.55, 0, 0).x, -0.75, 0.05, "M_Metal_Rusty")
        for k in range(4):                                                                              # steel bars on trestles in front of the hall's left pier
            bb.fbox(b, f0, 2.3 + 0.1 * k, 2.38 + 0.1 * k, 0.5 + 0.0 * k, 0.58, -1.25, -0.2, "M_Metal_Rusty")
        for tt in (-1.2, -0.3):
            bb.fbox(b, f0, 2.25, 2.7, 0.16, 0.5, tt - 0.06, tt + 0.06, "M_Frame")
    # apron: oil/scale stained concrete across the pavement edge
    b.box((-W / 2, -1.3, 0.0), (W / 2, 0.0, 0.05), CS)
    if detail:
        bm.blotch(b, f0.P(0.5 * (DO0 + DO1) - 0.5, 0, 0).x, -0.6, 0.056, 1.8, 0.4, "M_Dd_Oil", rng)
        bm.blotch(b, f0.P(W - 5.6, 0, 0).x, -0.5, 0.056, 0.9, 0.3, "M_Dd_Oil", rng)
        bm.blotch(b, f0.P(DO0 + 1.0, 0, 0).x, -0.9, 0.056, 0.5, 0.2, "M_Metal_Rusty", rng)
    # ---- roof: sawtooth with glazed faces toward the street, gutters, ventilators, stack
    nt = sp["teeth"]
    pitch = D / nt
    rise = 1.5
    zt = ze
    for k in range(nt):
        y0 = k * pitch
        y1 = y0 + pitch
        b.poly([(-W / 2, y0, zt + rise), (W / 2, y0, zt + rise), (W / 2, y1, zt), (-W / 2, y1, zt)], (0, -rise, pitch), "M_Dd_RoofCorrug")
        b.poly([(-W / 2, y0, zt), (W / 2, y0, zt), (W / 2, y0, zt + 0.45), (-W / 2, y0, zt + 0.45)], (0, -1, 0), "M_Dd_RoofCorrug")   # sheet apron
        b.poly([(-W / 2, y0, zt + 0.45), (W / 2, y0, zt + 0.45), (W / 2, y0, zt + rise), (-W / 2, y0, zt + rise)], (0, -1, 0), "M_ShopGlass")
        for sx in (-1.0, 1.0):                                                                       # saw-profile gable walls
            b.poly([(sx * W / 2, y0, zt), (sx * W / 2, y0, zt + rise), (sx * W / 2, y1, zt)], (sx, 0, 0), wall)
        b.poly([(-W / 2, y0, zt), (W / 2, y0, zt), (W / 2, y0 + 0.5, zt), (-W / 2, y0 + 0.5, zt)], Z, "M_Metal_Rusty")           # valley gutter
        if detail:
            for uu in range(1, 6):
                xx = -W / 2 + uu * W / 6.0
                b.box((xx - 0.04, y0 - 0.07, zt), (xx + 0.04, y0, zt + rise), "M_Frame")
            b.box((-W / 2, y0 - 0.07, zt + rise - 0.1), (W / 2, y0 + 0.06, zt + rise + 0.05), "M_Frame")
            b.box((-W / 2, y0 - 0.07, zt + 0.42), (W / 2, y0 + 0.06, zt + 0.5), "M_Frame")
            b.box((-W / 2, y0 - 0.07, zt + 0.95), (W / 2, y0 + 0.04, zt + 0.99), "M_Frame")
    b.poly([(-W / 2, 0, ze), (W / 2, 0, ze), (W / 2, D, ze), (-W / 2, D, ze)], -Z, CS)                                           # underside closes the eaves
    b.box((-W / 2 - 0.05, -0.05, ze + rise), (W / 2 + 0.05, 0.1, ze + rise + 0.16), trim)                                       # coping on the front tooth
    if detail:
        for xx, yy in ((-W * 0.25, D * 0.3), (W * 0.15, D * 0.62), (W * 0.32, D * 0.2)):          # turbine ventilators on the sloped sheets
            zs_ = zt + rise * (1.0 - ((yy % pitch) / pitch))
            b.prism(xx, yy, zs_ - 0.05, 0.25, 0.6, 8, "M_Metal_Rusty")
            b.prism(xx, yy, zs_ + 0.55, 0.34, 0.2, 8, "M_Dd_RoofCorrug")
        bi.chimney(b, -W * 0.38, D * 0.78, ze - 0.1, 7.2)                                             # brick smoke stack at the back
        bm.tilted_dish(b, W * 0.38, D * 0.2, ze + rise * (1.0 - ((D * 0.2 % pitch) / pitch)) + 0.1, 0.3, rng)
    return b, ze + rise
