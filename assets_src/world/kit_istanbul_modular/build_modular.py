"""STREET EMPIRE - modular Istanbul residential kit (apartman blocks, 4-7 storeys, shop ground floors).

Run (Blender 5.3, deterministic, CPU only):
  blender.exe --background --factory-startup --python build_modular.py -- build [id ...]
Writes out/: bld_apt_<family><n>.glb (LOD0, LOD1, LOD2 impostor, -colonly box), textures/ (impostor atlases),
materials.json (new names only), catalog.json (building-kit format), report.json.
Then: py -3.10 ship_modular.py  (copies to game/assets/world/yildirim/kit and the impostor atlases to kits/buildings/textures).

Geometry, not photographs. Every block is MODELLED: a concrete frame (floor slab bands and party-wall columns proud of the
wall) with painted-render infill, windows with surrounds and sashes, closed-glass balconies (the Istanbul cumba-style
projecting glazed balcony), open balconies with railings, angled bay windows, AC condensers, rooftop water tanks, satellite
dishes and stair-heads, and a shop ground floor (bakkal, kahvehane, firin, oto yedek parca) with fascia board, tent awning
and roll-down shutters. One generator, five families (A-E) x two parameter sets; storeys, bays, balcony rhythm, colours,
roof and shop type are parameters, so a block never repeats its neighbour.

Conventions (as the other kits): Blender metres, Z up, front facade faces -Y, origin = centre of the front facade at the
pavement, godot = (bx, bz, -by). Anchors: anchor_sign_NN on shop fascias (invented Turkish sign names are placed by the layout),
anchor_blade_NN on the lobby pier, anchor_shato on the wide fascia of bld_apt_e2 (the owner's restaurant sign).
Reuses the building kit helpers (build_buildings.py), the Istanbul kit detail helpers (build_istanbul.py, istanbul_detail.py).
"""
import json
import math
import os
import random
import sys

_argv = sys.argv
sys.argv = ["x", "--", "noop"]            # importing the other kits must not rebuild them
KIT = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, KIT)
sys.path.insert(0, os.path.join(KIT, "..", "kit_istanbul"))
sys.path.insert(0, os.path.join(KIT, "..", "kit_buildings"))
sys.path.insert(0, os.path.join(KIT, "..", "kit_props"))
sys.path.insert(0, os.path.join(KIT, "..", "..", "..", "assets_src", "pipeline"))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import build_buildings as bb  # noqa: E402
import build_istanbul as bi  # noqa: E402
import istanbul_detail as idt  # noqa: E402
sys.argv = _argv

OUT = os.path.join(KIT, "out")
TEXD = os.path.join(OUT, "textures")
bi.OUT, bi.TEXD = OUT, TEXD            # export_building writes through the Istanbul kit module globals
SEED = 20261201
Z = Vector((0.0, 0.0, 1.0))
FH = 3.0                                # storey height
CC0 = "game/assets/textures/cc0/"
FRAME = "M_Concrete_Stained"
ACM, TANK, TANK2, DISH = "M_Apt_AC", "M_Apt_Tank", "M_Apt_TankDark", "M_Apt_Dish"

