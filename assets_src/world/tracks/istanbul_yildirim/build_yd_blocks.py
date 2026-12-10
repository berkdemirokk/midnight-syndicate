"""STREET EMPIRE - Yildirim's own apartment blocks (bld_yd_a1 .. bld_yd_e2), the P1 facade kit of the concept parity plan.

Run (Blender 5.3, deterministic):
  blender.exe --background --factory-startup --python build_yd_blocks.py -- build [id ...]
Writes blocks_out/: <id>.glb (LOD0, LOD1, LOD2, -colonly), textures/ (impostor atlases), materials.json, catalog.json, report.json.
Then: py -3.10 ship_yd_blocks.py

One block per bld_apt variant, with the same footprint, ground-floor height, lobby side and shop list, so the layout swaps them one for
one and every sign, blade and anchor stays where it was (anchors are checked against the bld_apt catalog in ship_yd_blocks.py).
What changes is the architecture the concept (docs/art/refs_local/districts/07_Yildirim.png) shows and the race camera must read:
  - every moulding is a real proud box UV-mapped onto the Yildirim trim sheet (game/assets/world/yildirim/trim/, 4 m x 4 m, rows R0-R9):
    roof cornice 0.32 m proud over a dentil band, floor string courses 0.15 m, window surrounds 0.16 m with a 0.22 m sill, ground-floor
    pilasters 0.18 m and a rusticated plinth;
  - windows sit in 0.24 m reveals; shop fronts are recessed 0.85 m (the interior-mapped room of M_ShopInterior sits at the back);
  - balconies project 1.0 m (open, iron railing with flower pots, rugs and a dish) or 0.8 m (closed cumba bays and glass balconies);
  - roofs: parapet with cornice, water tanks, dishes, chimney stacks, antenna; the old blocks a tiled hip roof with an eave cornice.
The shared generator (kit_istanbul_modular/build_modular.py) is imported for its helpers only; no shared file is edited.
Conventions: Blender metres, Z up, front facade faces -Y, origin = centre of the front facade at the pavement.
"""
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
KITDIR = os.path.join(HERE, "..", "..", "kit_istanbul_modular")
os.environ["KIT_OUT"] = os.path.join(HERE, "blocks_out")
_argv = sys.argv
sys.argv = ["x", "--", "noop"]           # importing build_modular must not build the shared kit
sys.path.insert(0, KITDIR)
import build_modular as bm  # noqa: E402
import impostor_facade  # noqa: E402
sys.argv = _argv

bb, bi, idt = bm.bb, bm.bi, bm.idt
Vector = bm.Vector
Z = Vector((0.0, 0.0, 1.0))
FH = bm.FH
FRAME = bm.FRAME
OUT = bm.OUT
TEXD = bm.TEXD
SEED = 20261207
TRIM_TEX = "game/assets/world/yildirim/trim/yd_trim_"
SHEET_M = 4.0                              # the trim sheet covers 4 m x 4 m; UV = metres / 4
ROWS = {0: (0.00, 0.60), 1: (0.60, 0.90), 2: (0.90, 1.15), 3: (1.15, 1.40), 4: (1.40, 1.60),
        5: (1.60, 1.80), 6: (1.80, 2.40), 7: (2.40, 3.00), 8: (3.00, 3.40), 9: (3.40, 4.00)}
R_CORNICE, R_DENTIL, R_STRING, R_HEAD, R_SILL, R_JAMB, R_PILASTER, R_RUSTIC, R_SLAB, R_FRIEZE = range(10)
PAD = 0.012                                # metres kept inside a row edge (the sheet leaves 2 px)

# new material names: (base hex, roughness, tint for the impostor, cc0 set or None, uv tile m)
YD_MATS = {
    "M_YdTrim_Cream": ("#E9DFC9", 0.8, "#C9BFA6", None, SHEET_M),
    "M_YdTrim_Grey": ("#C4C2BC", 0.8, "#9E9C96", None, SHEET_M),
    "M_Plaster_Apt_YdOxblood": ("#B86A5E", 0.88, "#7E3F38", "red_plaster_weathered", 2.5),
    "M_Plaster_Apt_YdStone": ("#E2D6BC", 0.86, "#A89C84", "plastered_wall_02", 2.2),
    # one photo-scanned CC0 render per block (Poly Haven, already in game/assets/textures/cc0), low-saturation Istanbul palette;
    # the weathering (rain streaks under sills, soot, ground dirt) is the track's material_looks on the facade shader
    "M_Plaster_Apt_YdOchre": ("#C8AE84", 0.88, "#94805F", "clay_plaster", 2.4),
    "M_Plaster_Apt_YdSage": ("#AEB3A0", 0.88, "#7E8473", "grey_plaster_02", 2.2),
    "M_Plaster_Apt_YdUmber": ("#BCA48A", 0.88, "#86735E", "beige_wall_001", 2.4),
    "M_Plaster_Apt_YdRose": ("#C9A398", 0.88, "#93736A", "white_stucco_02", 2.2),
    "M_Plaster_Apt_YdGrey": ("#ABA79F", 0.9, "#7B7871", "grey_plaster_03", 2.4),
    "M_Plaster_Apt_YdTerra": ("#B98068", 0.9, "#86594A", "red_brick_plaster_patch_02", 2.6),
    "M_Plaster_Apt_YdMint": ("#B5BFAF", 0.88, "#84897F", "white_plaster_02", 2.2),
    "M_Brick_YdWorn": ("#A0675A", 0.9, "#704840", "painted_worn_brick", 2.0),
    "M_YdPot": ("#9C4A30", 0.85, "#9C4A30", None, 1.0),
    "M_YdLeaf": ("#3E6B2E", 0.9, "#3E6B2E", None, 1.0),
    "M_YdRug": ("#8E2B2B", 0.95, "#8E2B2B", None, 1.0),
}
bm.NEW.update(YD_MATS)
TRIM_MATS = ("M_YdTrim_Cream", "M_YdTrim_Grey")

