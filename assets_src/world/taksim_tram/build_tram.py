"""Taksim nostalgic tram (Blender 5.3, deterministic, procedural only, original design: no real livery, number or logo).

Run from the repo root:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python assets_src/world/taksim_tram/build_tram.py

One-car double-ended heritage tram, 13.4 m over the fenders, 2.4 m wide: red lower body, cream window band and roof
rails, wooden clerestory roof, bow collector, two bogies with spoked wheels. LOD0 is hand-built (body0): lofted lower
body with tumblehome and parabolic bow ends, chamfered trim, framed single-pane glass (no glass volumes), framed glazed
door leaves, cabs with controller and brake column and a driver at the -X end, bogies with axle boxes, leaf springs,
brake shoes and flanged wheels, and a lit interior (dark wood ceiling with small lamps, benches, poles, passengers).
LOD1 keeps the simple box body and drops the interior and the small hardware. Lit parts: M_Tram_Lamp (warm interior strip, destination board), M_Tram_Head (headlamp),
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
        "M_Tram_Head", "M_Tram_Tail", "M_Tram_Wood", "M_Tram_Interior", "M_Tram_Seat", "M_Tram_People", "M_Rail", "M_Tram_RedShade"]
COLOURS = [(0.55, 0.05, 0.04), (0.9, 0.84, 0.7), (0.12, 0.12, 0.13), (0.07, 0.07, 0.08), (0.72, 0.54, 0.23),
           (0.08, 0.1, 0.12), (1.0, 0.78, 0.5), (1.0, 0.95, 0.85), (1.0, 0.1, 0.05), (0.4, 0.27, 0.17),
           (0.85, 0.78, 0.62), (0.35, 0.12, 0.08), (0.2, 0.18, 0.17), (0.55, 0.55, 0.56), (0.28, 0.025, 0.02)]
RED, CREAM, DARK, IRON, BRASS, GLASS, LAMP, HEAD, TAIL, WOOD, INT, SEAT, PPL, RAIL, SHADE = range(len(MATS))
sq.GLOW = frozenset({"M_Tram_Lamp", "M_Tram_Head", "M_Tram_Tail"})
V = sq.V

HL = 6.2    # body half length (platform ends)
HW = 1.2    # body half width
ZF = 0.9    # floor
ZW = 1.72   # window sill
ZT = 2.62   # window top
ZE = 2.78   # eaves
BOW_Z = 5.28  # bow collector head: its brass strip (top 5.36) meets taksim_tram.gd's contact wire (5.5 m over the road)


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
        p.bar(V((bx + 0.4, y, zc + 0.48)), V((bx - 0.6, y * 0.6, BOW_Z)), 0.05, 0.05, IRON)
    p.bar(V((bx - 0.6, -0.3, BOW_Z)), V((bx - 0.6, 0.3, BOW_Z)), 0.05, 0.05, IRON)
    p.bar(V((bx - 0.6, -0.55, BOW_Z + 0.06)), V((bx - 0.6, 0.55, BOW_Z + 0.06)), 0.07, 0.04, BRASS)
    if d == 0:
        for y in (-0.4, 0.4):
            p.cyl_y(bx + 0.4, zc + 0.56, 0.1, y - 0.05, y + 0.05, 8, IRON)   # spring drums
        for x in (-5.2, 5.2):       # roof resistor boxes
            p.box(x - 0.35, x + 0.35, -0.9, -0.45, zc - 0.1, zc + 0.08, DARK)
    if d == 0:
        for sgn in (-1, 1):         # rain gutters' downpipes at the corners
            for xs in (-1, 1):
                p.cyl_z(xs * (HL - 0.4), sgn * (HW + 0.03), 0.02, ZF + 0.1, ZE, 6, CREAM)


BOW = 1.0    # LOD0: length of each bow end, where the car narrows from HW to the dash
DASH = 0.8   # LOD0: half width of the flat dash at the very end


def w_at(x):
    """LOD0 plan half width: straight sides, then a parabolic bow to the dash."""
    t = max(0.0, (abs(x) - (HL - BOW)) / BOW)
    return HW - (HW - DASH) * t * t


def outline():
    """LOD0 closed plan loop (x, y), counter-clockwise from above: right side, front dash, left side, rear dash."""
    ts = (0.0, 0.35, 0.6, 0.8, 0.93, 1.0)
    xs = sorted({-(HL - BOW + BOW * t) for t in ts} | {HL - BOW + BOW * t for t in ts})
    return [(x, w_at(x)) for x in xs] + [(x, -w_at(x)) for x in reversed(xs)]


def band(p, loop, z0, z1, mat, off=0.0, skip=None):
    """Vertical faces along a plan loop, pushed `off` out along each edge's normal."""
    n = len(loop)
    for i in range(n):
        (xa, ya), (xb, yb) = loop[i], loop[(i + 1) % n]
        ex, ey = xb - xa, yb - ya
        ln = math.hypot(ex, ey)
        if ln < 1e-6 or (skip and skip(xa, ya, xb, yb)):
            continue
        nx, ny = ey / ln, -ex / ln
        if nx * (xa + xb) + ny * (ya + yb) < 0.0:
            nx, ny = -nx, -ny
        a = V((xa + nx * off, ya + ny * off, z0))
        b = V((xb + nx * off, yb + ny * off, z0))
        p.poly([a, b, V((b.x, b.y, z1)), V((a.x, a.y, z1))], mat, (nx, ny, 0.0))


