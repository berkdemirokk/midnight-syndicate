"""Kagero parts, second pass: real openings cut into the body (mouth, corner intakes, fender gill, bonnet vent) with a
carbon lip, a tunnel and a dark back; modelled lamp units; continuous C light bars; attached splitter, skirts and
diffuser; angular mirror pods; GT wing. Everything is placed by ray casts against the intact SubD body (parts.Surface).
World frame: nose at y = -2.25, tail at +2.06, ground z = 0, +X is the left side (the Blender export keeps it)."""
import math

import bmesh
from mathutils import Vector

import parts as PP
from parts import new_object, rounded_rect, box, ellipsoid
from kagero_parts import (orient_out, offset_poly, point_in_poly, resample, ensure_ccw, sweep, poly_tube,
                          ribbon_on_side)

NOSE_Y, TAIL_Y = -2.25, 2.06

# ------------------------------------------------------------------ shapes (metres, from the design sheet)
# r10: lower and shorter (the sheet's low intake under a body-colour bumper face)
MOUTH = [(-0.42, 0.370), (0.42, 0.370), (0.53, 0.350), (0.61, 0.27), (0.62, 0.14), (-0.62, 0.14), (-0.61, 0.27), (-0.53, 0.350)]
CORNER_VENT = [(0.66, 0.40), (0.73, 0.405), (0.78, 0.37), (0.78, 0.26), (0.73, 0.215), (0.66, 0.235)]
HOUSING = [(0.885, 0.655), (0.78, 0.650), (0.62, 0.618), (0.52, 0.572), (0.55, 0.548), (0.66, 0.552), (0.885, 0.596)]
BROW = [(0.545, 0.510), (0.62, 0.522), (0.72, 0.540), (0.82, 0.562), (0.875, 0.580), (0.893, 0.610), (0.893, 0.640)]
BLADE_X = 0.858
BLADE_Z = (0.30, 0.52)
GILL = [(-0.84, 0.66), (-0.725, 0.685), (-0.595, 0.30), (-0.665, 0.265)]  # (y, z), a leaning parallelogram
VENT_XY = [(-0.24, -1.60), (0.24, -1.60), (0.33, -1.12), (-0.33, -1.12)]
# door shut line: a near-vertical front edge, a straight sill run, a near-vertical rear edge, short top returns
DOOR = [(-0.50, 0.905), (-0.58, 0.900), (-0.555, 0.60), (-0.530, 0.265), (0.575, 0.265), (0.600, 0.55), (0.635, 0.900), (0.565, 0.905)]
# full-width tail light bar, centre to the right end, then the hook down; the left half mirrors it
HOUSING_CUT = [(0.87, 0.650), (0.78, 0.645), (0.63, 0.615), (0.54, 0.575), (0.57, 0.552), (0.66, 0.556), (0.87, 0.600)]
BLADE_CUT = [(-0.013, BLADE_Z[0]), (0.013, BLADE_Z[0]), (0.013, BLADE_Z[1]), (-0.013, BLADE_Z[1])]
TAIL_C = [(0.0, 0.790), (0.30, 0.790), (0.60, 0.790), (0.74, 0.789), (0.785, 0.778), (0.805, 0.750), (0.807, 0.715), (0.790, 0.690), (0.755, 0.680), (0.725, 0.682)]
Y_WALL = 1.895  # y of the diffuser tray back wall (the centre of the tail face is at about 1.985)
TRAY = [(-0.78, 0.138), (0.78, 0.138), (0.805, 0.215), (0.745, 0.312), (0.27, 0.322), (0.18, 0.272), (-0.18, 0.272), (-0.27, 0.322), (-0.745, 0.312), (-0.805, 0.215)]


# ------------------------------------------------------------------ projection helpers
def front_y(surf, x, z, sign):
    """y of the nose (sign -1) / tail (sign +1) surface at (x, z); below the body floor use the first hit above."""
    for dz in (0.0, 0.02, 0.04, 0.07, 0.1, 0.15, 0.2, 0.3):
        loc, _n = surf.front(x, z + dz, sign)
        if loc is not None:
            return loc.y
        for dx in (0.03, -0.03):
            loc, _n = surf.front(x - math.copysign(dx, x) if x else dx, z + dz, sign)
            if loc is not None:
                return loc.y
    return TAIL_Y if sign > 0 else NOSE_Y


def side_x(surf, y, z, side):
    for dz in (0.0, 0.03, 0.06, 0.1):
        loc, _n = surf.side(y, z + dz, side)
        if loc is not None:
            return loc.x
    return side * 0.85


def top_z(surf, x, y):
    loc, _n = surf.hit((x, y, 3.0), (0.0, 0.0, -1.0), 6.0)
    return loc.z if loc is not None else 0.9


class Proj:
    """Maps a 2D loop point to the body surface for one face kind. out = outward axis; depth direction is -out."""

    def __init__(self, surf, kind, side=1.0):
        self.s, self.kind, self.side = surf, kind, side
        self.out = {"front": Vector((0, -1, 0)), "tail": Vector((0, 1, 0)), "side": Vector((side, 0, 0)), "top": Vector((0, 0, 1))}[kind]

    def at(self, p, lift=0.0):
        a, b = p
        if self.kind == "front":
            return Vector((a, front_y(self.s, a, b, -1.0), b)) + self.out * lift
        if self.kind == "tail":
            return Vector((a, front_y(self.s, a, b, 1.0), b)) + self.out * lift
        if self.kind == "side":
            return Vector((side_x(self.s, a, b, self.side), a, b)) + self.out * lift
        return Vector((a, b, top_z(self.s, a, b))) + self.out * lift


def centroid(loop):
    return (sum(p[0] for p in loop) / len(loop), sum(p[1] for p in loop) / len(loop))


def shrink(loop, k):
    cx, cz = centroid(loop)
    return [(cx + (x - cx) * k, cz + (z - cz) * k) for (x, z) in loop]