SHOPS = bm.SHOPS
BAL = "M_Metal_Painted"


# ----------------------------------------------------------------------------- trim-sheet boxes
def _row_v(row, a, b):
    """Sheet v (metres) for the fraction a..b across a row."""
    r0, r1 = ROWS[row]
    r0, r1 = r0 + PAD, r1 - PAD
    return r0 + (r1 - r0) * a, r0 + (r1 - r0) * b


def tbox(b, f, u0, u1, v0, v1, t0, t1, mat, row, vertical=False, top=None):
    """A proud moulding on face f (t negative = outward) with its street face mapped onto one trim-sheet row.
    Horizontal: the run along u is the sheet u (continuous along the face, so neighbours line up), the height v0..v1 is the row.
    vertical: the height is the sheet u and the width u0..u1 is the row (jambs, pilasters). The other five faces take a plain
    strip of the same row (top and bottom: the row's outer 15 percent, ends: the row squeezed), so nothing samples a neighbour row."""
    to, ti = min(t0, t1), max(t0, t1)
    s = 1.0 / SHEET_M
    ra, rb = _row_v(row, 0.0, 1.0)
    rf0, rf1 = _row_v(row, 0.0, 0.15)
    P = f.P

    def uv_front(u, v):
        if vertical:
            return ((v * s), ra * s + (rb - ra) * s * (u - u0) / max(1e-6, u1 - u0))
        return ((u * s), ra * s + (rb - ra) * s * (v - v0) / max(1e-6, v1 - v0))

    q = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
    b.poly([P(u, v, to) for u, v in q], f.N, mat, [uv_front(u, v) for u, v in q])
    d = ti - to
    # top and bottom (along u, depth across the row's outer strip)
    for (vv, nrm) in ((v1, Z), (v0, -Z)):
        pts = [P(u0, vv, to), P(u1, vv, to), P(u1, vv, ti), P(u0, vv, ti)]
        uvs = [(u0 * s, rf0 * s), (u1 * s, rf0 * s), (u1 * s, rf0 * s + (rf1 - rf0) * s * min(1.0, d / 0.3)),
               (u0 * s, rf0 * s + (rf1 - rf0) * s * min(1.0, d / 0.3))]
        if vertical:
            uvs = [(vv * s, ra * s), (vv * s, rb * s), (vv * s + d * s, rb * s), (vv * s + d * s, ra * s)]
        b.poly(pts, nrm, top if (top and nrm == Z) else mat, uvs)
    # ends
    for (uu, nrm) in ((u0, -f.A), (u1, f.A)):
        pts = [P(uu, v0, to), P(uu, v1, to), P(uu, v1, ti), P(uu, v0, ti)]
        if vertical:
            uvs = [(v0 * s, rf0 * s), (v1 * s, rf0 * s), (v1 * s, rf1 * s), (v0 * s, rf1 * s)]
        else:
            uvs = [(uu * s, ra * s), (uu * s, rb * s), (uu * s + d * s, rb * s), (uu * s + d * s, ra * s)]
        b.poly(pts, nrm, mat, uvs)


def lod1_reveals(b, f, ops):
    """LOD1 keeps the reveal walls emit_ops draws only at full detail, so the recessed panes and shops are not holes."""
    for o in ops:
        r = o.get("r", 0.0)
        if r <= 0.0 or o["kind"] not in ("win", "shop", "door"):
            continue
        u0, u1, v0, v1 = o["u0"], o["u1"], o["v0"], o["v1"]
        wm = o.get("wall", "M_Frame")
        b.poly([f.P(u0, v0, 0), f.P(u0, v0, r), f.P(u0, v1, r), f.P(u0, v1, 0)], f.A, wm)
        b.poly([f.P(u1, v0, 0), f.P(u1, v1, 0), f.P(u1, v1, r), f.P(u1, v0, r)], -f.A, wm)
        b.poly([f.P(u0, v1, 0), f.P(u1, v1, 0), f.P(u1, v1, r), f.P(u0, v1, r)], -Z, wm)
        b.poly([f.P(u0, v0, 0), f.P(u0, v0, r), f.P(u1, v0, r), f.P(u1, v0, 0)], Z, wm)


# ----------------------------------------------------------------------------- facade pieces
def window_dress(b, f, o, trim, detail, head=True):
    """Window surround on the trim sheet: two jambs (0.16 m proud), a head with a moulded hood, a sill with a drip nose.
    Inside the reveal: sash frame, one mullion and one transom. LOD1 keeps the surround as three boxes."""
    u0, u1, v0, v1, r = o["u0"], o["u1"], o["v0"], o["v1"], o["r"]
    if detail:
        tbox(b, f, u0 - 0.16, u0, v0 - 0.04, v1 + 0.02, -0.16, 0.0, trim, R_JAMB, vertical=True)
        tbox(b, f, u1, u1 + 0.16, v0 - 0.04, v1 + 0.02, -0.16, 0.0, trim, R_JAMB, vertical=True)
        if head:
            tbox(b, f, u0 - 0.24, u1 + 0.24, v1 + 0.02, v1 + 0.3, -0.2, 0.0, trim, R_HEAD)
        tbox(b, f, u0 - 0.22, u1 + 0.22, v0 - 0.16, v0 - 0.02, -0.22, 0.0, trim, R_SILL)
        bb.fbox(b, f, u0, u0 + 0.06, v0, v1, r - 0.06, r, "M_Frame")
        bb.fbox(b, f, u1 - 0.06, u1, v0, v1, r - 0.06, r, "M_Frame")
        bb.fbox(b, f, u0, u1, v1 - 0.06, v1, r - 0.06, r, "M_Frame")
        um = 0.5 * (u0 + u1)
        bb.fbox(b, f, um - 0.025, um + 0.025, v0, v1, r - 0.05, r, "M_Frame")
        bb.fbox(b, f, u0, u1, v0 + 0.66 * (v1 - v0) - 0.025, v0 + 0.66 * (v1 - v0) + 0.025, r - 0.05, r, "M_Frame")
    else:
        tbox(b, f, u0 - 0.14, u1 + 0.14, v1, v1 + 0.24, -0.16, 0.0, trim, R_HEAD)
        tbox(b, f, u0 - 0.18, u1 + 0.18, v0 - 0.14, v0, -0.2, 0.0, trim, R_SILL)