def rail(p, loop, z0, z1, mat, off=0.0, depth=0.04):
    """Moulding along a plan loop: an oriented bar per edge, off..off+depth out of the skin."""
    n = len(loop)
    for i in range(n):
        (xa, ya), (xb, yb) = loop[i], loop[(i + 1) % n]
        ex, ey = xb - xa, yb - ya
        ln = math.hypot(ex, ey)
        if ln < 1e-6:
            continue
        nx, ny = ey / ln, -ex / ln
        if nx * (xa + xb) + ny * (ya + yb) < 0.0:
            nx, ny = -nx, -ny
        o = off + depth / 2
        ux, uy = ex / ln * 0.01, ey / ln * 0.01  # overlap the corners a touch so mitres do not gap
        p.bar(V((xa - ux + nx * o, ya - uy + ny * o, (z0 + z1) / 2)), V((xb + ux + nx * o, yb + uy + ny * o, (z0 + z1) / 2)),
              depth, z1 - z0, mat)


def body0(p):
    """Hand-built LOD0 shell: lofted lower body with tumblehome and parabolic bow ends, single-pane glass only (no glass
    volumes: two stacked transparent layers plus a lit ceiling read as a solid brown windscreen head-on), framed
    windows, framed door leaves, a cab with a driver at the -X end."""
    loop = outline()
    # underframe, tucked under the shell
    p.box(-HL + 0.5, HL - 0.5, -0.85, 0.85, 0.55, 0.66, DARK)
    # lower body: tumblehome profile lofted along the plan (bottom tucked in, flat side to the waist)
    prof = [(-0.07, 0.64), (-0.025, 0.72), (0.0, 0.84), (0.0, ZW - 0.1)]
    for (k, (dw, z)) in enumerate(prof[:-1]):
        dw2, z2 = prof[k + 1]
        n = len(loop)
        for i in range(n):
            (xa, ya), (xb, yb) = loop[i], loop[(i + 1) % n]
            ex, ey = xb - xa, yb - ya
            ln = math.hypot(ex, ey)
            nx, ny = ey / ln, -ex / ln
            if nx * (xa + xb) + ny * (ya + yb) < 0.0:
                nx, ny = -nx, -ny
            q = [V((xa + nx * dw, ya + ny * dw, z)), V((xb + nx * dw, yb + ny * dw, z)),
                 V((xb + nx * dw2, yb + ny * dw2, z2)), V((xa + nx * dw2, ya + ny * dw2, z2))]
            p.poly(q, RED, (nx, ny, 0.3 if dw < 0 else 0.0))
    p.box(-HL + 0.1, HL - 0.1, -0.78, 0.78, 0.63, 0.65, DARK)                        # belly pan
    rail(p, loop, ZW - 0.1, ZW, CREAM, 0.0, 0.03)                                     # waist rail
    rail(p, loop, ZF + 0.05, ZF + 0.11, CREAM, 0.0, 0.015)                            # bottom beading
    rail(p, loop, 0.64, 0.68, IRON, -0.07, 0.03)                                      # skirt edge
    # panel mouldings on the straight sides: frames with brass rivets
    for sgn in (-1, 1):
        y = sgn * (HW + 0.012)
        for xc, hw in ((-4.5, 0.55), (-3.3, 0.55), (-0.55, 0.45), (0.55, 0.45), (3.3, 0.55), (4.5, 0.55)):
            p.box(xc - hw, xc + hw, y - 0.012, y + 0.012, ZF + 0.22, ZF + 0.26, CREAM)
            p.box(xc - hw, xc + hw, y - 0.012, y + 0.012, ZW - 0.24, ZW - 0.2, CREAM)
            p.box(xc - hw, xc - hw + 0.04, y - 0.012, y + 0.012, ZF + 0.22, ZW - 0.2, CREAM)
            p.box(xc + hw - 0.04, xc + hw, y - 0.012, y + 0.012, ZF + 0.22, ZW - 0.2, CREAM)
            # enamel panel edge: a darker shade line under the top bar and inside the leading stile, so the
            # sheet reads as a sunk enamelled panel, not a flat red face
            ys = sgn * (HW + 0.003)
            p.poly([V((xc - hw + 0.04, ys, ZW - 0.27)), V((xc + hw - 0.04, ys, ZW - 0.27)), V((xc + hw - 0.04, ys, ZW - 0.24)),
                    V((xc - hw + 0.04, ys, ZW - 0.24))], SHADE, (0, sgn, 0))
            p.poly([V((xc - hw + 0.04, ys, ZF + 0.26)), V((xc - hw + 0.07, ys, ZF + 0.26)), V((xc - hw + 0.07, ys, ZW - 0.27)),
                    V((xc - hw + 0.04, ys, ZW - 0.27))], SHADE, (0, sgn, 0))
            for xr in (xc - hw + 0.02, xc + hw - 0.02):
                for zr in (ZF + 0.24, ZW - 0.22):
                    p.box(xr - 0.015, xr + 0.015, y - 0.02 if sgn < 0 else y, y if sgn < 0 else y + 0.02, zr - 0.015, zr + 0.015, BRASS)
    # window band: one glass pane per edge, set 4 cm into the frame; none behind the door leaves
    doors = (-2.1, 2.1)
    straight = lambda xa, ya, xb, yb: abs(ya - yb) < 1e-6 and abs(xb - xa) > 2.0  # noqa: E731
    band(p, loop, ZW, ZT, GLASS, -0.04, straight)
    for sgn in (-1, 1):     # straight sides: panes between the door bays (the leaves carry their own glass)
        y = sgn * (HW - 0.04)
        for x0, x1 in ((-(HL - BOW), -2.65), (-1.55, 1.55), (2.65, HL - BOW)):
            p.poly([V((x0, y, ZW)), V((x1, y, ZW)), V((x1, y, ZT)), V((x0, y, ZT))], GLASS, (0, sgn, 0))
    # eave band and head rail
    band(p, loop, ZT, ZE, CREAM, 0.01)
    rail(p, loop, ZT, ZT + 0.06, CREAM, 0.01, 0.03)
    # window pillars: straight sides every bay, bow pillars at the plan stations, dash mullions
    for sgn in (-1, 1):
        for x in [-4.6 + 1.15 * i for i in range(9)]:
            if any(abs(x - xc) < 0.7 for xc in doors):
                continue
            p.prism("z", ZW, ZT, _oct(x - 0.07, x + 0.07, sgn * HW - 0.05, sgn * HW + 0.025, 0.02), CREAM)
            p.box(x + 0.07, x + 1.08, sgn * HW - 0.015, sgn * HW + 0.02, ZT - 0.2, ZT - 0.16, CREAM)  # top-light transom
        for xs in (-1, 1):
            for x in (xs * (HL - BOW), xs * (HL - 0.4)):
                y = sgn * w_at(x)
                p.bar(V((x, y, ZW)), V((x, y, ZT)), 0.09, 0.09, CREAM)
            x = xs * (HL - 0.02)
            for y in (-DASH + 0.02, -0.27, 0.27, DASH - 0.02):
                p.bar(V((x, y, ZW)), V((x, y, ZT)), 0.07 if abs(y) < 0.5 else 0.1, 0.06, CREAM)
            for z in (ZW + 0.02, ZT - 0.02):                                         # dark rubber gaskets
                p.box(x - 0.015, x + 0.015, -DASH + 0.05, DASH - 0.05, z - 0.012, z + 0.012, DARK)
    # door leaves: framed, glazed over a solid kick panel, folding at the middle stile
    for sgn in (-1, 1):
        y = sgn * (HW + 0.03)
        for xc in doors:
            for x0, x1 in ((xc - 0.55, xc - 0.47), (xc - 0.04, xc + 0.04), (xc + 0.47, xc + 0.55)):
                p.prism("z", ZF - 0.1, ZT, _oct(x0, x1, y - 0.03, y + 0.03, 0.012), CREAM)
            p.box(xc - 0.55, xc + 0.55, y - 0.025, y + 0.025, ZF - 0.1, 1.45, CREAM)
            p.box(xc - 0.55, xc + 0.55, y - 0.03, y + 0.03, ZT - 0.14, ZT, CREAM)
            for x0, x1 in ((xc - 0.47, xc - 0.04), (xc + 0.04, xc + 0.47)):
                p.poly([V((x0, y, 1.45)), V((x1, y, 1.45)), V((x1, y, ZT - 0.14)), V((x0, y, ZT - 0.14))], GLASS, (0, sgn, 0))
                p.box(x0 + 0.06, x1 - 0.06, y - 0.03 if sgn < 0 else y + 0.025, y - 0.025 if sgn < 0 else y + 0.03, 0.95, 1.35, RED)  # panel inset
            p.box(xc - 0.5, xc + 0.5, sgn * (HW + 0.18) - 0.18, sgn * (HW + 0.18) + 0.18, 0.44, 0.5, DARK)  # step
            for dx in (-0.62, 0.62):
                p.cyl_z(xc + dx, sgn * (HW + 0.1), 0.022, 0.95, 2.2, 8, BRASS)
    # ends: destination box, headlamp, markers, buffer beam, fender, wiper
    for sgn in (-1, 1):
        x = sgn * HL
        p.box(x - sgn * 0.05, x + sgn * 0.1, -0.7, 0.7, ZE, ZE + 0.34, DARK)
        p.box(x + sgn * 0.1, x + sgn * 0.11, -0.6, 0.6, ZE + 0.05, ZE + 0.29, LAMP)
        p.cyl_x(x, 0.0, 1.32, 0.17, 0.0, sgn * 0.1, 16, BRASS)
        p.cyl_x(x + sgn * 0.1, 0.0, 1.32, 0.13, 0.0, sgn * 0.012, 16, HEAD)
        for y in (-0.6, 0.6):
            p.cyl_x(x, y, 1.54, 0.07, 0.0, sgn * 0.05, 10, BRASS)
            p.cyl_x(x + sgn * 0.05, y, 1.54, 0.055, 0.0, sgn * 0.01, 10, TAIL)
        lo, hi = (x - sgn * 0.3, x + sgn * 0.22) if sgn > 0 else (x + sgn * 0.22, x - sgn * 0.3)
        p.prism("x", lo, hi, _oct(-1.0, 1.0, 0.5, 0.66, 0.03), DARK)              # buffer beam
        for y in (-0.7, 0.7):
            p.cyl_x(x + sgn * 0.22, y, 0.58, 0.09, 0.0, sgn * 0.12, 10, BRASS)
        # lifeguard tray: a slim dark frame raked back from 10 cm over the rails, hung from the buffer beam on two
        # brackets (the old tall slat rake stood 16-48 cm up and read as a hovering comb)
        xb, xt = x + sgn * 0.44, x + sgn * 0.3
        p.bar(V((xb, -0.92, 0.115)), V((xb, 0.92, 0.115)), 0.03, 0.025, IRON)          # bottom bar, 10 cm up
        p.bar(V((xt, -0.92, 0.3)), V((xt, 0.92, 0.3)), 0.025, 0.025, IRON)            # top bar
        for y in [-0.88 + 0.22 * i for i in range(9)]:
            p.bar(V((xb, y, 0.115)), V((xt, y, 0.3)), 0.014, 0.01, IRON)                # raked slats
        for y in (-0.6, 0.6):
            p.bar(V((xt, y, 0.3)), V((x + sgn * 0.1, y, 0.52)), 0.03, 0.02, IRON)       # brackets
        p.bar(V((x + sgn * 0.05, 0.1, ZT - 0.05)), V((x + sgn * 0.05, -0.45, ZW + 0.15)), 0.015, 0.015, IRON)  # wiper arm
    # roof: shallow arch, clerestory (glass sides only), eave rails, collector
    def arc(half, z0, rise, n):
        return [(-half + 2 * half * i / n, z0 + rise * (1 - ((-half + 2 * half * i / n) / half) ** 2)) for i in range(n + 1)]
    top = arc(1.3, ZE, 0.26, 12)
    rprof = [(1.3, ZE)] + [(y, z) for y, z in top[1:-1]][::-1] + [(-1.3, ZE)]
    p.prism_x(-HL - 0.08, HL + 0.08, rprof, WOOD)
    p.box(-HL - 0.1, HL + 0.1, -1.33, -1.27, ZE - 0.08, ZE + 0.06, CREAM)
    p.box(-HL - 0.1, HL + 0.1, 1.27, 1.33, ZE - 0.08, ZE + 0.06, CREAM)
    zc = ZE + 0.24
    for sgn in (-1, 1):
        p.poly([V((-4.6, sgn * 0.5, zc)), V((4.6, sgn * 0.5, zc)), V((4.6, sgn * 0.5, zc + 0.26)), V((-4.6, sgn * 0.5, zc + 0.26))], GLASS, (0, sgn, 0))
    for x in (-4.6, 4.6):
        p.box(x - 0.04, x + 0.04, -0.53, 0.53, zc - 0.05, zc + 0.26, CREAM)
    for x in [-3.68 + 0.92 * i for i in range(9)]:
        for sgn in (-1, 1):
            p.box(x - 0.035, x + 0.035, sgn * 0.5 - 0.03, sgn * 0.5 + 0.03, zc, zc + 0.26, CREAM)
    p.box(-4.6, 4.6, -0.48, 0.48, zc - 0.05, zc + 0.01, WOOD)
    mprof = [(0.62, zc + 0.26)] + [(y, z) for y, z in arc(0.62, zc + 0.26, 0.14, 6)[1:-1]][::-1] + [(-0.62, zc + 0.26)]
    p.prism_x(-4.8, 4.8, mprof, WOOD)
    bx = 3.6
    p.box(bx - 0.5, bx + 0.5, -0.55, 0.55, zc + 0.4, zc + 0.48, DARK)
    for y in (-0.4, 0.4):
        p.bar(V((bx + 0.4, y, zc + 0.48)), V((bx - 0.6, y * 0.6, BOW_Z)), 0.05, 0.05, IRON)
        p.cyl_y(bx + 0.4, zc + 0.56, 0.1, y - 0.05, y + 0.05, 10, IRON)
    p.bar(V((bx - 0.6, -0.3, BOW_Z)), V((bx - 0.6, 0.3, BOW_Z)), 0.05, 0.05, IRON)
    p.bar(V((bx - 0.6, -0.55, BOW_Z + 0.06)), V((bx - 0.6, 0.55, BOW_Z + 0.06)), 0.07, 0.04, BRASS)
    for x in (-5.2, 5.2):
        p.prism("x", x - 0.35, x + 0.35, _oct(-0.9, -0.45, zc - 0.1, zc + 0.08, 0.03), DARK)
    for sgn in (-1, 1):
        for xs in (-1, 1):
            p.cyl_z(xs * (HL - BOW), sgn * (HW + 0.03), 0.02, ZF + 0.1, ZE, 6, CREAM)


