"""Waterside yali kit (Blender 5.3, deterministic, procedural only, no downloads). Round 2, lane bogaz.

Run:  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_yali.py

Original design, not a copy of any real house: a three-storey Bosphorus waterside timber house (yali) on a stone
plinth at the water. Ground floor stone with two arched boat sheds (kayik hane) opening onto the water, two timber
storeys above that overhang on corbels, a projecting bay window (cumba) on corbels over the road side, rows of tall
framed windows (half lit at night), a belt course, corner boards, a deep-eaved hipped tile roof with rafter tails
and a chimney, and a stone quay shelf with coping and mooring bollards in front of the house.

Frame (Blender metres, Z up; the glTF export turns Z into Godot Y, Blender Y into -Godot Z), the same as the mosque:
  origin  the quay's landward edge (Blender Y 0) at the module centre, ground level
  +X      forward along the road
  +Y      seaward: quay shelf Y 0..3.2, house body Y 3.2..3.2+depth, the sea front stands in the water
  Quay top Z 0.15 (the road kerbs sit at 0.15), the water is at Z -1.2.

Output (game/assets/world/kits/landmarks/):
  landmark_yali_<a|b|c|d>_lod0.glb  full detail          landmark_yali_<v>_lod1.glb  simplified (windows are panes)
  landmark_yali_<v>_lod2.glb        a few boxes and the roof
  landmark_quay_lod0.glb / lod1.glb a 12 m stone quay module: shelf, coping, steps down to the water, bollards
  landmark_yali_report.json         triangle counts per file and material

Materials (names are read by game/world/istanbul_bogaz/bogaz_waterfront.gd):
  M_Timber  painted timber boards (tinted per variant, triplanar planks)   M_Trim  white painted trim, frames, eaves
  M_Stone   plinth and ground floor        M_Paving  quay top      M_Roof  tiles
  M_Glass   lit window panes (glow at night)   M_Dark  unlit panes and shed interiors   M_Iron  grilles, rails
"""
import json
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_landmark as bl  # noqa: E402  (Part, Frame, arch_loop: shared drawing helpers)
ao = bl.ao
REPO = bl.REPO
OUT_DIR = bl.OUT_DIR

MATS = ["M_Timber", "M_Trim", "M_Stone", "M_Paving", "M_Roof", "M_Glass", "M_Dark", "M_Iron"]
TIM, TRIM, STONE, PAVE, ROOF, GLASS, DARK, IRON = range(8)
MAT_COLOURS = [(0.62, 0.52, 0.38, 1), (0.9, 0.88, 0.82, 1), (0.6, 0.57, 0.5, 1), (0.5, 0.48, 0.44, 1),
               (0.45, 0.2, 0.12, 1), (1.0, 0.8, 0.5, 1), (0.04, 0.05, 0.06, 1), (0.1, 0.1, 0.11, 1)]

SHELF_D = 3.2          # quay shelf depth (Y 0..3.2)
Z0 = 0.15              # quay top
WATER = -1.2
Z_F1, Z_F2, Z_EAVE = 3.75, 7.3, 10.75   # floor levels (top of ground floor, top of floor 1, eave)
OVER = 0.55            # overhang of the timber storeys

# variant: width along the road, depth, windows per floor, roof pitch rise, cumba on the road side
VARIANTS = {
    "a": dict(w=17.0, d=11.0, nwin=5, rise=3.9, cumba=-3.2, chimney=5.0, seed=11),
    "b": dict(w=14.0, d=10.0, nwin=4, rise=3.5, cumba=3.0, chimney=-4.0, seed=23),
    "c": dict(w=21.0, d=11.5, nwin=6, rise=4.1, cumba=-5.0, chimney=7.0, seed=37),
    "d": dict(w=12.0, d=9.5, nwin=3, rise=3.3, cumba=0.0, chimney=3.0, seed=41),
}