# ------------------------------------------------------------------ openings cut into the body
def _nearest_on_poly(a, b, poly):
    best = None
    n = len(poly)
    for i in range(n):
        x0, z0 = poly[i]
        x1, z1 = poly[(i + 1) % n]
        dx, dz = x1 - x0, z1 - z0
        t = max(0.0, min(1.0, ((a - x0) * dx + (b - z0) * dz) / (dx * dx + dz * dz + 1e-12)))
        px, pz = x0 + dx * t, z0 + dz * t
        d = (px - a) ** 2 + (pz - b) ** 2
        if best is None or d < best[0]:
            best = (d, px, pz)
    return best[1], best[2], math.sqrt(best[0])


def cut_faces(body, kind, poly, side=1.0, region=None, surf=None):
    """Delete the body faces whose centre lies inside poly (in the plane of kind) and that face the same way, then snap
    the ragged boundary vertices onto the polygon (and back onto the surface) so the opening has a clean edge."""
    poly = resample(poly, 0.02)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    out = {"front": Vector((0, -1, 0)), "tail": Vector((0, 1, 0)), "side": Vector((side, 0, 0)), "top": Vector((0, 0, 1))}[kind]
    gone = []
    for f in bm.faces:
        c = f.calc_center_median()
        if f.normal.dot(out) < 0.35:
            continue
        a, b = {"front": (c.x, c.z), "tail": (c.x, c.z), "side": (c.y, c.z), "top": (c.x, c.y)}[kind]
        if region is not None and not region(c):
            continue
        if point_in_poly(a, b, poly):
            gone.append(f)
    bverts = sorted({v for f in gone for v in f.verts}, key=lambda v: v.index)  # ordered: set order follows memory addresses
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    for v in bverts:
        if not v.is_valid or not v.link_faces:
            continue
        a, b = {"front": (v.co.x, v.co.z), "tail": (v.co.x, v.co.z), "side": (v.co.y, v.co.z), "top": (v.co.x, v.co.y)}[kind]
        na, nb, d = _nearest_on_poly(a, b, poly)
        if d > 0.06:
            continue
        if kind in ("front", "tail"):
            v.co.x, v.co.z = na, nb
            if surf is not None:
                v.co.y = front_y(surf, na, nb, 1.0 if kind == "tail" else -1.0)
        elif kind == "side":
            v.co.y, v.co.z = na, nb
            if surf is not None:
                v.co.x = side_x(surf, na, nb, side)
        else:
            v.co.x, v.co.y = na, nb
            if surf is not None:
                v.co.z = top_z(surf, na, nb)
    bm.to_mesh(body.data)
    bm.free()
    return len(gone)


def opening(bm, pr, poly, depth, lip_out=0.040, lip_in=0.022, back_k=0.92, taper_axis=None):
    """Carbon lip (slot 0) over the ragged cut edge, tunnel (slot 1) and dark back (slot 1). Returns the back ring."""
    base = resample(poly, 0.03)
    O, I = offset_poly(base, lip_out), offset_poly(base, -lip_in)
    ro = [bm.verts.new(pr.at(p, 0.0012)) for p in O]
    ri = [bm.verts.new(pr.at(p, 0.0024)) for p in I]
    ctr = centroid(I)
    rb = []
    for p in I:
        q = (ctr[0] + (p[0] - ctr[0]) * back_k, ctr[1] + (p[1] - ctr[1]) * back_k)
        v = pr.at(p, -depth)
        # the back ring follows the shrink so the tunnel narrows
        v2 = pr.at(q, -depth)
        rb.append(bm.verts.new(v2 if True else v))
    n = len(O)
    faces = []
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((ro[i], ro[j], ri[j], ri[i])); f.material_index = 0; faces.append((f, "lip"))
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((ri[i], ri[j], rb[j], rb[i])); f.material_index = 1; faces.append((f, "tun"))
    f = bm.faces.new(rb); f.material_index = 1; faces.append((f, "back"))
    cen = sum([v.co for v in rb], Vector()) / len(rb)
    tun = []
    for f, role in faces:
        f.normal_update()
        if role == "tun":
            tun.append(f)
        elif f.normal.dot(pr.out) < 0:
            f.normal_flip()

    def inplane(f):
        c = f.calc_center_median() - cen
        return c - pr.out * c.dot(pr.out)
    if tun:  # all tunnel walls wind the same way: judge on the wall farthest from the axis (a hull face, polygon may be concave)
        best = max(tun, key=lambda f: inplane(f).length)
        if best.normal.dot(inplane(best)) > 0:
            for f in tun:
                f.normal_flip()
    return rb


def hex_mesh(bm, pr, poly, cell, height, depth, slot, inset=0.0):
    """Honeycomb: hexagonal ring cells (wall width cell*0.16) raised height above a plane depth under the surface."""
    cx, cz = centroid(poly)
    pi = offset_poly(poly, -inset)
    hx = cell
    dx, dz = hx * 1.5, hx * math.sqrt(3.0)
    r_out, r_in = hx * 0.97, hx * 0.80
    xs = [cx + (i - 40) * dx for i in range(0, 81)]
    zs = [cz + (j - 40) * dz for j in range(0, 81)]
    n = 0
    for i, x in enumerate(xs):
        for j, z in enumerate(zs):
            zz = z + (dz * 0.5 if (i % 2) else 0.0)
            if not point_in_poly(x, zz, pi):
                continue
            ring_o, ring_i = [], []
            for k in range(6):
                a = math.radians(60.0 * k)
                ring_o.append(bm.verts.new(pr.at((x + r_out * math.cos(a), zz + r_out * math.sin(a)), -depth + height)))
                ring_i.append(bm.verts.new(pr.at((x + r_in * math.cos(a), zz + r_in * math.sin(a)), -depth + height * 0.6)))
            for k in range(6):
                k1 = (k + 1) % 6
                f = bm.faces.new((ring_o[k], ring_o[k1], ring_i[k1], ring_i[k])); f.material_index = slot
                f.normal_update()
                if f.normal.dot(pr.out) < 0:
                    f.normal_flip()
            n += 1
    return n


