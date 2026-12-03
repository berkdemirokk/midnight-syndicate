"""Barcelona kit props (original designs). Uses the props kit generator (Geo, box, cyl, tube, sphere, put, part).
Blender metres, Z up, every prop faces -Y, long props run along +X from the origin (like the Istanbul props).
"""
import math
import random

from mathutils import Vector

import build_props as bp
from build_props import Geo, box, cyl, tube, sphere, put, part, prism_x

SEED = 20261201


def define_materials():
    bp.define_materials()
    m = bp.mdef
    m("M_Iron_Cast", (0.012, 0.016, 0.014), 0.55, 0.55)
    m("M_Iron_BlueGrey", (0.11, 0.17, 0.23), 0.5, 0.5)
    m("M_Wood_Slat", (0.21, 0.10, 0.045), 0.65)
    m("M_Palm_Trunk", (0.14, 0.11, 0.07), 0.9)
    m("M_Palm_Frond", (0.025, 0.09, 0.025), 0.7)
    m("M_Palm_Dead", (0.20, 0.13, 0.04), 0.9)
    m("M_Stone_Eixample", (0.52, 0.42, 0.27), 0.8)
    m("M_Stone_Grey", (0.37, 0.37, 0.355), 0.8)
    m("M_Panot", (0.30, 0.295, 0.28), 0.8)
    m("M_Soil", (0.04, 0.03, 0.02), 0.95)


# ----------------------------------------------------------------------------- palm
def p_palm():
    rng = random.Random(SEED)
    H = 11.0
    nr, ns = 16, 8
    V, F, sm = [], [], []
    for j in range(nr + 1):
        t = j / nr
        z = H * t
        r = 0.27 + 0.13 * (1 - t) ** 1.5 + 0.22 * math.exp(-z * 1.6)
        r *= 1.05 if j % 2 == 0 else 0.96                    # leaf-scar rings
        cx = 0.55 * math.sin(t * 1.1) * t
        for i in range(ns):
            a = 2 * math.pi * i / ns
            V.append((cx + r * math.cos(a), r * math.sin(a), z))
    for j in range(nr):
        for i in range(ns):
            a, b_ = j * ns + i, j * ns + (i + 1) % ns
            c, d = (j + 1) * ns + (i + 1) % ns, (j + 1) * ns + i
            F.append((a, b_, c, d))
    tr = Geo().add(V, F, "M_Palm_Trunk", True)
    top = V[nr * ns]
    cx, cz = 0.55 * math.sin(1.1) * 1.0, H
    crown = (cx, 0.0, cz)
    put(tr, sphere(0.42, "M_Palm_Trunk", 8, 4), crown)

    def frond(g, th, el, Lp, R, droop, mat, segs=6, mid=True):
        d = Vector((math.cos(th) * math.cos(el), math.sin(th) * math.cos(el), math.sin(el)))
        base = Vector(crown) + Vector((0, 0, 0.1))
        E = base + d * Lp + Vector((0, 0, -droop * 0.35))
        side = Vector((-math.sin(th), math.cos(th), 0.0))
        pa = base + side * 0.05
        pb = base - side * 0.05
        ea, eb = E + side * 0.02, E - side * 0.02
        g.add([pa, pb, eb, ea], [(0, 1, 2, 3)], mat, False)
        hd = Vector((math.cos(th), math.sin(th), 0.0))
        pts = []
        for k in range(segs + 1):
            ph = math.radians(-58 + 116 * k / segs)
            dirh = hd * math.cos(ph) + side * math.sin(ph)
            m1 = E + dirh * (R * 0.5) + Vector((0, 0, 0.12 - 0.1 * abs(ph) / 1.0))
            tp = E + dirh * R + Vector((0, 0, -droop - 0.5 * abs(math.sin(ph))))
            pts.append((m1, tp))
        for k in range(segs):
            m0, t0 = pts[k]
            m1, t1 = pts[k + 1]
            gap = 0.045
            lm0, lm1 = m0 + (m1 - m0) * gap, m1 - (m1 - m0) * gap
            lt0, lt1 = t0 + (t1 - t0) * gap, t1 - (t1 - t0) * gap
            if mid:
                g.add([E, lm0, lm1], [(0, 1, 2)], mat, False)
                g.add([lm0, lt0, lt1, lm1], [(0, 1, 2, 3)], mat, False)
            else:
                g.add([E, lt0, lt1], [(0, 1, 2)], mat, False)

    live = Geo()
    n_live = 22
    for i in range(n_live):
        th = 2 * math.pi * (i / n_live) + rng.uniform(-0.12, 0.12)
        ring = i % 3
        el = math.radians([62, 36, 12][ring] + rng.uniform(-6, 6))
        frond(live, th, el, 2.1 + 0.3 * ring + rng.uniform(-0.1, 0.1), 1.95 + rng.uniform(-0.12, 0.12), [0.0, 0.4, 0.9][ring], "M_Palm_Frond")
    dead = Geo()
    for i in range(12):
        th = 2 * math.pi * (i / 12) + 0.2 + rng.uniform(-0.1, 0.1)
        frond(dead, th, math.radians(-58 + rng.uniform(-8, 8)), 1.1, 1.3, 1.1, "M_Palm_Dead", segs=4, mid=False)
    return dict(category="vegetation", mount="ground", budget=(400, 2500), emissive=False,
                parts=[part("palm_trunk", tr), part("palm_crown", live), part("palm_skirt", dead)], lights=[],
                notes="Tall Washingtonia-like fan palm (original mesh), 11 m trunk with a leaning crown, 22 live fronds and a dead skirt; origin at the trunk base")