def pot_row(b, f, u0, u1, v, t, rng, n):
    """Flower pots on a sill or balcony edge: a terracotta box, a leaf mound and, on some, flowers."""
    if n <= 0:
        return
    step = (u1 - u0) / n
    for k in range(n):
        uc = u0 + (k + 0.5) * step + rng.uniform(-0.08, 0.08)
        w = rng.uniform(0.22, 0.32)
        bb.fbox(b, f, uc - w / 2, uc + w / 2, v, v + 0.22, t - 0.24, t, "M_YdPot")
        h = rng.uniform(0.22, 0.42)
        P = f.P
        top = [P(uc - w * 0.7, v + 0.2, t - 0.28), P(uc + w * 0.7, v + 0.2, t - 0.28), P(uc + w * 0.5, v + 0.2 + h, t - 0.14),
               P(uc - w * 0.5, v + 0.2 + h, t - 0.14)]
        b.poly(top, f.N * 0.8 + Z * 0.6, "M_YdLeaf")
        b.poly([P(uc - w * 0.7, v + 0.2, t - 0.28), P(uc - w * 0.5, v + 0.2 + h, t - 0.14), P(uc - w * 0.35, v + 0.2, t - 0.02)],
               -f.A, "M_YdLeaf")
        b.poly([P(uc + w * 0.7, v + 0.2, t - 0.28), P(uc + w * 0.35, v + 0.2, t - 0.02), P(uc + w * 0.5, v + 0.2 + h, t - 0.14)],
               f.A, "M_YdLeaf")
        if rng.random() < 0.55:
            b.poly([P(uc - w * 0.35, v + 0.2 + h * 0.75, t - 0.27), P(uc + w * 0.35, v + 0.2 + h * 0.75, t - 0.27),
                    P(uc + w * 0.2, v + 0.2 + h * 1.05, t - 0.2), P(uc - w * 0.2, v + 0.2 + h * 1.05, t - 0.2)], f.N, "M_YdRug")


def rug(b, f, u0, u1, vb, proj, rng):
    """A rug thrown over the balcony railing: hangs 0.9-1.3 m down the front, a gold border band."""
    w = min(u1 - u0 - 0.2, rng.uniform(1.0, 1.5))
    uc = 0.5 * (u0 + u1) + rng.uniform(-0.2, 0.2)
    top = vb + 1.0
    h = rng.uniform(0.9, 1.3)
    bb.fbox(b, f, uc - w / 2, uc + w / 2, top - h, top + 0.03, -proj - 0.05, -proj - 0.02, "M_YdRug")
    bb.fbox(b, f, uc - w / 2, uc + w / 2, top - h, top - h + 0.08, -proj - 0.055, -proj - 0.05, "M_YdPot")
    bb.fbox(b, f, uc - w / 2 + 0.1, uc + w / 2 - 0.1, top - h * 0.55, top - h * 0.45, -proj - 0.055, -proj - 0.05, "M_YdPot")


def open_balcony(b, f, u0, u1, vb, proj, rng, detail, trim, extras):
    """Open balcony 1.0 m deep: slab with a trim-sheet edge (R8), iron railing, flower pots, sometimes a rug or a dish."""
    tbox(b, f, u0, u1, vb - 0.2, vb, -proj, 0.0, trim, R_SLAB)
    bb.fbox(b, f, u0, u1, vb + 0.96, vb + 1.01, -proj, -proj + 0.05, BAL)
    if detail:
        bb.fbox(b, f, u0, u1, vb + 0.08, vb + 0.11, -proj, -proj + 0.03, BAL)
        n = max(3, int((u1 - u0) / 0.13))
        for k in range(n + 1):
            uc = u0 + 0.03 + k * (u1 - u0 - 0.06) / n
            bb.fbox(b, f, uc - 0.01, uc + 0.01, vb, vb + 0.96, -proj + 0.01, -proj + 0.03, BAL)
        for uu in (u0, u1 - 0.04):
            bb.fbox(b, f, uu, uu + 0.04, vb, vb + 1.0, -proj, 0.0, BAL)
        kind = extras.pop(0) if extras else "pots"
        if kind == "pots":
            pot_row(b, f, u0 + 0.1, u1 - 0.1, vb + 1.01, -proj + 0.05, rng, max(2, int((u1 - u0) / 0.55)))
        elif kind == "rug":
            rug(b, f, u0, u1, vb, proj, rng)
            pot_row(b, f, u0 + 0.1, u0 + 0.9, vb + 1.01, -proj + 0.05, rng, 2)
        elif kind == "dish":
            bm.tilted_dish(b, f.P(u1 - 0.45, 0, 0).x, f.P(u1 - 0.45, 0, -proj + 0.1).y, vb + 1.25, 0.3, rng)
    else:
        bb.fbox(b, f, u0, u1, vb, vb + 0.96, -proj + 0.0, -proj + 0.04, BAL)


def glass_balcony(b, f, u0, u1, vb, h, proj, wall, trim, rng, p_lit, detail):
    """Closed glass balcony (0.8 m): the shared one, with the slab edge and the top on the trim sheet."""
    bm.glass_balcony(b, f, u0, u1, vb, h, proj, wall, rng, p_lit, detail)
    if detail:
        tbox(b, f, u0 - 0.06, u1 + 0.06, vb - 0.24, vb - 0.02, -proj - 0.06, 0.0, trim, R_SLAB)