def hex_deep(bm, pr, poly, cell, depth, wall, slot, inset=0.0):
    """Honeycomb with real depth: per cell a thin front face ring (circumradius cell, opening 0.82 cell) set depth under
    the surface and an inner hexagonal tube wall wall long behind it, so the cells shade like a cast grille, not a net."""
    cx, cz = centroid(poly)
    pi = offset_poly(poly, -inset)
    hx = cell
    dx, dz = hx * 1.5, hx * math.sqrt(3.0)
    r_out, r_in = hx * 0.995, hx * 0.82
    n = 0
    for i in range(-40, 41):
        for j in range(-40, 41):
            x = cx + i * dx
            zz = cz + j * dz + (dz * 0.5 if (i % 2) else 0.0)
            if not point_in_poly(x, zz, pi):
                continue
            ring_o, ring_i, ring_b = [], [], []
            for k in range(6):
                a = math.radians(60.0 * k)
                ring_o.append(bm.verts.new(pr.at((x + r_out * math.cos(a), zz + r_out * math.sin(a)), -depth)))
                ring_i.append(bm.verts.new(pr.at((x + r_in * math.cos(a), zz + r_in * math.sin(a)), -depth - 0.004)))
                ring_b.append(bm.verts.new(pr.at((x + r_in * math.cos(a), zz + r_in * math.sin(a)), -depth - wall)))
            for k in range(6):
                k1 = (k + 1) % 6
                f = bm.faces.new((ring_o[k], ring_o[k1], ring_i[k1], ring_i[k])); f.material_index = slot
                f.normal_update()
                if f.normal.dot(pr.out) < 0:
                    f.normal_flip()
                f = bm.faces.new((ring_i[k], ring_i[k1], ring_b[k1], ring_b[k])); f.material_index = slot
                f.normal_update()  # the tube wall faces the cell axis
                c = Vector(((ring_i[k].co + ring_i[k1].co) * 0.5)) - Vector(pr.at((x, zz), -depth - 0.004))
                c -= pr.out * c.dot(pr.out)
                if f.normal.dot(c) > 0:
                    f.normal_flip()
            n += 1
    return n


def _x_span(poly, z):
    """x extent of a closed (x, z) polygon on the horizontal line z (outermost crossings), or None."""
    xs = []
    n = len(poly)
    for i in range(n):
        (x0, z0), (x1, z1) = poly[i], poly[(i + 1) % n]
        if (z0 - z) * (z1 - z) < 0 or (z0 == z and z1 != z):
            xs.append(x0 + (x1 - x0) * (z - z0) / (z1 - z0))
    return (min(xs), max(xs)) if len(xs) >= 2 else None


def louvres(bm, pr, poly, pitch, depth, chord, thick, angle, slot, inset=0.0, step=0.05):
    """Horizontal blades across an opening, front edge high and falling back into the car by angle: from the front and
    above one sees the blade undersides (lit only by the road) and a thin bright front edge, not lit cell walls."""
    pi = offset_poly(poly, -inset)
    zs = [p[1] for p in pi]
    z, n = min(zs) + 0.6 * pitch, 0
    ca, sa = math.cos(angle), math.sin(angle)
    while z < max(zs) - 0.3 * pitch:
        span = _x_span(pi, z)
        z += pitch
        if span is None:
            continue
        x0, x1 = span
        m = max(2, int((x1 - x0) / step) + 1)
        rows = []
        for q in range(m):
            x = x0 + (x1 - x0) * q / (m - 1)
            zz = z - pitch
            ft = pr.at((x, zz + 0.5 * thick), -depth)
            fb = pr.at((x, zz - 0.5 * thick), -depth)
            bt = pr.at((x, zz + 0.5 * thick - chord * sa), -depth - chord * ca)
            bb = pr.at((x, zz - 0.5 * thick - chord * sa), -depth - chord * ca)
            rows.append([bm.verts.new(v) for v in (ft, bt, bb, fb)])
        fs = []
        for q in range(m - 1):
            for k in range(4):
                k1 = (k + 1) % 4
                fs.append(bm.faces.new((rows[q][k], rows[q][k1], rows[q + 1][k1], rows[q + 1][k])))
        fs.append(bm.faces.new(rows[0]))
        fs.append(bm.faces.new(list(reversed(rows[-1]))))
        for f in fs:
            f.material_index = slot
        orient_out(bm, fs, Vector(pr.at((0.5 * (x0 + x1), z - pitch), -depth - 0.5 * chord)))
        n += 1
    return n


def bar(bm, pr, x, w, z0, z1, d0, d1, slot):
    """Upright bar across an opening: width w at x, from z0 to z1, from d0 under the surface back to d1."""
    vs = [bm.verts.new(pr.at((x + sx * 0.5 * w, z), -d)) for d in (d0, d1) for z in (z0, z1) for sx in (-1, 1)]
    fs = [bm.faces.new([vs[i] for i in q]) for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
    for f in fs:
        f.material_index = slot
    orient_out(bm, fs, Vector(pr.at((x, 0.5 * (z0 + z1)), -0.5 * (d0 + d1))))


def tube_path(bm, pr, path, r, lift, slot, k=5, step=0.014, flat=0.0):
    """Half-round bead of radius r on the surface along a polyline of (a, b) loop points."""
    pts = []
    for i in range(len(path) - 1):
        a, b = path[i], path[i + 1]
        m = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / step))
        for q in range(m):
            t = q / m
            pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    pts.append(path[-1])
    rows = []
    for i, p in enumerate(pts):
        pa, pb = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        tx, tz = pb[0] - pa[0], pb[1] - pa[1]
        ln = math.hypot(tx, tz) or 1.0
        nx, nz = -tz / ln, tx / ln
        row = []
        for q in range(k):
            ang = math.pi * q / (k - 1)
            off = r * math.cos(ang)
            hh = lift + r * math.sin(ang) * (1.0 - flat)
            row.append(bm.verts.new(pr.at((p[0] + nx * off, p[1] + nz * off), hh)))
        rows.append(row)
    for i in range(len(rows) - 1):
        for q in range(k - 1):
            f = bm.faces.new((rows[i][q], rows[i + 1][q], rows[i + 1][q + 1], rows[i][q + 1]))
            f.material_index = slot
            f.normal_update()
            if f.normal.dot(pr.out) < 0:
                f.normal_flip()
    return pts


