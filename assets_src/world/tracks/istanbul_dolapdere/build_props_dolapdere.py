"""STREET EMPIRE - Dolapdere per-track props (Blender 5.3, deterministic, CPU only).

Run: blender --background --factory-startup --python build_props_dolapdere.py
Writes props_out/prop_<id>.glb (+ _lod1) and props_out/catalog.json (kit item format, same schema as the Yildirim props).

Contents
- twelve fascia box signs for the invented Dolapdere names of docs/design/expansion/BRANDS.md, with the Turkish letters (the
  Blender font has them: S-cedilla, dotless i, I-dot, G-breve, C-cedilla, O-umlaut, U-umlaut), UPPER CASE as neon sign tubes.
  Same construction as the Yildirim box signs: board "_keep" drawn over the whole sign range, tube letters in the near file, flat
  letters in the LOD1 file, a LOD1 file for every sign.
- workshop street props (sanayi): tyre stacks of 3, 5 and 8, oil drum group, parts shelf, hand cart, engine block on a pallet.
- stone retaining wall modules (2 m and 4 m high, 8 m long, batter, weep holes, capping) and a stepped lane (1.2 m wide, 17 cm risers),
  with colliders (-colonly).
Conventions as the kit: Blender metres, Z up, props face -Y; origin at the foot of the prop (walls: the middle of the length, front
face at the top on y = 0; lane: the foot of the first riser, climbing toward +Y).
Materials are names the game already binds (props / buildings / modular kit materials.json); M_Dd_* and M_Stone_* come from the
modular kit materials.json of this branch.
"""
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.join(HERE, "..", "..", "kit_props")
sys.path.insert(0, KIT)
import build_props as bp  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = os.environ.get("DD_PROPS_OUT") or os.path.join(HERE, "props_out")
os.makedirs(OUT, exist_ok=True)
bp.OUT = OUT
bp.TEXD = os.path.join(OUT, "textures")
bp.LOD1_MIN_TRIS = 300      # every sign gets a LOD1 file (as the Yildirim signs)


# ----------------------------------------------------------------------------- materials (Blender-side look; the game binds by name)
def define_materials():
    bp.define_materials()
    m = bp.mdef
    m("M_Rubber", (0.03, 0.03, 0.035), 0.9)
    m("M_Concrete_Stained", (0.40, 0.38, 0.35), 0.85)
    m("M_Concrete_Smooth", (0.5, 0.49, 0.47), 0.8)
    m("M_Wood_Planks", (0.30, 0.20, 0.12), 0.75)
    m("M_Metal_Rusty", (0.36, 0.20, 0.12), 0.7, 0.4)
    m("M_Metal_Painted", (0.20, 0.27, 0.36), 0.5, 0.3)
    m("M_Stone_Dark", (0.50, 0.44, 0.36), 0.85)
    m("M_Stone_Ashlar", (0.66, 0.60, 0.50), 0.85)
    m("M_Dd_Tyre", (0.012, 0.012, 0.014), 0.9)
    m("M_Dd_Cardboard", (0.40, 0.26, 0.14), 0.9)
    m("M_Dd_Oil", (0.01, 0.009, 0.007), 0.18)
    m("M_Dd_DrumBlue", (0.025, 0.10, 0.28), 0.5, 0.3)
    m("M_Dd_ShelfBlue", (0.045, 0.12, 0.30), 0.6)
    m("M_Dd_ShelfRed", (0.38, 0.045, 0.025), 0.6)
    m("M_Dd_LiftYellow", (0.70, 0.36, 0.01), 0.5, 0.3)


