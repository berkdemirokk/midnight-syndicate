"""Taksim nostalgic tram (Blender 5.3, deterministic, procedural only, original design: no real livery, number or logo).

Run from the repo root:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python assets_src/world/taksim_tram/build_tram.py

One-car double-ended heritage tram, 13.4 m over the fenders, 2.4 m wide: red lower body, cream window band and roof
rails, wooden clerestory roof, bow collector, two bogies with spoked wheels. LOD0 has a lit interior seen through the
glass (cream walls, ceiling lamps, longitudinal benches, grab poles, seated passengers), LOD1 drops the interior and
the small hardware. Lit parts: M_Tram_Lamp (warm interior strip, destination board), M_Tram_Head (headlamp),
M_Tram_Tail (red marker). Glass is its own material (drawn see-through in Godot).
Frame: origin at rail level, centre of the car, Blender X along the car, Z up.
Output: game/assets/world/istanbul_taksim/tram/taksim_tram_lod0.glb, _lod1.glb, report tram_report.json.
"""
import json
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "assets_src", "world", "kit_landmarks"))
import build_taksim_square as sq  # noqa: E402

OUT = os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "tram")
MATS = ["M_Tram_Red", "M_Tram_Cream", "M_Tram_Dark", "M_Iron_Black", "M_Brass", "M_Tram_Glass", "M_Tram_Lamp",
        "M_Tram_Head", "M_Tram_Tail", "M_Tram_Wood", "M_Tram_Interior", "M_Tram_Seat", "M_Tram_People", "M_Rail"]
COLOURS = [(0.55, 0.05, 0.04), (0.9, 0.84, 0.7), (0.12, 0.12, 0.13), (0.07, 0.07, 0.08), (0.72, 0.54, 0.23),
           (0.08, 0.1, 0.12), (1.0, 0.78, 0.5), (1.0, 0.95, 0.85), (1.0, 0.1, 0.05), (0.4, 0.27, 0.17),
           (0.85, 0.78, 0.62), (0.35, 0.12, 0.08), (0.2, 0.18, 0.17), (0.55, 0.55, 0.56)]
RED, CREAM, DARK, IRON, BRASS, GLASS, LAMP, HEAD, TAIL, WOOD, INT, SEAT, PPL, RAIL = range(len(MATS))
sq.GLOW = frozenset({"M_Tram_Lamp", "M_Tram_Head", "M_Tram_Tail"})
V = sq.V

HL = 6.2    # body half length (platform ends)
HW = 1.2    # body half width
ZF = 0.9    # floor
ZW = 1.72   # window sill
ZT = 2.62   # window top
ZE = 2.78   # eaves