def plate_unit(bm, pr, loop, layers):
    """Flat unit on a face kind: layers (depth_out, inset, slot), loop (a, b); last layer capped."""
    cx, cz = centroid(loop)
    rings = []
    for (d, inset, slot) in layers:
        ring = []
        for (a, b) in loop:
            da, db = a - cx, b - cz
            ln = math.hypot(da, db) or 1.0
            ring.append(bm.verts.new(pr.at((a - da / ln * inset, b - db / ln * inset), d)))
        rings.append((ring, slot))
    for (ra, sa), (rb, _sb) in zip(rings, rings[1:]):
        n = len(ra)
        for i in range(n):
            j = (i + 1) % n
            f = bm.faces.new((ra[i], ra[j], rb[j], rb[i]))
            f.material_index = sa
            f.normal_update()
            wall = abs(f.normal.dot(pr.out)) < 0.5
            if (not wall and f.normal.dot(pr.out) < 0) or (wall and f.normal.dot(f.calc_center_median() - Vector(sum([v.co for v in ra], Vector()) / n)) < 0):
                f.normal_flip()
    ring, slot = rings[-1]
    f = bm.faces.new(ring)
    f.material_index = slot
    f.normal_update()
    if f.normal.dot(pr.out) < 0:
        f.normal_flip()


# ------------------------------------------------------------------ cut every opening (before the body is exported)
def tail_band():
    """Closed outline (x, z) of the recess that holds the tail light bar: the full-width path, half-width 22 mm."""
    half = TAIL_C
    path = [(-x, z) for (x, z) in reversed(half[1:])] + list(half)
    left, right = [], []
    for i, (x, z) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        tx, tz = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(tx, tz) or 1.0
        nx, nz = -tz / ln, tx / ln
        left.append((x + nx * 0.022, z + nz * 0.022))
        right.append((x - nx * 0.022, z - nz * 0.022))
    return left + right[::-1], path


def cut_all(body, surf):
    n = 0
    n += cut_faces(body, "front", MOUTH, region=lambda c: c.y < -1.95, surf=surf)
    for sx in (1.0, -1.0):
        n += cut_faces(body, "front", [(sx * x, z) for (x, z) in CORNER_VENT], region=lambda c: c.y < -1.95, surf=surf)
        n += cut_faces(body, "front", [(sx * x, z) for (x, z) in HOUSING_CUT], region=lambda c: c.y < -1.95, surf=surf)
        n += cut_faces(body, "front", [(sx * BLADE_X + dx, z) for (dx, z) in BLADE_CUT], region=lambda c: c.y < -1.95, surf=surf)
        n += cut_faces(body, "side", GILL, side=sx, surf=surf)
    n += cut_faces(body, "top", VENT_XY, surf=surf)
    n += cut_faces(body, "tail", tail_band()[0], region=lambda c: c.y > 1.9, surf=surf)
    return n


# ------------------------------------------------------------------ nose
def build_nose(surf, mats):
    out = []
    prf = Proj(surf, "front")
    bm = bmesh.new()
    opening(bm, prf, MOUTH, 0.30, 0.016, 0.010)
    for sx in (1.0, -1.0):
        opening(bm, prf, [(sx * x, z) for (x, z) in CORNER_VENT], 0.16, 0.012, 0.008, back_k=0.85)
    # body-colour struts split the mouth into a centre intake and two angled side intakes (the sheet's front). Only the
    # face is paint, and they end ahead of the louvres: the blades cut lit paint flanks into two pale saw-tooth combs
    bm_p = bmesh.new()
    for sx in (1.0, -1.0):
        bar(bm_p, prf, sx * 0.45, 0.060, 0.13, 0.385, 0.0, 0.055, 0)
    bm_p.normal_update()
    for f in bm_p.faces:
        f.material_index = 0 if f.normal.y < -0.5 else 1
    out.append(new_object("MouthStruts", bm_p, [mats["M_Paint"], mats["M_Trim"]], smooth=False))
    out.append(new_object("Mouth", bm, [mats["M_Trim"], mats["M_Trim"]]))
    bm = bmesh.new()
    # r10: angled louvres (the r9 deep honeycomb, hex_deep, read as a lit checkerboard under the studio lights)
    n = louvres(bm, prf, MOUTH, 0.032, 0.060, 0.050, 0.005, math.radians(38.0), 0, inset=0.012)
    for sx in (1.0, -1.0):
        louvres(bm, prf, [(sx * x, z) for (x, z) in CORNER_VENT], 0.030, 0.045, 0.040, 0.005, math.radians(38.0), 0, inset=0.008)
    out.append(new_object("Mesh", bm, [mats["Grille"]], smooth=False))
    print("louvres", n)
    # lamp units sunk into housings cut in the nose: dark cavity, two projector cups, LED brow with the J hook inside
    # the recess, the vertical LED blade lying in its own cut channel
    bm = bmesh.new()
    bm_l = bmesh.new()
    bm_o = bmesh.new()
    D = 0.030
    for sx in (1.0, -1.0):
        loop = [(sx * x, z) for (x, z) in HOUSING_CUT]
        opening(bm_o, prf, loop, D, 0.010, 0.006, back_k=1.0)
        for px, pz, w_ in ((0.72, 0.600, 0.080), (0.62, 0.580, 0.056)):
            cup = rounded_rect(sx * px, pz, w_, 0.030, 0.010, n=3)
            plate_unit(bm, prf, cup, [(-D + 0.002, 0.0, 0), (-D + 0.007, 0.0, 1), (-D + 0.0085, 0.004, 2)])
        tube_path(bm_l, prf, [(sx * x, z) for (x, z) in BROW], 0.012, -0.013, 0, k=5)
        tube_path(bm_l, prf, [(sx * BLADE_X, BLADE_Z[0] + 0.004), (sx * BLADE_X, BLADE_Z[1] - 0.004)], 0.012, -0.012, 0, k=5)
        opening(bm_o, prf, [(sx * BLADE_X + dx, z) for (dx, z) in BLADE_CUT], 0.022, 0.006, 0.003, back_k=1.0)
        # fang: a carbon blade from the corner intake down to the splitter
        plate_unit(bm, prf, [(sx * 0.690, 0.222), (sx * 0.800, 0.222), (sx * 0.735, 0.155)] if sx > 0 else
                   [(sx * 0.800, 0.222), (sx * 0.690, 0.222), (sx * 0.735, 0.155)][::1], [(0.0, 0.0, 0), (0.016, 0.0, 0)])
    out.append(new_object("Lamp_Front", bm, [mats["M_Trim"], mats["M_Lens"], mats["M_LightFront"]]))
    out.append(new_object("LampCavity", bm_o, [mats["M_Trim"], mats["M_Trim"]]))
    out.append(new_object("Blades", bm_l, [mats["M_LightFront"]]))
    out.append(new_object("Splitter", build_splitter(surf), [mats["M_Trim"]], smooth=False))
    return out