# ----------------------------------------------------------------------------- neon text that fits accented capitals
def dd_neon_lines(lines, w, h, depth, origin, U, V, N, gap=0.2, fill=0.92):
    """bp.neon_lines with one change: the letters are scaled so the whole glyph row (the dot of I-dot, the cedilla of C-cedilla and
    S-cedilla, the breve of G-breve) stays inside the line, not just the cap height of H."""
    n = len(lines)
    U, V, N = Vector(U), Vector(V), Vector(N)
    href = bp.glyph("H", res=bp.NEON_RES)[3]
    line_h = h / (n + (n - 1) * gap)
    g = bp.Geo()
    flat = bp.Geo()
    top = h
    for txt, mat in lines:
        if not txt.strip():
            top -= line_h * (1 + gap)
            continue
        W0, H0 = bp.glyph(txt, res=bp.NEON_RES)[2:4]
        s = line_h / max(href, H0)
        if W0 * s > w * fill:
            s = w * fill / W0
        r = bp.TUBE_R / s
        V2, F2, W, Hh, zmin, zmax = bp.glyph(txt, 0.0, r, res=bp.NEON_RES, fill="NONE")
        if not F2:
            top -= line_h * (1 + gap)
            continue
        ox = (w - W * s) / 2.0
        oy = top - line_h + (line_h - Hh * s) / 2.0
        pts = [Vector(origin) + U * (ox + x * s) + V * (oy + y * s) + N * ((z - zmin) * s) for x, y, z in V2]
        g.add(pts, F2, mat, True)
        V3, F3, _w, _h, _a, _b = bp.glyph(txt, 0.0, 0.0, res=bp.NEON_RES)
        nz = 0.0
        for f in F3:
            a, b, c = Vector(V3[f[0]]), Vector(V3[f[1]]), Vector(V3[f[2]])
            nz += (b - a).cross(c - a).z
        if nz < 0:
            F3 = [tuple(reversed(f)) for f in F3]
        pts3 = [Vector(origin) + U * (ox + bp.TUBE_R + x * s) + V * (oy + bp.TUBE_R + y * s) for x, y, z in V3]
        flat.add(pts3, F3, mat, False)
        top -= line_h * (1 + gap)
    g.lod = flat
    return g


bp.neon_lines = dd_neon_lines


def _board_keep(spec, body_suffix):
    """As build_props_yildirim: the board is one plain box drawn over the whole sign range ('_keep'), nothing of it in the LOD1 file."""
    for part in spec["parts"]:
        if part["name"].endswith(body_suffix):
            part["name"] += "_keep"
            part["bevel"] = 0.0
            part["geo"].lod = bp.Geo()
        elif part["name"].endswith("_plate"):
            part["geo"].lod = bp.Geo()
    return spec


_box_sign = bp.box_sign
bp.box_sign = lambda *a, **k: _board_keep(_box_sign(*a, **k), "_box")

AM, RD, WH, CY = "M_Neon_Amber", "M_Neon_Red", "M_Neon_White", "M_Neon_Cyan"
# (id, text as shown on the sign: Turkish capitals, name as written in BRANDS.md, width class, neon material)
SIGNS = [
    ("sign_box_dd_yesilvadi_oto_yedek_8m", "YEŞİLVADİ OTO YEDEK", "Yeşilvadi Oto Yedek", 8.0, AM),
    ("sign_box_dd_arslantas_egzoz_8m", "ARSLANTAŞ EGZOZ", "Arslantaş Egzoz", 8.0, WH),
    ("sign_box_dd_bereket_lastik_4m", "BEREKET LASTİK", "Bereket Lastik", 4.0, AM),
    ("sign_box_dd_kirmizi_cekic_kaporta_8m", "KIRMIZI ÇEKİÇ KAPORTA", "Kırmızı Çekiç Kaporta", 8.0, RD),
    ("sign_box_dd_dereboyu_bakkal_4m", "DEREBOYU BAKKAL", "Dereboyu Bakkal", 4.0, WH),
    ("sign_box_dd_ustalar_cay_ocagi_8m", "USTALAR ÇAY OCAĞI", "Ustalar Çay Ocağı", 8.0, AM),
    ("sign_box_dd_gunes_rot_balans_8m", "GÜNEŞ ROT BALANS", "Güneş Rot Balans", 8.0, CY),
    ("sign_box_dd_karakus_yedek_parca_8m", "KARAKUŞ YEDEK PARÇA", "Karakuş Yedek Parça", 8.0, WH),
    ("sign_box_dd_tepebasi_ekmek_firini_8m", "TEPEBAŞI EKMEK FIRINI", "Tepebaşı Ekmek Fırını", 8.0, AM),
    ("sign_box_dd_cinaralti_kirtasiye_8m", "ÇINARALTI KIRTASİYE", "Çınaraltı Kırtasiye", 8.0, WH),
    ("sign_box_dd_nalbant_kaynak_atolyesi_8m", "NALBANT KAYNAK ATÖLYESİ", "Nalbant Kaynak Atölyesi", 8.0, CY),
    ("sign_box_dd_sazlidere_oto_elektrik_8m", "SAZLIDERE OTO ELEKTRİK", "Sazlıdere Oto Elektrik", 8.0, AM),
]
SIGN_NAMES = {sid: name for sid, _t, name, _w, _m in SIGNS}


