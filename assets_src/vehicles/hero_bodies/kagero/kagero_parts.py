"""Kagero (noctra_sable) own parts: nose (mouth, lamps, L blades, splitter), flank (gill, door cut, skirt), bonnet vent,
tail (C light bars, plate, diffuser, rectangular exhaust), GT wing on swan-neck pylons. Everything is placed by ray casts
against the intact SubD body (parts.Surface); the mouth is a real opening (faces deleted, tunnel behind) under a carbon lip.
Dark parts are M_Trim / M_Carbon; the wing is joined into the carbon surface (no node named wing)."""
import math

import bmesh
import bpy
from mathutils import Vector

import parts as PP
from parts import new_object, rounded_rect, box, fascia_unit, Surface


# ------------------------------------------------------------------ generic helpers
def orient_out(bm, faces, centre):
    for f in faces:
        f.normal_update()
        if f.normal.dot(f.calc_center_median() - centre) < 0.0:
            f.normal_flip()


def offset_loop(loop, d):
    """Loop grown (d > 0) or shrunk (d < 0) radially about its centroid."""
    cx = sum(p[0] for p in loop) / len(loop)
    cz = sum(p[1] for p in loop) / len(loop)
    out = []
    for (x, z) in loop:
        dx, dz = x - cx, z - cz
        ln = math.hypot(dx, dz) or 1.0
        out.append((x + dx / ln * d, z + dz / ln * d))
    return out


def offset_poly(loop, d):
    """Closed polygon offset by d (d > 0 grows) with mitred corners; loop may be either winding."""
    a = sum(loop[i][0] * loop[(i + 1) % len(loop)][1] - loop[(i + 1) % len(loop)][0] * loop[i][1] for i in range(len(loop)))
    sgn = 1.0 if a > 0 else -1.0
    n = len(loop)
    out = []
    for i in range(n):
        p0, p1, p2 = loop[i - 1], loop[i], loop[(i + 1) % n]
        def nrm(a_, b_):
            dx, dz = b_[0] - a_[0], b_[1] - a_[1]
            ln = math.hypot(dx, dz) or 1.0
            return (dz / ln * sgn, -dx / ln * sgn)
        n1, n2 = nrm(p0, p1), nrm(p1, p2)
        dot = n1[0] * n2[0] + n1[1] * n2[1]
        k = d / max(1.0 + dot, 0.35)
        out.append((p1[0] + (n1[0] + n2[0]) * k, p1[1] + (n1[1] + n2[1]) * k))
    return out


def point_in_poly(x, z, poly):
    inside = False
    n = len(poly)
    j = n - 1
    for i in range(n):
        xi, zi = poly[i]
        xj, zj = poly[j]
        if (zi > z) != (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi + 1e-12) + xi:
            inside = not inside
        j = i
    return inside


def resample(loop, step):
    """Closed polygon with edges split to at most step metres (so ray casts follow the surface)."""
    out = []
    n = len(loop)
    for i in range(n):
        a, b = loop[i], loop[(i + 1) % n]
        m = max(1, int(math.ceil(math.hypot(b[0] - a[0], b[1] - a[1]) / step)))
        for k in range(m):
            t = k / m
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def ensure_ccw(loop):
    a = sum(loop[i][0] * loop[(i + 1) % len(loop)][1] - loop[(i + 1) % len(loop)][0] * loop[i][1] for i in range(len(loop)))
    return list(loop) if a > 0 else list(reversed(loop))


def front_loop_unit(bm, surf, loop, sign, layers, step=0.03):
    return fascia_unit(bm, surf, resample(ensure_ccw(loop), step), sign, layers, None)