def build_splitter(surf):
    """A thin carbon lip (15 mm) 40 mm ahead of the bumper face. It follows the lower bumper edge: it climbs with the body
    at the corners and fades out along the sides (a flat slab hung 5 to 15 cm below the corners)."""
    half = [(0.0, -2.245, 0.045), (0.30, -2.244, 0.045), (0.50, -2.242, 0.045), (0.60, -2.236, 0.044), (0.67, -2.222, 0.043),
            (0.72, -2.196, 0.041), (0.755, -2.155, 0.038), (0.772, -2.100, 0.034), (0.778, -2.040, 0.028), (0.780, -1.970, 0.018)]
    path = [(-x, y, p) for (x, y, p) in reversed(half[1:])] + half
    bm = bmesh.new()
    rows = []
    for i, (x, y, p) in enumerate(path):
        xa, ya, _p = path[max(i - 1, 0)]
        xb, yb, _p = path[min(i + 1, len(path) - 1)]
        ln = math.hypot(xb - xa, yb - ya)
        dx, dy = (yb - ya) / ln, -(xb - xa) / ln  # outward in plan: the path runs from the right corner to the left one
        z = surf.hit((x, y, -0.5), (0.0, 0.0, 1.0), 2.0)[0].z + 0.004
        ring = [(x + dx * p, y + dy * p, z), (x - dx * 0.12, y - dy * 0.12, z)]
        rows.append([bm.verts.new(c) for c in ring + [(a, b, c - 0.015) for (a, b, c) in reversed(ring)]])
    for ra, rb in zip(rows, rows[1:]):
        for k in range(4):
            bm.faces.new((ra[k], ra[(k + 1) % 4], rb[(k + 1) % 4], rb[k]))
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ flank, bonnet
def slab_side(bm, poly_yz, x0, x1, slot):
    """Prism: polygon in (y, z) extruded from x0 to x1."""
    a = [bm.verts.new((x0, y, z)) for (y, z) in poly_yz]
    b = [bm.verts.new((x1, y, z)) for (y, z) in poly_yz]
    n = len(a)
    fs = []
    for i in range(n):
        j = (i + 1) % n
        fs.append(bm.faces.new((a[i], a[j], b[j], b[i])))
    fs.append(bm.faces.new(a))
    fs.append(bm.faces.new(list(reversed(b))))
    c = Vector(((x0 + x1) * 0.5, sum(p[0] for p in poly_yz) / n, sum(p[1] for p in poly_yz) / n))
    for f in fs:
        f.material_index = slot
    orient_out(bm, fs, c)


def build_sides(surf, P, mats):
    out = []
    bm = bmesh.new()
    for sx in (1.0, -1.0):
        prs = Proj(surf, "side", sx)
        rb = opening(bm, prs, GILL, 0.07, 0.014, 0.010, back_k=0.9)
        # slats: three slim carbon blades across the pocket, set back
        for k in (0.22, 0.5, 0.78):
            a = (GILL[0][0] + (GILL[3][0] - GILL[0][0]) * k, GILL[0][1] + (GILL[3][1] - GILL[0][1]) * k)
            b = (GILL[1][0] + (GILL[2][0] - GILL[1][0]) * k, GILL[1][1] + (GILL[2][1] - GILL[1][1]) * k)
            tube_path(bm, prs, [a, b], 0.006, -0.040, 0, k=4)
    out.append(new_object("Gill", bm, [mats["M_Trim"], mats["M_Trim"]]))
    bm = bmesh.new()
    bm_h = bmesh.new()
    for sx in (1.0, -1.0):
        ribbon_on_side(bm, surf, [tuple(q) for q in P.p.get("door", DOOR)], sx, 0.0055, 0.0015, 0)
        # recessed handle pocket (dark) with a slim carbon bar standing in it
        ribbon_on_side(bm, surf, [(0.33, 0.800), (0.53, 0.800)], sx, 0.040, 0.0012, 0)
        prs = Proj(surf, "side", sx)
        tube_path(bm_h, prs, [(0.35, 0.802), (0.51, 0.802)], 0.0085, 0.001, 0, k=5, step=0.02)
    out.append(new_object("Gaps", bm, [mats["M_Trim"]], smooth=False))
    out.append(new_object("Handles", bm_h, [mats["M_Carbon"]]))
    bm = bmesh.new()  # satin sill: a 6 cm rocker insert 3 cm proud, rising at both ends (no sharp white blade edge)
    prof = [(-1.00, 0.200), (-0.84, 0.150), (-0.66, 0.112), (0.56, 0.112), (0.78, 0.150), (0.98, 0.195), (0.98, 0.255),
            (0.78, 0.210), (0.56, 0.172), (-0.66, 0.172), (-0.84, 0.210), (-1.00, 0.262)]
    sk = P.p.get("skirt", {"x": [0.770, 0.832], "prof": prof})  # kagero.json may give a slimmer blade
    for sx in (1.0, -1.0):
        slab_side(bm, [tuple(q) for q in sk["prof"]], sk["x"][0] * sx, sk["x"][1] * sx, 0)
    out.append(new_object("Skirt", bm, [mats["M_Trim"]], smooth=False))
    return out