# ----------------------------------------------------------------------------- workshop props
def tyre(R=0.215, r=0.1, seg=12):
    """One tyre lying flat (axis Z): a six-sided torus ring, 0.2 m tall, 0.63 m across, with the steel wheel visible in the hole."""
    pts = [(R * math.cos(2 * math.pi * k / seg), R * math.sin(2 * math.pi * k / seg), 0.1) for k in range(seg)]
    g = bp.tube(pts, r, "M_Rubber", sides=6, closed=True)
    g.merge(bp.cyl(0.13, 0.09, "M_Metal_Grey", sides=10, z0=0.055))
    return g


def p_tyre_stack(n, rng):
    g = bp.Geo()
    for k in range(n):
        t = tyre()
        bp.put(g, t, (rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03), k * 0.2), rz=rng.uniform(0, 360))
    h = n * 0.2
    return dict(category="furniture", mount="ground", budget=None, emissive=False,
                parts=[part_("tyre_stack_%d" % n, g), part_("tyre_stack_%d-colonly" % n, bp.box((0.66, 0.66, h), (0, 0, h / 2), "M_Collider"))],
                lights=[], notes="Stack of %d car tyres, %.1f m, box collider -colonly" % (n, h))


def part_(name, geo, bevel=0.0):
    return bp.part(name, geo, bevel)


def drum(mat, lying=False):
    g = bp.cyl(0.29, 0.88, mat, sides=12, rings=1)
    for z in (0.08, 0.42, 0.78):
        g.merge(bp.cyl(0.299, 0.04, mat, sides=12, z0=z))
    g.merge(bp.cyl(0.27, 0.03, "M_Metal_Dark", sides=12, z0=0.88))
    g.merge(bp.cyl(0.04, 0.05, "M_Metal_Grey", sides=6, z0=0.91))
    return g


def pallet(L=1.2, Wd=0.8, mat="M_Wood_Planks"):
    g = bp.Geo()
    for x in (-L / 2 + 0.05, 0.0, L / 2 - 0.05):
        g.merge(bp.box((0.1, Wd, 0.09), (x, 0, 0.045), mat))
    for k in range(5):
        y = -Wd / 2 + 0.07 + k * (Wd - 0.14) / 4
        g.merge(bp.box((L, 0.12, 0.025), (0, y, 0.1025), mat))
    for y in (-Wd / 2 + 0.06, Wd / 2 - 0.06):
        g.merge(bp.box((L, 0.1, 0.025), (0, y, 0.0125), mat))
    return g


def p_oil_drum_group(rng):
    g = bp.Geo()
    g.merge(pallet(1.3, 0.9))
    spots = [(-0.3, -0.2, "M_Dd_DrumBlue"), (0.3, -0.18, "M_Container_Red"), (-0.3, 0.25, "M_Metal_Rusty"), (0.3, 0.27, "M_Dd_DrumBlue")]
    for x, y, mat in spots:
        bp.put(g, drum(mat), (x, y, 0.125))
    lying = drum("M_Container_Green")
    bp.put(g, lying, (1.35, 0.1, 0.3), ry=90, rz=25)             # one drum on its side next to the pallet
    # oil stain on the ground
    pts = [(0.95 * math.cos(a) * rng.uniform(0.8, 1.05), 0.7 * math.sin(a) * rng.uniform(0.8, 1.05), 0.004) for a in [2 * math.pi * k / 10 for k in range(10)]]
    g.add(pts, [tuple(range(10))], "M_Dd_Oil", False)
    return dict(category="furniture", mount="ground", budget=None, emissive=False,
                parts=[part_("oil_drum_group", g), part_("oil_drum_group-colonly", bp.box((2.0, 1.0, 1.05), (0.35, 0.0, 0.52), "M_Collider"))],
                lights=[], notes="Four oil drums on a pallet and one lying drum, oil stain, box collider -colonly")