def _oct(u0, u1, v0, v1, c):
    """Chamfered rectangle (u, v), counter-clockwise: the bevel every LOD0 trim piece gets."""
    c = min(c, 0.3 * (u1 - u0), 0.3 * (v1 - v0))
    return [(u0 + c, v0), (u1 - c, v0), (u1, v0 + c), (u1, v1 - c), (u1 - c, v1), (u0 + c, v1), (u0, v1 - c), (u0, v0 + c)]


def bogies(p, d):
    n = 18 if d == 0 else 8
    for xc in (-3.6, 3.6):
        p.box(xc - 1.15, xc + 1.15, -0.95, 0.95, 0.5, 0.62, DARK)           # bolster / frame top
        for sgn in (-1, 1):
            y = sgn * 0.78
            if d == 0:
                # side frame: chamfered bar dipping between the axle boxes, axle boxes, leaf spring stack, brake shoes
                p.prism("x", xc - 1.25, xc + 1.25, _oct(y - 0.06, y + 0.06, 0.44, 0.56, 0.02), IRON)
                p.prism("x", xc - 0.5, xc + 0.5, _oct(y - 0.05, y + 0.05, 0.26, 0.36, 0.02), IRON)
                for k in (-1, 1):
                    p.bar(V((xc + k * 0.5, y, 0.31)), V((xc + k * 0.75, y, 0.5)), 0.1, 0.08, IRON)
                for dx in (-0.75, 0.75):
                    p.prism("z", 0.22, 0.46, _oct(xc + dx - 0.13, xc + dx + 0.13, y - 0.09, y + 0.09, 0.025), DARK)
                    p.cyl_y(xc + dx, 0.34, 0.05, y + sgn * 0.09, y + sgn * 0.11, 8, BRASS)     # axle box lid
                for k, ln in enumerate((0.5, 0.42, 0.33, 0.24)):                            # leaf spring
                    z = 0.6 + 0.022 * k
                    p.bar(V((xc - ln, y, z + 0.03)), V((xc, y, z)), 0.1, 0.018, IRON)
                    p.bar(V((xc, y, z)), V((xc + ln, y, z + 0.03)), 0.1, 0.018, IRON)
                p.box(xc - 0.06, xc + 0.06, y - 0.06, y + 0.06, 0.56, 0.7, DARK)              # spring buckle
                for dx in (-0.75, 0.75):
                    xs = xc + dx - math.copysign(0.37, dx)
                    p.prism("z", 0.18, 0.5, _oct(xs - 0.03, xs + 0.03, sgn * 0.62 - 0.05, sgn * 0.62 + 0.05, 0.01), IRON)
            else:
                p.box(xc - 1.2, xc + 1.2, y - 0.06, y + 0.06, 0.26, 0.56, IRON)
            for dx in (-0.75, 0.75):
                p.cyl_y(xc + dx, 0.34, 0.34, sgn * 0.62 - 0.07, sgn * 0.62 + 0.07, n, DARK)   # tyre and wheel centre
                if d == 0:
                    p.cyl_y(xc + dx, 0.34, 0.375, sgn * 0.55 - 0.02, sgn * 0.55, n, IRON)    # flange on the gauge side
                    p.cyl_y(xc + dx, 0.34, 0.12, sgn * 0.62 + sgn * 0.07 - 0.02, sgn * 0.62 + sgn * 0.07 + 0.02, 10, BRASS)  # hub cap
                    for k in range(6):  # spokes
                        a = math.pi * k / 6
                        yy = sgn * 0.62 + sgn * 0.075
                        p.bar(V((xc + dx - 0.28 * math.cos(a), yy, 0.34 - 0.28 * math.sin(a))),
                              V((xc + dx + 0.28 * math.cos(a), yy, 0.34 + 0.28 * math.sin(a))), 0.035, 0.012, IRON)
        if d == 0:
            for dx in (-0.75, 0.75):    # axles
                p.cyl_y(xc + dx, 0.34, 0.06, -0.55, 0.55, 8, IRON)
            p.cyl_y(xc, 0.36, 0.2, -0.4, 0.4, 12, DARK)                       # motor
            p.box(xc - 0.3, xc + 0.3, -0.12, 0.12, 0.2, 0.5, DARK)