def cumba_stack(b, f, uc, w, proj, z0, h, wall, trim, rng, detail, p_lit):
    """Angled cumba bay (the Istanbul kit's), with a moulded apron under it on the trim sheet."""
    bi.cumba(b, f, uc, w, proj, z0, h, wall, trim, rng, detail, p_lit, roof=False)
    if detail:
        tbox(b, f, uc - w / 2 - 0.1, uc + w / 2 + 0.1, z0 - 0.3, z0, -proj * 0.92, 0.0, trim, R_FRIEZE)


SHUTTER_MATS = ("M_Paint_Door_Blue", "M_Apt_AwningGreen", "M_Metal_Painted")
CLOTH_MATS = ("M_YdRug", "M_Paint_Door_Blue", "M_Apt_AwningOchre", "M_Apt_AwningGreen", "M_YdTrim_Cream")


def shutters(b, f, ops, rng):
    """Folding panjur shutters standing open beside about a third of the plain windows: three slat boards each side."""
    for o in ops:
        if o["kind"] != "win" or rng.random() > 0.35:
            continue
        mat = SHUTTER_MATS[rng.randrange(len(SHUTTER_MATS))]
        w = 0.5 * (o["u1"] - o["u0"])
        for (ua, ub) in ((o["u0"] - 0.17 - w, o["u0"] - 0.17), (o["u1"] + 0.17, o["u1"] + 0.17 + w)):
            bb.fbox(b, f, ua, ub, o["v0"], o["v1"], -0.05, 0.0, mat)
            for k in range(3):
                vv = o["v0"] + (k + 0.5) * (o["v1"] - o["v0"]) / 3.0
                bb.fbox(b, f, ua + 0.03, ub - 0.03, vv - 0.04, vv + 0.04, -0.075, -0.05, mat)


def laundry(b, f, u0, u1, vb, rng):
    """A washing line strung across an open balcony, 1.9 m up, with four to six pieces hanging from it."""
    bb.fbox(b, f, u0, u1, vb + 1.88, vb + 1.9, -0.72, -0.7, BAL)
    u = u0 + rng.uniform(0.05, 0.25)
    while u < u1 - 0.3:
        w = rng.uniform(0.28, 0.55)
        h = rng.uniform(0.35, 0.75)
        bb.fbox(b, f, u, min(u1, u + w), vb + 1.88 - h, vb + 1.88, -0.72, -0.705, CLOTH_MATS[rng.randrange(len(CLOTH_MATS))])
        u += w + rng.uniform(0.05, 0.3)


def chimney(b, x, y, z, h, wall, trim):
    b.box((x - 0.3, y - 0.22, z), (x + 0.3, y + 0.22, z + h), wall)
    b.box((x - 0.36, y - 0.28, z + h), (x + 0.36, y + 0.28, z + h + 0.1), trim)
    b.box((x - 0.08, y - 0.08, z + h + 0.1), (x + 0.08, y + 0.08, z + h + 0.4), "M_Metal_Painted")


def antenna(b, x, y, z):
    b.box((x - 0.02, y - 0.02, z), (x + 0.02, y + 0.02, z + 2.6), "M_Metal_Painted")
    for k, w in enumerate((0.9, 0.7, 0.5)):
        zz = z + 1.6 + 0.35 * k
        b.box((x - w / 2, y - 0.012, zz), (x + w / 2, y + 0.012, zz + 0.024), "M_Metal_Painted")