# new material names only: (base hex, roughness, tint for the impostor, cc0 set or None, uv tile m)
# CC0 sets (Poly Haven): white_stucco_02, grey_plaster_02, grey_plaster_03, red_plaster_weathered; the base colour tints the photo set.
NEW = {
    "M_Plaster_Apt_Cream": ("#F1E4C2", 0.85, "#B5A98C", "white_stucco_02", 2.2),
    "M_Plaster_Apt_Pink": ("#E6A9A1", 0.85, "#A88078", "white_stucco_02", 2.2),
    "M_Plaster_Apt_Grey": ("#BFD0D8", 0.85, "#9AA0A0", "white_stucco_02", 2.2),
    "M_Plaster_Apt_Ochre": ("#FFDDA0", 0.85, "#A8895A", "grey_plaster_03", 2.2),
    "M_Plaster_Apt_Sage": ("#B8D8B0", 0.85, "#8E9C86", "grey_plaster_02", 2.2),
    "M_Plaster_Apt_Terra": ("#E4B8A6", 0.85, "#95604C", "red_plaster_weathered", 2.2),
    ACM: ("#DADEDF", 0.5, "#B8BDBF", None, 1.0),
    TANK: ("#CBD0D3", 0.55, "#A5AAAD", None, 1.0),
    TANK2: ("#2A2D31", 0.6, "#2A2D31", None, 1.0),
    DISH: ("#E6E5DF", 0.45, "#C9C8C2", None, 1.0),
    "M_Apt_AwningGreen": ("#2C5A3A", 0.9, "#2C5A3A", None, 1.0),
    "M_Apt_AwningBlue": ("#27456F", 0.9, "#27456F", None, 1.0),
    "M_Apt_AwningOchre": ("#B4812E", 0.9, "#B4812E", None, 1.0),
    # district families (q85): stone, limestone, brick and roller doors on the Poly Haven CC0 sets already in the repo
    "M_Stone_Ashlar_Sand": ("#F7EBD6", 0.8, "#B9A788", "sandstone_blocks_08", 3.0),
    "M_Stone_Ashlar_Grey": ("#D9D6D0", 0.8, "#A19E97", "sandstone_blocks_08", 3.0),
    "M_Stone_Old": ("#F2EADC", 0.85, "#A0967F", "large_sandstone_blocks_01", 3.5),
    "M_Stone_Limestone": ("#FFF9EE", 0.7, "#CBC2B0", "marble_01", 3.0),
    "M_Stone_Trim_Pale": ("#F6F0E4", 0.75, "#C9C1AF", "beige_wall_001", 2.0),
    "M_Brick_Workshop": ("#E8E0D2", 0.9, "#9D9383", "painted_worn_brick", 2.5),
    "M_Brick_Old": ("#F4ECE4", 0.9, "#8C604E", "castle_brick_02_white", 2.5),
    "M_Apt_RollerBlue": ("#7790A8", 0.55, "#5B6F82", "corrugated_iron_03", 1.5),
    "M_Apt_RollerGrey": ("#C0C4C6", 0.55, "#8E9294", "corrugated_iron_03", 1.5),
    "M_Apt_AwningNavy": ("#22314E", 0.9, "#22314E", None, 1.0),
}


def register_slots():
    bi.register_blender_slots()
    for name, (base, rough, tint, cc, tile) in NEW.items():
        bb.FLAT_SLOTS[name] = dict(base=base, rough=rough, metal=0.0, emit="#000000", estr=0.0, tint=tint, uv="metres")


def write_materials(used):
    mats = {}
    for name, (base, rough, tint, cc, tile) in NEW.items():
        if name not in used:
            continue
        rec = dict(base_color=base, roughness=rough, metallic=0.0, emission_color="#000000", emission_strength=0.0,
                   uv="metres, tiled every uv_tile_m", tint_for_impostor=tint, licence="project-owned")
        if cc:
            rec["textures"] = dict(basecolor=CC0 + cc + "/basecolor.jpg", normal=CC0 + cc + "/normal.jpg",
                                   roughness=CC0 + cc + "/roughness.jpg")
            rec["uv_tile_m"] = tile
            rec["licence"] = "CC0-1.0"
            rec["source"] = "Poly Haven cc0 set " + cc
        mats[name] = rec
    with open(os.path.join(OUT, "materials.json"), "w") as fh:
        json.dump({"coords": "godot_y_up", "generator": "build_modular.py", "materials": mats,
                   "notes": "New names only; M_Concrete_*, M_Metal_*, M_WindowAtlas, M_ShopGlass, ... come from the other materials.json files."},
                  fh, indent=1)


# ----------------------------------------------------------------------------- detail pieces
def tilted_dish(b, x, y, z, r, rng):
    """Satellite dish: eight-triangle bowl on a short arm, facing the sky to the south-east (front, -Y)."""
    d = Vector((0.25, -0.65, 0.72)).normalized()
    ex = d.cross(Z).normalized()
    ey = d.cross(ex).normalized()
    c = Vector((x, y, z))
    ring = [c + (ex * math.cos(2 * math.pi * k / 8) + ey * math.sin(2 * math.pi * k / 8)) * r for k in range(8)]
    back = c - d * (r * 0.28)
    for k in range(8):
        b.poly([ring[k], ring[(k + 1) % 8], back], d, DISH)
    b.box((x - 0.03, y - 0.03, z - 0.7), (x + 0.03, y + 0.03, z - 0.05), "M_Metal_Painted")
    b.box((x - 0.02, y - 0.02, z - 0.1), (x + 0.02, y - 0.25 * d.y * 2 + 0.02, z + 0.2), "M_Metal_Painted")