def body(p, d):
    # underframe and skirt
    p.box(-HL + 0.3, HL - 0.3, -1.0, 1.0, 0.62, ZF, DARK)
    # lower body: red panels with cream beading, rounded-ish ends from three facets
    p.box(-HL + 0.35, HL - 0.35, -HW, HW, ZF, ZW, RED)
    for sgn in (-1, 1):
        x0 = sgn * (HL - 0.35)
        p.hexa([(x0, -HW, ZF), (sgn * HL, -0.75, ZF), (sgn * HL, 0.75, ZF), (x0, HW, ZF),
                (x0, -HW, ZW), (sgn * HL, -0.75, ZW), (sgn * HL, 0.75, ZW), (x0, HW, ZW)], RED)
    p.box(-HL + 0.33, HL - 0.33, -HW - 0.015, HW + 0.015, ZW - 0.1, ZW, CREAM)      # waist rail
    p.box(-HL + 0.33, HL - 0.33, -HW - 0.012, HW + 0.012, ZF + 0.05, ZF + 0.11, CREAM)  # bottom beading
    if d == 0:
        for sgn in (-1, 1):
            y = sgn * (HW + 0.012)
            for xc in [-4.9 + 1.4 * i for i in range(8)]:
                if abs(xc - 2.1) < 0.6 or abs(xc + 2.1) < 0.6:
                    continue
                # cream panel moulding frame: four thin bars
                p.box(xc - 0.55, xc + 0.55, y - 0.012, y + 0.012, ZF + 0.22, ZF + 0.26, CREAM)
                p.box(xc - 0.55, xc + 0.55, y - 0.012, y + 0.012, ZW - 0.24, ZW - 0.2, CREAM)
                p.box(xc - 0.55, xc - 0.51, y - 0.012, y + 0.012, ZF + 0.22, ZW - 0.2, CREAM)
                p.box(xc + 0.51, xc + 0.55, y - 0.012, y + 0.012, ZF + 0.22, ZW - 0.2, CREAM)
                for xr in (xc - 0.53, xc + 0.53):   # rivet heads at the frame corners
                    for zr in (ZF + 0.24, ZW - 0.22):
                        p.box(xr - 0.015, xr + 0.015, y - 0.02 if sgn < 0 else y, y if sgn < 0 else y + 0.02, zr - 0.015, zr + 0.015, BRASS)
    # window band: glass, cream pillars, top rail
    p.box(-HL + 0.4, HL - 0.4, -HW + 0.06, HW - 0.06, ZW, ZT, GLASS)
    p.box(-HL + 0.33, HL - 0.33, -HW - 0.01, HW + 0.01, ZT, ZE, CREAM)
    px = [-5.75 + 1.15 * i for i in range(11)] if d == 0 else [-5.75 + 2.3 * i for i in range(6)]
    for x in px:
        p.box(x - 0.07, x + 0.07, -HW - 0.02, HW + 0.02, ZW, ZT, CREAM)
    if d == 0:
        for x in px[:-1]:           # varnished window frames inside each side bay: sill, head and two stiles
            for sgn in (-1, 1):
                y0, y1 = (sgn * (HW + 0.005) - 0.02, sgn * (HW + 0.005) + 0.02)
                p.box(x + 0.07, x + 1.08, y0, y1, ZW, ZW + 0.05, WOOD)
                p.box(x + 0.07, x + 1.08, y0, y1, ZT - 0.05, ZT, WOOD)
                p.box(x + 0.07, x + 0.12, y0, y1, ZW, ZT, WOOD)
                p.box(x + 1.03, x + 1.08, y0, y1, ZW, ZT, WOOD)
        for x in px[:-1]:           # top-light transoms over each bay
            p.box(x + 0.07, x + 1.08, -HW - 0.015, -HW + 0.02, ZT - 0.2, ZT - 0.16, CREAM)
            p.box(x + 0.07, x + 1.08, HW - 0.02, HW + 0.015, ZT - 0.2, ZT - 0.16, CREAM)
    # doors: cream folding leaves with glass and brass grab rails, steps
    for sgn in (-1, 1):
        for xc in (-2.1, 2.1):
            y = sgn * (HW + 0.03)
            p.box(xc - 0.55, xc + 0.55, y - 0.025, y + 0.025, ZF - 0.1, ZT, CREAM)
            p.box(xc - 0.4, xc - 0.04, y + sgn * 0.025 - 0.004, y + sgn * 0.025 + 0.004, 1.5, 2.48, GLASS)
            p.box(xc + 0.04, xc + 0.4, y + sgn * 0.025 - 0.004, y + sgn * 0.025 + 0.004, 1.5, 2.48, GLASS)
            p.box(xc - 0.02, xc + 0.02, y + sgn * 0.03 - 0.006, y + sgn * 0.03 + 0.006, ZF, ZT, DARK)
            p.box(xc - 0.5, xc + 0.5, sgn * (HW + 0.18) - 0.18, sgn * (HW + 0.18) + 0.18, 0.44, 0.5, DARK)
            if d == 0:
                for dx in (-0.62, 0.62):
                    p.cyl_z(xc + dx, sgn * (HW + 0.1), 0.022, 0.95, 2.2, 6, BRASS)
    # ends: windscreen in three panes, headlamp, red markers, destination box, buffer beam, fender
    for sgn in (-1, 1):
        x = sgn * HL
        for (y0, y1) in ((-0.75, -0.26), (-0.24, 0.24), (0.26, 0.75)):
            p.poly([V((x + sgn * 0.01, y0, ZW)), V((x + sgn * 0.01, y1, ZW)), V((x + sgn * 0.01, y1, ZT)), V((x + sgn * 0.01, y0, ZT))],
                   GLASS, (sgn, 0, 0))
        for y in (-0.75, -0.25, 0.25, 0.75):
            p.box(x - 0.05, x + sgn * 0.04, y - 0.04, y + 0.04, ZW, ZT, CREAM)
        p.box(x - 0.05, x + sgn * 0.04, -0.78, 0.78, ZT, ZE, CREAM)
        # destination box over the windscreen: dark frame, warm board
        p.box(x - sgn * 0.05, x + sgn * 0.1, -0.7, 0.7, ZE, ZE + 0.34, DARK)
        p.box(x + sgn * 0.1, x + sgn * 0.11, -0.6, 0.6, ZE + 0.05, ZE + 0.29, LAMP)
        # headlamp: brass rim, glowing lens, in the middle of the dash
        p.cyl_x(x, 0.0, 1.32, 0.16, 0.0, sgn * 0.08, 12 if d == 0 else 8, BRASS)
        p.cyl_x(x + sgn * 0.08, 0.0, 1.32, 0.12, 0.0, sgn * 0.015, 12 if d == 0 else 8, HEAD)
        for y in (-0.62, 0.62):     # red marker lamps
            p.box(x, x + sgn * 0.06, y - 0.06, y + 0.06, 1.48, 1.6, TAIL)
        p.box(x - sgn * 0.3, x + sgn * 0.22, -1.0, 1.0, 0.5, 0.66, DARK)          # buffer beam
        for y in (-0.7, 0.7):
            p.cyl_x(x + sgn * 0.22, y, 0.58, 0.09, 0.0, sgn * 0.12, 8, BRASS)
        if d == 0:
            for y in [-0.9 + 0.15 * i for i in range(13)]:                           # lifeguard fender slats
                p.box(x + sgn * 0.36, x + sgn * 0.4, y - 0.015, y + 0.015, 0.16, 0.48, IRON)
            p.box(x + sgn * 0.3, x + sgn * 0.42, -0.95, 0.95, 0.44, 0.5, IRON)
            p.box(x + sgn * 0.12, x + sgn * 0.16, -0.65, 0.65, 2.05, 2.08, BRASS)  # wiper bar
    # roof: shallow arch, clerestory with glass sides, eave rails
    def arc(half, z0, rise, n):
        return [(-half + 2 * half * i / n, z0 + rise * (1 - ((-half + 2 * half * i / n) / half) ** 2)) for i in range(n + 1)]
    top = arc(1.3, ZE, 0.26, 10 if d == 0 else 4)
    prof = [(1.3, ZE)] + [(y, z) for y, z in top[1:-1]][::-1] + [(-1.3, ZE)]
    p.prism_x(-HL - 0.08, HL + 0.08, prof, WOOD)
    p.box(-HL - 0.1, HL + 0.1, -1.33, -1.27, ZE - 0.08, ZE + 0.06, CREAM)
    p.box(-HL - 0.1, HL + 0.1, 1.27, 1.33, ZE - 0.08, ZE + 0.06, CREAM)
    zc = ZE + 0.24
    p.box(-4.6, 4.6, -0.5, 0.5, zc, zc + 0.26, GLASS)
    for x in ([-4.6 + 0.92 * i for i in range(11)] if d == 0 else [-4.6, 0.0, 4.6]):
        p.box(x - 0.04, x + 0.04, -0.53, 0.53, zc, zc + 0.26, CREAM)
    mprof = [(0.62, zc + 0.26)] + [(y, z) for y, z in arc(0.62, zc + 0.26, 0.14, 6 if d == 0 else 2)[1:-1]][::-1] + [(-0.62, zc + 0.26)]
    p.prism_x(-4.8, 4.8, mprof, WOOD)
    # bow collector on a base frame
    bx = 3.6
    p.box(bx - 0.5, bx + 0.5, -0.55, 0.55, zc + 0.4, zc + 0.48, DARK)
    for y in (-0.4, 0.4):
        p.bar(V((bx + 0.4, y, zc + 0.48)), V((bx - 0.6, y * 0.6, 4.6)), 0.05, 0.05, IRON)
    p.bar(V((bx - 0.6, -0.3, 4.6)), V((bx - 0.6, 0.3, 4.6)), 0.05, 0.05, IRON)
    p.bar(V((bx - 0.6, -0.55, 4.66)), V((bx - 0.6, 0.55, 4.66)), 0.07, 0.04, BRASS)
    if d == 0:
        for y in (-0.4, 0.4):
            p.cyl_y(bx + 0.4, zc + 0.56, 0.1, y - 0.05, y + 0.05, 8, IRON)   # spring drums
        for x in (-5.2, 5.2):       # roof resistor boxes
            p.box(x - 0.35, x + 0.35, -0.9, -0.45, zc - 0.1, zc + 0.08, DARK)
    if d == 0:
        for sgn in (-1, 1):         # rain gutters' downpipes at the corners
            for xs in (-1, 1):
                p.cyl_z(xs * (HL - 0.4), sgn * (HW + 0.03), 0.02, ZF + 0.1, ZE, 6, CREAM)