# ----------------------------------------------------------------------------- bench, bollard, planter
def p_bench():
    g = Geo()
    L = 1.9
    for k in range(5):
        g.merge(box((L, 0.075, 0.04), (0, -0.30 + k * 0.1, 0.46), "M_Wood_Slat"))
    for k in range(3):
        g.merge(box((L, 0.04, 0.12), (0, 0.18 - 0.0 + 0.02 * k, 0.62 + k * 0.17), "M_Wood_Slat"))
    for x in (-0.82, 0.82):
        # cast end frame: two legs, curved arm, scroll
        put(g, box((0.06, 0.055, 0.46), (x, -0.30, 0.23), "M_Iron_Cast"))
        put(g, box((0.06, 0.055, 0.46), (x, 0.18, 0.23), "M_Iron_Cast"))
        put(g, box((0.06, 0.56, 0.05), (x, -0.06, 0.03), "M_Iron_Cast"))
        put(g, box((0.07, 0.56, 0.05), (x, -0.06, 0.435), "M_Iron_Cast"))
        pts = [(x, 0.18, 0.46), (x, 0.2, 0.62), (x, 0.17, 0.82), (x, 0.0, 0.98), (x, -0.22, 0.96), (x, -0.34, 0.84)]
        g.merge(tube(pts, 0.022, "M_Iron_Cast", 5))
        put(g, tube([(x, -0.34 + 0.09 * math.cos(2 * math.pi * i / 10), 0.7 + 0.09 * math.sin(2 * math.pi * i / 10)) for i in range(10)], 0.012, "M_Iron_Cast", 4, closed=True))
        put(g, tube([(x, 0.08 + 0.1 * math.cos(2 * math.pi * i / 10), 0.7 + 0.1 * math.sin(2 * math.pi * i / 10)) for i in range(10)], 0.012, "M_Iron_Cast", 4, closed=True))
        put(g, tube([(x, 0.18, 0.62), (x, -0.06, 0.66), (x, -0.34, 0.7)], 0.014, "M_Iron_Cast", 4))
    g.merge(box((L, 0.04, 0.05), (0, -0.30, 0.40), "M_Iron_Cast"))
    return dict(category="furniture", mount="ground", budget=(300, 2500), emissive=False,
                parts=[part("bcn_bench", g)], lights=[], notes="Cast-iron and teak slat bench, 1.9 m, scrolled arms; runs along +X, seat faces -Y")