# ----------------------------------------------------------------------------- the block
def build_yd(sp, lod, rng):
    b = bb.Builder()
    detail = lod == 0
    W, D, F, N, GH = sp["W"], sp["D"], sp["F"], sp["N"], sp["GH"]
    wall, trim, base = sp["wall"], sp["ytrim"], sp["base"]
    zs = [0.0] + [GH + i * FH for i in range(F - 1)]
    ze = GH + (F - 1) * FH
    PIER = 0.55
    bw = (W - 2 * PIER) / N
    faces = {
        "front": bb.Face((-W / 2, 0, 0), (1, 0, 0), (0, -1, 0), W, ze),
        "right": bb.Face((W / 2, 0, 0), (0, 1, 0), (1, 0, 0), D, ze),
        "back": bb.Face((W / 2, D, 0), (-1, 0, 0), (0, 1, 0), W, ze),
        "left": bb.Face((-W / 2, D, 0), (0, -1, 0), (-1, 0, 0), D, ze),
    }
    extras = list(sp.get("extras", []))
    shop_geo = []
    display = []
    front_ops = []
    for name, f in faces.items():
        ops = []
        dface = detail and name == "front"
        if name == "front":
            lw = 1.5
            lobby_u = {"L": PIER + 0.2, "R": W - PIER - 0.2 - lw, "C": 0.5 * (W - lw)}[sp["lobby"]]
            ops.append(dict(kind="door", u0=lobby_u, u1=lobby_u + lw, v0=0.0, v1=2.5, r=0.3 if detail else 0.05,
                            glass="M_Paint_Door_Blue", wall=base))
            if sp["lobby"] == "L":
                free = [(lobby_u + lw + 0.35, W - PIER)]
            elif sp["lobby"] == "R":
                free = [(PIER, lobby_u - 0.35)]
            else:
                free = [(PIER, lobby_u - 0.35), (lobby_u + lw + 0.35, W - PIER)]
            shops = sp["shop"]
            for si, (a, c) in enumerate(free):
                if si >= len(shops):     # the bay beside a centre lobby has no shop sign: a display window into a lit room
                    ops.append(dict(kind="shop", u0=a + 0.35, u1=c - 0.35, v0=0.9, v1=2.9, r=0.85 if detail else 0.6,
                                    glass="M_ShopGlass", wall=base, interior=True, q=bb.shop_quad(si + 1)))
                    display.append((a + 0.35, c - 0.35))
                    continue
                kind = shops[si]
                cfg = SHOPS.get(kind, SHOPS["mixed"])
                sh_top = 3.05 if kind != "shato" else 2.95
                low = 0.15 if cfg[1] else 0.45
                ops.append(dict(kind="shop", u0=a + 0.15, u1=c - 0.15, v0=low, v1=sh_top, r=0.85 if detail else 0.6,
                                glass="M_ShopGlass", wall=base, interior=True, q=bb.shop_quad(cfg[2] + si)))
                shop_geo.append((a + 0.15, c - 0.15, kind))
            for fl in range(1, F):
                z0 = zs[fl]
                row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
                for k in range(N):
                    cu = PIER + (k + 0.5) * bw
                    style = row[k % len(row)]
                    if style in ("g", "o"):
                        bi.win_op(ops, rng, cu - 0.62, cu + 0.62, z0 + 0.12, z0 + 2.45, wall, 0.5, dface)
                    elif style == "b":
                        continue
                    else:
                        bi.win_op(ops, rng, cu - 0.56, cu + 0.56, z0 + 0.62, z0 + 2.32, wall, 0.5, dface)
            for o in ops:
                if o["kind"] == "win":
                    o["r"] = 0.24 if detail else 0.2         # deep reveals (LOD1 keeps most: the Low preset reads LOD1 from 18 m on the phone)
            front_ops = ops
        else:
            nb = max(2, int(round(f.W / (3.9 if name in ("right", "left") else 3.7))))
            floors_z = [0.9] + [zz + 0.6 for zz in zs[1:]]
            ops = bi.plain_ops(rng, f, False, floors_z, nb, wall, 0.4, 0.95, 1.8)
        bb.wall_decomp(b, f, ops, wall, base, GH if name == "front" else 0.9)
        bb.emit_ops(b, f, ops, dface)
        if name == "front" and not detail:
            lod1_reveals(b, f, ops)
        if name == "front":
            for o in ops:
                if o["kind"] == "win":
                    window_dress(b, f, o, trim, detail)
            for fl in range(1, F):                                              # floor string courses, 0.15 m proud
                tbox(b, f, -0.05, W + 0.05, zs[fl] - 0.2, zs[fl] + 0.06, -0.15, 0.0, trim, R_STRING)
            tbox(b, f, 0.0, W, GH - 0.32, GH - 0.06, -0.2, 0.0, trim, R_STRING)   # shopfront cornice over the fascias
            if detail:                                                           # corner quoins as pilasters up the storeys
                for (ua, ub) in ((-0.05, 0.4), (W - 0.4, W + 0.05)):
                    tbox(b, f, ua, ub, GH, ze - 0.62, -0.1, 0.0, trim, R_PILASTER, vertical=True)
        elif detail and name in ("right", "left"):
            for fl in range(1, F):                                              # the string course returns 1.2 m round the corner
                ua, ub = (0.0, 1.2) if name == "right" else (f.W - 1.2, f.W)
                tbox(b, f, ua, ub, zs[fl] - 0.2, zs[fl] + 0.06, -0.15, 0.0, trim, R_STRING)
        if detail and name != "front":
            for fl in range(1, F):
                bb.fbox(b, f, 0.0, f.W, zs[fl] - 0.15, zs[fl] + 0.05, -0.05, 0.0, FRAME)
    f = faces["front"]
    # ---- ground floor: rusticated piers, pilasters, fascias, awnings, lobby
    idx_sign = 0
    cuts = sorted([(a, c) for (a, c, _) in shop_geo] + [(a - 0.05, c + 0.05) for (a, c) in display]
                  + [(o["u0"] - 0.14, o["u1"] + 0.14) for o in front_ops if o["kind"] == "door"])
    cur = 0.0
    for (a, c) in cuts + [(W, W)]:
        if a - cur > 0.05:
            tbox(b, f, cur, a, 0.0, GH - 0.32, -0.1, 0.0, trim, R_RUSTIC)  # rusticated pier between openings (LOD1 too: flat concrete piers read as white quads under the Low night lamps)
        cur = max(cur, c)
    for (a, c, kind) in shop_geo:
        cfg = SHOPS.get(kind, SHOPS["mixed"])
        sh_top = 3.05 if kind != "shato" else 2.95
        fas_lo = sh_top + 0.12
        bb.fbox(b, f, a - 0.1, c + 0.1, fas_lo, GH - 0.32, -0.14, 0.0, "M_SignBand")
        if kind == "shato":
            if lod == 0:
                b.anchor("anchor_shato", f.P(0.5 * (a + c), fas_lo + 0.02, -0.14), f.N)
        else:
            idx_sign += 1
            if lod == 0:
                b.anchor("anchor_sign_%02d" % idx_sign, f.P(0.5 * (a + c), fas_lo + 0.45, -0.14), f.N)
            bm.awning(b, f, a, c, sh_top + 0.1 if detail else sh_top, 2.45, 1.15, cfg[0])
        if detail:
            tbox(b, f, a - 0.18, a, 0.0, GH - 0.32, -0.18, 0.0, trim, R_PILASTER, vertical=True)
            tbox(b, f, c, c + 0.18, 0.0, GH - 0.32, -0.18, 0.0, trim, R_PILASTER, vertical=True)
            if kind != "shato":
                idt.awning_arms(b, f, [a + 0.2, c - 0.25], 2.45, 1.15, "M_Metal_Painted")
            if cfg[1]:
                bb.fbox(b, f, a, c, sh_top - 0.25, sh_top + 0.1, -0.3, -0.04, "M_Metal_Corrugated")
                bb.fbox(b, f, a + 0.05, c - 0.05, 1.6, sh_top - 0.25, -0.1, -0.04, "M_Metal_Corrugated")
            elif kind in ("kahvehane", "firin", "bakkal"):     # a lamp over the shop door and a pot either side
                idt.lantern(b, f, 0.5 * (a + c), 2.5, "M_Metal_Painted")
    if detail:
        lo = [o for o in front_ops if o["kind"] == "door"][0]
        tbox(b, f, lo["u0"] - 0.2, lo["u1"] + 0.2, lo["v1"], lo["v1"] + 0.3, -0.45, 0.0, trim, R_HEAD)        # door hood
        for k in range(2):
            bb.fbox(b, f, lo["u0"] - 0.1, lo["u1"] + 0.1, 0.0, 0.14 * (k + 1), -0.3 + 0.14 * k, 0.0, "M_Concrete_Smooth")
        idt.door_panels(b, f, lo, trim)
        idt.lantern(b, f, lo["u1"] + 0.2, 1.8, "M_Metal_Painted")
    if lod == 0:
        b.anchor("anchor_blade_01", f.P(PIER * 0.5 if sp["lobby"] != "R" else W - PIER * 0.5, GH + 0.6, -0.3), f.N)
    # ---- balconies, bays, sill pots, AC
    for fl in range(1, F):
        z0 = zs[fl]
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        for k in range(N):
            cu = PIER + (k + 0.5) * bw
            style = row[k % len(row)]
            if style == "g":
                glass_balcony(b, f, cu - bw / 2 + 0.2, cu + bw / 2 - 0.2, z0, FH - 0.2, 0.8, wall, trim, rng, 0.5, detail)
            elif style == "o":
                open_balcony(b, f, cu - bw / 2 + 0.22, cu + bw / 2 - 0.22, z0, 1.0, rng, detail, trim, extras)
            elif style == "b":
                cumba_stack(b, f, cu, min(2.3, bw - 0.8), 0.85, z0 + 0.12, FH - 0.3, wall, trim, rng, detail, 0.55)
            elif detail and rng.random() < sp.get("sill_pots", 0.3):
                pot_row(b, f, cu - 0.5, cu + 0.5, z0 + 0.62 - 0.02, -0.2, rng, 2)
    for _ in range(sp["ac"] + 2):                      # AC boxes and downpipes on LOD1 as well: the Low preset sees them
        fl = rng.randrange(1, F)
        k = rng.randrange(N)
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        if row[k % len(row)] in ("g", "o", "b"):
            continue
        bm.ac_wall(b, f, PIER + (k + 0.5) * bw + 0.62 + 0.12, zs[fl] + 0.25)
    for uu in (0.45, W - 0.45 - 0.09):
        idt.downpipe(b, f, uu, 0.18, ze - 0.62, "M_Metal_Painted")
    if detail:
        shutters(b, f, front_ops, rng)
        for fl in range(1, F):
            row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
            for k in range(N):
                if row[k % len(row)] == "o" and rng.random() < 0.4:
                    cu = PIER + (k + 0.5) * bw
                    laundry(b, f, cu - bw / 2 + 0.3, cu + bw / 2 - 0.3, zs[fl], rng)
    # ---- roof
    if sp["roof"] == "hip":
        tbox(b, f, -0.3, W + 0.3, ze - 0.62, ze - 0.32, -0.24, 0.0, trim, R_DENTIL)
        tbox(b, f, -0.4, W + 0.4, ze - 0.32, ze + 0.12, -0.4, 0.0, trim, R_CORNICE)
        zr = bi.hip_roof(b, -W / 2, W / 2, 0.0, D, ze + 0.12, 24, 0.75, 0.35, 0.5, "M_Roof_Tile", trim, detail)
        if detail:
            chimney(b, -W * 0.25, D * 0.55, ze + 0.5, zr - ze + 0.5, wall, trim)
            chimney(b, W * 0.3, D * 0.7, ze + 0.5, zr - ze + 0.4, wall, trim)
            antenna(b, W * 0.05, D * 0.5, zr - 0.2)
    else:
        PAR = 0.95
        t = 0.22
        b.poly([(-W / 2, 0, ze), (W / 2, 0, ze), (W / 2, D, ze), (-W / 2, D, ze)], (0, 0, 1), "M_Roof_Bitumen")
        b.box((-W / 2 - 0.05, -0.05, ze), (W / 2 + 0.05, t, ze + PAR), wall)
        b.box((-W / 2 - 0.05, D - t, ze), (W / 2 + 0.05, D + 0.05, ze + PAR), wall)
        b.box((-W / 2 - 0.05, 0, ze), (-W / 2 + t, D, ze + PAR), wall)
        b.box((W / 2 - t, 0, ze), (W / 2 + 0.05, D, ze + PAR), wall)
        # front cornice: dentil band, then the main cornice 0.32 m proud, returning along both sides
        tbox(b, f, -0.12, W + 0.12, ze - 0.62, ze - 0.3, -0.18, 0.0, trim, R_DENTIL)
        tbox(b, f, -0.3, W + 0.3, ze - 0.3, ze + 0.22, -0.32, 0.0, trim, R_CORNICE)
        tbox(b, f, -0.12, W + 0.12, ze + PAR - 0.04, ze + PAR + 0.1, -0.14, 0.0, trim, R_STRING)        # parapet coping
        if detail:
            for name in ("right", "left"):
                fs = faces[name]
                ua, ub = (-0.3, 1.6) if name == "right" else (fs.W - 1.6, fs.W + 0.3)
                tbox(b, fs, ua, ub, ze - 0.3, ze + 0.22, -0.32, 0.0, trim, R_CORNICE)
            b.box((-W / 2 - 0.12, D - t - 0.1, ze + PAR), (W / 2 + 0.12, D + 0.12, ze + PAR + 0.1), trim)
            b.box((-W / 2 - 0.12, 0, ze + PAR), (-W / 2 + t + 0.1, D, ze + PAR + 0.1), trim)
            b.box((W / 2 - t - 0.1, 0, ze + PAR), (W / 2 + 0.12, D, ze + PAR + 0.1), trim)
        spots = [(-0.28 * W, 0.42 * D), (0.27 * W, 0.58 * D), (0.0, 0.3 * D), (-0.3 * W, 0.75 * D)]
        for ti in range(sp["tanks"]):
            x, y = spots[ti % 4]
            bm.water_tank(b, x, y, ze, rng.uniform(0.62, 0.8), rng.uniform(1.1, 1.5), bm.TANK if (ti + F) % 2 == 0 else bm.TANK2, detail)
        if sp["stair"]:
            if detail:
                bm.stairhead(b, W * 0.18, D - 3.4, W * 0.18 + 3.0, D - 0.9, ze, wall, trim)
            else:
                b.box((W * 0.18, D - 3.4, ze), (W * 0.18 + 3.0, D - 0.9, ze + 2.7), wall)
        if detail:
            for k in range(sp["dishes"]):
                bm.tilted_dish(b, -W * 0.4 + k * 1.2, D * 0.22, ze + PAR + 0.1, 0.32, rng)
            chimney(b, -W * 0.36, D * 0.62, ze, 1.9, wall, trim)
            antenna(b, W * 0.33, D * 0.3, ze)
    return b, ze