def build_bonnet(surf, mats):
    bm = bmesh.new()
    pr = Proj(surf, "top")
    rb = opening(bm, pr, VENT_XY, 0.045, 0.016, 0.012, back_k=0.94)
    for k in range(7):  # angled louvre blades inside the recess
        y = -1.57 + k * 0.066
        hw = 0.215 + 0.088 * (k / 6.0)
        z = top_z(surf, 0.0, y) - 0.040
        box(bm, (0.0, y, z + 0.012), (2 * hw, 0.020, 0.012), 0, rot_x=math.radians(-26))
    return new_object("Vent", bm, [mats["M_Trim"], mats["M_Trim"]], smooth=False)


# ------------------------------------------------------------------ tail
def build_tail(surf, mats):
    out = []
    prt = Proj(surf, "tail")
    # light bar: one unbroken red LED line across the full width with a hook down at each end, inside a recess cut into
    # the tail face (dark cavity), plus a thin carbon strip under it
    band, path = tail_band()
    bm = bmesh.new()
    bm_o = bmesh.new()
    opening(bm_o, prt, band, 0.020, 0.010, 0.006, back_k=1.0)
    tube_path(bm, prt, path, 0.015, -0.007, 0, k=6, step=0.012, flat=0.4)
    out.append(new_object("Lamp_Rear", bm, [mats["M_LightRear"]]))
    out.append(new_object("TailCavity", bm_o, [mats["M_Trim"], mats["M_Trim"]]))
    bm = bmesh.new()  # full-width black tail bar under the light line (the sheet's dark band joining the lamps)
    plate_unit(bm, prt, resample([(-0.70, 0.765), (0.70, 0.765), (0.70, 0.705), (-0.70, 0.705)], 0.03),
               [(0.0, 0.0, 0), (0.005, 0.0, 0), (0.005, 0.004, 0)])
    out.append(new_object("TailBar", bm, [mats["M_Trim"]]))
    # plate in a dark recess
    bm = bmesh.new()
    pw, ph, pz = 0.52, 0.11, 0.50
    loop = rounded_rect(0.0, pz, pw, ph, 0.006, n=2)
    plate_unit(bm, prt, loop, [(0.0, -0.012, 1), (0.003, -0.012, 1), (0.003, 0.0, 1), (0.004, 0.0, 0)])
    plate = new_object("Plate", bm, [mats["M_Plate"], mats["M_Trim"]])
    me = plate.data
    uvl = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            uvl.data[li].uv = ((co.x + 0.5 * pw) / pw, (co.z - (pz - 0.5 * ph)) / ph) if p.material_index == 0 else (0.0, 0.0)
    out.append(plate)
    # diffuser: a dark tray under the bumper, its back wall set 9 cm in, a thin carbon ramp floor rising to the rear,
    # strakes 8 mm thick, the exhaust set into the wall
    bm = bmesh.new()
    d = resample(TRAY, 0.04)
    ring0 = [bm.verts.new((x, Y_WALL - 0.30, z)) for (x, z) in d]
    ring1 = [bm.verts.new((x, Y_WALL, z)) for (x, z) in d]
    n = len(d)
    fs = []
    for i in range(n):
        j = (i + 1) % n
        fs.append(bm.faces.new((ring0[i], ring0[j], ring1[j], ring1[i])))
    fs.append(bm.faces.new(ring1))
    fs.append(bm.faces.new(list(reversed(ring0))))
    orient_out(bm, fs, Vector((0.0, Y_WALL - 0.15, 0.22)))
    for f in fs:
        f.material_index = 0
    for fx in (-0.60, -0.42, -0.22, 0.22, 0.42, 0.60):  # tapered strakes: tall at the wall, shorter and thinner to the tail
        slab_side(bm, [(Y_WALL, 0.145), (Y_WALL + 0.060, 0.175), (Y_WALL + 0.060, 0.300), (Y_WALL, 0.318)], fx - 0.004, fx + 0.004, 1)
    out.append(new_object("Diffuser", bm, [mats["M_Trim"], mats["M_Trim"]], smooth=False))
    bm = bmesh.new()  # ramp floor: a thin carbon plate rising toward the rear
    ramp = [(-0.745, 0.0), (0.745, 0.0)]
    r0 = [bm.verts.new((x, Y_WALL - 0.45, 0.112)) for x in (-0.700, 0.700)]
    r1 = [bm.verts.new((x, Y_WALL + 0.055, 0.148)) for x in (-0.745, 0.745)]
    t0 = [bm.verts.new((x, Y_WALL - 0.45, 0.120)) for x in (-0.700, 0.700)]
    t1 = [bm.verts.new((x, Y_WALL + 0.055, 0.156)) for x in (-0.745, 0.745)]
    fcs = [bm.faces.new((r0[0], r0[1], r1[1], r1[0])), bm.faces.new((t0[0], t1[0], t1[1], t0[1])),
           bm.faces.new((r1[0], r1[1], t1[1], t1[0])), bm.faces.new((r0[1], r0[0], t0[0], t0[1])),
           bm.faces.new((r0[0], r1[0], t1[0], t0[0])), bm.faces.new((r0[1], t0[1], t1[1], r1[1]))]
    orient_out(bm, fcs, Vector((0.0, Y_WALL - 0.2, 0.134)))
    for f in fcs:
        f.material_index = 0
    out.append(new_object("DiffRamp", bm, [mats["M_Trim"]], smooth=False))
    # rectangular exhaust set into the tray wall
    bm = bmesh.new()
    ex = [(-0.150, 0.262), (0.150, 0.262), (0.115, 0.178), (-0.115, 0.178)]
    exl = resample(ex, 0.03)
    inner = offset_poly(exl, -0.013)
    # a pipe, not a frame: 75 mm of it stand clear of the wall, metal goes 20 mm into the mouth, then a dark bore
    spec = [(exl, 0.002, 0), (exl, 0.075, 0), (inner, 0.075, 0), (inner, 0.055, 1), (inner, 0.004, 1)]
    rings = []
    for (lp, dd, slot) in spec:
        rings.append(([bm.verts.new((x, Y_WALL + dd, z)) for (x, z) in lp], slot))
    fcs = []
    for (ra, sa), (rb, _s) in zip(rings, rings[1:]):
        m = len(ra)
        for i in range(m):
            j = (i + 1) % m
            f = bm.faces.new((ra[i], ra[j], rb[j], rb[i])); f.material_index = sa; fcs.append(f)
    f = bm.faces.new(rings[-1][0]); f.material_index = 1; fcs.append(f)
    cc = Vector((0.0, Y_WALL + 0.03, 0.220))
    for idx, f in enumerate(fcs):
        f.normal_update()
        cen = f.calc_center_median()
        role_in = idx >= 2 * len(exl)
        d_ = f.normal.dot(cen - cc)
        if (d_ < 0) == (not role_in):
            f.normal_flip()
    out.append(new_object("Exhaust", bm, [mats["M_Exhaust"], mats["M_Trim"]]))
    return out