def p_parts_shelf(rng):
    g = bp.Geo()
    L, Dp, H = 1.8, 0.5, 2.0
    for x in (-L / 2, L / 2 - 0.05):
        for y in (-Dp / 2, Dp / 2 - 0.05):
            g.merge(bp.box((0.05, 0.05, H), (x + 0.025, y + 0.025, H / 2), "M_Dd_ShelfBlue"))
    levels = (0.12, 0.62, 1.12, 1.62, 1.98)
    for z in levels:
        g.merge(bp.box((L, Dp, 0.035), (0, 0, z), "M_Dd_ShelfBlue"))
    g.merge(bp.box((L, 0.02, H - 0.1), (0, Dp / 2 - 0.01, H / 2 + 0.05), "M_Dd_ShelfBlue"))       # back sheet
    for z in levels[:4]:
        x = -L / 2 + 0.12
        while x < L / 2 - 0.35:
            kind = rng.random()
            if kind < 0.4:                                                      # cardboard part boxes
                w, h = rng.uniform(0.2, 0.38), rng.uniform(0.15, 0.32)
                g.merge(bp.box((w, 0.34, h), (x + w / 2, -0.04, z + 0.0175 + h / 2), "M_Dd_Cardboard"))
            elif kind < 0.62:                                                   # oil cans
                w = 0.32
                for k in range(2):
                    c = bp.cyl(0.07, 0.2, "M_Metal_Red" if k == 0 else "M_Bollard", sides=8)
                    bp.put(g, c, (x + 0.08 + k * 0.17, -0.06, z + 0.0175))
            elif kind < 0.82:                                                   # brake discs and filters stacked
                c = bp.cyl(0.14, 0.03, "M_Metal_Grey", sides=10)
                for k in range(3):
                    bp.put(g, c, (x + 0.15, -0.05, z + 0.0175 + k * 0.035))
                w = 0.3
            else:                                                               # exhaust pipes lying along the shelf
                w = 0.32
                p = bp.cyl(0.035, 0.34, "M_Metal_Rusty", sides=6)
                for k in range(3):
                    bp.put(g, p, (x + 0.05 + k * 0.1, 0.17, z + 0.0525), rx=90)
                bp.put(g, bp.cyl(0.035, 0.34, "M_Metal_Grey", sides=6), (x + 0.1, 0.17, z + 0.12), rx=90)
            x += w + rng.uniform(0.08, 0.2)
    return dict(category="furniture", mount="ground", budget=None, emissive=False,
                parts=[part_("parts_shelf", g), part_("parts_shelf-colonly", bp.box((1.8, 0.5, 2.0), (0, 0, 1.0), "M_Collider"))],
                lights=[], notes="Steel parts shelf 1.8 x 0.5 x 2 m with boxes, oil cans, brake discs and exhaust pipes, box collider -colonly")


def wheel(r, w, sides=12):
    g = bp.cyl(r, w, "M_Rubber", sides=sides, z0=-w / 2)
    g.merge(bp.cyl(r * 0.62, w + 0.02, "M_Metal_Grey", sides=sides, z0=-w / 2 - 0.01))
    g.merge(bp.cyl(r * 0.14, w + 0.07, "M_Metal_Dark", sides=6, z0=-w / 2 - 0.035))
    return g