def interior(p):
    """LOD0 saloon and cabs. The lit ceiling is crossed by dark wood ribs and the cab has posts and a header, so a
    head-on view through the windscreen reads as a deep lit room behind glass, not a flat lit plane."""
    xi = HL - 0.9
    p.box(-xi, xi, -HW + 0.06, HW - 0.06, ZF, ZF + 0.02, WOOD)
    for sgn in (-1, 1):
        p.box(-xi, xi, sgn * (HW - 0.08) - 0.02, sgn * (HW - 0.08) + 0.02, ZF, ZW, INT)
    p.box(-HL + 0.1, HL - 0.1, -HW + 0.08, HW - 0.08, ZT - 0.02, ZT, INT)
    for x in [-xi + 0.3 + 0.6 * i for i in range(int(2 * xi / 0.6))]:             # dark wood ceiling ribs: depth cue
        p.box(x - 0.03, x + 0.03, -HW + 0.08, HW - 0.08, ZT - 0.07, ZT - 0.02, WOOD)
    for x in [-4.8 + 1.2 * i for i in range(9)]:
        p.box(x - 0.18, x + 0.18, -0.08, 0.08, ZT - 0.05, ZT - 0.02, LAMP)       # ceiling lamps
    p.box(-4.9, 4.9, -0.95, -0.92, ZT - 0.08, ZT - 0.05, LAMP)                   # cove strips
    p.box(-4.9, 4.9, 0.92, 0.95, ZT - 0.08, ZT - 0.05, LAMP)
    for sgn in (-1, 1):
        x = sgn * xi
        p.box(x - 0.04, x + 0.04, -HW + 0.08, HW - 0.08, ZF, ZW - 0.2, INT)      # cab bulkhead, low
        for y0, y1 in ((-HW + 0.08, -0.45), (0.45, HW - 0.08)):                   # posts and header, open middle
            p.box(x - 0.04, x + 0.04, y0, y1, ZW - 0.2, ZT, DARK)
        p.box(x - 0.04, x + 0.04, -0.45, 0.45, ZT - 0.22, ZT, DARK)
        p.box(min(x, sgn * (HL - 0.1)), max(x, sgn * (HL - 0.1)), -DASH, DASH, ZF, ZF + 0.02, DARK)   # cab floor
        xc = sgn * (HL - 0.35)
        p.box(xc - 0.12, xc + 0.12, -0.5, -0.22, ZF, 1.5, DARK)                  # controller
        p.cyl_z(xc, -0.36, 0.09, 1.5, 1.56, 10, BRASS)                             # controller top
        p.bar(V((xc, -0.36, 1.56)), V((xc - sgn * 0.15, -0.25, 1.6)), 0.03, 0.03, BRASS)  # handle
        p.box(xc - 0.1, xc + 0.1, 0.2, 0.5, ZF, ZF + 0.9, DARK)                  # brake column
        p.cyl_z(xc, 0.35, 0.1, ZF + 0.9, ZF + 0.95, 10, BRASS)
    # driver in the -X cab: stool, seated figure leaning to the controller
    xd = -(HL - 0.6)
    p.box(xd - 0.15, xd + 0.15, -0.12, 0.18, ZF, ZF + 0.55, DARK)
    p.box(xd - 0.17, xd + 0.17, -0.18, 0.22, ZF + 0.55, ZF + 1.15, PPL)
    p.box(xd - 0.42, xd - 0.1, -0.15, 0.2, ZF + 0.42, ZF + 0.58, PPL)            # thighs
    p.bar(V((xd - 0.05, -0.2, ZF + 1.05)), V((-(HL - 0.35), -0.33, 1.6)), 0.08, 0.08, PPL)  # arm to the controller
    p.ico((xd - 0.03, 0.02, ZF + 1.3), 0.12, PPL, sub=1)
    p.box(xd - 0.05, xd + 0.08, -0.1, 0.14, ZF + 1.38, ZF + 1.44, DARK)          # cap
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
    def prism(self, axis, a0, a1, prof, mat):
        """Extrude a convex (u, v) profile along axis x (u=y, v=z), y (u=x, v=z) or z (u=x, v=y)."""
        m = {"x": lambda a, u, v: V((a, u, v)), "y": lambda a, u, v: V((u, a, v)), "z": lambda a, u, v: V((u, v, a))}[axis]
        n = len(prof)
        cu = sum(q[0] for q in prof) / n
        cv = sum(q[1] for q in prof) / n
        for i in range(n):
            (ua, va), (ub, vb) = prof[i], prof[(i + 1) % n]
            self.poly([m(a0, ua, va), m(a1, ua, va), m(a1, ub, vb), m(a0, ub, vb)], mat, m(0.0, (ua + ub) / 2 - cu, (va + vb) / 2 - cv))
        self.poly([m(a0, u, v) for u, v in prof], mat, m(-1.0, 0.0, 0.0))
        self.poly([m(a1, u, v) for u, v in prof], mat, m(1.0, 0.0, 0.0))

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
    if d == 0:
        body0(p)
    else:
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