def water_tank(b, x, y, z, r, h, mat, detail):
    b.prism(x, y, z + 0.45, r, h, 12 if detail else 8, mat)
    if detail:
        b.prism(x, y, z + 0.45 + h, r * 0.82, 0.12, 10, mat)               # lid
        for sx in (-1, 1):
            for sy in (-1, 1):
                b.box((x + sx * r * 0.7 - 0.04, y + sy * r * 0.7 - 0.04, z), (x + sx * r * 0.7 + 0.04, y + sy * r * 0.7 + 0.04, z + 0.46), "M_Metal_Painted")
        b.box((x - r, y - 0.03, z + 0.45 + h * 0.5), (x + r, y + 0.03, z + 0.45 + h * 0.5 + 0.05), "M_Metal_Painted")  # strap


def ac_wall(b, f, u, v, mat=ACM):
    bb.fbox(b, f, u, u + 0.82, v, v + 0.55, -0.36, 0.0, mat)
    bb.fbox(b, f, u + 0.08, u + 0.74, v + 0.08, v + 0.47, -0.375, -0.36, "M_Frame")            # fan grille


def stairhead(b, x0, y0, x1, y1, z, wall, trim):
    b.box((x0, y0, z), (x1, y1, z + 2.7), wall)
    b.box((x0 - 0.1, y0 - 0.1, z + 2.7), (x1 + 0.1, y1 + 0.1, z + 2.84), trim)
    b.box((x0 + 0.4, y0 - 0.04, z), (x0 + 1.4, y0, z + 2.0), "M_Paint_Door_Blue")


def awning(b, f, u0, u1, v_top, v_low, reach, mats):
    n = max(4, int((u1 - u0) / 0.7))
    for k in range(n):
        ua = u0 + k * (u1 - u0) / n
        ub = ua + (u1 - u0) / n
        b.poly([f.P(ua, v_top, -0.05), f.P(ub, v_top, -0.05), f.P(ub, v_low, -reach), f.P(ua, v_low, -reach)],
               f.N * 0.5 + Z, mats[k % 2])
        b.poly([f.P(ua, v_low, -reach), f.P(ub, v_low, -reach), f.P(ub, v_low - 0.16, -reach), f.P(ua, v_low - 0.16, -reach)],
               f.N, mats[k % 2])


def glass_balcony(b, f, u0, u1, vb, h, proj, wall, rng, p_lit, detail):
    """Closed-glass balcony: slab, solid apron, glazed front and sides, top slab. The glass is window-atlas tiles (lit at night)."""
    t = lambda mat, a, c, v0, v1, t0, t1: bb.fbox(b, f, a, c, v0, v1, t0, t1, mat)
    t(FRAME, u0, u1, vb - 0.2, vb, -proj, 0.0)
    t(wall, u0, u1, vb, vb + 0.9, -proj, -proj + 0.1)
    t(wall, u0, u0 + 0.1, vb, vb + 0.9, -proj, 0.0)
    t(wall, u1 - 0.1, u1, vb, vb + 0.9, -proj, 0.0)
    t(FRAME, u0 - 0.04, u1 + 0.04, vb + h - 0.2, vb + h, -proj - 0.05, 0.0)
    gv0, gv1 = vb + 0.92, vb + h - 0.22
    um = 0.5 * (u0 + u1)
    for (pa, pc) in ((u0 + 0.1, um - 0.02), (um + 0.02, u1 - 0.1)):
        tile = bb.pick_tile(rng, p_lit)
        b.poly([f.P(pa, gv0, -proj - 0.01), f.P(pc, gv0, -proj - 0.01), f.P(pc, gv1, -proj - 0.01), f.P(pa, gv1, -proj - 0.01)],
               f.N, "M_WindowAtlas", bb.tile_uv(tile))
    for (uu, sgn) in ((u0 + 0.0, -1.0), (u1 - 0.0, 1.0)):
        tile = bb.pick_tile(rng, p_lit)
        b.poly([f.P(uu, gv0, -proj + 0.1), f.P(uu, gv0, -0.1), f.P(uu, gv1, -0.1), f.P(uu, gv1, -proj + 0.1)],
               f.A * sgn, "M_WindowAtlas", bb.tile_uv(tile))
    if detail:
        t(FRAME, um - 0.03, um + 0.03, gv0, gv1, -proj - 0.03, -proj)
        t(FRAME, u0, u1, gv0 - 0.04, gv0 + 0.04, -proj - 0.03, -proj)
        t(FRAME, u0, u1, gv1 - 0.04, gv1 + 0.04, -proj - 0.03, -proj)
        for uu in (u0 + 0.1, u1 - 0.1):
            t(FRAME, uu - 0.03, uu + 0.03, gv0, gv1, -proj - 0.03, -proj)