def p_bollard():
    g = Geo()
    put(g, cyl(0.16, 0.08, "M_Iron_Cast", 12, 1, r2=0.13), (0, 0, 0))
    put(g, cyl(0.12, 0.5, "M_Iron_Cast", 12, 3, r2=0.095), (0, 0, 0.08))
    put(g, cyl(0.125, 0.05, "M_Iron_Cast", 12, 1), (0, 0, 0.58))
    put(g, cyl(0.09, 0.12, "M_Iron_Cast", 12, 1, r2=0.105), (0, 0, 0.63))
    put(g, sphere(0.105, "M_Iron_Cast", 12, 5), (0, 0, 0.78))
    for k in range(6):                                          # vertical ribs
        a = 2 * math.pi * k / 6
        put(g, box((0.022, 0.022, 0.4), (0.11 * math.cos(a), 0.11 * math.sin(a), 0.3), "M_Iron_Cast"), rz=math.degrees(a))
    return dict(category="furniture", mount="ground", budget=(150, 1500), emissive=False,
                parts=[part("bcn_bollard", g)], lights=[], notes="Cast-iron bollard, 0.9 m, domed head, six ribs")


def p_planter():
    g = Geo()
    S = 1.7
    g.merge(box((S, S, 0.05), (0, 0, 0.025), "M_Panot"))                 # panot pad
    k = 0.24
    h = 0.42
    g.merge(box((1.2, k, h), (0, -0.5, 0.05 + h / 2), "M_Stone_Eixample"))
    g.merge(box((1.2, k, h), (0, 0.5, 0.05 + h / 2), "M_Stone_Eixample"))
    g.merge(box((k, 0.76, h), (-0.5, 0, 0.05 + h / 2), "M_Stone_Eixample"))
    g.merge(box((k, 0.76, h), (0.5, 0, 0.05 + h / 2), "M_Stone_Eixample"))
    g.merge(box((1.28, 0.28, 0.06), (0, -0.5, 0.05 + h + 0.03), "M_Stone_Eixample"))
    g.merge(box((1.28, 0.28, 0.06), (0, 0.5, 0.05 + h + 0.03), "M_Stone_Eixample"))
    g.merge(box((0.28, 0.8, 0.06), (-0.5, 0, 0.05 + h + 0.03), "M_Stone_Eixample"))
    g.merge(box((0.28, 0.8, 0.06), (0.5, 0, 0.05 + h + 0.03), "M_Stone_Eixample"))
    g.merge(box((0.8, 0.8, 0.02), (0, 0, 0.05 + h - 0.02), "M_Soil"))
    shrub = Geo()
    rng = random.Random(SEED + 3)
    for (x, y, z, r) in ((0, 0, 0.95, 0.36), (-0.22, -0.1, 0.78, 0.28), (0.22, 0.08, 0.8, 0.28), (0.0, 0.22, 0.72, 0.24), (-0.1, -0.24, 0.7, 0.22)):
        put(shrub, sphere(r, "M_Foliage", 8, 5), (x, y, z))
    g.merge(tube([(0, 0, 0.45), (0.02, 0, 0.7), (0, 0, 0.9)], 0.04, "M_Wood_Dark", 5))
    return dict(category="furniture", mount="ground", budget=(300, 2500), emissive=False,
                parts=[part("bcn_planter_base", g), part("bcn_planter_shrub", shrub)], lights=[],
                notes="Stone-edged planter on a 1.7 m panot pad with a shrub; origin at the pad centre")