def bogies(p, d):
    n = 14 if d == 0 else 8
    for xc in (-3.6, 3.6):
        p.box(xc - 1.15, xc + 1.15, -0.95, 0.95, 0.5, 0.62, DARK)           # bolster / frame top
        for sgn in (-1, 1):
            y = sgn * 0.78
            p.box(xc - 1.2, xc + 1.2, y - 0.06, y + 0.06, 0.26, 0.56, IRON)  # side frame
            for dx in (-0.75, 0.75):
                p.cyl_y(xc + dx, 0.34, 0.34, sgn * 0.62 - 0.07, sgn * 0.62 + 0.07, n, DARK)   # wheel
                if d == 0:
                    p.cyl_y(xc + dx, 0.34, 0.12, sgn * 0.62 + sgn * 0.07 - 0.02, sgn * 0.62 + sgn * 0.07 + 0.02, 8, BRASS)  # hub cap
                    for k in range(6):  # spokes
                        a = math.pi * k / 6
                        yy = sgn * 0.62 + sgn * 0.075
                        p.bar(V((xc + dx - 0.28 * math.cos(a), yy, 0.34 - 0.28 * math.sin(a))),
                              V((xc + dx + 0.28 * math.cos(a), yy, 0.34 + 0.28 * math.sin(a))), 0.035, 0.012, IRON)
            if d == 0:
                for dx in (-0.4, 0.4):  # coil springs (stubby cylinders)
                    p.cyl_z(xc + dx, y, 0.08, 0.56, 0.68, 8, IRON)
        if d == 0:
            for dx in (-0.75, 0.75):    # axles
                p.cyl_y(xc + dx, 0.34, 0.06, -0.55, 0.55, 8, IRON)
            p.box(xc - 0.25, xc + 0.25, -0.5, 0.5, 0.3, 0.5, DARK)           # motor