def open_balcony(b, f, u0, u1, vb, proj, rng, detail, rail="M_Metal_Painted"):
    """Open balcony: slab with a front lip, iron railing (top rail, mid rail, balusters), solid side plates."""
    bb.fbox(b, f, u0, u1, vb - 0.16, vb, -proj, 0.0, FRAME)
    bb.fbox(b, f, u0, u1, vb - 0.28, vb - 0.16, -proj + 0.05, -0.05, FRAME)
    bb.fbox(b, f, u0, u1, vb + 0.96, vb + 1.01, -proj, -proj + 0.05, rail)
    if detail:
        bb.fbox(b, f, u0, u1, vb + 0.45, vb + 0.48, -proj, -proj + 0.03, rail)
        n = max(3, int((u1 - u0) / 0.34))
        for k in range(n + 1):
            uc = u0 + 0.03 + k * (u1 - u0 - 0.06) / n
            bb.fbox(b, f, uc - 0.012, uc + 0.012, vb, vb + 0.96, -proj + 0.01, -proj + 0.04, rail)
        for uu in (u0, u1 - 0.04):
            bb.fbox(b, f, uu, uu + 0.04, vb, vb + 1.0, -proj, 0.0, rail)
    else:
        bb.fbox(b, f, u0, u1, vb, vb + 0.96, -proj + 0.0, -proj + 0.04, rail)


def pitched_bay(b, f, uc, w, proj, vb, h, wall, trim, rng, detail, p_lit):
    """Angled cumba-style bay window (the Istanbul kit's bay) with a flat trim top instead of a tiled hood."""
    bi.cumba(b, f, uc, w, proj, vb, h, wall, trim, rng, detail, p_lit, roof=False)


def win_frames_lite(b, f, ops, trim, surround=True, pediment=False):
    """Window dressing at half the triangles of build_istanbul.win_frames (the street view is draw-budget bound): head, sill and
    two jambs of the surround, one mullion and one transom across the pane. Sash borders are dropped: the pane sits in a 16 cm reveal."""
    for o in ops:
        if o["kind"] != "win":
            continue
        u0, u1, v0, v1, r = o["u0"], o["u1"], o["v0"], o["v1"], o["r"]
        if surround:
            bb.fbox(b, f, u0 - 0.1, u0, v0 - 0.08, v1 + 0.1, -0.07, 0.0, trim)
            bb.fbox(b, f, u1, u1 + 0.1, v0 - 0.08, v1 + 0.1, -0.07, 0.0, trim)
            bb.fbox(b, f, u0 - 0.14, u1 + 0.14, v1 + 0.08, v1 + 0.22, -0.1, 0.0, trim)
            bb.fbox(b, f, u0 - 0.12, u1 + 0.12, v0 - 0.12, v0 - 0.02, -0.12, 0.0, trim)
            if pediment:   # stone head moulding: a projecting cornice over the surround and a keystone
                bb.fbox(b, f, u0 - 0.24, u1 + 0.24, v1 + 0.22, v1 + 0.36, -0.22, 0.0, trim)
                bb.fbox(b, f, 0.5 * (u0 + u1) - 0.12, 0.5 * (u0 + u1) + 0.12, v1 - 0.05, v1 + 0.22, -0.13, 0.0, trim)
        um = 0.5 * (u0 + u1)
        bb.fbox(b, f, um - 0.025, um + 0.025, v0, v1, r - 0.06, r, trim)
        bb.fbox(b, f, u0, u1, v0 + 0.62 * (v1 - v0) - 0.025, v0 + 0.62 * (v1 - v0) + 0.025, r - 0.06, r, trim)


# ----------------------------------------------------------------------------- the generator
from specs_modular import NO_AWNING, ROLLER, SHOPS, SPECS, shop_top  # noqa: E402,F401  (FH stays below: the same 3.0 m storey)
import impostor_facade  # noqa: E402