def side_unit(bm, surf, loop, side, layers, step=0.03):
    """Flat-faced part on a flank: loop is (y, z); each (depth_out, inset, slot) layer is pushed depth_out metres out of
    the body along +-X. The last layer is the cap."""
    loop = resample(loop, step)
    cy = sum(p[0] for p in loop) / len(loop)
    cz = sum(p[1] for p in loop) / len(loop)
    rings = []
    allv = []
    for (d, inset, slot) in layers:
        ring = []
        for (y, z) in loop:
            dy, dz = y - cy, z - cz
            ln = math.hypot(dy, dz) or 1.0
            py, pz = y - dy / ln * inset, z - dz / ln * inset
            loc, _n = surf.side(py, pz, side)
            x = loc.x if loc is not None else side * 0.9
            v = bm.verts.new((x + side * d, py, pz))
            ring.append(v)
            allv.append(v.co.copy())
        rings.append((ring, slot))
    faces = []
    for (ra, sa), (rb, _sb) in zip(rings, rings[1:]):
        n = len(ra)
        for i in range(n):
            j = (i + 1) % n
            f = bm.faces.new((ra[i], ra[j], rb[j], rb[i]))
            f.material_index = sa
            faces.append(f)
    ring, slot = rings[-1]
    f = bm.faces.new(ring)
    f.material_index = slot
    faces.append(f)
    c = sum(allv, Vector()) / len(allv)
    orient_out(bm, faces, c)
    return f


def top_unit(bm, surf, loop, layers, step=0.03):
    """Flat part on the bonnet / deck: loop is (x, y); layers (depth_out, inset, slot) along +Z."""
    loop = resample(loop, step)
    cx = sum(p[0] for p in loop) / len(loop)
    cy = sum(p[1] for p in loop) / len(loop)
    rings, allv = [], []
    for (d, inset, slot) in layers:
        ring = []
        for (x, y) in loop:
            dx, dy = x - cx, y - cy
            ln = math.hypot(dx, dy) or 1.0
            px, py = x - dx / ln * inset, y - dy / ln * inset
            loc, _n = surf.hit((px, py, 3.0), (0.0, 0.0, -1.0), 6.0)
            z = loc.z if loc is not None else 0.9
            v = bm.verts.new((px, py, z + d))
            ring.append(v)
            allv.append(v.co.copy())
        rings.append((ring, slot))
    faces = []
    for (ra, sa), (rb, _sb) in zip(rings, rings[1:]):
        n = len(ra)
        for i in range(n):
            j = (i + 1) % n
            f = bm.faces.new((ra[i], ra[j], rb[j], rb[i]))
            f.material_index = sa
            faces.append(f)
    ring, slot = rings[-1]
    f = bm.faces.new(ring)
    f.material_index = slot
    faces.append(f)
    c = sum(allv, Vector()) / len(allv)
    orient_out(bm, faces, c)
    return f


def ribbon_on_side(bm, surf, pts_yz, side, width, lift, slot):
    """Thin dark line along a (y, z) polyline on the flank (panel gap): a flat strip lift metres off the surface."""
    pts = []
    for i in range(len(pts_yz) - 1):
        a, b = pts_yz[i], pts_yz[i + 1]
        m = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 0.03))
        for k in range(m):
            t = k / m
            pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    pts.append(pts_yz[-1])
    rows = []
    for i, (y, z) in enumerate(pts):
        py, pz = pts[min(i + 1, len(pts) - 1)][0] - pts[max(i - 1, 0)][0], pts[min(i + 1, len(pts) - 1)][1] - pts[max(i - 1, 0)][1]
        ln = math.hypot(py, pz) or 1.0
        ty, tz = py / ln, pz / ln
        ny, nz = -tz, ty  # in-plane normal of the line
        pair = []
        for sgn in (-1.0, 1.0):
            yy, zz = y + ny * sgn * width * 0.5, z + nz * sgn * width * 0.5
            loc, _n = surf.side(yy, zz, side)
            x = loc.x if loc is not None else side * 0.9
            pair.append(bm.verts.new((x + side * lift, yy, zz)))
        rows.append(pair)
    faces = []
    for i in range(len(rows) - 1):
        f = bm.faces.new((rows[i][0], rows[i + 1][0], rows[i + 1][1], rows[i][1]))
        f.material_index = slot
        faces.append(f)
    for f in faces:
        f.normal_update()
        if f.normal.x * side < 0:
            f.normal_flip()