def lod2_yd(sp, ze):
    """Far LOD: the impostor box plus the roof cornice slab and the parapet, so the silhouette is not a bare box (about 40 tris)."""
    W, D = sp["W"], sp["D"]
    b = bi.lod2_boxes([(-W / 2, W / 2, ze, ze)], D, "flat")
    b.box((-W / 2 - 0.3, -0.32, ze - 0.3), (W / 2 + 0.3, 0.6, ze + 0.22), sp["ytrim"])
    b.box((-W / 2, 0.0, ze + 0.22), (W / 2, D, ze + 0.95), sp["wall"], top="M_Roof_Bitumen")
    # back-row relief (the second row is LOD2 only): string courses and balcony / bay slabs in the trim material, so no new draw
    tr, GH, PIER = sp["ytrim"], sp["GH"], 0.55
    bw = (W - 2 * PIER) / sp["N"]
    for fl in range(1, sp["F"]):
        z0 = GH + (fl - 1) * FH
        b.box((-W / 2 - 0.05, -0.15, z0 - 0.2), (W / 2 + 0.05, 0.0, z0 + 0.06), tr)
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        for k in range(sp["N"]):
            style = row[k % len(row)]
            if style not in ("o", "g", "b"):
                continue
            x0 = -W / 2 + PIER + k * bw + 0.22
            proj = 1.0 if style == "o" else 0.8
            b.box((x0, -proj, z0 - 0.2), (x0 + bw - 0.44, 0.0, z0), tr)                       # slab
    b.box((-W / 2, -0.12, GH - 0.32), (W / 2, 0.0, GH - 0.06), tr)                               # shopfront cornice
    return b