def build_apt(sp, lod, rng):
    b = bb.Builder()
    detail = lod == 0
    W, D, F, N, GH = sp["W"], sp["D"], sp["F"], sp["N"], sp["GH"]
    wall, trim, base = sp["wall"], sp["trim"], sp["base"]
    stone = sp.get("stone", False)
    FRM = trim if stone else FRAME          # stone blocks: string courses in the trim stone, not an exposed concrete frame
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
    shop_geo = []    # (u0, u1, kind) of every shop, front face
    for name, f in faces.items():
        ops = []
        dface = detail and name == "front"
        if name == "front":
            lw = 1.5                                            # lobby door width
            lobby_u = {"L": PIER + 0.2, "R": W - PIER - 0.2 - lw, "C": 0.5 * (W - lw)}[sp["lobby"]]
            ops.append(dict(kind="door", u0=lobby_u, u1=lobby_u + lw, v0=0.0, v1=2.5, r=0.25 if detail else 0.05,
                            glass="M_Paint_Door_Blue", wall=base))
            free = [(PIER, W - PIER)]
            if sp["lobby"] == "L":
                free = [(lobby_u + lw + 0.35, W - PIER)]
            elif sp["lobby"] == "R":
                free = [(PIER, lobby_u - 0.35)]
            else:
                free = [(PIER, lobby_u - 0.35), (lobby_u + lw + 0.35, W - PIER)]
            shops = sp["shop"]
            for si, (a, c) in enumerate(free):
                if si >= len(shops):
                    continue                                    # a single shop beside a centre lobby: the far bay is a blank render panel
                kind = shops[si]
                cfg = SHOPS.get(kind, SHOPS["mixed"])
                sh_top = shop_top(kind, GH)
                if kind in ROLLER:   # workshop bay: the opening reaches the pavement, the roller door hangs in it
                    ops.append(dict(kind="shop", u0=a + 0.15, u1=c - 0.15, v0=0.02, v1=sh_top, r=0.45 if detail else 0.05,
                                    glass="M_ShopGlass", wall=base, interior=True, q=bb.shop_quad(cfg[2] + si)))
                elif cfg[1]:   # roll-down shutter shop (oto yedek parca): half-open shutter over a dim interior
                    ops.append(dict(kind="shop", u0=a + 0.15, u1=c - 0.15, v0=0.15, v1=sh_top, r=0.5 if detail else 0.05,
                                    glass="M_ShopGlass", wall=base, interior=True, q=bb.shop_quad(cfg[2] + si)))
                else:
                    ops.append(dict(kind="shop", u0=a + 0.15, u1=c - 0.15, v0=0.35 if kind in ("boutique", "otel") else 0.55, v1=sh_top, r=0.6 if detail else 0.05,
                                    glass="M_ShopGlass", wall=base, interior=True, q=bb.shop_quad(cfg[2] + si)))
                shop_geo.append((a + 0.15, c - 0.15, kind))
            for fl in range(1, F):
                z0 = zs[fl]
                row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
                for k in range(N):
                    cu = PIER + (k + 0.5) * bw
                    style = row[k % len(row)]
                    if style in ("g", "o", "w"):
                        bi.win_op(ops, rng, cu - 0.62, cu + 0.62, z0 + 0.12, z0 + 2.45, wall, 0.5, dface)
                    elif style == "b":
                        continue                                  # the angled bay carries the glazing
                    else:
                        bi.win_op(ops, rng, cu - 0.55, cu + 0.55, z0 + 0.5, z0 + 2.4, wall, 0.5, dface)
        else:
            span = f.W
            nb = max(2, int(round(span / 3.7)))
            floors_z = [0.9] + [zz + 0.6 for zz in zs[1:]]
            if name in ("right", "left"):
                nb = max(2, int(round(span / 3.9)))
            ops = bi.plain_ops(rng, f, False, floors_z, nb, wall, 0.4, 0.95, 1.8)
        bb.wall_decomp(b, f, ops, wall, base, GH if name == "front" else 0.9)
        bb.emit_ops(b, f, ops, dface)
        if detail:
            win_frames_lite(b, f, ops, trim, surround=(name == "front"), pediment=stone and sp.get("ped", True) and name == "front")
            for o in ops:
                if o["kind"] == "door" and name == "front" and o["glass"] == "M_Paint_Door_Blue":
                    idt.door_panels(b, f, o, trim)
            # concrete frame: slab edge bands, corner/party columns, cornice, plinth
            for fl in range(1, F):
                if stone:
                    bb.fbox(b, f, 0.0, f.W, zs[fl] - 0.1, zs[fl] + 0.08, -0.12, 0.0, FRM)      # string course
                else:
                    bb.fbox(b, f, 0.0, f.W, zs[fl] - 0.2, zs[fl] + 0.1, -0.07, 0.0, FRAME)
            bb.fbox(b, f, -0.05, f.W + 0.05, ze - 0.3, ze + 0.12, -0.2, 0.0, trim)
            if stone and name == "front":   # stepped stone cornice and corner quoins (alternating long and short blocks)
                bb.fbox(b, f, -0.1, f.W + 0.1, ze - 0.12, ze + 0.2, -0.48, 0.0, trim)
                bb.fbox(b, f, -0.02, f.W + 0.02, ze - 0.55, ze - 0.42, -0.14, 0.0, trim)
                zq, k = GH, 0
                while zq < ze - 0.75:
                    wq = 0.78 if k % 2 == 0 else 0.5
                    bb.fbox(b, f, -0.04, wq, zq + 0.03, zq + 0.42, -0.06, 0.0, trim)
                    bb.fbox(b, f, f.W - wq, f.W + 0.04, zq + 0.03, zq + 0.42, -0.06, 0.0, trim)
                    zq += 0.45
                    k += 1
            else:
                bb.fbox(b, f, -0.04, 0.3 if name != "front" else PIER, GH * (1 if name == "front" else 0) + (0.0 if name == "front" else 0.9), ze - 0.3, -0.08, 0.0, FRM)
                bb.fbox(b, f, f.W - (0.3 if name != "front" else PIER), f.W + 0.04, GH * (1 if name == "front" else 0) + (0.0 if name == "front" else 0.9), ze - 0.3, -0.08, 0.0, FRM)
            if name == "front":
                bb.fbox(b, f, 0.0, f.W, GH - 0.28, GH + 0.1, -0.2 if stone else -0.13, 0.0, FRM)  # ground-floor slab edge
                bb.fbox(b, f, 0.0, f.W, 0.0, 0.18, -0.08, 0.0, "M_Concrete_Smooth")           # plinth
        if name != "front":
            continue
        # ---- front only: shop details, balconies, AC, downpipes, anchors
        idx_sign = 0
        for (a, c, kind) in shop_geo:
            cfg = SHOPS.get(kind, SHOPS["mixed"])
            sh_top = shop_top(kind, GH)
            fas_lo = sh_top + 0.12
            bb.fbox(b, f, a - 0.1, c + 0.1, fas_lo, GH - 0.3, -0.12, 0.0, "M_SignBand")
            if kind == "shato":
                if lod == 0:
                    b.anchor("anchor_shato", f.P(0.5 * (a + c), fas_lo + 0.02, -0.14), f.N)
            else:
                idx_sign += 1
                if lod == 0:
                    b.anchor("anchor_sign_%02d" % idx_sign, f.P(0.5 * (a + c), fas_lo + 0.45, -0.14), f.N)
            if kind not in NO_AWNING:
                awning(b, f, a, c, sh_top + 0.1 if detail else sh_top, 2.45, 1.15, cfg[0])
            if kind in ROLLER:   # roller door in every LOD (a shut one must not show the interior card from afar)
                rb = ROLLER[kind]
                bb.fbox(b, f, a, c, sh_top - 0.32, sh_top + 0.08, -0.34, -0.02, cfg[0][0])        # roll housing
                bb.fbox(b, f, a + 0.04, c - 0.04, rb, sh_top - 0.32, -0.14, -0.08, cfg[0][0])      # slats
                if detail:
                    bb.fbox(b, f, a - 0.02, a + 0.08, 0.0, sh_top, -0.2, 0.0, "M_Metal_Painted")    # guide rails
                    bb.fbox(b, f, c - 0.08, c + 0.02, 0.0, sh_top, -0.2, 0.0, "M_Metal_Painted")
                    bb.fbox(b, f, a + 0.04, c - 0.04, rb, rb + 0.08, -0.17, -0.07, "M_Metal_Painted")  # bottom bar
            if kind == "otel":   # flat stone canopy over the hotel doors on two slim columns
                bb.fbox(b, f, a - 0.2, c + 0.2, sh_top + 0.02, sh_top + 0.3, -2.2, 0.0, trim)
                if detail:
                    for uu in (a + 0.1, c - 0.22):
                        bb.fbox(b, f, uu, uu + 0.12, 0.0, sh_top + 0.02, -2.05, -1.93, "M_Metal_Painted")
            if detail:
                bb.fbox(b, f, a - 0.12, a, 0.0, GH - 0.3, -0.12, 0.0, trim)                   # pilasters
                bb.fbox(b, f, c, c + 0.12, 0.0, GH - 0.3, -0.12, 0.0, trim)
                if kind not in NO_AWNING:
                    idt.awning_arms(b, f, [a + 0.2, c - 0.25], 2.45, 1.15, "M_Metal_Painted")
                if cfg[1] and kind not in ROLLER:   # roll-down shutter: housing box under the fascia and corrugated slats over the upper half of the opening
                    bb.fbox(b, f, a, c, sh_top - 0.25, sh_top + 0.1, -0.3, -0.04, "M_Metal_Corrugated")
                    bb.fbox(b, f, a + 0.05, c - 0.05, 1.6, sh_top - 0.25, -0.1, -0.04, "M_Metal_Corrugated")
        if detail:
            lo = [o for o in ops if o["kind"] == "door" and o["glass"] == "M_Paint_Door_Blue"][0]
            bb.fbox(b, f, lo["u0"] - 0.14, lo["u1"] + 0.14, lo["v1"], lo["v1"] + 0.14, -0.4, 0.05, trim)   # door hood
            for k in range(2):
                bb.fbox(b, f, lo["u0"] - 0.1, lo["u1"] + 0.1, 0.0, 0.14 * (k + 1), -0.3 + 0.14 * k, 0.0, "M_Concrete_Smooth")
            idt.lantern(b, f, lo["u1"] + 0.2, 1.8, "M_Metal_Painted")
        if lod == 0:
            b.anchor("anchor_blade_01", f.P(PIER * 0.5 if sp["lobby"] != "R" else W - PIER * 0.5, GH + 0.6, -0.3), f.N)
        for fl in range(1, F):
            z0 = zs[fl]
            row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
            for k in range(N):
                cu = PIER + (k + 0.5) * bw
                style = row[k % len(row)]
                if style == "g":
                    glass_balcony(b, f, cu - bw / 2 + 0.2, cu + bw / 2 - 0.2, z0 + 0.0, FH - 0.2 if fl < F - 1 else FH - 0.2,
                                  0.75, wall, rng, 0.5, detail)
                elif style == "o":
                    open_balcony(b, f, cu - bw / 2 + 0.25, cu + bw / 2 - 0.25, z0, 1.05, rng, detail)
                    if detail and rng.random() < 0.5:     # satellite dish on the railing
                        tilted_dish(b, -W / 2 + cu + rng.choice((-0.45, 0.45)), -1.1, z0 + 1.2, 0.3, rng)
                elif style == "b":
                    pitched_bay(b, f, cu, min(2.3, bw - 0.8), 0.8, z0 + 0.12, FH - 0.3, wall, trim, rng, detail, 0.55)
                elif style == "w":   # French balcony: stone sill slab and a shallow wrought-iron railing across the tall window
                    open_balcony(b, f, cu - 0.82, cu + 0.82, z0 + 0.1, 0.42, rng, detail)
        if detail:    # AC condensers hang under random upper windows, satellite dishes on the balcony fronts
            for _ in range(sp["ac"]):
                fl = rng.randrange(1, F)
                k = rng.randrange(N)
                cu = PIER + (k + 0.5) * bw
                row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
                if row[k % len(row)] in ("g", "o", "b", "w"):
                    continue
                ac_wall(b, f, cu + 0.62 - 0.05, zs[fl] + 0.18)
            for uu in (0.12, W - 0.12 - 0.09):
                idt.downpipe(b, f, uu, 0.18, ze - 0.3, "M_Metal_Painted")
    # ---- roof
    if sp["roof"] == "hip":
        zr = bi.hip_roof(b, -W / 2, W / 2, 0.0, D, ze, 24, 0.75, 0.35, 0.5, "M_Roof_Tile", trim, detail)
        if detail:
            bi.chimney(b, -W * 0.25, D * 0.55, ze + 0.5, zr - ze + 0.6)
            bi.chimney(b, W * 0.3, D * 0.7, ze + 0.5, zr - ze + 0.5)
            for _ in range(sp["dishes"]):
                tilted_dish(b, rng.uniform(-W * 0.35, W * 0.35), -0.7, ze + 0.6 + rng.uniform(0.2, 0.9), 0.3, rng)
    else:
        PAR = 0.95
        t = 0.2
        b.poly([(-W / 2, 0, ze), (W / 2, 0, ze), (W / 2, D, ze), (-W / 2, D, ze)], (0, 0, 1), "M_Roof_Bitumen")
        b.box((-W / 2 - 0.05, -0.05, ze), (W / 2 + 0.05, t, ze + PAR), wall)
        b.box((-W / 2 - 0.05, D - t, ze), (W / 2 + 0.05, D + 0.05, ze + PAR), wall)
        b.box((-W / 2 - 0.05, 0, ze), (-W / 2 + t, D, ze + PAR), wall)
        b.box((W / 2 - t, 0, ze), (W / 2 + 0.05, D, ze + PAR), wall)
        b.box((-W / 2 - 0.12, -0.12, ze + PAR), (W / 2 + 0.12, t + 0.1, ze + PAR + 0.1), trim)
        if detail:
            b.box((-W / 2 - 0.12, D - t - 0.1, ze + PAR), (W / 2 + 0.12, D + 0.12, ze + PAR + 0.1), trim)
            b.box((-W / 2 - 0.12, 0, ze + PAR), (-W / 2 + t + 0.1, D, ze + PAR + 0.1), trim)
            b.box((W / 2 - t - 0.1, 0, ze + PAR), (W / 2 + 0.12, D, ze + PAR + 0.1), trim)
        spots = [(-0.28 * W, 0.42 * D), (0.27 * W, 0.58 * D), (0.0, 0.3 * D), (-0.3 * W, 0.75 * D)]
        for ti in range(sp["tanks"]):
            x, y = spots[ti % 4]
            water_tank(b, x, y, ze, rng.uniform(0.62, 0.8), rng.uniform(1.1, 1.5), TANK if (ti + sp["F"]) % 2 == 0 else TANK2, detail)
        if sp["stair"]:
            stairhead(b, W * 0.18, D - 3.4, W * 0.18 + 3.0, D - 0.9, ze, wall, trim) if detail else \
                b.box((W * 0.18, D - 3.4, ze), (W * 0.18 + 3.0, D - 0.9, ze + 2.7), wall)
        if detail:
            for k in range(sp["dishes"]):
                tilted_dish(b, -W * 0.4 + k * 1.2, D * 0.25, ze + PAR + 0.1, 0.32, rng)
            b.box((W * 0.38, D * 0.4, ze), (W * 0.38 + 0.8, D * 0.4 + 0.4, ze + 0.55), ACM)
            for k in range(2):
                b.box((-W * 0.1 + k * 0.5, D * 0.8, ze), (-W * 0.1 + k * 0.5 + 0.03, D * 0.8 + 0.03, ze + 3.2), "M_Metal_Painted")
    return b, ze