def ribbon_on_top(bm, surf, pts_xy, width, lift, slot):
    pts = []
    for i in range(len(pts_xy) - 1):
        a, b = pts_xy[i], pts_xy[i + 1]
        m = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 0.03))
        for k in range(m):
            t = k / m
            pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    pts.append(pts_xy[-1])
    rows = []
    for i, (x, y) in enumerate(pts):
        px, py = pts[min(i + 1, len(pts) - 1)][0] - pts[max(i - 1, 0)][0], pts[min(i + 1, len(pts) - 1)][1] - pts[max(i - 1, 0)][1]
        ln = math.hypot(px, py) or 1.0
        nx, ny = -py / ln, px / ln
        pair = []
        for sgn in (-1.0, 1.0):
            xx, yy = x + nx * sgn * width * 0.5, y + ny * sgn * width * 0.5
            loc, _n = surf.hit((xx, yy, 3.0), (0.0, 0.0, -1.0), 6.0)
            z = loc.z if loc is not None else 0.9
            pair.append(bm.verts.new((xx, yy, z + lift)))
        rows.append(pair)
    for i in range(len(rows) - 1):
        f = bm.faces.new((rows[i][0], rows[i + 1][0], rows[i + 1][1], rows[i][1]))
        f.material_index = slot
        f.normal_update()
        if f.normal.z < 0:
            f.normal_flip()


def slab_plan(bm, outline_xy, z0, z1, slot):
    """Closed slab under a plan outline (x, y), z0 below z1 (splitter, skirt, diffuser plate)."""
    lo = [bm.verts.new((x, y, z0)) for (x, y) in outline_xy]
    hi = [bm.verts.new((x, y, z1)) for (x, y) in outline_xy]
    n = len(lo)
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append(bm.faces.new((lo[i], lo[j], hi[j], hi[i])))
    faces.append(bm.faces.new(hi))
    faces.append(bm.faces.new(list(reversed(lo))))
    c = sum([v.co for v in lo + hi], Vector()) / (2 * n)
    for f in faces:
        f.material_index = slot
    orient_out(bm, faces, c)


def sweep(bm, path, wx, th, slot, n_sub=4):
    """Rectangular section (wx across X, th across the path normal in the y-z plane) swept along a smooth path of
    (y, z) points (Catmull-Rom), centred on x = path x given as third item (x, y, z)."""
    pts = [Vector(p) for p in path]
    sm = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(n_sub):
            t = k / n_sub
            sm.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    sm.append(pts[-1])
    rings = []
    for i, p in enumerate(sm):
        a, b = sm[max(i - 1, 0)], sm[min(i + 1, len(sm) - 1)]
        t = (b - a).normalized()
        nrm = Vector((0.0, -t.z, t.y)).normalized()
        ring = []
        for (sx, sn) in ((1, 1), (1, -1), (-1, -1), (-1, 1)):
            ring.append(bm.verts.new(p + Vector((sx * wx * 0.5, 0, 0)) + nrm * sn * th * 0.5))
        rings.append(ring)
    faces = []
    for i in range(len(rings) - 1):
        for k in range(4):
            k1 = (k + 1) % 4
            faces.append(bm.faces.new((rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k])))
    faces.append(bm.faces.new(rings[0]))
    faces.append(bm.faces.new(list(reversed(rings[-1]))))
    c = sum(sm, Vector()) / len(sm)
    for f in faces:
        f.material_index = slot
    # each section ring is convex: orient every face away from the path point it belongs to
    for f in faces:
        f.normal_update()
        cen = f.calc_center_median()
        near = min(sm, key=lambda q: (q - cen).length)
        if f.normal.dot(cen - near) < 0:
            f.normal_flip()


def poly_tube(bm, surf, loop, sign, length, wall, slot_out, slot_in, lift=0.0):
    """Rectangular/polygonal exhaust tip on the tail: outer wall, lip, inner wall, dark back (loop is (x, z))."""
    inner = offset_loop(loop, -wall)
    rings = []
    spec = [(loop, 0.0 + lift, slot_out), (loop, length, slot_out), (inner, length, slot_in), (inner, 0.02, slot_in)]
    for (lp, d, slot) in spec:
        ring = []
        for (x, z) in lp:
            loc, _n = surf.front(x, z, sign)
            y0 = (loc.y if loc is not None else 2.3 * sign)
            ring.append(bm.verts.new((x, y0 + sign * d - (0.0 if d >= 0.05 else 0.0), z)))
        rings.append((ring, slot))
    faces = []
    for (ra, sa), (rb, _sb) in zip(rings, rings[1:]):
        n = len(ra)
        for i in range(n):
            j = (i + 1) % n
            f = bm.faces.new((ra[i], ra[j], rb[j], rb[i]))
            f.material_index = sa
            faces.append(f)
    f = bm.faces.new(rings[-1][0])
    f.material_index = slot_in
    faces.append(f)
    allv = [v.co for r, _ in rings for v in r]
    c = sum(allv, Vector()) / len(allv)
    # wall faces: the outer wall faces away from c, the inner walls toward c; orient by role
    for idx, f in enumerate(faces):
        f.normal_update()
        cen = f.calc_center_median()
        role_in = f.material_index == slot_in and idx >= len(loop)
        want_out = not role_in
        d = f.normal.dot(cen - c)
        if (d < 0) == want_out:
            f.normal_flip()


