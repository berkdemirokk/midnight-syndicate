"""STREET EMPIRE - modular Istanbul residential kit (apartman blocks, 4-7 storeys, shop ground floors).

Run (Blender 5.3, deterministic, CPU only):
  blender.exe --background --factory-startup --python build_modular.py -- build [id ...]
Writes out/: <id>.glb (LOD0, LOD1, LOD2 impostor, -colonly box), textures/ (impostor atlases),
materials.json (new names only), catalog.json (building-kit format), report.json.
With ids (e.g. build bld_dd_f1 bld_dd_g2) only those blocks are built and MERGED into the existing catalog.json, report.json and
materials.json (entries already there stay byte-identical, the files keep their CRLF line ends); every other out/ file is untouched.
KIT_OUT=<dir> redirects all output (experiments). Families: "apt" (A-E, Yildirim, the default), "shed" (F workshop shed row),
"stone" (G late-Ottoman block), "apt70" (H 1960s-70s concrete apartman); the last three are the Dolapdere ids bld_dd_f1..h2
(specs in specs_modular.DD_SPECS, drawn by build_shed / build_stone / build_apt70, painted for the LOD2 impostor by impostor_facade).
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

sys.modules.setdefault("build_modular", sys.modules[__name__])      # city_families.py imports the helpers of this module
import build_buildings as bb  # noqa: E402
import build_istanbul as bi  # noqa: E402
import istanbul_detail as idt  # noqa: E402
sys.argv = _argv

OUT = os.environ.get("KIT_OUT") or os.path.join(KIT, "out")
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
    # Dolapdere families (bld_dd_*): CC0 sets already in the repo, tinted
    "M_Plaster_Apt_Faded": ("#F0D9A0", 0.85, "#B79E68", "grey_plaster_03", 2.2),
    "M_Plaster_Apt_Rust": ("#E8B9A0", 0.88, "#A56A55", "red_plaster_weathered", 2.2),
    "M_Plaster_Apt_Wash": ("#C8DCC0", 0.85, "#8FA087", "grey_plaster_02", 2.2),
    "M_Stone_Ashlar": ("#EADFC8", 0.85, "#A99E8A", "sandstone_blocks_08", 2.4),
    "M_Stone_Dark": ("#CDBBA2", 0.85, "#8A7D6B", "large_sandstone_blocks_01", 3.0),
    "M_Dd_ShutterGrey": ("#9AA0A5", 0.5, "#7C8286", "corrugated_iron_03", 1.5),
    "M_Dd_ShutterGreen": ("#5E8E73", 0.55, "#46705A", "corrugated_iron_03", 1.5),
    "M_Dd_ShutterBlue": ("#5F82AD", 0.55, "#46638A", "corrugated_iron_03", 1.5),
    "M_Dd_ShutterRust": ("#C0764F", 0.65, "#8C5236", "corrugated_iron", 1.5),
    "M_Dd_RoofCorrug": ("#B3B6B8", 0.55, "#8E9193", "corrugated_iron_03", 1.5),
    "M_Dd_Tyre": ("#1D1D1F", 0.9, "#1D1D1F", None, 1.0),
    "M_Dd_LiftYellow": ("#D8A21C", 0.5, "#D8A21C", None, 1.0),
    "M_Dd_ShelfBlue": ("#3B6396", 0.6, "#3B6396", None, 1.0),
    "M_Dd_ShelfRed": ("#A63B2A", 0.6, "#A63B2A", None, 1.0),
    "M_Dd_Cardboard": ("#A9835B", 0.9, "#A9835B", None, 1.0),
    "M_Dd_Oil": ("#17140F", 0.18, "#17140F", None, 1.0),
    "M_Dd_DrumBlue": ("#2D5C92", 0.5, "#2D5C92", None, 1.0),
    "M_Dd_ClothWhite": ("#E8E5DB", 0.9, "#E8E5DB", None, 1.0),
    "M_Dd_ClothBlue": ("#4C78AA", 0.9, "#4C78AA", None, 1.0),
    "M_Dd_ClothRose": ("#C4566A", 0.9, "#C4566A", None, 1.0),
    "M_Dd_ClothYellow": ("#D8B545", 0.9, "#D8B545", None, 1.0),
}
from specs_modular import CITY_EMIT, CITY_MATS, CITY_METAL  # noqa: E402
NEW.update(CITY_MATS)                  # Taksim / Nisantasi families (bld_tk_*, bld_ns_*)
METAL = {"M_Dd_ShutterGrey": 0.3, "M_Dd_ShutterGreen": 0.3, "M_Dd_ShutterBlue": 0.3, "M_Dd_ShutterRust": 0.3, "M_Dd_RoofCorrug": 0.3,
         "M_Dd_LiftYellow": 0.3, "M_Dd_DrumBlue": 0.3}
METAL.update(CITY_METAL)


def register_slots():
    bi.register_blender_slots()
    for name, (base, rough, tint, cc, tile) in NEW.items():
        em = CITY_EMIT.get(name)
        bb.FLAT_SLOTS[name] = dict(base=base, rough=rough, metal=CITY_METAL.get(name, 0.0), emit=em[0] if em else "#000000",
                                   estr=em[1] if em else 0.0, tint=tint, uv="metres")


def write_materials(used):
    mats = {}
    for name, (base, rough, tint, cc, tile) in NEW.items():
        if name not in used:
            continue
        em = CITY_EMIT.get(name)
        rec = dict(base_color=base, roughness=rough, metallic=METAL.get(name, 0.0), emission_color=em[0] if em else "#000000",
                   emission_strength=em[1] if em else 0.0,
                   uv="metres, tiled every uv_tile_m", tint_for_impostor=tint, licence="project-owned")
        if cc:
            rec["textures"] = dict(basecolor=CC0 + cc + "/basecolor.jpg", normal=CC0 + cc + "/normal.jpg",
                                   roughness=CC0 + cc + "/roughness.jpg")
            rec["uv_tile_m"] = tile
            rec["licence"] = "CC0-1.0"
            rec["source"] = "Poly Haven cc0 set " + cc
        mats[name] = rec
    with open(os.path.join(OUT, "materials.json"), "w", newline="\r\n") as fh:   # CRLF: the shipped files were written on Windows, byte-identical rewrites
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


def win_frames_lite(b, f, ops, trim, surround=True):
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
        um = 0.5 * (u0 + u1)
        bb.fbox(b, f, um - 0.025, um + 0.025, v0, v1, r - 0.06, r, trim)
        bb.fbox(b, f, u0, u1, v0 + 0.62 * (v1 - v0) - 0.025, v0 + 0.62 * (v1 - v0) + 0.025, r - 0.06, r, trim)


# ----------------------------------------------------------------------------- the generator
from specs_modular import SHOPS, SPECS  # noqa: E402,F401  (FH stays below: the same 3.0 m storey)
import impostor_facade  # noqa: E402


def build_apt(sp, lod, rng):
    b = bb.Builder()
    detail = lod == 0
    W, D, F, N, GH = sp["W"], sp["D"], sp["F"], sp["N"], sp["GH"]
    wall, trim, base = sp["wall"], sp["trim"], sp["base"]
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
                sh_top = 3.05 if kind != "shato" else 2.95
                if cfg[1]:   # roll-down shutter shop (oto yedek parca): half-open shutter over a dim interior
                    ops.append(dict(kind="shop", u0=a + 0.15, u1=c - 0.15, v0=0.15, v1=sh_top, r=0.5 if detail else 0.05,
                                    glass="M_ShopGlass", wall=base, interior=True, q=bb.shop_quad(cfg[2] + si)))
                else:
                    ops.append(dict(kind="shop", u0=a + 0.15, u1=c - 0.15, v0=0.55, v1=sh_top, r=0.6 if detail else 0.05,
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
        lod1_front = not detail and name == "front"          # Low preset 35-110 m: real reveals, heads, sills (dd_families.lod1_*)
        if lod1_front:
            dd_families.lod1_deepen(ops)
        bb.emit_ops(b, f, ops, dface or lod1_front)
        if lod1_front:
            dd_families.lod1_frames(b, f, ops, trim, sill=F < 6)
        if detail:
            win_frames_lite(b, f, ops, trim, surround=(name == "front"))
            for o in ops:
                if o["kind"] == "door" and name == "front" and o["glass"] == "M_Paint_Door_Blue":
                    idt.door_panels(b, f, o, trim)
            # concrete frame: slab edge bands, corner/party columns, cornice, plinth
            for fl in range(1, F):
                bb.fbox(b, f, 0.0, f.W, zs[fl] - 0.2, zs[fl] + 0.1, -0.07, 0.0, FRAME)
            bb.fbox(b, f, -0.05, f.W + 0.05, ze - 0.3, ze + 0.12, -0.2, 0.0, trim)
            bb.fbox(b, f, -0.04, 0.3 if name != "front" else PIER, GH * (1 if name == "front" else 0) + (0.0 if name == "front" else 0.9), ze - 0.3, -0.08, 0.0, FRAME)
            bb.fbox(b, f, f.W - (0.3 if name != "front" else PIER), f.W + 0.04, GH * (1 if name == "front" else 0) + (0.0 if name == "front" else 0.9), ze - 0.3, -0.08, 0.0, FRAME)
            if name == "front":
                bb.fbox(b, f, 0.0, f.W, GH - 0.28, GH + 0.1, -0.13, 0.0, FRAME)              # ground-floor slab edge
                bb.fbox(b, f, 0.0, f.W, 0.0, 0.18, -0.08, 0.0, "M_Concrete_Smooth")           # plinth
        if name != "front":
            continue
        # ---- front only: shop details, balconies, AC, downpipes, anchors
        idx_sign = 0
        for (a, c, kind) in shop_geo:
            cfg = SHOPS.get(kind, SHOPS["mixed"])
            sh_top = 3.05 if kind != "shato" else 2.95
            fas_lo = sh_top + 0.12
            bb.fbox(b, f, a - 0.1, c + 0.1, fas_lo, GH - 0.3, -0.12, 0.0, "M_SignBand")
            if kind == "shato":
                if lod == 0:
                    b.anchor("anchor_shato", f.P(0.5 * (a + c), fas_lo + 0.02, -0.14), f.N)
            else:
                idx_sign += 1
                if lod == 0:
                    b.anchor("anchor_sign_%02d" % idx_sign, f.P(0.5 * (a + c), fas_lo + 0.45, -0.14), f.N)
            if kind != "shato":
                awning(b, f, a, c, sh_top + 0.1 if detail else sh_top, 2.45, 1.15, cfg[0])
            if detail:
                bb.fbox(b, f, a - 0.12, a, 0.0, GH - 0.3, -0.12, 0.0, trim)                   # pilasters
                bb.fbox(b, f, c, c + 0.12, 0.0, GH - 0.3, -0.12, 0.0, trim)
                if kind != "shato":
                    idt.awning_arms(b, f, [a + 0.2, c - 0.25], 2.45, 1.15, "M_Metal_Painted")
                if cfg[1]:   # roll-down shutter: housing box under the fascia and corrugated slats over the upper half of the opening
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
        if detail:    # AC condensers hang under random upper windows, satellite dishes on the balcony fronts
            for _ in range(sp["ac"]):
                fl = rng.randrange(1, F)
                k = rng.randrange(N)
                cu = PIER + (k + 0.5) * bw
                row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
                if row[k % len(row)] in ("g", "o", "b"):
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


# ----------------------------------------------------------------------------- Dolapdere families (F shed, G stone block, H 1970s apartman)
# Same generator, same conventions (front -Y, origin = centre of the front facade at the pavement), same Face/ops machinery as build_apt.
CLOTH = ["M_Dd_ClothWhite", "M_Dd_ClothBlue", "M_Dd_ClothRose", "M_Dd_ClothYellow"]


def faces_of(W, D, ze):
    return {
        "front": bb.Face((-W / 2, 0, 0), (1, 0, 0), (0, -1, 0), W, ze),
        "right": bb.Face((W / 2, 0, 0), (0, 1, 0), (1, 0, 0), D, ze),
        "back": bb.Face((W / 2, D, 0), (-1, 0, 0), (0, 1, 0), W, ze),
        "left": bb.Face((-W / 2, D, 0), (0, -1, 0), (-1, 0, 0), D, ze),
    }


def rib(b, f, u0, u1, v, h, t0, t1, mat):
    """Horizontal rib proud of a flat surface at depth t0 (front, top, bottom faces only: 6 triangles)."""
    b.poly([f.P(u0, v, t1), f.P(u1, v, t1), f.P(u1, v + h, t1), f.P(u0, v + h, t1)], f.N, mat)
    b.poly([f.P(u0, v + h, t1), f.P(u1, v + h, t1), f.P(u1, v + h, t0), f.P(u0, v + h, t0)], Z, mat)
    b.poly([f.P(u0, v, t0), f.P(u1, v, t0), f.P(u1, v, t1), f.P(u0, v, t1)], -Z, mat)


def blotch(b, cx, cy, z, rx, ry, mat, rng, n=8):
    """Irregular flat stain (oil, tyre marks) laid on a floor: an n-gon with jittered radii."""
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        j = rng.uniform(0.7, 1.15)
        pts.append((cx + math.cos(a) * rx * j, cy + math.sin(a) * ry * j, z))
    b.poly(pts, Z, mat)


def tyre_stack(b, x, y, n, rng, r=0.32):
    z = 0.0
    for k in range(n):
        rr = r * rng.uniform(0.97, 1.03)
        b.prism(x + rng.uniform(-0.02, 0.02), y + rng.uniform(-0.02, 0.02), z, rr, 0.19, 8, "M_Dd_Tyre")
        z += 0.2


def oil_drum(b, x, y, z, mat):
    b.prism(x, y, z, 0.29, 0.88, 8, mat)
    for dz in (0.1, 0.44, 0.76):
        b.prism(x, y, z + dz, 0.3, 0.035, 8, "M_Dd_Tyre")


def lift_post(b, f, ux, ty, mat, arms_v):
    """Two-post car lift column: base plate, post, carriage with two swing arms pointing toward the bay centre (u) and back (t)."""
    bb.fbox(b, f, ux - 0.3, ux + 0.3, 0.02, 0.06, ty - 0.3, ty + 0.3, "M_Frame")
    bb.fbox(b, f, ux - 0.11, ux + 0.11, 0.06, 2.75, ty - 0.14, ty + 0.14, mat)
    bb.fbox(b, f, ux - 0.14, ux + 0.14, arms_v, arms_v + 0.3, ty - 0.17, ty + 0.17, mat)
    sgn = 1.0 if ux < 0 else -1.0
    for dt in (-0.55, 0.55):
        bb.fbox(b, f, ux + sgn * 0.14, ux + sgn * 1.0, arms_v + 0.05, arms_v + 0.2, ty + dt - 0.06, ty + dt + 0.06, mat)


def shelf_unit(b, f, ua, ub, t0, t1, rng):
    """Steel parts shelf against a side wall (u range ua..ub is the shelf depth, t0..t1 its length): uprights, four boards, stock."""
    for tt in (t0, t1 - 0.05):
        for uu in (ua, ub - 0.05):
            bb.fbox(b, f, uu, uu + 0.05, 0.02, 2.1, tt, tt + 0.05, "M_Dd_ShelfBlue")
    for vv in (0.3, 0.85, 1.4, 1.95):
        bb.fbox(b, f, ua, ub, vv, vv + 0.04, t0, t1, "M_Dd_ShelfBlue")
        t = t0 + 0.12
        while t < t1 - 0.45:
            w = rng.uniform(0.28, 0.5)
            h = rng.uniform(0.25, 0.45)
            bb.fbox(b, f, ua + 0.05, ub - 0.06, vv + 0.04, vv + 0.04 + h, t, t + w, rng.choice(["M_Dd_Cardboard", "M_Dd_Cardboard", "M_Dd_ShelfRed", "M_Frame"]))
            t += w + rng.uniform(0.05, 0.2)


def shed_interior(b, f, u0, u1, OH, kind, rng, depth=5.0):
    """What you see through an open or half-open repair bay: floor with oil stains, side and back walls, ceiling strip light,
    a two-post lift, tyre stacks, a drum, a bench and a parts shelf."""
    cu = 0.5 * (u0 + u1)
    P = f.P
    b.poly([P(u0, 0.02, 0), P(u1, 0.02, 0), P(u1, 0.02, depth), P(u0, 0.02, depth)], Z, "M_Concrete_Smooth")
    b.poly([P(u0, OH, 0), P(u1, OH, 0), P(u1, OH, depth), P(u0, OH, depth)], -Z, "M_Concrete_Stained")
    b.poly([P(u0, 0.02, depth), P(u1, 0.02, depth), P(u1, OH, depth), P(u0, OH, depth)], f.N, "M_Concrete_Stained")
    b.poly([P(u0, 0.02, 0), P(u0, 0.02, depth), P(u0, OH, depth), P(u0, OH, 0)], f.A, "M_Concrete_Stained")
    b.poly([P(u1, 0.02, 0), P(u1, 0.02, depth), P(u1, OH, depth), P(u1, OH, 0)], -f.A, "M_Concrete_Stained")
    wx = lambda u: P(u, 0, 0).x
    blotch(b, wx(cu - 0.2), 1.9, 0.03, 1.0, 0.7, "M_Dd_Oil", rng)
    blotch(b, wx(cu + 0.7), 3.2, 0.03, 0.5, 0.4, "M_Dd_Oil", rng)
    bb.fbox(b, f, cu - 0.8, cu + 0.8, OH - 0.22, OH - 0.1, 2.2, 2.34, "M_CeilingStrip")
    bb.fbox(b, f, cu - 0.8, cu + 0.8, OH - 0.22, OH - 0.1, 3.7, 3.84, "M_CeilingStrip")
    lift_post(b, f, cu - 1.25, 3.0, "M_Dd_LiftYellow", 0.55 if kind == "h" else 1.15)
    lift_post(b, f, cu + 1.25, 3.0, "M_Dd_LiftYellow", 0.55 if kind == "h" else 1.15)
    shelf_unit(b, f, u0, u0 + 0.5, 1.2, 4.4, rng)
    tyre_stack(b, wx(u1 - 0.55), 1.1, 5, rng)
    tyre_stack(b, wx(u1 - 0.55), 1.8, 4, rng)
    tyre_stack(b, wx(u1 - 1.25), 1.35, 3, rng)
    oil_drum(b, wx(u1 - 0.5), 4.5, 0.02, "M_Dd_DrumBlue")
    bb.fbox(b, f, u1 - 1.6, u1 - 0.1, 0.02, 0.9, 4.6, 5.0, "M_Dd_ShelfBlue")                 # work bench against the back wall
    bb.fbox(b, f, u1 - 1.65, u1 - 0.05, 0.9, 0.95, 4.55, 5.0, "M_Wood_Planks")


def roll_shutter(b, f, u0, u1, OH, v_bottom, mat, detail):
    tc = 0.2 if detail else 0.14                              # LOD1 curtain sits 14 cm in (was 2 cm: a painted shutter on Low)
    """Roll-down shutter in the bay opening: housing box under the lintel, corrugated curtain with ribs, bottom bar, guide rails."""
    bb.fbox(b, f, u0, u1, OH - 0.42, OH, 0.04, 0.36, mat)
    bb.fbox(b, f, u0, u1, OH - 0.46, OH - 0.42, 0.0, 0.36, "M_Frame")
    vt = OH - 0.42
    b.poly([f.P(u0, v_bottom, tc), f.P(u1, v_bottom, tc), f.P(u1, vt, tc), f.P(u0, vt, tc)], f.N, mat)
    if detail:
        v = v_bottom + 0.16
        while v < vt - 0.1:
            rib(b, f, u0 + 0.07, u1 - 0.07, v, 0.045, 0.14, 0.2, mat)
            v += 0.2
        for uu in (u0, u1 - 0.08):
            bb.fbox(b, f, uu, uu + 0.08, 0.0, OH, 0.04, 0.22, "M_Frame")
        bb.fbox(b, f, u0 + 0.08, u1 - 0.08, v_bottom - 0.02, v_bottom + 0.1, 0.1, 0.24, "M_Frame")
        bb.fbox(b, f, 0.5 * (u0 + u1) - 0.05, 0.5 * (u0 + u1) + 0.05, v_bottom + 0.0, v_bottom + 0.22, 0.04, 0.1, "M_Frame")   # pull handle / padlock
    else:                                                     # LOD1: guide rails, bottom bar and a coarse rib every 45 cm
        for uu in (u0, u1 - 0.08):
            bb.fbox(b, f, uu, uu + 0.08, 0.0, OH - 0.42, 0.0, tc, "M_Frame")
        bb.fbox(b, f, u0 + 0.08, u1 - 0.08, v_bottom - 0.02, v_bottom + 0.1, tc - 0.08, tc, "M_Frame")
        v = v_bottom + 0.3
        while v < vt - 0.15:
            rib(b, f, u0 + 0.08, u1 - 0.08, v, 0.06, tc - 0.05, tc, mat)
            v += 0.45


def flat_roof_dd(b, sp, W, D, ze, wall, trim, detail, rng, PAR=0.95):
    """Flat roof with parapet and coping, rooftop water tanks, stair-head, dishes, an AC box and aerials (as build_apt, parameters from the spec)."""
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
    if sp.get("stair"):
        stairhead(b, W * 0.18, D - 3.4, W * 0.18 + 3.0, D - 0.9, ze, wall, trim) if detail else \
            b.box((W * 0.18, D - 3.4, ze), (W * 0.18 + 3.0, D - 0.9, ze + 2.7), wall)
    if detail:
        for k in range(sp["dishes"]):
            tilted_dish(b, -W * 0.4 + k * 1.2, D * 0.25, ze + PAR + 0.1, 0.32, rng)
        b.box((W * 0.38, D * 0.4, ze), (W * 0.38 + 0.8, D * 0.4 + 0.4, ze + 0.55), ACM)
        for k in range(2):
            b.box((-W * 0.1 + k * 0.5, D * 0.8, ze), (-W * 0.1 + k * 0.5 + 0.03, D * 0.8 + 0.03, ze + 3.2), "M_Metal_Painted")


def ground_dd(b, f, ops, sp, rng, detail, lod, W, GH, PIER, trim, base):
    """Lobby door and shop fronts of the stone and 1970s families (build_apt's ground floor, taller shop opening on stone blocks).
    Appends the ops and returns (shop_geo, lobby_op)."""
    lw = 1.5
    lobby_u = {"L": PIER + 0.2, "R": W - PIER - 0.2 - lw, "C": 0.5 * (W - lw)}[sp["lobby"]]
    lop = dict(kind="door", u0=lobby_u, u1=lobby_u + lw, v0=0.0, v1=2.5, r=0.25 if detail else 0.05, glass="M_Paint_Door_Blue", wall=base)
    ops.append(lop)
    if sp["lobby"] == "L":
        free = [(lobby_u + lw + 0.35, W - PIER)]
    elif sp["lobby"] == "R":
        free = [(PIER, lobby_u - 0.35)]
    else:
        free = [(PIER, lobby_u - 0.35), (lobby_u + lw + 0.35, W - PIER)]
    geo = []
    sh_top = sp.get("shop_top", 3.05)
    for si, (a, c) in enumerate(free):
        if si >= len(sp["shop"]):
            continue
        kind = sp["shop"][si]
        cfg = SHOPS.get(kind, SHOPS["mixed"])
        v0 = 0.15 if cfg[1] else 0.55
        ops.append(dict(kind="shop", u0=a + 0.15, u1=c - 0.15, v0=v0, v1=sh_top, r=0.5 if detail else 0.05,
                        glass="M_ShopGlass", wall=base, interior=True, q=bb.shop_quad(cfg[2] + si)))
        geo.append((a + 0.15, c - 0.15, kind))
    return geo, lop


def shop_dress(b, f, sp, geo, lop, trim, GH, detail, lod):
    sh_top = sp.get("shop_top", 3.05)
    idx = 0
    for (a, c, kind) in geo:
        cfg = SHOPS.get(kind, SHOPS["mixed"])
        fas_lo = sh_top + 0.12
        bb.fbox(b, f, a - 0.1, c + 0.1, fas_lo, GH - 0.3, -0.12, 0.0, "M_SignBand")
        idx += 1
        if lod == 0:
            b.anchor("anchor_sign_%02d" % idx, f.P(0.5 * (a + c), fas_lo + 0.45, -0.14), f.N)
        awning(b, f, a, c, sh_top + 0.1 if detail else sh_top, 2.45, 1.15, cfg[0])
        if detail:
            bb.fbox(b, f, a - 0.12, a, 0.0, GH - 0.3, -0.12, 0.0, trim)
            bb.fbox(b, f, c, c + 0.12, 0.0, GH - 0.3, -0.12, 0.0, trim)
            idt.awning_arms(b, f, [a + 0.2, c - 0.25], 2.45, 1.15, "M_Metal_Painted")
            if cfg[1]:
                bb.fbox(b, f, a, c, sh_top - 0.25, sh_top + 0.1, -0.3, -0.04, "M_Dd_ShutterGrey")
                bb.fbox(b, f, a + 0.05, c - 0.05, 1.6, sh_top - 0.25, -0.1, -0.04, "M_Dd_ShutterGrey")
    if detail:
        bb.fbox(b, f, lop["u0"] - 0.14, lop["u1"] + 0.14, lop["v1"], lop["v1"] + 0.14, -0.4, 0.05, trim)
        for k in range(2):
            bb.fbox(b, f, lop["u0"] - 0.1, lop["u1"] + 0.1, 0.0, 0.14 * (k + 1), -0.3 + 0.14 * k, 0.0, "M_Concrete_Smooth")
        idt.lantern(b, f, lop["u1"] + 0.2, 1.8, "M_Metal_Painted")
    if lod == 0:
        b.anchor("anchor_blade_01", f.P(0.35 if sp["lobby"] != "R" else sp["W"] - 0.35, GH + 0.6, -0.3), f.N)


# ----------------------------------------------------------------------------- F: workshop shed row
def build_shed(sp, lod, rng):
    b = bb.Builder()
    detail = lod == 0
    W, D, F, GH = sp["W"], sp["D"], sp["F"], sp["GH"]
    wall, trim, base = sp["wall"], sp["trim"], sp["base"]
    bays, shut = sp["bays"], sp["shutters"]
    n = len(bays)
    OH = 3.3                                                  # opening height of a repair bay
    PE, PM = 0.6, 0.5
    bw = (W - 2 * PE - (n - 1) * PM) / n
    ze = GH + 0.4 if F == 1 else GH + 3.0
    FB = OH + 0.18                                            # fascia band bottom
    FT = FB + 1.3                                             # fascia band top
    f = faces_of(W, D, ze)
    rise = math.tan(math.radians(10.0)) * D / 2.0
    bay_u = [(PE + k * (bw + PM), PE + k * (bw + PM) + bw) for k in range(n)]
    for name, fc in f.items():
        ops = []
        dface = detail and name == "front"
        if name == "front":
            for k, (u0, u1) in enumerate(bay_u):
                st = bays[k]
                if st == "c":
                    ops.append(dict(kind="door", u0=u0, u1=u1, v0=0.0, v1=OH, r=0.3 if detail else 0.08, glass=shut[k], wall=base))
                elif detail:
                    ops.append(dict(kind="open", u0=u0, u1=u1, v0=0.0, v1=OH, r=0.0, wall=base))
                else:
                    ops.append(dict(kind="shop", u0=u0, u1=u1, v0=0.0, v1=OH, r=0.05, glass="M_ShopGlass", wall=base,
                                    interior=True, q=bb.shop_quad(0)))
            if F == 2:
                for k, (u0, u1) in enumerate(bay_u):
                    cu = 0.5 * (u0 + u1)
                    for du in (-0.95, 0.95):
                        bi.win_op(ops, rng, cu + du - 0.65, cu + du + 0.65, GH + 0.8, GH + 2.35, wall, 0.4, dface)
        else:
            span = fc.W
            nb = max(2, int(round(span / 4.4)))
            bwd = span / nb
            for k in range(nb):
                cu = (k + 0.5) * bwd
                bi.win_op(ops, rng, cu - 0.6, cu + 0.6, OH - 1.0, OH - 0.1, wall, 0.3, False)
                if F == 2:
                    bi.win_op(ops, rng, cu - 0.55, cu + 0.55, GH + 0.9, GH + 2.3, wall, 0.4, False)
        bb.wall_decomp(b, fc, ops, wall, base, 1.0 if name == "front" else 0.9)
        lod1_front = not detail and name == "front"
        if lod1_front:
            dd_families.lod1_deepen(ops)
        bb.emit_ops(b, fc, ops, dface or lod1_front)
        if lod1_front:
            dd_families.lod1_frames(b, fc, ops, trim)
            bb.fbox(b, fc, -0.05, fc.W + 0.05, ze - 0.22, ze, -0.14, 0.0, trim)                 # eave band (LOD0 has it on every face)
        if detail:
            win_frames_lite(b, fc, ops, trim, surround=(name == "front"))
            bb.fbox(b, fc, -0.05, fc.W + 0.05, ze - 0.22, ze, -0.14, 0.0, trim)                 # cornice / eave band
        if name != "front":
            if name == "back" and detail:
                bb.fbox(b, fc, fc.W * 0.5 - 1.0, fc.W * 0.5 + 1.0, 0.0, 2.6, -0.06, 0.0, "M_Dd_ShutterGrey")   # back roller door
            continue
        # ---- front: concrete frame, lintel, fascia, shutters, interiors
        f0 = fc
        piers = [(0.0, PE)] + [(bay_u[k][1], bay_u[k + 1][0]) for k in range(n - 1)] + [(W - PE, W)]
        for (a, c) in piers:
            bb.fbox(b, f0, a, c, 0.0, ze if F == 1 else GH, -0.12, 0.0, "M_Concrete_Stained")
        bb.fbox(b, f0, 0.0, W, OH, OH + 0.18, -0.14, 0.0, "M_Concrete_Stained")                 # lintel beam
        bb.fbox(b, f0, 0.0, W, FB, FT, -0.16, -0.02, "M_SignBand")                              # fascia band
        bb.fbox(b, f0, -0.04, W + 0.04, FT, FT + 0.14, -0.2, 0.0, trim)                         # coping
        if F == 2:
            bb.fbox(b, f0, 0.0, W, GH - 0.12, GH + 0.1, -0.12, 0.0, "M_Concrete_Stained")       # slab edge
            for k in range(n + 1):
                uc = 0.0 if k == 0 else (W if k == n else bay_u[k - 1][1] + PM / 2)
                bb.fbox(b, f0, max(0.0, uc - 0.2), min(W, uc + 0.2), GH, ze, -0.1, 0.0, "M_Concrete_Stained")
        bb.fbox(b, f0, 0.0, W, 0.0, 0.16, -0.1, 0.0, "M_Concrete_Smooth")                      # plinth
        if lod == 0:
            for k, (u0, u1) in enumerate(bay_u):
                b.anchor("anchor_sign_%02d" % (k + 1), f0.P(0.5 * (u0 + u1), FB + 0.12, -0.16), f0.N)
            if W >= 9.5:
                b.anchor("anchor_sign_wide", f0.P(0.5 * W, FB + 0.12, -0.16), f0.N)
        for k, (u0, u1) in enumerate(bay_u):
            st = bays[k]
            if st == "c":
                roll_shutter(b, f0, u0, u1, OH, 0.1, shut[k], detail)
            elif st == "h":
                roll_shutter(b, f0, u0, u1, OH, 1.5, shut[k], detail)
                if detail:
                    shed_interior(b, f0, u0, u1, OH, "h", rng)
            else:
                bb.fbox(b, f0, u0, u1, OH - 0.42, OH, 0.04, 0.36, shut[k])                      # rolled-up curtain housing
                if detail:
                    bb.fbox(b, f0, u0, u1, OH - 0.46, OH - 0.42, 0.0, 0.36, "M_Frame")
                    for uu in (u0, u1 - 0.08):
                        bb.fbox(b, f0, uu, uu + 0.08, 0.0, OH, 0.04, 0.22, "M_Frame")
                    shed_interior(b, f0, u0, u1, OH, "o", rng)
        if detail:
            for k in range(n + 1):
                uc = 0.12 if k == 0 else (W - 0.2 if k == n else bay_u[k - 1][1] + PM / 2 - 0.04)
                if k in (0, n):
                    idt.downpipe(b, f0, uc, 0.16, ze - 0.25 if F == 1 else GH - 0.2, "M_Metal_Painted")
        # oil-stained concrete apron over the pavement edge
        b.box((-W / 2, -1.3, 0.0), (W / 2, 0.0, 0.05), "M_Concrete_Stained")
        if detail:
            for k, (u0, u1) in enumerate(bay_u):
                cu = f0.P(0.5 * (u0 + u1), 0, 0).x
                blotch(b, cu - 0.3, -0.7, 0.056, 1.3, 0.45, "M_Dd_Oil", rng)
                blotch(b, cu + 1.0, -0.4, 0.056, 0.45, 0.25, "M_Dd_Oil", rng)
            b.box((-W / 2 + 0.3, -1.3, 0.0), (-W / 2 + 0.5, -1.22, 0.055), "M_Frame")      # drain slot
            b.box((W / 2 - 0.9, -1.0, 0.05), (W / 2 - 0.1, -0.6, 0.058), "M_Frame")          # drain grate
            if sp.get("court"):
                dd_families.forecourt(b, f0, sp, bay_u, W, rng)
    # ---- roof
    if sp["roof"] == "gable":
        bi.gable_roof_x(b, -W / 2, W / 2, 0.0, D, ze, rise, 0.5, 0.4, 0.15, "M_Dd_RoofCorrug", wall, trim, detail)
        if detail:
            s = rise / (D / 2.0)
            for xx in (-W * 0.25, W * 0.2):
                yy = D * 0.72
                zz = ze + s * (D - yy)
                b.prism(xx, yy, zz, 0.32, 0.55, 8, "M_Metal_Rusty")
                b.prism(xx, yy, zz + 0.55, 0.4, 0.06, 8, "M_Metal_Rusty")
            b.prism(W * 0.33, D * 0.8, ze + s * D * 0.2, 0.09, 1.3, 6, "M_Metal_Rusty")
    else:
        flat_roof_dd(b, sp, W, D, ze, wall, trim, detail, rng, PAR=sp.get("par", 0.95))
    if sp.get("panel"):         # hand-painted sign board on the raised parapet (bld_dd_f4)
        dd_families.painted_panel(b, f["front"], 0.9, W - 0.9, ze + 0.3, ze + sp["par"] - 0.3, detail, rng)
    if detail and F == 2:
        f0 = f["front"]
        for _ in range(sp["ac"]):
            k = rng.randrange(n)
            u0, u1 = bay_u[k]
            ac_wall(b, f0, rng.choice((u0 + 0.3, u1 - 1.15)), GH + 0.2)
    return b, ze


# ----------------------------------------------------------------------------- G: late-Ottoman stone / brick block
def rusticate(b, f, ua, ub, v0, v1, mat, course=0.42, proud=0.05):
    """Stone courses on a wall segment: each course front face proud of the wall with a lit top and shaded underside (6 triangles a course)."""
    v = v0
    while v < v1 - 0.05:
        h = min(course - 0.04, v1 - v)
        b.poly([f.P(ua, v, -proud), f.P(ub, v, -proud), f.P(ub, v + h, -proud), f.P(ua, v + h, -proud)], f.N, mat)
        b.poly([f.P(ua, v + h, -proud), f.P(ub, v + h, -proud), f.P(ub, v + h, 0.0), f.P(ua, v + h, 0.0)], Z, mat)
        b.poly([f.P(ua, v, 0.0), f.P(ub, v, 0.0), f.P(ub, v, -proud), f.P(ua, v, -proud)], -Z, mat)
        v += course


def build_stone(sp, lod, rng):
    b = bb.Builder()
    detail = lod == 0
    W, D, F, N, GH = sp["W"], sp["D"], sp["F"], sp["N"], sp["GH"]
    FHs = sp["FH"]
    wall, trim, base = sp["wall"], sp["trim"], sp["base"]
    zs = [0.0] + [GH + i * FHs for i in range(F - 1)]
    ze = GH + (F - 1) * FHs
    PIER = 0.6
    bw = (W - 2 * PIER) / N
    faces = faces_of(W, D, ze)
    sp = dict(sp, shop_top=3.2)
    shop_geo, lop = [], None
    for name, f in faces.items():
        ops = []
        dface = detail and name == "front"
        if name == "front":
            shop_geo, lop = ground_dd(b, f, ops, sp, rng, detail, lod, W, GH, PIER, trim, base)
            for fl in range(1, F):
                z0 = zs[fl]
                row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
                for k in range(N):
                    cu = PIER + (k + 0.5) * bw
                    if row[k % len(row)] == "b":
                        continue
                    bi.win_op(ops, rng, cu - 0.55, cu + 0.55, z0 + 0.45, z0 + FHs - 0.55, wall, 0.45, dface, shut=True)
        else:
            nb = max(2, int(round(f.W / 3.8)))
            floors_z = [1.0] + [zz + 0.45 for zz in zs[1:]]
            ops = bi.plain_ops(rng, f, False, floors_z, nb, wall, 0.4, 0.95, FHs - 1.0)
        bb.wall_decomp(b, f, ops, wall, base, GH if name == "front" else 1.0)
        lod1_front = not detail and name == "front"
        if lod1_front:
            dd_families.lod1_deepen(ops)
        bb.emit_ops(b, f, ops, dface or lod1_front)
        if lod1_front:
            dd_families.lod1_frames(b, f, ops, trim)
            bb.fbox(b, f, -0.05, f.W + 0.05, GH - 0.3, GH + 0.1, -0.16, 0.0, trim)            # belt course over the ground floor
            bb.fbox(b, f, -0.1, f.W + 0.1, ze - 0.3, ze + 0.12, -0.3, 0.0, trim)             # cornice
        if detail:
            if name == "front":
                bi.win_frames(b, f, ops, trim, "M_Paint_Shutter_Green", True)
                for o in ops:
                    if o["kind"] == "door" and o["glass"] == "M_Paint_Door_Blue":
                        idt.door_panels(b, f, o, trim)
            else:
                win_frames_lite(b, f, ops, trim, surround=False)
            # belt course over the stone ground floor, string courses, corner quoins, heavy cornice with modillions
            bb.fbox(b, f, -0.05, f.W + 0.05, GH - 0.34, GH + 0.1, -0.2, 0.0, trim)
            for fl in range(2, F):
                bb.fbox(b, f, -0.03, f.W + 0.03, zs[fl] - 0.12, zs[fl] + 0.08, -0.1, 0.0, trim)
            for fl in range(1, F):
                z = zs[fl] + 0.05
                top = ze - 0.45 if fl == F - 1 else zs[fl + 1] - 0.05
                k = 0
                while z < top - 0.1:
                    h = 0.55 if k % 2 == 0 else 0.4
                    wq = 0.55 if k % 2 == 0 else 0.35
                    bb.fbox(b, f, 0.0, wq, z, min(z + h, top), -0.07, 0.0, trim)
                    bb.fbox(b, f, f.W - wq, f.W, z, min(z + h, top), -0.07, 0.0, trim)
                    z += h + 0.04
                    k += 1
            bb.fbox(b, f, -0.06, f.W + 0.06, ze - 0.45, ze - 0.2, -0.18, 0.0, trim)
            bb.fbox(b, f, -0.1, f.W + 0.1, ze - 0.2, ze - 0.02, -0.38, 0.0, trim)
            bb.fbox(b, f, -0.14, f.W + 0.14, ze - 0.02, ze + 0.18, -0.52, 0.0, trim)
            u = 0.3
            while u < f.W - 0.3:
                bb.fbox(b, f, u, u + 0.18, ze - 0.45, ze - 0.2, -0.36, -0.18, trim)
                u += 0.62
        if name != "front":
            continue
        # ---- front only: rustication, shop details, cumba bays, AC, downpipes
        if detail:
            cuts = sorted([(o["u0"] - 0.0, o["u1"]) for o in ops if o["v0"] < 2.0 and o["u1"] - o["u0"] > 0.5])
            cur = 0.0
            for (a, c) in cuts + [(W, W)]:
                if a - cur > 0.2:
                    rusticate(b, f, cur, a, 0.18, GH - 0.34, base)
                cur = max(cur, c)
            for o in ops:                                       # arch-less stone lintels with keystone over the shop and the lobby
                if o["kind"] in ("shop", "door"):
                    if o["kind"] == "shop":
                        bb.fbox(b, f, o["u0"] - 0.12, o["u1"] + 0.12, o["v1"], o["v1"] + 0.22, -0.1, 0.0, trim)
            bb.fbox(b, f, 0.0, W, 0.0, 0.18, -0.08, 0.0, "M_Concrete_Smooth")
        shop_dress(b, f, sp, shop_geo, lop, trim, GH, detail, lod)
        if detail and sp.get("tyres"):
            dd_families.tyre_shop(b, f, sp, shop_geo, rng)
        if detail and sp.get("peel"):          # flaked render: brick showing through at the corners and under the cornice, damp streaks
            for (pu, pz, ru, rv) in ((0.5, zs[1] + 1.4, 0.4, 0.7), (W - 0.55, zs[2] + 1.9, 0.35, 0.8), (W * 0.5, ze - 1.0, 0.8, 0.4), (0.45, zs[3] + 0.9, 0.3, 0.5)):
                dd_families.wall_patch(b, f, pu, pz, ru, rv, "M_Brick_Red", rng)
            for uu in (1.6, W - 1.7, W * 0.5 + 0.4):
                dd_families.streak(b, f, uu, ze - 0.5, rng.uniform(1.6, 3.0), 0.08, "M_Concrete_Stained")
        for fl in range(1, F):
            z0 = zs[fl]
            row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
            nxt = sp["bal"][fl] if fl < len(sp["bal"]) else ""
            for k in range(N):
                cu = PIER + (k + 0.5) * bw
                if row[k % len(row)] == "b":
                    hood = (not (len(nxt) > k and nxt[k] == "b")) and sp["roof"] == "hip"
                    bi.cumba(b, f, cu, min(2.3, bw - 0.7), 0.85, z0 + 0.1, FHs - 0.3, wall, trim, rng, detail, 0.55, roof=hood)
        if detail:
            for _ in range(sp["ac"]):
                fl = rng.randrange(1, F)
                k = rng.randrange(N)
                row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
                if row[k % len(row)] == "b":
                    continue
                ac_wall(b, f, PIER + (k + 0.5) * bw + 0.6, zs[fl] + 0.12)
            for uu in (0.18, W - 0.18 - 0.09):
                idt.downpipe(b, f, uu, 0.18, ze - 0.45, "M_Metal_Painted")
    # ---- roof
    if sp["roof"] == "hip":
        zr = bi.hip_roof(b, -W / 2, W / 2, 0.0, D, ze, 24, 0.75, 0.35, 0.5, "M_Roof_Tile", trim, detail)
        if detail:
            bi.chimney(b, -W * 0.25, D * 0.55, ze + 0.5, zr - ze + 0.6)
            bi.chimney(b, W * 0.3, D * 0.7, ze + 0.5, zr - ze + 0.5)
            for _ in range(sp["dishes"]):
                tilted_dish(b, rng.uniform(-W * 0.35, W * 0.35), -0.7, ze + 0.6 + rng.uniform(0.2, 0.9), 0.3, rng)
    else:
        flat_roof_dd(b, sp, W, D, ze + 0.18, wall, trim, detail, rng, PAR=0.8)
    return b, ze


# ----------------------------------------------------------------------------- H: 1960s-70s concrete apartman
def balcony_70s(b, f, u0, u1, vb, proj, wall, accent, laundry, rng, detail, lit_dish=False):
    """Cantilevered concrete balcony: slab with a drip edge, rendered upstand in the accent colour, pipe railing with posts,
    and (laundry) two poles to the soffit above with a washing line and a few garments."""
    t = lambda mat, a, c, v0, v1, t0, t1: bb.fbox(b, f, a, c, v0, v1, t0, t1, mat)
    t(FRAME, u0, u1, vb - 0.2, vb, -proj, 0.0)
    t(accent, u0, u1, vb, vb + 0.5, -proj, -proj + 0.1)
    if detail:
        t(accent, u0, u0 + 0.1, vb, vb + 0.5, -proj, 0.0)
        t(accent, u1 - 0.1, u1, vb, vb + 0.5, -proj, 0.0)
    rail = "M_Metal_Painted"
    t(rail, u0, u1, vb + 1.02, vb + 1.07, -proj - 0.01, -proj + 0.04)
    if detail:
        t(rail, u0, u1, vb + 0.78, vb + 0.81, -proj - 0.01, -proj + 0.03)
        n = max(2, int((u1 - u0) / 1.5))
        for k in range(n + 1):
            uc = u0 + 0.04 + k * (u1 - u0 - 0.08) / n
            t(rail, uc - 0.02, uc + 0.02, vb + 0.5, vb + 1.02, -proj, -proj + 0.04)
    if laundry:
        top = vb + 2.55
        for uu in (u0 + 0.12, u1 - 0.15):
            t(rail, uu, uu + 0.03, vb, top, -proj + 0.14, -proj + 0.17)
        t(rail, u0 + 0.12, u1 - 0.12, top - 0.35, top - 0.33, -proj + 0.14, -proj + 0.16)
        if detail:
            x = u0 + 0.3
            while x < u1 - 0.55:
                w = rng.uniform(0.28, 0.5)
                h = rng.uniform(0.45, 0.9)
                m = rng.choice(CLOTH)
                b.poly([f.P(x, top - 0.35 - h, -proj + 0.15), f.P(x + w, top - 0.35 - h, -proj + 0.15),
                        f.P(x + w, top - 0.36, -proj + 0.15), f.P(x, top - 0.36, -proj + 0.15)], f.N, m)
                x += w + rng.uniform(0.08, 0.2)
    if detail and lit_dish:
        tilted_dish(b, f.P(0.5 * (u0 + u1), 0, 0).x + 0.4, -proj + 0.1, vb + 1.35, 0.28, rng)


def build_apt70(sp, lod, rng):
    b = bb.Builder()
    detail = lod == 0
    W, D, F, N, GH = sp["W"], sp["D"], sp["F"], sp["N"], sp["GH"]
    wall, trim, base, accent = sp["wall"], sp["trim"], sp["base"], sp["accent"]
    zs = [0.0] + [GH + i * FH for i in range(F - 1)]
    ze = GH + (F - 1) * FH
    PIER = 0.6
    bw = (W - 2 * PIER) / N
    faces = faces_of(W, D, ze)
    shop_geo, lop = [], None
    for name, f in faces.items():
        ops = []
        dface = detail and name == "front"
        if name == "front":
            shop_geo, lop = ground_dd(b, f, ops, sp, rng, detail, lod, W, GH, PIER, trim, base)
            for fl in range(1, F):
                z0 = zs[fl]
                row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
                for k in range(N):
                    cu = PIER + (k + 0.5) * bw
                    if row[k % len(row)] == "o":
                        bi.win_op(ops, rng, cu - 0.66, cu + 0.66, z0 + 0.1, z0 + 2.4, wall, 0.45, dface)
                    else:
                        bi.win_op(ops, rng, cu - 0.62, cu + 0.62, z0 + 0.8, z0 + 2.25, wall, 0.5, dface)
        else:
            nb = max(2, int(round(f.W / 3.5)))
            floors_z = [1.0] + [zz + 0.55 for zz in zs[1:]]
            ops = bi.plain_ops(rng, f, False, floors_z, nb, wall, 0.4, 1.1, 1.5)
        bb.wall_decomp(b, f, ops, wall, base, GH if name == "front" else 1.0)
        lod1_front = not detail and name == "front"
        if lod1_front:
            dd_families.lod1_deepen(ops)
        bb.emit_ops(b, f, ops, dface or lod1_front)
        if lod1_front:
            dd_families.lod1_frames(b, f, ops, trim, sill=False)
            bb.fbox(b, f, -0.05, f.W + 0.05, GH - 0.3, GH + 0.1, -0.16, 0.0, trim)            # belt course over the ground floor
            bb.fbox(b, f, -0.1, f.W + 0.1, ze - 0.3, ze + 0.12, -0.3, 0.0, trim)             # cornice
        if detail:
            if name == "front":                  # side and back windows keep their reveals only (draw budget: 7 storeys)
                win_frames_lite(b, f, ops, trim, surround=True)
                for o in ops:
                    if o["kind"] == "door" and o["glass"] == "M_Paint_Door_Blue":
                        idt.door_panels(b, f, o, trim)
            for fl in range(1, F):
                bb.fbox(b, f, 0.0, f.W, zs[fl] - 0.22, zs[fl] + 0.12, -0.1, 0.0, FRAME)
            bb.fbox(b, f, -0.05, f.W + 0.05, ze - 0.3, ze + 0.12, -0.22, 0.0, trim)
            if name != "front":
                for uu in (0.0, f.W - 0.3):
                    bb.fbox(b, f, uu, uu + 0.3, 1.0, ze - 0.3, -0.07, 0.0, FRAME)
        if name != "front":
            continue
        if detail:
            for k in range(N + 1):                                # concrete frame columns between the bays
                uc = PIER + k * bw
                bb.fbox(b, f, uc - 0.17, uc + 0.17, GH - 0.2, ze - 0.3, -0.1, 0.0, FRAME)
            bb.fbox(b, f, 0.0, W, GH - 0.28, GH + 0.1, -0.13, 0.0, FRAME)
            bb.fbox(b, f, 0.0, W, 0.0, 0.18, -0.08, 0.0, "M_Concrete_Smooth")
        shop_dress(b, f, sp, shop_geo, lop, trim, GH, detail, lod)
        for fl in range(1, F):
            z0 = zs[fl]
            row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
            lrow = sp["laundry"][min(fl - 1, len(sp["laundry"]) - 1)]
            for k in range(N):
                cu = PIER + (k + 0.5) * bw
                if row[k % len(row)] == "o":
                    balcony_70s(b, f, cu - bw / 2 + 0.28, cu + bw / 2 - 0.28, z0, 1.25, wall, accent,
                                lrow[k % len(lrow)] == "1", rng, detail, lit_dish=(rng.random() < 0.25))
        if detail:
            for _ in range(sp["ac"]):
                fl = rng.randrange(1, F)
                k = rng.randrange(N)
                cu = PIER + (k + 0.5) * bw
                row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
                if row[k % len(row)] == "o":
                    continue
                ac_wall(b, f, cu + 0.62 - 0.05, zs[fl] + 0.12)
            for uu in (0.12, W - 0.12 - 0.09):
                idt.downpipe(b, f, uu, 0.18, ze - 0.3, "M_Metal_Painted")
    flat_roof_dd(b, sp, W, D, ze, wall, trim, detail, rng)
    return b, ze


DD_BUILD = {"shed": build_shed, "stone": build_stone, "apt70": build_apt70}
import city_families  # noqa: E402,F401  (Taksim and Nisantasi families: needs the helpers above)
for _f in ("tkstone", "tkslab", "tkhotel", "nsbelle", "nsdeco", "nsshow", "nslandmark"):
    DD_BUILD[_f] = city_families.build_city
import dd_families  # noqa: E402  (Dolapdere identity: f4 dressing, f5 metalworks, g3 tyre shop)
DD_BUILD["metal"] = dd_families.build_metal


def lod2_apt(sp, ze):
    W, D = sp["W"], sp["D"]
    return bi.lod2_boxes([(-W / 2, W / 2, ze, ze)], D, "flat")


def lod2_dd(sp, ze):
    W, D = sp["W"], sp["D"]
    if sp.get("family") == "tkhotel":       # podium and tower: two boxes sharing the front plane
        import city_plan
        zp = city_plan.PLANS["tkhotel"](sp)["ze_p"]
        x0 = -W / 2 + sp["tx"]
        return bi.lod2_boxes([(-W / 2, W / 2, zp, zp), (x0, x0 + sp["Wt"], ze, ze)], D, "flat")
    return bi.lod2_boxes([(-W / 2, W / 2, ze, ze)], D, "flat")


FAMILY_TAGS = {"apt": ["istanbul", "apartman", "residential", "shops", "balcony"],
               "shed": ["istanbul", "dolapdere", "sanayi", "workshop", "shutters", "repair_bays"],
               "stone": ["istanbul", "dolapdere", "late_ottoman", "stone", "cumba", "shops"],
               "apt70": ["istanbul", "dolapdere", "apartman", "concrete_1970s", "balcony", "laundry", "shops"],
               "metal": ["istanbul", "dolapdere", "sanayi", "metalworks", "sawtooth", "sliding_door", "loading_dock", "exposed_brick"],
               "tkstone": ["istanbul", "taksim", "apartman", "stone", "cast_iron_balcony", "rustication", "shops"],
               "tkslab": ["istanbul", "taksim", "modernist", "travertine", "ribbon_windows", "shops"],
               "tkhotel": ["istanbul", "taksim", "hotel", "podium", "lobby_canopy"],
               "nsbelle": ["istanbul", "nisantasi", "belle_epoque", "mansard", "boutique", "wrought_iron"],
               "nsdeco": ["istanbul", "nisantasi", "art_deco", "corner_block", "chamfer", "shops"],
               "nsshow": ["istanbul", "nisantasi", "showroom", "glass_front"],
               "nslandmark": ["istanbul", "nisantasi", "landmark", "limestone", "corner_block", "dome", "arched_windows", "wrought_iron", "mansard"]}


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
        fam = sp.get("family", "apt")
        build = build_apt if fam == "apt" else DD_BUILD[fam]
        l0, ze = build(sp, 0, random.Random(SEED + idx))
        l1, _ = build(sp, 1, random.Random(SEED + idx))
        spv = dict(sp, storeys=sp["F"])
        ib, ie = impostor_facade.atlas(sp, idx)   # facades painted from these parameters (was bb.impostor_atlas: flat rectangles)
        bb.write_png(os.path.join(TEXD, "impostor_%s_basecolor.png" % name), ib)
        bb.write_png(os.path.join(TEXD, "impostor_%s_emissive.png" % name), ie)
        l2 = lod2_apt(sp, ze) if fam == "apt" else lod2_dd(sp, ze)
        used.update(bi.export_building(name, sp["id"], sp["variant"], "apartman", {0: l0, 1: l1, 2: l2}, None, spv, None,
                                       FAMILY_TAGS[fam], cat, rep))
    mpath = os.path.join(OUT, "materials.json")
    old_mats = json.load(open(mpath, encoding="utf-8")) if only and os.path.isfile(mpath) else None
    write_materials(used)
    if old_mats is not None:      # filtered build: the shipped entries stay as they are, the new materials are appended
        new_mats = json.load(open(mpath, encoding="utf-8"))
        old_mats["materials"].update({k: v for k, v in new_mats["materials"].items() if k not in old_mats["materials"]})
        with open(mpath, "w", newline="\r\n") as fh:
            json.dump(old_mats, fh, indent=1)
    if only:
        cpath, rpath = os.path.join(OUT, "catalog.json"), os.path.join(OUT, "report.json")
        oc = json.load(open(cpath, encoding="utf-8"))
        orp = json.load(open(rpath, encoding="utf-8"))
        have = {bd["id"]: i for i, bd in enumerate(oc["buildings"])}
        for bd in cat["buildings"]:
            if bd["id"] in have:
                oc["buildings"][have[bd["id"]]] = bd
            else:
                oc["buildings"].append(bd)
        orp["buildings"].update(rep["buildings"])
        orp["summary"] = dict(buildings=len(oc["buildings"]),
                              all_lod1_ok=all(v["lod1_ok"] for v in orp["buildings"].values()),
                              all_lod0_in_budget=all(v["lod0_in_budget"] for v in orp["buildings"].values()))
        with open(cpath, "w", newline="\r\n") as fh:
            json.dump(oc, fh, indent=1)
        with open(rpath, "w", newline="\r\n") as fh:
            json.dump(orp, fh, indent=1)
        print("SUMMARY", json.dumps(orp["summary"]))
        return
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