def interior(p):
    # floor, walls below the sills, ceiling with a warm lamp strip, end bulkheads
    p.box(-HL + 0.4, HL - 0.4, -HW + 0.06, HW - 0.06, ZF, ZF + 0.02, WOOD)
    for sgn in (-1, 1):
        p.box(-HL + 0.4, HL - 0.4, sgn * (HW - 0.08) - 0.02, sgn * (HW - 0.08) + 0.02, ZF, ZW, INT)
    p.box(-HL + 0.4, HL - 0.4, -HW + 0.08, HW - 0.08, ZT - 0.02, ZT, INT)
    for x in [-4.8 + 1.2 * i for i in range(9)]:
        p.box(x - 0.25, x + 0.25, -0.12, 0.12, ZT - 0.06, ZT - 0.02, LAMP)       # ceiling lamps
    p.box(-4.9, 4.9, -0.95, -0.9, ZT - 0.1, ZT - 0.06, LAMP)                     # cove strips
    p.box(-4.9, 4.9, 0.9, 0.95, ZT - 0.1, ZT - 0.06, LAMP)
    for sgn in (-1, 1):
        p.box(sgn * (HL - 0.9) - 0.04, sgn * (HL - 0.9) + 0.04, -HW + 0.08, HW - 0.08, ZF, ZW - 0.2, INT)  # cab bulkhead
        p.box(sgn * (HL - 0.6) - 0.2, sgn * (HL - 0.6) + 0.2, -0.3, 0.3, ZF, 1.85, DARK)                   # controller
    # longitudinal benches (seat + back) and grab poles
    for sgn in (-1, 1):
        for (x0, x1) in ((-4.9, -2.75), (-1.45, 1.45), (2.75, 4.9)):
            p.box(x0, x1, sgn * (HW - 0.5), sgn * (HW - 0.1), ZF + 0.42, ZF + 0.5, SEAT)
            p.box(x0, x1, sgn * (HW - 0.18) - 0.05, sgn * (HW - 0.18) + 0.05, ZF + 0.5, ZF + 0.95, SEAT)
            p.box(x0, x1, sgn * (HW - 0.45), sgn * (HW - 0.15), ZF, ZF + 0.42, DARK)
    for x in [-4.2, -2.4, 0.0, 2.4, 4.2]:
        for y in (-0.55, 0.55):
            p.cyl_z(x, y, 0.022, ZF, ZT, 6, BRASS)
    p.cyl_y(0.0, ZT - 0.18, 0.018, -0.6, 0.6, 6, BRASS)
    for y in (-0.55, 0.55):
        p.bar(V((-4.9, y, ZT - 0.15)), V((4.9, y, ZT - 0.15)), 0.025, 0.025, BRASS)
    # seated and standing passengers: low-poly figures (torso, head, legs), dark clothes, lit by the interior
    seated = [(-4.4, -1), (-3.4, -1), (-1.0, -1), (0.4, -1), (3.4, -1), (4.4, -1), (-4.0, 1), (-1.2, 1), (0.9, 1), (3.8, 1)]
    for x, sgn in seated:
        y = sgn * (HW - 0.38)
        p.box(x - 0.2, x + 0.2, y - 0.14, y + 0.14, ZF + 0.5, ZF + 1.05, PPL)
        p.box(x - 0.18, x + 0.18, y - sgn * 0.42 - 0.1, y + 0.02 - 0.0, ZF + 0.42, ZF + 0.55, PPL)
        p.ico((x, y - sgn * 0.02, ZF + 1.2), 0.12, PPL, sub=1)
    for x, y in ((-2.0, 0.15), (1.9, -0.2), (-0.3, 0.3)):
        p.box(x - 0.2, x + 0.2, y - 0.13, y + 0.13, ZF + 0.85, ZF + 1.5, PPL)
        p.box(x - 0.17, x + 0.17, y - 0.1, y + 0.1, ZF, ZF + 0.85, PPL)
        p.ico((x, y, ZF + 1.65), 0.12, PPL, sub=1)