# ------------------------------------------------------------------ nose
MOUTH = [(-0.50, 0.435), (0.50, 0.435), (0.585, 0.365), (0.585, 0.205), (0.525, 0.145), (-0.525, 0.145), (-0.585, 0.205), (-0.585, 0.365)]
LAMP = [(0.455, 0.578), (0.865, 0.608), (0.865, 0.675), (0.74, 0.662), (0.455, 0.612)]
CORNER_VENT = [(0.660, 0.470), (0.850, 0.430), (0.850, 0.210), (0.700, 0.240), (0.660, 0.300)]


def cut_mouth(body, surf):
    """Deletes the nose faces inside the mouth polygon (hole hidden under the carbon lip)."""
    bm = bmesh.new()
    bm.from_mesh(body.data)
    gone = []
    for f in bm.faces:
        c = f.calc_center_median()
        if c.y < -2.0 and f.normal.y < -0.5 and point_in_poly(c.x, c.z, MOUTH):
            gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(body.data)
    bm.free()
    return len(gone)


def build_nose(surf, mats):
    out = []
    # mouth: carbon lip over the ragged hole edge, tunnel, honeycomb bars
    bm = bmesh.new()
    base = resample(MOUTH, 0.03)
    O, I = offset_poly(base, 0.030), offset_poly(base, -0.030)
    ringO, ringI, ringT = [], [], []
    cx = sum(p[0] for p in I) / len(I)
    cz = sum(p[1] for p in I) / len(I)
    for (x, z) in O:
        loc, _ = surf.front(x, z, -1.0)
        ringO.append(bm.verts.new((x, (loc.y if loc else -2.25) - 0.003, z)))
    for (x, z) in I:
        loc, _ = surf.front(x, z, -1.0)
        y = (loc.y if loc else -2.25)
        ringI.append(bm.verts.new((x, y - 0.012, z)))
    ringB = []
    for (x, z) in I:
        loc, _ = surf.front(x, z, -1.0)
        y = (loc.y if loc else -2.25)
        ringB.append(bm.verts.new((cx + (x - cx) * 0.93, y + 0.34, cz + (z - cz) * 0.93)))
    n = len(O)
    faces = []
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((ringO[i], ringO[j], ringI[j], ringI[i])); f.material_index = 0; faces.append(f)  # lip, carbon
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((ringI[i], ringI[j], ringB[j], ringB[i])); f.material_index = 1; faces.append(f)  # tunnel, trim
    f = bm.faces.new(ringB); f.material_index = 1; faces.append(f)
    c0 = Vector((0.0, -2.0, 0.28))
    for i, f in enumerate(faces):
        f.normal_update()
        cen = f.calc_center_median()
        # lip faces face forward (-Y), tunnel walls face the tunnel axis, the back faces forward
        if i < n:
            if f.normal.y > 0:
                f.normal_flip()
        elif i < 2 * n:
            axis = Vector((cx, cen.y, cz)) - cen
            if f.normal.dot(axis) < 0:
                f.normal_flip()
        else:
            if f.normal.y > 0:
                f.normal_flip()
    mouth = new_object("Mouth", bm, [mats["M_Carbon"], mats["M_Trim"]])
    out.append(mouth)
    # honeycomb-like mesh: vertical and slanted bars across the opening, set 0.07 m inside
    bm = bmesh.new()
    zlo, zhi = 0.155, 0.425
    for k in range(-14, 15):
        x = k * 0.0385
        loc, _ = surf.front(x, 0.28, -1.0)
        y = (loc.y if loc else -2.25) + 0.09
        box(bm, (x, y, 0.5 * (zlo + zhi)), (0.007, 0.012, zhi - zlo), 0)
    for z in (0.19, 0.245, 0.30, 0.355, 0.40):
        loc, _ = surf.front(0.0, z, -1.0)
        y = (loc.y if loc else -2.25) + 0.092
        box(bm, (0.0, y, z), (2 * 0.54, 0.012, 0.007), 0)
    out.append(new_object("Mesh", bm, [mats["Grille"]], smooth=False))
    # corner vents (dark panels), L blades (vertical LED + brow under the lamp), lamps, splitter
    bm = bmesh.new()
    for side in (1.0, -1.0):
        loop = [(side * x, z) for (x, z) in CORNER_VENT]
        front_loop_unit(bm, surf, loop, -1.0, [(0.0, 0.0, 0), (0.004, 0.0, 0), (0.0045, 0.012, 1)])
    out.append(new_object("CornerVent", bm, [mats["M_Trim"], mats["Grille"]]))
    bm = bmesh.new()
    for side in (1.0, -1.0):
        vert = rounded_rect(side * 0.845, 0.395, 0.024, 0.205, 0.008, n=2)
        fascia_unit(bm, surf, vert, -1.0, [(0.004, 0.0, 0), (0.007, 0.0, 0)], None)
        brow = [(side * 0.50, 0.560), (side * 0.855, 0.592), (side * 0.855, 0.616), (side * 0.50, 0.586)]
        front_loop_unit(bm, surf, brow, -1.0, [(0.004, 0.0, 0), (0.007, 0.0, 0)], step=0.04)
    out.append(new_object("Blades", bm, [mats["M_LightFront"]]))
    bm = bmesh.new()
    for side in (1.0, -1.0):
        loop = [(side * x, z) for (x, z) in LAMP]
        front_loop_unit(bm, surf, loop, -1.0, [(0.0, 0.0, 1), (0.007, 0.0, 1), (0.009, 0.006, 2)], step=0.04)
        for px in (0.58, 0.72):
            cup = rounded_rect(side * px, 0.628, 0.05, 0.05, 0.025, n=5)
            fascia_unit(bm, surf, cup, -1.0, [(0.009, 0.0, 1), (0.0105, 0.004, 0)], None)
    out.append(new_object("Lamp_Front", bm, [mats["M_LightFront"], mats["M_Trim"], mats["M_Lens"]]))
    bm = bmesh.new()  # carbon splitter with end plates, in plan view
    half = [(0.0, -2.330), (0.60, -2.322), (0.90, -2.28), (0.975, -2.15), (0.975, -1.95), (0.88, -1.95), (0.82, -2.10)]
    outline = half + [(-x, y) for (x, y) in reversed(half)]
    slab_plan(bm, outline, 0.056, 0.086, 0)
    for side in (1.0, -1.0):
        box(bm, (side * 0.965, -2.05, 0.115), (0.012, 0.30, 0.08), 0)
    out.append(new_object("Splitter", bm, [mats["M_Carbon"]], smooth=False))
    return out