def p_hand_cart(rng):
    g = bp.Geo()
    L, Wd = 1.5, 0.82
    zb = 0.46
    for k in range(7):                                                          # deck boards
        y = -Wd / 2 + 0.06 + k * (Wd - 0.12) / 6
        g.merge(bp.box((L, 0.1, 0.03), (0, y, zb), "M_Wood_Planks"))
    for x in (-L / 2 + 0.06, 0.0, L / 2 - 0.06):                                # cross bearers
        g.merge(bp.box((0.06, Wd, 0.05), (x, 0, zb - 0.04), "M_Metal_Green"))
    for y in (-Wd / 2, Wd / 2 - 0.05):
        g.merge(bp.box((L, 0.05, 0.06), (0, y + 0.025, zb - 0.01), "M_Metal_Green"))
    for y in (-Wd / 2 + 0.01, Wd / 2 - 0.04):                                   # low side rails
        g.merge(bp.box((L - 0.5, 0.03, 0.2), (-0.2, y + 0.015, zb + 0.125), "M_Wood_Planks"))
    g.merge(bp.box((0.03, Wd, 0.2), (-L / 2 + 0.015, 0, zb + 0.125), "M_Wood_Planks"))   # head board
    ax = bp.cyl(0.02, Wd + 0.2, "M_Metal_Dark", sides=6, z0=-(Wd + 0.2) / 2)
    bp.put(g, ax, (0.15, 0, 0.3), rx=90)
    for y in (-Wd / 2 - 0.07, Wd / 2 + 0.07):                                   # two large wheels
        bp.put(g, wheel(0.3, 0.07), (0.15, y, 0.3), rx=90)
    for y in (-Wd / 2 + 0.12, Wd / 2 - 0.12):                                   # push handles reaching back past the head board
        g.merge(bp.strut((-L / 2 + 0.05, y, zb - 0.02), (-L / 2 - 0.84, y, zb + 0.28), 0.035, "M_Metal_Green"))
    g.merge(bp.box((0.04, Wd - 0.15, 0.04), (-L / 2 - 0.84, 0, zb + 0.28), "M_Metal_Green"))
    for y in (-Wd / 2 + 0.06, Wd / 2 - 0.06):                                   # front prop legs
        g.merge(bp.strut((L / 2 - 0.1, y, zb - 0.03), (L / 2 + 0.02, y, 0.0), 0.04, "M_Metal_Dark"))
    g.merge(bp.box((0.5, 0.4, 0.34), (0.3, -0.18, zb + 0.015 + 0.17), "M_Dd_Cardboard"))     # a load of cartons
    g.merge(bp.box((0.42, 0.36, 0.28), (0.32, 0.2, zb + 0.015 + 0.14), "M_Dd_Cardboard"))
    g.merge(bp.box((0.46, 0.3, 0.3), (0.35, -0.12, zb + 0.015 + 0.34 + 0.15), "M_Dd_Cardboard"))
    return dict(category="furniture", mount="ground", budget=None, emissive=False,
                parts=[part_("hand_cart", g), part_("hand_cart-colonly", bp.box((2.4, 1.1, 1.0), (-0.35, 0, 0.5), "M_Collider"))],
                lights=[], notes="Two-wheel hand cart (el arabasi) with a load of cartons, handles toward -X, box collider -colonly")


def p_engine_block(rng):
    g = bp.Geo()
    g.merge(pallet(1.2, 0.8))
    z0 = 0.125                                                                  # pallet deck height
    g.merge(bp.box((0.5, 0.36, 0.1), (0, 0, z0 + 0.05), "M_Metal_Rusty"))                   # oil pan
    g.merge(bp.box((0.62, 0.42, 0.34), (0, 0, z0 + 0.1 + 0.17), "M_Metal_Grey"))            # block
    g.merge(bp.box((0.62, 0.40, 0.1), (0, 0, z0 + 0.1 + 0.34 + 0.05), "M_Metal_Dark"))      # head
    g.merge(bp.box((0.5, 0.2, 0.05), (0, 0, z0 + 0.1 + 0.44 + 0.025), "M_Metal_Rusty"))     # valve cover
    for k in range(4):
        x = -0.22 + k * 0.147
        bp.put(g, bp.cyl(0.018, 0.07, "M_Metal_Grey", sides=6), (x, -0.16, z0 + 0.1 + 0.44))       # spark plug stubs
        g.merge(bp.box((0.05, 0.08, 0.1), (x, 0.22, z0 + 0.1 + 0.3), "M_Metal_Rusty"))              # manifold runners
    g.merge(bp.box((0.5, 0.05, 0.08), (0, 0.26, z0 + 0.1 + 0.26), "M_Metal_Rusty"))                  # exhaust manifold
    bp.put(g, bp.cyl(0.19, 0.22, "M_Metal_Grey", sides=12), (-0.42, 0, z0 + 0.1 + 0.2), ry=90)        # bell housing toward -X
    bp.put(g, bp.cyl(0.07, 0.1, "M_Metal_Dark", sides=8), (0.36, 0, z0 + 0.1 + 0.2), ry=90)           # crank pulley
    return dict(category="furniture", mount="ground", budget=None, emissive=False,
                parts=[part_("engine_block_pallet", g), part_("engine_block_pallet-colonly", bp.box((1.2, 0.8, 0.85), (0, 0, 0.42), "M_Collider"))],
                lights=[], notes="Engine block with bell housing and manifold on a wooden pallet, box collider -colonly")