class T(sq.P):
    def cyl_z(self, cx, cy, r, z0, z1, n, mat):
        r0 = [V((cx + r * math.cos(2 * math.pi * k / n), cy + r * math.sin(2 * math.pi * k / n), z0)) for k in range(n)]
        r1 = [V((q.x, q.y, z1)) for q in r0]
        for k in range(n):
            k2 = (k + 1) % n
            self.poly([r0[k], r0[k2], r1[k2], r1[k]], mat, ((r0[k].x + r0[k2].x) / 2 - cx, (r0[k].y + r0[k2].y) / 2 - cy, 0.0), True)
        self.poly(r1, mat, (0, 0, 1))

    def cyl_x(self, x0, cy, cz, r, _unused, length, n, mat):
        """Disc-like cylinder along X from x0 to x0 + length (length may be negative)."""
        x1 = x0 + length
        r0 = [V((x0, cy + r * math.cos(2 * math.pi * k / n), cz + r * math.sin(2 * math.pi * k / n))) for k in range(n)]
        r1 = [V((x1, q.y, q.z)) for q in r0]
        s = 1.0 if length >= 0 else -1.0
        for k in range(n):
            k2 = (k + 1) % n
            self.poly([r0[k], r0[k2], r1[k2], r1[k]], mat, (0.0, (r0[k].y + r0[k2].y) / 2 - cy, (r0[k].z + r0[k2].z) / 2 - cz), True)
        self.poly(r1, mat, (s, 0, 0))


def build(d):
    p = T(d)
    body(p, d)
    bogies(p, d)
    if d == 0:
        interior(p)
    return p


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT, exist_ok=True)
    mats = []
    for name, col in zip(MATS, COLOURS):
        m = bpy.data.materials.new(name)
        m.diffuse_color = col + (1.0,)
        mats.append(m)
    rep = {"generator": "assets_src/world/taksim_tram/build_tram.py", "lods": {}}
    for d in (0, 1):
        part = build(d)
        obj = sq.make_object("taksim_tram_lod%d" % d, part, mats, 0.6)
        if d == 0:  # LOD0 only: chamfer the box edges so the car does not read blocky up close
            bev = obj.modifiers.new("bevel", "BEVEL")
            bev.width = 0.012
            bev.segments = 1
            bev.limit_method = "ANGLE"
            bev.angle_limit = math.radians(40)
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.modifier_apply(modifier="bevel")
        per = {}
        for poly in obj.data.polygons:
            per[MATS[poly.material_index]] = per.get(MATS[poly.material_index], 0) + len(poly.vertices) - 2
        path = os.path.join(OUT, "taksim_tram_lod%d.glb" % d)
        sq.ao.export_glb_ao(path, [obj])
        t = sq.tri_count(obj)
        dims = [round(x, 2) for x in obj.dimensions]
        print("[tram] lod%d tris=%d dims=%s" % (d, t, dims))
        rep["lods"]["lod%d" % d] = {"file": "game/assets/world/istanbul_taksim/tram/taksim_tram_lod%d.glb" % d, "tris": t,
                                    "dims_m": dims, "tris_per_material": per}
        bpy.data.objects.remove(obj)
    with open(os.path.join(OUT, "tram_report.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(rep, fh, indent=1)


if __name__ == "__main__":
    main()