# ------------------------------------------------------------------ flank, bonnet
GILL = [(-0.80, 0.655), (-0.69, 0.675), (-0.50, 0.320), (-0.58, 0.262)]


def build_sides(surf, P, mats):
    out = []
    bm = bmesh.new()
    for side in (1.0, -1.0):
        side_unit(bm, surf, GILL, side, [(0.0, 0.0, 0), (0.004, 0.0, 0), (0.0045, 0.014, 1)], step=0.03)
        # slats inside the gill
        for k in (0.30, 0.55, 0.78):
            a = (GILL[0][0] + (GILL[3][0] - GILL[0][0]) * k, GILL[0][1] + (GILL[3][1] - GILL[0][1]) * k)
            b = (GILL[1][0] + (GILL[2][0] - GILL[1][0]) * k, GILL[1][1] + (GILL[2][1] - GILL[1][1]) * k)
            ribbon_on_side(bm, surf, [a, b], side, 0.008, 0.008, 1)
    out.append(new_object("Gill", bm, [mats["M_Trim"], mats["M_Carbon"]]))
    bm = bmesh.new()  # door cut, as thin dark gap lines (belt - front edge - sill - rear edge)
    door = [(-0.40, 0.885), (-0.52, 0.30), (-0.30, 0.255), (0.36, 0.255), (0.50, 0.50), (0.69, 0.885)]
    for side in (1.0, -1.0):
        ribbon_on_side(bm, surf, door, side, 0.007, 0.0015, 0)
        # handle: a short dark recess on the door
        ribbon_on_side(bm, surf, [(0.22, 0.78), (0.42, 0.785)], side, 0.028, 0.0015, 0)
    out.append(new_object("Gaps", bm, [mats["M_Trim"]], smooth=False))
    bm = bmesh.new()  # side skirts: a carbon blade hugging the sill, tapered at both ends
    for side in (1.0, -1.0):
        o = [(side * 0.60, -0.64), (side * 0.80, -0.64), (side * 0.838, -0.50), (side * 0.838, 0.72), (side * 0.80, 0.90), (side * 0.60, 0.90)]
        slab_plan(bm, o if side > 0 else list(reversed(o)), 0.068, 0.200, 0)
    out.append(new_object("Skirt", bm, [mats["M_Carbon"]], smooth=False))
    return out