# ----------------------------------------------------------------------------- stone retaining wall and stepped lane
def p_retaining_wall(H, L, batter, thick, rng):
    """Stone retaining wall: batter (the front leans back), courses of random block widths with a few lighter blocks, weep holes with
    damp streaks, stone capping with a drip overhang. Front face at the top on y = 0; the wall body is on +Y."""
    g = bp.Geo()
    cap_h = 0.16
    hb = H - cap_h
    body = [(-batter, 0.0), (thick, 0.0), (thick, hb), (0.0, hb)]
    g.merge(bp.prism_x(body, -L / 2, L / 2, "M_Stone_Dark"))
    yf = lambda z: -batter * (1.0 - z / hb)
    z = 0.0
    courses = [0.46, 0.38, 0.5, 0.4, 0.44, 0.36]
    k = 0
    while z < hb - 0.05:
        ch = min(courses[k % len(courses)], hb - z)
        if hb - (z + ch) < 0.18:
            ch = hb - z
        x = -L / 2
        while x < L / 2 - 0.01:
            w = rng.uniform(0.6, 1.4)
            if L / 2 - (x + w) < 0.5:
                w = L / 2 - x
            proud = rng.choice([0.0, 0.02, 0.035, 0.05])
            mat = "M_Stone_Ashlar" if rng.random() < 0.28 else "M_Stone_Dark"
            ga = ch - 0.02
            y0, y1 = yf(z) - proud, yf(z + ga) - proud
            g.add([(x + 0.01, y0, z), (x + w - 0.01, y0, z), (x + w - 0.01, y1, z + ga), (x + 0.01, y1, z + ga)], [(0, 1, 2, 3)], mat, False)
            g.add([(x + 0.01, y1, z + ga), (x + w - 0.01, y1, z + ga), (x + w - 0.01, yf(z + ga), z + ga), (x + 0.01, yf(z + ga), z + ga)], [(0, 1, 2, 3)], mat, False)
            g.add([(x + 0.01, yf(z), z), (x + w - 0.01, yf(z), z), (x + w - 0.01, y0, z), (x + 0.01, y0, z)], [(0, 1, 2, 3)], mat, False)
            x += w
        z += ch
        k += 1
    # weep holes (dark outlets) with a damp streak under each, every 2 m, at the foot and (4 m wall) at mid height
    rows = [0.32] if H < 3.0 else [0.32, 2.1]
    for rz in rows:
        for xi in range(int(L // 2.0)):
            x = -L / 2 + 1.0 + xi * 2.0
            yy = yf(rz) - 0.06
            g.add([(x - 0.06, yy, rz - 0.02), (x + 0.06, yy, rz - 0.02), (x + 0.06, yy, rz + 0.1), (x - 0.06, yy, rz + 0.1)], [(0, 1, 2, 3)], "M_Dd_Oil", False)
            zl = max(0.03, rz - 0.5)
            g.add([(x - 0.05, yf(zl) - 0.06, zl), (x + 0.05, yf(zl) - 0.06, zl), (x + 0.07, yy, rz - 0.02), (x - 0.07, yy, rz - 0.02)],
                  [(0, 1, 2, 3)], "M_Concrete_Stained", False)
    g.merge(bp.box((L + 0.06, thick + 0.2, cap_h), (0, thick / 2, hb + cap_h / 2), "M_Stone_Ashlar"))   # capping, 10 cm drip lip in front
    if H >= 3.0:                                                                  # buttress piers every 4 m on the 4 m wall
        for x in (-L / 2 + 2.0, L / 2 - 2.0):
            g.merge(bp.prism_x([(-batter - 0.22, 0.0), (0.0, 0.0), (0.0, hb - 0.4), (-0.05, hb - 0.4)], x - 0.28, x + 0.28, "M_Stone_Dark"))
    name = "retaining_wall_%dm" % int(H)
    col = bp.box((L, thick + batter, H), (0, (thick - batter) / 2, H / 2), "M_Collider")
    return dict(category="circuit", mount="ground", budget=None, emissive=False,
                parts=[part_("dd_" + name, g), part_("dd_" + name + "-colonly", col)],
                lights=[], notes="Stone retaining wall %.0f m high, %.0f m long, batter %.2f m, weep holes, stone capping, box collider -colonly" % (H, L, batter))


def p_stepped_lane(n=10, rise=0.17, tread=0.30, width=1.2, landing=0.6):
    g = bp.Geo()
    run = n * tread
    for k in range(n):
        top = (k + 1) * rise
        y0 = k * tread
        g.merge(bp.box((width, tread, top), (0, y0 + tread / 2, top / 2), "M_Stone_Dark"))             # stepped solid (riser faces)
        g.merge(bp.box((width + 0.0, tread + 0.025, 0.035), (0, y0 + tread / 2 - 0.0125, top - 0.0175 + 0.0175), "M_Concrete_Smooth"))   # tread slab with a nosing
    g.merge(bp.box((width, landing, n * rise), (0, run + landing / 2, n * rise / 2), "M_Stone_Dark"))
    g.merge(bp.box((width, landing, 0.035), (0, run + landing / 2, n * rise + 0.0175), "M_Concrete_Smooth"))
    for sx in (-1, 1):                                                          # low raised edge (kerb) both sides, following the steps
        for k in range(n + 1):
            top = (k + 1) * rise if k < n else n * rise
            y0 = k * tread
            ln = tread if k < n else landing
            g.merge(bp.box((0.1, ln, 0.15), (sx * (width / 2 - 0.05), y0 + ln / 2, top + 0.075 + 0.035), "M_Stone_Ashlar"))
    # gutter groove down the middle is a dark strip on the tread slabs
    for k in range(n):
        top = (k + 1) * rise
        g.merge(bp.box((0.1, tread - 0.04, 0.004), (0, k * tread + tread / 2, top + 0.037), "M_Dd_Oil"))
    # collision: one box per step, stacked solid
    col = bp.Geo()
    for k in range(n):
        col.merge(bp.box((width, tread, (k + 1) * rise), (0, k * tread + tread / 2, (k + 1) * rise / 2), "M_Collider"))
    col.merge(bp.box((width, landing, n * rise), (0, run + landing / 2, n * rise / 2), "M_Collider"))
    return dict(category="circuit", mount="ground", budget=None, emissive=False,
                parts=[part_("dd_stepped_lane", g), part_("dd_stepped_lane-colonly", col)],
                lights=[], notes="Stepped lane %.1f m wide, %d risers of %.0f cm, treads %.0f cm, raised edges, top landing %.1f m; climbs toward +Y; one box collider per step -colonly"
                % (width, n, rise * 100, tread * 100, landing))


def registry():
    reg = {}
    rng = random.Random(20261202)
    for sid, text, name, width, mat in SIGNS:
        reg[sid] = bp.box_sign(sid, [(text, mat)], width)
        reg[sid]["notes"] = "Fascia box sign %.0f m wide: %s" % (width, name)
    reg["dd_tyre_stack_3"] = p_tyre_stack(3, rng)
    reg["dd_tyre_stack_5"] = p_tyre_stack(5, rng)
    reg["dd_tyre_stack_8"] = p_tyre_stack(8, rng)
    reg["dd_oil_drum_group"] = p_oil_drum_group(rng)
    reg["dd_parts_shelf"] = p_parts_shelf(rng)
    reg["dd_hand_cart"] = p_hand_cart(rng)
    reg["dd_engine_block_pallet"] = p_engine_block(rng)
    reg["dd_retaining_wall_2m"] = p_retaining_wall(2.0, 8.0, 0.12, 0.55, rng)
    reg["dd_retaining_wall_4m"] = p_retaining_wall(4.0, 8.0, 0.30, 0.7, rng)
    reg["dd_stepped_lane"] = p_stepped_lane()
    return reg


def main():
    define_materials()
    items = []
    for pid, spec in registry().items():
        r = bp.build_prop(pid, spec)
        print("[dolapdere]", pid, r["tris"], r["lod1_tris"], r["size"])
        items.append({"id": r["id"], "category": r["category"], "file": r["file"], "size": r["size"],
                      "tris": r["tris"], "lod1_tris": r["lod1_tris"], "lod1_file": r["lod1_file"],
                      "collider_tris": r["collider_tris"], "materials": r["materials"], "lights": r["lights"],
                      "emissive": r["emissive"], "mount": r["mount"], "notes": r["notes"]})
    with open(os.path.join(OUT, "catalog.json"), "w", encoding="utf-8") as f:
        json.dump({"coords": "godot_y_up", "source": "assets_src/world/tracks/istanbul_dolapdere/build_props_dolapdere.py",
                   "items": items}, f, indent=2, ensure_ascii=False)
    print("[dolapdere] done", len(items))


main()