def lod2_apt(sp, ze):
    W, D = sp["W"], sp["D"]
    return bi.lod2_boxes([(-W / 2, W / 2, ze, ze)], D, "flat")


def build_all(only):
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TEXD, exist_ok=True)
    register_slots()
    cat = {"coords": "godot_y_up", "generator": "build_modular.py", "seed": SEED, "kit": "istanbul_modular",
           "source": "assets_src/world/kit_istanbul_modular/build_modular.py", "materials_file": "materials.json",
           "buildings": [], "items": []}
    rep = {"buildings": {}}
    used = set()
    for idx, sp in enumerate(SPECS, start=1):
        name = "%s_%s" % (sp["id"], sp["variant"])
        if only and name not in only:
            continue
        l0, ze = build_apt(sp, 0, random.Random(SEED + idx))
        l1, _ = build_apt(sp, 1, random.Random(SEED + idx))
        spv = dict(sp, storeys=sp["F"])
        ib, ie = impostor_facade.atlas(sp, idx)   # facades painted from these parameters (was bb.impostor_atlas: flat rectangles)
        bb.write_png(os.path.join(TEXD, "impostor_%s_basecolor.png" % name), ib)
        bb.write_png(os.path.join(TEXD, "impostor_%s_emissive.png" % name), ie)
        l2 = lod2_apt(sp, ze)
        used.update(bi.export_building(name, sp["id"], sp["variant"], "apartman", {0: l0, 1: l1, 2: l2}, None, spv, None,
                                       ["istanbul", "apartman", "residential", "shops", "balcony"], cat, rep))
    if only:
        old_cat = json.load(open(os.path.join(OUT, "catalog.json")))
        old_rep = json.load(open(os.path.join(OUT, "report.json")))
        new_ids = {x["id"] for x in cat["buildings"]}
        for key in ("buildings", "items"):
            cat[key] = [x for x in old_cat.get(key, []) if x.get("id") not in new_ids] + cat[key]
        rep["buildings"] = {**{k: v for k, v in old_rep["buildings"].items() if k not in new_ids}, **rep["buildings"]}
        used |= set(json.load(open(os.path.join(OUT, "materials.json")))["materials"].keys())
    write_materials(used)
    rep["summary"] = dict(buildings=len(cat["buildings"]),
                          all_lod1_ok=all(v["lod1_ok"] for v in rep["buildings"].values()),
                          all_lod0_in_budget=all(v["lod0_in_budget"] for v in rep["buildings"].values()))
    suffix = ""
    with open(os.path.join(OUT, "catalog%s.json" % suffix), "w") as fh:
        json.dump(cat, fh, indent=1)
    with open(os.path.join(OUT, "report%s.json" % suffix), "w") as fh:
        json.dump(rep, fh, indent=1)
    print("SUMMARY", json.dumps(rep["summary"]))


if "--" in _argv and _argv[_argv.index("--") + 1:][:1] == ["build"]:
    build_all(_argv[_argv.index("--") + 2:])