def build_bonnet(surf, mats):
    """Raised carbon frame around a dark vent with angled slats (the sheet's louvred centre vent)."""
    bm = bmesh.new()
    frame = [(-0.31, -1.82), (0.31, -1.82), (0.355, -1.26), (-0.355, -1.26)]
    top_unit(bm, surf, frame, [(0.0, 0.0, 0), (0.007, 0.0, 0), (0.0075, 0.016, 1)], step=0.04)
    for k in range(6):
        y = -1.765 + k * 0.088
        half = 0.275 + 0.085 * (k / 5.0) * 0.5
        loc, _ = surf.hit((0.0, y, 3.0), (0.0, 0.0, -1.0), 6.0)
        z = (loc.z if loc else 0.9) + 0.004
        box(bm, (0.0, y, z + 0.006), (2 * half, 0.026, 0.010), 0, rot_x=math.radians(-24))
    return new_object("Vent", bm, [mats["M_Carbon"], mats["M_Trim"]], smooth=False)


# ------------------------------------------------------------------ tail
def build_tail(surf, mats):
    out = []
    bm = bmesh.new()
    # housing (dark) and the C-shaped red LED bar on each side, plus the thin dark bar between them
    for side in (1.0, -1.0):
        house = [(side * 0.37, 0.672), (side * 0.865, 0.672), (side * 0.865, 0.838), (side * 0.37, 0.838)]
        front_loop_unit(bm, surf, house, 1.0, [(0.0, 0.0, 1), (0.003, 0.0, 1)], step=0.04)
    out_h = new_object("TailHousing", bm, [mats["M_Trim"], mats["M_Carbon"]])
    out.append(out_h)
    bm = bmesh.new()
    for side in (1.0, -1.0):
        top = rounded_rect(side * 0.62, 0.805, 0.50, 0.034, 0.010, n=3)
        outr = rounded_rect(side * 0.846, 0.740, 0.034, 0.150, 0.010, n=3)
        bot = rounded_rect(side * 0.770, 0.680, 0.150, 0.030, 0.010, n=3)
        for lp in (top, outr, bot):
            fascia_unit(bm, surf, lp, 1.0, [(0.004, 0.0, 0), (0.0075, 0.0, 0)], None)
    out.append(new_object("Lamp_Rear", bm, [mats["M_LightRear"]]))
    bm = bmesh.new()
    bar = rounded_rect(0.0, 0.805, 0.74, 0.030, 0.008, n=3)
    fascia_unit(bm, surf, bar, 1.0, [(0.0, 0.0, 0), (0.006, 0.0, 0)], None)
    out.append(new_object("TailBar", bm, [mats["M_Carbon"]]))
    # plate in a dark recess
    bm = bmesh.new()
    pw, ph, pz = 0.52, 0.11, 0.50
    loop = rounded_rect(0.0, pz, pw, ph, 0.006, n=2)
    fascia_unit(bm, surf, loop, 1.0, [(0.0, -0.012, 1), (0.003, -0.012, 1), (0.003, 0.0, 1), (0.004, 0.0, 0)], None)
    plate = new_object("Plate", bm, [mats["M_Plate"], mats["M_Trim"]])
    me = plate.data
    uvl = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            uvl.data[li].uv = ((co.x + 0.5 * pw) / pw, (co.z - (pz - 0.5 * ph)) / ph) if p.material_index == 0 else (0.0, 0.0)
    out.append(plate)
    # diffuser: dark panel on the tail face, carbon plate under it, fins
    bm = bmesh.new()
    dloop = [(-0.70, 0.135), (0.70, 0.135), (0.74, 0.25), (0.62, 0.395), (-0.62, 0.395), (-0.74, 0.25)]
    front_loop_unit(bm, surf, dloop, 1.0, [(0.0, 0.0, 0), (0.004, 0.0, 0)], step=0.04)
    for k in (-2, -1, 1, 2):
        box(bm, (k * 0.20, 2.262, 0.265), (0.010, 0.05, 0.25), 1)
    for side in (1.0, -1.0):
        box(bm, (side * 0.72, 2.255, 0.20), (0.012, 0.06, 0.18), 1)
    out.append(new_object("Diffuser", bm, [mats["M_Trim"], mats["M_Carbon"]], smooth=False))
    # rectangular exhaust outlet
    bm = bmesh.new()
    ex = [(-0.150, 0.305), (0.150, 0.305), (0.115, 0.185), (-0.115, 0.185)]
    poly_tube(bm, surf, resample(ex, 0.03), 1.0, 0.07, 0.012, 0, 1, lift=-0.004)
    out.append(new_object("Exhaust", bm, [mats["M_Exhaust"], mats["M_Trim"]]))
    return out