# ----------------------------------------------------------------------------- specs: one per bld_apt variant (same W, D, GH, lobby, shops)
def specs():
    base = {s["variant"]: s for s in bm.SPECS if s["id"] == "bld_apt"}
    plan = {   # variant: wall, trim, base, bal rows, roof, extras (one per open balcony, in build order), sill pot chance, name
        "a1": ("M_Plaster_Apt_YdStone", "M_YdTrim_Cream", "M_Concrete_Stained", ["o.o", ".g.", "o.o", ".g."], "flat",
               ["pots", "rug", "dish", "pots"], 0.4, "A1 five storeys cream stone render, open balconies with pots and a rug, bakkal"),
        "a2": ("M_Plaster_Apt_YdOchre", "M_YdTrim_Cream", "M_Concrete_Smooth", ["obo", "o.o", "obo", "o.o", "obo"], "flat",
               ["pots", "dish", "rug", "pots", "pots", "dish", "pots", "rug", "pots", "pots"], 0.3,
               "A2 six storeys ochre, stacked cumba in the centre bay, open balconies, firin"),
        "b1": ("M_Plaster_Apt_YdOxblood", "M_YdTrim_Cream", "M_Concrete_Stained", [".b.", "o.o", ".b.", "o.o", ".b."], "flat",
               ["rug", "pots", "pots", "dish", "pots", "pots"], 0.35, "B1 six storeys oxblood render, cumba bays and open balconies, kahvehane"),
        "b2": ("M_Plaster_Apt_YdSage", "M_YdTrim_Grey", "M_Concrete_Stained", ["o..o", ".gg.", "o..o", ".gg."], "flat",
               ["pots", "dish", "rug", "pots"], 0.3, "B2 five storeys sage, four bays, oto yedek parca"),
        "c1": ("M_Plaster_Apt_YdUmber", "M_YdTrim_Cream", "M_Brick_Painted", [".b.", "obo", ".b."], "hip",
               ["pots", "rug"], 0.55, "C1 four storeys old block, cumba bays, tiled hip roof over a cornice, bakkal"),
        "c2": ("M_Plaster_Apt_YdRose", "M_YdTrim_Cream", "M_Concrete_Smooth", ["b.o", "b.o", "b.."], "hip",
               ["pots", "rug"], 0.5, "C2 four storeys pink, cumba on the left bay, tiled hip roof, firin"),
        "d1": ("M_Plaster_Apt_YdGrey", "M_YdTrim_Grey", "M_Concrete_Stained", ["oo", "oo", "oo", "oo", "oo", "oo"], "flat",
               ["pots", "dish", "rug", "pots", "pots", "pots", "dish", "pots", "rug", "pots", "pots", "pots"], 0.2,
               "D1 seven storeys grey renewal block, open balconies all the way up, oto yedek parca"),
        "d2": ("M_Brick_YdWorn", "M_YdTrim_Cream", "M_Concrete_Stained", ["gbg", "gbg", "o.o", "gbg", "o.o", "gbg"], "flat",
               ["pots", "rug", "dish", "pots"], 0.3, "D2 seven storeys oxblood, central cumba stack and glass balconies, two shops"),
        "e1": ("M_Plaster_Apt_YdTerra", "M_YdTrim_Cream", "M_Concrete_Smooth", ["o.go", "obgo", "o.go", "obgo", "o.go"], "flat",
               ["pots", "rug", "dish", "pots", "pots", "pots", "rug", "pots", "dish", "pots"], 0.3,
               "E1 six storeys terracotta corner-type block, mixed balconies, wide bakkal"),
        "e2": ("M_Plaster_Apt_YdMint", "M_YdTrim_Cream", "M_Concrete_Smooth", ["gogg", "g.g.", "gogg", "g.g.", "gogg"], "flat",
               ["pots", "rug", "pots"], 0.3, "E2 six storeys sage, double-height shop for the SHATO sign"),
    }
    out = []
    for v in ("a1", "a2", "b1", "b2", "c1", "c2", "d1", "d2", "e1", "e2"):
        s = dict(base[v])
        wall, ytrim, bas, bal, roof, extras, pots, name = plan[v]
        s.update(id="bld_yd", variant=v, wall=wall, ytrim=ytrim, trim=ytrim, base=bas, bal=bal, roof=roof, extras=extras,
                 sill_pots=pots, name=name)
        out.append(s)
    return out