# ----------------------------------------------------------------------------- retaining wall and sea railing
def p_wall():
    rng = random.Random(SEED + 11)
    L, Hh = 12.0, 3.2
    g = prism_x([(-0.45, 0.0), (0.52, 0.0), (0.52, Hh), (-0.18, Hh)], 0.0, L, "M_Stone_Grey")
    slope = 0.27 / Hh

    def yf(z):
        return -0.45 + 0.27 * z / Hh

    rows = 6
    rh = Hh / rows
    for r in range(rows):
        z0 = r * rh
        x = 0.0 if r % 2 == 0 else rng.uniform(0.3, 0.8)
        while x < L - 0.05:
            w = min(rng.uniform(0.8, 1.7), L - x)
            if L - (x + w) < 0.5:
                w = L - x
            pr = rng.uniform(0.015, 0.06)
            hh = rh - 0.035 + rng.uniform(-0.01, 0.01)
            y_out = yf(z0 + rh / 2) - pr
            blk = box((w - 0.03, pr + 0.04, hh), (x + w / 2, y_out + (pr + 0.04) / 2, z0 + rh / 2), "M_Stone_Eixample")
            put(g, blk, rx=-math.degrees(math.atan(slope)) * 0.0)
            x += w
    for k in range(5):                                        # buttress piers
        u = k * 3.0
        w = 0.55
        pier = prism_x([(-0.74, 0.0), (-0.45, 0.0), (-0.18, Hh + 0.0), (-0.18, Hh)], u - w / 2 + 0.0, u + w / 2 + 0.0, "M_Stone_Grey") if False else None
    cop = box((L + 0.2, 1.05, 0.2), (L / 2, 0.04, Hh + 0.1), "M_Stone_Eixample")
    g.merge(cop)
    for k in range(5):
        u = 0.45 + k * (L - 0.9) / 4
        g.merge(box((0.5, 0.3, Hh * 0.96), (u, -0.45 + 0.27 * 0.5 - 0.15, Hh * 0.48), "M_Stone_Grey"))
        g.merge(box((0.62, 0.38, 0.14), (u, -0.45 + 0.27 * 0.5 - 0.15, Hh * 0.96 + 0.07), "M_Stone_Eixample"))
    for k in range(4):                                        # weep holes
        u = 1.5 + k * 3.0
        g.merge(box((0.14, 0.04, 0.1), (u, -0.44 + 0.27 * 0.25 - 0.06, 0.5), "M_Soil"))
    return dict(category="circuit", mount="ground", budget=(300, 2500), emissive=False,
                parts=[part("stone_retaining_wall", g)], lights=[],
                notes="12 m dry-laid stone retaining wall, 3.2 m, battered face on -Y, five buttresses, coping, weep holes; runs along +X; earth on +Y")


def p_sea_railing():
    L = 6.0
    g = box((L, 0.32, 0.36), (L / 2, 0, 0.18), "M_Stone_Grey")
    put(g, box((L + 0.06, 0.38, 0.06), (L / 2, 0, 0.39), "M_Stone_Grey"))
    zt, zb = 1.12, 0.45
    for k in range(5):
        x = 0.08 + k * (L - 0.16) / 4
        put(g, box((0.09, 0.09, zt - zb + 0.05), (x, 0, zb + (zt - zb) / 2 - 0.0), "M_Iron_BlueGrey"))
        put(g, sphere(0.075, "M_Iron_BlueGrey", 8, 4), (x, 0, zt + 0.07))
        put(g, box((0.16, 0.16, 0.05), (x, 0, zb + 0.025), "M_Iron_BlueGrey"))
    put(g, cyl(0.03, L, "M_Iron_BlueGrey", 8, 1), (0, 0, zt - 0.02), ry=90)
    put(g, cyl(0.022, L, "M_Iron_BlueGrey", 6, 1), (0, 0, 0.78), ry=90)
    put(g, box((L, 0.03, 0.03), (L / 2, 0, zb + 0.08), "M_Iron_BlueGrey"))
    x = 0.07
    while x < L - 0.05:
        k = (x - 0.08) / ((L - 0.16) / 4)
        if abs(k - round(k)) > 0.1:
            put(g, box((0.02, 0.02, zt - zb - 0.12), (x, 0, zb + 0.1 + (zt - zb - 0.12) / 2), "M_Iron_BlueGrey"))
        x += 0.14
    for k in range(4):                                        # wave scroll in each bay
        cx, cz, r = 0.08 + (k + 0.5) * (L - 0.16) / 4, 0.78, 0.2
        pts = [(cx + r * math.cos(2 * math.pi * i / 10), 0.0, cz + r * math.sin(2 * math.pi * i / 10)) for i in range(10)]
        put(g, tube(pts, 0.014, "M_Iron_BlueGrey", 4, closed=True))
    return dict(category="furniture", mount="ground", budget=(600, 2500), emissive=False,
                parts=[part("sea_railing", g)], lights=[],
                notes="6 m blue-grey coastal railing on a stone kerb, finial posts, scroll rings; runs along +X, sea side on -Y")