# ------------------------------------------------------------------ wing
def build_wing(mats):
    bm = bmesh.new()
    # blade: 12-point section (y, z), chord 0.50, leading edge low, trailing edge high (incidence ~ -10 deg), span +-0.90
    ys = 1.64
    prof = [(0.00, 0.000), (0.03, 0.022), (0.10, 0.036), (0.22, 0.044), (0.36, 0.052), (0.50, 0.056), (0.50, 0.040),
            (0.34, 0.022), (0.20, 0.008), (0.08, -0.004), (0.02, -0.008)]
    prof = [(ys + a, 1.185 + b + (a / 0.50) * 0.030) for (a, b) in prof]
    rings = []
    for xs in (-0.82, 0.82):
        rings.append([bm.verts.new((xs, y, z)) for (y, z) in prof])
    n = len(prof)
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append(bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i])))
    faces.append(bm.faces.new(rings[0]))
    faces.append(bm.faces.new(list(reversed(rings[1]))))
    c = Vector((0.0, ys + 0.25, 1.22))
    for f in faces:
        f.material_index = 0
    orient_out(bm, faces, c)
    # end plates
    for side in (1.0, -1.0):
        pp = [(1.59, 1.150), (2.18, 1.195), (2.20, 1.295), (1.64, 1.267)]
        a = [bm.verts.new((side * 0.82, y, z)) for (y, z) in pp]
        b = [bm.verts.new((side * 0.832, y, z)) for (y, z) in pp]
        fs = []
        for i in range(4):
            j = (i + 1) % 4
            fs.append(bm.faces.new((a[i], a[j], b[j], b[i])))
        fs.append(bm.faces.new(a))
        fs.append(bm.faces.new(list(reversed(b))))
        cc = Vector((side * 0.826, 1.85, 1.23))
        for f in fs:
            f.material_index = 0
        orient_out(bm, fs, cc)
    # swan-neck pylons: foot on the deck, up and back, over the blade's front third, onto the top surface
    for side in (1.0, -1.0):
        x = side * 0.37
        path = [(x, 2.00, 0.935), (x, 1.97, 1.04), (x, 1.88, 1.16), (x, 1.79, 1.25), (x, 1.71, 1.258), (x, 1.67, 1.232)]
        sweep(bm, path, 0.030, 0.014, 0)
    return new_object("WingGT", bm, [mats["M_Carbon"]], smooth=True)