# ------------------------------------------------------------------ wing, mirrors
def build_wing(surf, mats):
    bm = bmesh.new()
    ys = 1.58
    prof = [(0.00, 0.000), (0.03, 0.020), (0.10, 0.034), (0.22, 0.042), (0.36, 0.049), (0.50, 0.052), (0.50, 0.038),
            (0.34, 0.021), (0.20, 0.008), (0.08, -0.004), (0.02, -0.008)]
    prof = [(ys + a, 1.23 + b + (a / 0.50) * 0.085) for (a, b) in prof]  # incidence about 9 deg, trailing edge up
    rings = []
    for xs in (-0.84, 0.84):
        rings.append([bm.verts.new((xs, y, z)) for (y, z) in prof])
    n = len(prof)
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append(bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i])))
    faces.append(bm.faces.new(rings[0]))
    faces.append(bm.faces.new(list(reversed(rings[1]))))
    for f in faces:
        f.material_index = 0
    orient_out(bm, faces, Vector((0.0, ys + 0.25, 1.22)))
    for sx in (1.0, -1.0):  # end plates
        pp = [(1.60, 1.190), (2.08, 1.280), (2.09, 1.395), (1.62, 1.300)]
        a = [bm.verts.new((sx * 0.84, y, z)) for (y, z) in pp]
        b = [bm.verts.new((sx * 0.8475, y, z)) for (y, z) in pp]
        fs = []
        for i in range(4):
            j = (i + 1) % 4
            fs.append(bm.faces.new((a[i], a[j], b[j], b[i])))
        fs.append(bm.faces.new(a))
        fs.append(bm.faces.new(list(reversed(b))))
        for f in fs:
            f.material_index = 0
        orient_out(bm, fs, Vector((sx * 0.846, 1.85, 1.25)))
    for sx in (1.0, -1.0):  # swan-neck pylons rooted in the deck
        x = sx * 0.40
        zf = top_z(surf, x, 1.86) - 0.02
        path = [(x, 1.90, zf), (x, 1.88, zf + 0.10), (x, 1.84, zf + 0.23), (x, 1.78, zf + 0.31), (x, 1.70, 1.275), (x, 1.66, 1.260)]
        sweep(bm, path, 0.032, 0.016, 0)
    return new_object("WingGT", bm, [mats["M_Trim"]], smooth=True)


def pod(bm, c, side, slot_shell, slot_glass):
    """Mirror pod: a flattened rounded shell (ellipsoid, 16 x 10) swept back, a dark glass disc on the aft face."""
    cc = Vector((c[0], c[1], c[2] - 0.002))
    n0 = len(bm.faces)
    ellipsoid(bm, cc, (0.050, 0.104, 0.040), slot_shell, u=14, v=9)
    for f in list(bm.faces)[n0:]:
        f.material_index = slot_shell
    for v in sorted({v for f in list(bm.faces)[n0:] for v in f.verts}, key=lambda v: v.index):  # pull the outboard end into a taper
        k = (v.co.x - c[0]) * side
        if k > 0:
            v.co.y += k * 0.55
            v.co.z -= k * 0.10


def build_mirrors(surf, mats):
    bm = bmesh.new()
    for sx in (1.0, -1.0):
        base = Vector((side_x(surf, -0.20, 0.90, sx) - sx * 0.01, -0.20, 0.915))
        c = Vector((sx * 0.935, -0.27, 0.985))
        pod(bm, c, sx, 0, 1)
        # stalk: a flat angular strut from the door corner to the pod
        path = [(base.x, base.y, base.z), (base.x + sx * 0.06, base.y - 0.03, base.z + 0.035), (c.x - sx * 0.03, c.y, c.z - 0.020)]
        sweep(bm, path, 0.026, 0.020, 0)
    return new_object("Mirrors", bm, [mats["M_Trim"], mats["M_Chrome"]], smooth=True)


# ------------------------------------------------------------------ interior
def bevel_all(bm, off=0.012, seg=2):
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=off, segments=seg, affect="EDGES")