SPECS = specs()
TAGS = ["istanbul", "yildirim", "apartman", "residential", "shops", "balcony", "cumba", "trim_sheet"]


def write_materials(used):
    mats = {}
    for name, (base, rough, tint, cc, tile) in YD_MATS.items():
        if name not in used:
            continue
        rec = dict(base_color=base, roughness=rough, metallic=0.0, emission_color="#000000", emission_strength=0.0,
                   tint_for_impostor=tint, licence="project-owned")
        if name in TRIM_MATS:
            rec["textures"] = dict(basecolor=TRIM_TEX + "basecolor.png", normal=TRIM_TEX + "normal.png", roughness=TRIM_TEX + "roughness.png")
            rec["uv"] = "trim sheet: mesh UV = metres / 4 (the track's material_looks turn the world triplanar off)"
            rec["uv_tile_m"] = SHEET_M
            rec["source"] = "assets_src/world/tracks/istanbul_yildirim/trim/build_trim_sheet.py (baked relief, CC0 plaster grain)"
        elif cc:
            rec["textures"] = dict(basecolor=bm.CC0 + cc + "/basecolor.jpg", normal=bm.CC0 + cc + "/normal.jpg",
                                   roughness=bm.CC0 + cc + "/roughness.jpg")
            rec["uv"] = "metres, tiled every uv_tile_m"
            rec["uv_tile_m"] = tile
            rec["licence"] = "CC0-1.0"
            rec["source"] = "Poly Haven cc0 set " + cc
        else:
            rec["uv"] = "kit UVs (metres)"
        mats[name] = rec
    with open(os.path.join(OUT, "materials.json"), "w", newline="\r\n") as fh:
        json.dump({"coords": "godot_y_up", "generator": "build_yd_blocks.py", "materials": mats}, fh, indent=1)


def build_all(only):
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TEXD, exist_ok=True)
    bm.register_slots()
    kit_mats = json.load(open(impostor_facade.KIT_MATS, encoding="utf-8"))["materials"]
    for name, (base, rough, tint, cc, tile) in YD_MATS.items():
        kit_mats[name] = dict(base_color=base, tint_for_impostor=tint)
    cat = {"coords": "godot_y_up", "generator": "build_yd_blocks.py", "seed": SEED, "kit": "yildirim_blocks",
           "source": "assets_src/world/tracks/istanbul_yildirim/build_yd_blocks.py", "materials_file": "materials.json",
           "buildings": [], "items": []}
    rep = {"buildings": {}}
    used = set()
    for idx, sp in enumerate(SPECS, start=1):
        name = "%s_%s" % (sp["id"], sp["variant"])
        if only and name not in only:
            continue
        l0, ze = build_yd(sp, 0, random.Random(SEED + idx))
        l1, _ = build_yd(sp, 1, random.Random(SEED + idx))
        ib, ie = impostor_facade.atlas(dict(sp, family="apt", trim=sp["ytrim"]), idx, kit_mats)
        bb.write_png(os.path.join(TEXD, "impostor_%s_basecolor.png" % name), ib)
        bb.write_png(os.path.join(TEXD, "impostor_%s_emissive.png" % name), ie)
        l2 = lod2_yd(sp, ze)
        used.update(bi.export_building(name, sp["id"], sp["variant"], "apartman", {0: l0, 1: l1, 2: l2}, None,
                                       dict(sp, storeys=sp["F"]), None, TAGS, cat, rep))
    write_materials(used)
    rep["summary"] = dict(buildings=len(cat["buildings"]),
                          all_lod1_ok=all(v["lod1_ok"] for v in rep["buildings"].values()),
                          all_lod0_in_budget=all(v["lod0_in_budget"] for v in rep["buildings"].values()))
    with open(os.path.join(OUT, "catalog.json"), "w", newline="\r\n") as fh:
        json.dump(cat, fh, indent=1)
    with open(os.path.join(OUT, "report.json"), "w", newline="\r\n") as fh:
        json.dump(rep, fh, indent=1)
    print("SUMMARY", json.dumps(rep["summary"]))


if "--" in _argv and _argv[_argv.index("--") + 1:][:1] == ["build"]:
    build_all(_argv[_argv.index("--") + 2:])