class P(bl.Part):
    def tri(self, a, b, c, mat, outward):
        return self.poly([a, b, c], mat, outward)

    def prism_x(self, x0, x1, prof, mat):
        """Extrude a (y, z) profile (convex, counter-clockwise seen from +X) along X."""
        n = len(prof)
        cy = sum(p[0] for p in prof) / n
        cz = sum(p[1] for p in prof) / n
        for i in range(n):
            j = (i + 1) % n
            (ya, za), (yb, zb) = prof[i], prof[j]
            out = (0.0, (ya + yb) / 2 - cy, (za + zb) / 2 - cz)
            self.poly([(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], mat, out)
        self.poly([(x0, y, z) for y, z in prof], mat, (-1, 0, 0))
        self.poly([(x1, y, z) for y, z in prof], mat, (1, 0, 0))


def frames(x0, x1, y0, y1, base):
    """Four wall frames of a box body, outward normals +Y (sea), -Y (road), +X, -X. u runs along each wall."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    return {
        "sea": bl.Frame(cx, y1, 1, 0, 0, 1, base),
        "road": bl.Frame(cx, y0, 1, 0, 0, -1, base),
        "east": bl.Frame(x1, cy, 0, 1, 1, 0, base),
        "west": bl.Frame(x0, cy, 0, 1, -1, 0, base),
    }


def window(p, fr, u, v, w, h, lit, detail, sill=True):
    """Framed rectangular window: pane at 0.04, frame bars, head and sill. detail 0 full, 1 pane + head only."""
    p.lbox(fr, u - w / 2, u + w / 2, v, v + h, 0.0, 0.04, GLASS if lit else DARK)
    if detail == 0:
        f = 0.09
        p.lbox(fr, u - w / 2 - f, u - w / 2, v - f, v + h + f, 0.0, 0.14, TRIM)
        p.lbox(fr, u + w / 2, u + w / 2 + f, v - f, v + h + f, 0.0, 0.14, TRIM)
        p.lbox(fr, u - w / 2, u + w / 2, v + h, v + h + f, 0.0, 0.14, TRIM)
        p.lbox(fr, u - w / 2, u + w / 2, v - f, v, 0.0, 0.14, TRIM)
        p.lbox(fr, u - 0.025, u + 0.025, v, v + h, 0.04, 0.1, TRIM)                       # mullion
        p.lbox(fr, u - w / 2, u + w / 2, v + h * 0.62, v + h * 0.62 + 0.05, 0.04, 0.1, TRIM)  # transom
        p.lbox(fr, u - w / 2 - 0.2, u + w / 2 + 0.2, v + h + f, v + h + f + 0.12, 0.0, 0.26, TRIM)  # head cap
        if sill:
            p.lbox(fr, u - w / 2 - 0.15, u + w / 2 + 0.15, v - f - 0.1, v - f, 0.0, 0.3, TRIM)
        for s in (-1.0, 1.0):  # slim louvred shutters folded back beside the frame
            us = u + s * (w / 2 + f + 0.22)
            p.lbox(fr, us - 0.18, us + 0.18, v - 0.05, v + h + 0.05, 0.0, 0.07, TIM)
    else:
        p.lbox(fr, u - w / 2 - 0.1, u + w / 2 + 0.1, v + h, v + h + 0.14, 0.0, 0.14, TRIM)


TUNNEL = 1.2


def arch_wall(p, fr, half_w, z_bot, z_top, arches, mat):
    """Wall panel (sea or road face, outward fr.n3) as one polygon whose bottom edge has arched openings.
    arches: list of (centre u, width, spring v above z_bot). The reveal of each opening is a tunnel of depth TUNNEL."""
    pts = [(-half_w, z_bot), (-half_w, z_top), (half_w, z_top), (half_w, z_bot)]
    for cu, w, spring in sorted(arches, key=lambda a: -a[0]):
        r = w / 2
        pts.append((cu + r, z_bot))
        pts.append((cu + r, z_bot + spring))
        for j in range(1, 7):
            a = math.pi * j / 7
            pts.append((cu + r * math.cos(a), z_bot + spring + r * math.sin(a)))
        pts.append((cu - r, z_bot + spring))
        pts.append((cu - r, z_bot))
    p.poly([fr.at(u, v, 0.0) for u, v in pts], mat, fr.n3)
    for cu, w, spring in arches:  # tunnel, dark interior behind
        r = w / 2
        loop = [(cu + r, z_bot), (cu + r, z_bot + spring)]
        for j in range(1, 7):
            a = math.pi * j / 7
            loop.append((cu + r * math.cos(a), z_bot + spring + r * math.sin(a)))
        loop += [(cu - r, z_bot + spring), (cu - r, z_bot)]
        for k in range(len(loop) - 1):
            a, b = loop[k], loop[k + 1]
            mid = fr.at(0.5 * (a[0] + b[0]), 0.5 * (a[1] + b[1]), -0.6)
            inward = fr.at(cu, z_bot + spring * 0.5, -0.6) - mid  # the reveal faces into the opening
            p.poly([fr.at(a[0], a[1], 0.0), fr.at(b[0], b[1], 0.0), fr.at(b[0], b[1], -TUNNEL), fr.at(a[0], a[1], -TUNNEL)],
                   mat, inward)
        p.poly([fr.at(u, vv, -TUNNEL) for u, vv in loop], DARK, fr.n3)


def hip_roof(p, x0, x1, y0, y1, z, rise, ridge_gap):
    """Hipped roof over a rectangle at eave height z; apex ridge along X, shortened by ridge_gap at each end."""
    ya = (y0 + y1) / 2
    rx0, rx1 = x0 + ridge_gap, x1 - ridge_gap
    zt = z + rise
    P0, P1, P2, P3 = (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)
    R0, R1 = (rx0, ya, zt), (rx1, ya, zt)
    p.poly([P0, P1, R1, R0], ROOF, (0, -1, 0.7))
    p.poly([P2, P3, R0, R1], ROOF, (0, 1, 0.7))
    p.poly([P3, P0, R0], ROOF, (-1, 0, 0.6))
    p.poly([P1, P2, R1], ROOF, (1, 0, 0.6))
    # soffit plate under the eave overhang
    p.poly([(x0, y0, z - 0.05), (x0, y1, z - 0.05), (x1, y1, z - 0.05), (x1, y0, z - 0.05)], TRIM, (0, 0, -1))
    # fascia board around the eave and the ridge cap
    for (a, b, out) in (((x0, y0), (x1, y0), (0, -1, 0)), ((x1, y1), (x0, y1), (0, 1, 0))):
        p.poly([(a[0], a[1], z - 0.05), (b[0], b[1], z - 0.05), (b[0], b[1], z + 0.16), (a[0], a[1], z + 0.16)], TRIM, out)
    for (a, b, out) in (((x0, y1), (x0, y0), (-1, 0, 0)), ((x1, y0), (x1, y1), (1, 0, 0))):
        p.poly([(a[0], a[1], z - 0.05), (b[0], b[1], z - 0.05), (b[0], b[1], z + 0.16), (a[0], a[1], z + 0.16)], TRIM, out)
    p.box(rx0 - 0.2, rx1 + 0.2, ya - 0.14, ya + 0.14, zt - 0.02, zt + 0.22, TRIM)


def build_yali(detail, vname):
    v = VARIANTS[vname]
    rnd = random.Random(v["seed"])
    p = P(detail)
    W, D = v["w"], v["d"]
    hx = W / 2
    y0, y1 = SHELF_D, SHELF_D + D
    # --- quay shelf: stone block, paving top, coping and bollards
    p.box(-hx - 3.0, hx + 3.0, 0.0, y0 + 0.2, -1.6, Z0, STONE)
    p.box(-hx - 3.0, hx + 3.0, 0.0, y0, Z0, Z0 + 0.02, PAVE)
    if detail == 0:
        p.box(-hx - 3.0, hx + 3.0, 0.0, 0.25, Z0, Z0 + 0.14, STONE)  # kerb stone along the railing side
        for x in (-hx - 2.0, hx + 2.0):
            p.lathe([(0.15, Z0), (0.12, Z0 + 0.3), (0.19, Z0 + 0.5), (0.0, Z0 + 0.58)], 8, IRON, x, 1.5)
    # --- ground floor: stone body with boat sheds on the sea front, door and grilled windows on the road side
    zg1 = Z_F1
    # plinth and solid ground floor stop TUNNEL short of the sea wall, so the shed tunnels are open to the water
    p.box(-hx, hx, y0, y1 - TUNNEL, -1.6, Z0, STONE)
    sea = bl.Frame(0, y1, 1, 0, 0, 1, 0.0)
    sheds = [(-hx * 0.5, 3.3, 2.6), (hx * 0.5, 3.3, 2.6)] if W > 13 else [(0.0, 3.4, 2.6)]
    arch_wall(p, sea, hx, WATER, zg1, sheds, STONE)
    p.box(-hx, hx, y0, y1 - TUNNEL, Z0, zg1, STONE)
    road = bl.Frame(0, y0, 1, 0, 0, -1, 0.0)
    p.poly([road.at(u, vv, 0.0) for u, vv in ((-hx, Z0), (-hx, zg1), (hx, zg1), (hx, Z0))], STONE, road.n3)
    for fu in (1, -1):
        fr = bl.Frame(fu * hx, (y0 + y1) / 2, 0, 1, fu, 0, 0.0)
        p.poly([fr.at(u, vv, 0.0) for u, vv in ((-D / 2, -1.6), (-D / 2, zg1), (D / 2, zg1), (D / 2, -1.6))], STONE, fr.n3)
    # road side door (arched, dark leaf, stone surround) and two grilled windows each side
    rf = bl.Frame(0, y0, 1, 0, 0, -1, 0.0)
    loop = bl.arch_loop(1.5, 2.1, 8)
    p.poly([rf.at(u, vv + Z0, 0.04) for u, vv in loop], DARK, rf.n3)
    if detail == 0:
        outer = bl.arch_loop(1.5, 2.1, 8, 0.22)
        for i in range(len(loop)):
            j = (i + 1) % len(loop)
            p.poly([rf.at(loop[i][0], loop[i][1] + Z0, 0.16), rf.at(loop[j][0], loop[j][1] + Z0, 0.16),
                    rf.at(outer[j][0], outer[j][1] + Z0, 0.16), rf.at(outer[i][0], outer[i][1] + Z0, 0.16)], TRIM, rf.n3)
        p.lbox(rf, -1.0, 1.0, 0.0 + Z0 - 0.15, Z0 + 0.0, 0.0, 0.5, STONE)  # threshold step
    for sx in (-1.0, 1.0):
        for k in range(max(1, int(W / 8.5))):
            u = sx * (3.4 + 3.6 * k)
            if abs(u) > hx - 1.2:
                continue
            p.lbox(rf, u - 0.55, u + 0.55, Z0 + 1.1, Z0 + 2.3, 0.0, 0.04, DARK)
            if detail == 0:
                p.lbox(rf, u - 0.65, u + 0.65, Z0 + 1.0, Z0 + 1.1, 0.0, 0.2, TRIM)
                p.lbox(rf, u - 0.65, u + 0.65, Z0 + 2.3, Z0 + 2.42, 0.0, 0.2, TRIM)
                for b in range(-2, 3):  # window grille bars
                    p.lbox(rf, u + b * 0.2 - 0.015, u + b * 0.2 + 0.015, Z0 + 1.1, Z0 + 2.3, 0.04, 0.09, IRON)
    # string course on top of the ground floor, all round
    p.box(-hx - 0.1, hx + 0.1, y0 - 0.1, y1 + 0.1, zg1 - 0.18, zg1, TRIM)
    # --- two timber storeys with the overhang
    ox0, ox1, oy0, oy1 = -hx - OVER, hx + OVER, y0 - 0.25, y1 + OVER
    tb = frames(ox0, ox1, oy0, oy1, 0.0)
    p.box(ox0, ox1, oy0, oy1, zg1, Z_EAVE, TIM)
    # corbels under the overhang (angled braces)
    if detail == 0:
        for xx in [ox0 + 0.5 + k * (ox1 - ox0 - 1.0) / 8.0 for k in range(9)]:
            p.prism_x(xx - 0.09, xx + 0.09, [(y1, zg1 - 0.2), (y1 + OVER, zg1 - 0.2), (y1 + OVER, zg1)], TRIM)
        for yy in (y0 + 1.8, y1 - 1.8):
            for sx in (-1.0, 1.0):
                xc = sx * (hx + OVER)
                p.box(xc - (0.0 if sx > 0 else OVER), xc + (OVER if sx > 0 else 0.0), yy - 0.09, yy + 0.09, zg1 - 0.2, zg1, TRIM)
    # belt course between the floors and under the eave, corner boards
    p.box(ox0 - 0.07, ox1 + 0.07, oy0 - 0.07, oy1 + 0.07, Z_F2 - 0.1, Z_F2 + 0.08, TRIM)
    p.box(ox0 - 0.12, ox1 + 0.12, oy0 - 0.12, oy1 + 0.12, Z_EAVE - 0.22, Z_EAVE, TRIM)
    for cxp in (ox0, ox1):
        for cyp in (oy0, oy1):
            p.box(cxp - 0.12, cxp + 0.12, cyp - 0.12, cyp + 0.12, zg1, Z_EAVE, TRIM)
    # windows on the sea and road faces of both storeys, side faces get two per storey
    nwin = v["nwin"]
    for fname, fr0 in tb.items():
        if fname in ("sea", "road"):
            n = nwin
            span = (ox1 - ox0) - 2.4
        else:
            n = 2
            span = (oy1 - oy0) - 3.0
        step = span / max(n - 1, 1) if n > 1 else 0.0
        for fl, (zb, hgt) in enumerate(((zg1 + 0.45, 2.15), (Z_F2 + 0.4, 2.15))):
            for k in range(n):
                u = -span / 2 + k * step if n > 1 else 0.0
                if fname == "road" and fl == 0 and abs(u - v["cumba"]) < 2.3:
                    continue  # the cumba stands here
                if fname == "sea" and fl == 0 and abs(u) < 0.01 and nwin % 2 == 1:
                    pass
                lit = rnd.random() < 0.55
                window(p, fr0, u, zb, 0.95, hgt, lit, detail)
    # cumba: three-faceted bay on corbels on the road side, floor 1
    cu = v["cumba"]
    if cu != 0.0 or vname == "d":
        bw, bd = 3.4, 1.25
        zb0, zb1 = zg1 + 0.05, Z_F2 - 0.1
        yb = oy0
        p.box(cu - bw / 2, cu + bw / 2, yb - bd + 0.35, yb, zb0, zb1, TIM)
        bf = bl.Frame(cu, yb - bd + 0.35, 1, 0, 0, -1, 0.0)
        for k in (-1, 0, 1):
            window(p, bf, k * 1.05, zb0 + 0.4, 0.78, 1.95, rnd.random() < 0.6, detail, sill=False)
        p.box(cu - bw / 2 - 0.12, cu + bw / 2 + 0.12, yb - bd + 0.2, yb + 0.05, zb1, zb1 + 0.16, TRIM)  # cornice
        if detail == 0:
            for kx in (-1.4, -0.5, 0.5, 1.4):
                p.prism_x(cu + kx - 0.07, cu + kx + 0.07, [(yb - bd + 0.35, zb0 - 0.7), (yb - bd + 0.35, zb0), (yb, zb0)], TRIM)
            p.prism_x(cu - bw / 2 - 0.1, cu + bw / 2 + 0.1, [(yb - bd + 0.2, zb1 + 0.16), (yb, zb1 + 0.16), (yb, zb1 + 0.7)], ROOF)
    # sea front cumba on floor 2, centred, on corbels: the bay the boats pass under
    if detail < 2 and W > 13:
        bw, bd = 4.2, 1.1
        zb0, zb1 = Z_F2 + 0.05, Z_EAVE - 0.3
        p.box(-bw / 2, bw / 2, oy1, oy1 + bd, zb0, zb1, TIM)
        bf2 = bl.Frame(0, oy1 + bd, 1, 0, 0, 1, 0.0)
        for k in (-1, 0, 1):
            window(p, bf2, k * 1.25, zb0 + 0.45, 0.85, 1.8, rnd.random() < 0.6, detail, sill=False)
        p.box(-bw / 2 - 0.12, bw / 2 + 0.12, oy1 - 0.05, oy1 + bd + 0.12, zb1, zb1 + 0.16, TRIM)
        if detail == 0:
            for kx in (-1.7, -0.6, 0.6, 1.7):
                p.prism_x(kx - 0.07, kx + 0.07, [(oy1 + bd, zb0 - 0.8), (oy1 + bd, zb0), (oy1, zb0)], TRIM)
            p.prism_x(-bw / 2 - 0.1, bw / 2 + 0.1, [(oy1 - 0.05, zb1 + 0.16), (oy1 + bd + 0.12, zb1 + 0.16), (oy1 - 0.05, zb1 + 0.8)], ROOF)
    # --- roof, chimney
    hip_roof(p, ox0 - 1.2, ox1 + 1.2, oy0 - 1.2, oy1 + 1.2, Z_EAVE, v["rise"], 1.0 + (oy1 - oy0) * 0.5)
    ch = v["chimney"]
    p.box(ch - 0.45, ch + 0.45, (y0 + y1) / 2 - 0.4, (y0 + y1) / 2 + 0.4, Z_EAVE + 1.2, Z_EAVE + v["rise"] + 1.6, STONE)
    p.box(ch - 0.6, ch + 0.6, (y0 + y1) / 2 - 0.55, (y0 + y1) / 2 + 0.55, Z_EAVE + v["rise"] + 1.6, Z_EAVE + v["rise"] + 1.85, TRIM)
    if detail == 0:  # rafter tails under the eave on the long faces
        for k in range(int((ox1 - ox0 + 2.4) / 0.9)):
            xx = ox0 - 1.2 + 0.45 + k * 0.9
            p.box(xx - 0.05, xx + 0.05, oy0 - 1.2, oy0 - 0.9, Z_EAVE - 0.18, Z_EAVE - 0.05, TIM)
            p.box(xx - 0.05, xx + 0.05, oy1 + 0.9, oy1 + 1.2, Z_EAVE - 0.18, Z_EAVE - 0.05, TIM)
    return p


def build_quay_module(detail):
    """12 m stone quay module, centred on X 0: shelf, coping, two steps down to the water, bollards, a mooring ring."""
    p = P(detail)
    L = 12.0
    hx = L / 2
    p.box(-hx, hx, 0.0, 3.4, -1.6, Z0, STONE)
    p.box(-hx, hx, 0.0, 3.2, Z0, Z0 + 0.02, PAVE)
    p.box(-hx, hx, 3.2, 3.9, -1.6, -0.45, STONE)
    p.box(-hx, hx, 3.9, 4.5, -1.6, -0.9, STONE)
    p.box(-hx, hx, 3.1, 3.5, Z0, Z0 + 0.22, STONE)  # coping at the sea edge
    if detail == 0:
        p.box(-hx, hx, 0.0, 0.25, Z0, Z0 + 0.14, STONE)
        for x in (-4.5, 0.0, 4.5):
            p.lathe([(0.15, Z0), (0.12, Z0 + 0.3), (0.19, Z0 + 0.5), (0.0, Z0 + 0.58)], 8, IRON, x, 2.7)
        for x in (-hx + 1.0, 0.0, hx - 1.0):  # joint lines of the paving slabs
            p.box(x - 0.02, x + 0.02, 0.3, 3.1, Z0 + 0.02, Z0 + 0.04, STONE)
    return p


def build_lod2(vname):
    v = VARIANTS[vname]
    p = P(2)
    W, D = v["w"], v["d"]
    hx = W / 2
    y0, y1 = SHELF_D, SHELF_D + D
    p.box(-hx - 3.0, hx + 3.0, 0.0, y0, -1.6, Z0, STONE)
    p.box(-hx, hx, y0, y1, -1.6, Z_F1, STONE)
    p.box(-hx - OVER, hx + OVER, y0 - 0.25, y1 + OVER, Z_F1, Z_EAVE, TIM)
    hip_roof(p, -hx - OVER - 1.2, hx + OVER + 1.2, y0 - 1.45, y1 + OVER + 1.2, Z_EAVE, v["rise"], 1.0 + (y1 - y0) * 0.5)
    return p


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = []
    for name, col in zip(MATS, MAT_COLOURS):
        m = bpy.data.materials.new(name)
        m.diffuse_color = col
        mats.append(m)
    os.makedirs(OUT_DIR, exist_ok=True)
    report = {"generator": "assets_src/world/kit_landmarks/build_yali.py", "files": {}}
    jobs = []
    for vn in VARIANTS:
        jobs.append(("landmark_yali_%s_lod0" % vn, lambda vn=vn: build_yali(0, vn), 8.0))
        jobs.append(("landmark_yali_%s_lod1" % vn, lambda vn=vn: build_yali(1, vn), None))
        jobs.append(("landmark_yali_%s_lod2" % vn, lambda vn=vn: build_lod2(vn), None))
    jobs.append(("landmark_quay_lod0", lambda: build_quay_module(0), 6.0))
    jobs.append(("landmark_quay_lod1", lambda: build_quay_module(1), None))
    for name, fn, cell in jobs:
        p = fn()
        bmesh.ops.triangulate(p.bm, faces=list(p.bm.faces))
        per = {}
        for f in p.bm.faces:
            per[MATS[f.material_index]] = per.get(MATS[f.material_index], 0) + 1
        mesh = bpy.data.meshes.new(name)
        p.bm.normal_update()
        p.bm.to_mesh(mesh)
        p.bm.free()
        for m in mats:
            mesh.materials.append(m)
        # drop unused material slots so a surface exists only where it has faces
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        path = os.path.join(OUT_DIR, name + ".glb")
        if "_lod2" in name:
            bl.export_glb(obj, path)
        else:
            ao.bake_ao([obj], cell_m=cell)
            ao.export_glb_ao(path, [obj])
        mesh.calc_loop_triangles()
        used = sorted(k for k, v in per.items() if v)
        report["files"][name] = {"tris": len(mesh.loop_triangles), "tris_before_ao": sum(per.values()),
                                 "materials": used, "tris_per_material": per,
                                 "file": os.path.relpath(path, REPO).replace("\\", "/")}
        print("[yali] %s tris=%d draws(surfaces)=%d" % (name, len(mesh.loop_triangles), len(used)))
        bpy.data.objects.remove(obj)
        bpy.data.meshes.remove(mesh)
    with open(os.path.join(OUT_DIR, "landmark_yali_report.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)


if __name__ == "__main__":
    main()