def build_interior(P, mats):
    """Dark cabin seen through the glass: tub, dash with binnacle, bucket seats with bolsters, centre console, wheel."""
    c = P.p["interior"]
    y0, y1 = c["y"]
    zf = c["floor_z"]
    bm = bmesh.new()
    box(bm, (0.0, 0.5 * (y0 + y1), zf), (1.34, y1 - y0, 0.02), 0)
    box(bm, (0.0, y0 + 0.10, zf + 0.46), (1.40, 0.26, 0.17), 0)  # dash
    box(bm, (-0.34, y0 + 0.12, zf + 0.58), (0.42, 0.14, 0.14), 0)  # binnacle
    box(bm, (0.0, 0.5 * (y0 + y1) + 0.05, zf + 0.12), (0.20, 0.92, 0.22), 0)  # console
    for sx in (-0.34, 0.34):
        sy = y0 + c["seat_y"]
        box(bm, (sx, sy, zf + 0.12), (0.46, 0.52, 0.12), 0)
        box(bm, (sx - 0.21, sy, zf + 0.20), (0.07, 0.50, 0.14), 0)  # side bolsters
        box(bm, (sx + 0.21, sy, zf + 0.20), (0.07, 0.50, 0.14), 0)
        box(bm, (sx, sy + 0.30, zf + 0.42), (0.46, 0.10, 0.62), 0, rot_x=math.radians(-14))
        box(bm, (sx - 0.20, sy + 0.27, zf + 0.46), (0.07, 0.16, 0.50), 0, rot_x=math.radians(-14))
        box(bm, (sx + 0.20, sy + 0.27, zf + 0.46), (0.07, 0.16, 0.50), 0, rot_x=math.radians(-14))
        box(bm, (sx, sy + 0.36, zf + 0.80), (0.24, 0.08, 0.14), 0, rot_x=math.radians(-14))
    wx, wy, wz = 0.34, y0 + 0.30, zf + 0.55  # steering wheel, left
    n = 24
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        p0 = Vector((wx + 0.17 * math.cos(a0), wy, wz + 0.17 * math.sin(a0)))
        p1 = Vector((wx + 0.17 * math.cos(a1), wy, wz + 0.17 * math.sin(a1)))
        box(bm, (p0 + p1) * 0.5, (abs(p1.x - p0.x) + 0.025, 0.03, abs(p1.z - p0.z) + 0.025), 0)
    for sx in (-1.0, 1.0):  # door cards, roll hoop behind the seats, harness bars, dash screen
        box(bm, (sx * 0.62, 0.5 * (y0 + y1) + 0.05, zf + 0.34), (0.06, 1.0, 0.40), 0)
    hy = y0 + c["seat_y"] + 0.62
    box(bm, (0.0, y0 + 0.14, zf + 0.60), (0.30, 0.04, 0.14), 0)
    for k_ in range(5):
        box(bm, (-0.45 + k_ * 0.11 + 0.45, y0 + 0.02, zf + 0.50), (0.07, 0.03, 0.025), 0)
    bevel_all(bm, 0.010, 1)
    return new_object("Interior", bm, [mats["M_Interior"]], smooth=True)


# ------------------------------------------------------------------ greenhouse: black DLO frame, tinted side panes
def build_dlo(glass, mats, width=0.026, lift=0.0016):
    """A black frame (M_Trim) around every glass pane, drawn on the paint along the pane boundary: thicker A-pillar,
    roof rail, C-pillar and belt line (the design sheet's dark-tinted glass in a DLO frame). Also an inner dark liner
    behind the side panes so the cabin reads as tinted glass and not an open targa."""
    gm = glass.data
    bm = bmesh.new()
    bm.from_mesh(gm)
    bm.verts.ensure_lookup_table()
    bm.normal_update()
    outv = {}
    for e in bm.edges:
        if len(e.link_faces) != 1:
            continue
        f = e.link_faces[0]
        t = (e.verts[1].co - e.verts[0].co).normalized()
        n = f.normal
        o = t.cross(n).normalized()
        if o.dot(e.verts[0].co.lerp(e.verts[1].co, 0.5) - f.calc_center_median()) < 0:
            o = -o
        for v in e.verts:
            outv.setdefault(v.index, []).append(o)
    fb = bmesh.new()
    nv = {}
    for vi, os_ in outv.items():
        v = bm.verts[vi]
        o = sum(os_, Vector())
        o = o.normalized() if o.length > 1e-6 else os_[0]
        k = min(1.0 / max(o.dot(os_[0]) if o.length > 0 else 1.0, 0.5), 1.6) if len(os_) > 1 else 1.0
        # the vertex normal of the paint beside the glass: the glass vertex normal
        nrm = v.normal
        a = fb.verts.new(v.co + nrm * lift)
        b = fb.verts.new(v.co + o * width * k + nrm * lift)
        nv[vi] = (a, b)
    for e in bm.edges:
        if len(e.link_faces) != 1:
            continue
        v0, v1 = e.verts
        a0, b0 = nv[v0.index]
        a1, b1 = nv[v1.index]
        try:
            f = fb.faces.new((a0, a1, b1, b0))
        except ValueError:
            continue
        f.normal_update()
        ref = e.link_faces[0].normal
        if f.normal.dot(ref) < 0:
            f.normal_flip()
    bm.free()
    frame = new_object("DLO", fb, [mats["M_Trim"]], smooth=False)
    # liner: the side-facing panes copied 45 mm inboard, dark interior material
    gm = glass.data
    bm = bmesh.new()
    bm.from_mesh(gm)
    lb = bmesh.new()
    vm = {}
    bm.normal_update()
    side, seen = set(), set()  # whole panes: a per-face test left a stair-stepped liner edge where the pane turns
    for f0 in bm.faces:
        if f0 in seen:
            continue
        pane, todo = [], [f0]
        seen.add(f0)
        while todo:
            f = todo.pop()
            pane.append(f)
            for e in f.edges:
                for g in e.link_faces:
                    if g not in seen:
                        seen.add(g)
                        todo.append(g)
        area = sum(f.calc_area() for f in pane)
        if sum(abs(f.normal.x) * f.calc_area() for f in pane) >= 0.50 * area:
            side.update(pane)
    for f in bm.faces:
        c = f.calc_center_median()
        if abs(c.x) < 0.30 or f not in side:
            continue
        sx = 1.0 if c.x > 0 else -1.0
        vs = []
        for v in f.verts:
            if v not in vm:
                vm[v] = lb.verts.new(v.co + Vector((-sx * 0.045, 0.0, -0.005)))
            vs.append(vm[v])
        nf = lb.faces.new(vs)
        nf.normal_update()
        if nf.normal.x * sx > 0:  # the liner faces the cabin: normal inward
            nf.normal_flip()
    bm.free()
    liner = new_object("GlassLiner", lb, [mats["M_Interior"]], smooth=False)
    return [frame, liner]
