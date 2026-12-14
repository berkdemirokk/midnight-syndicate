"""Platform car parts around a platform body (platform_body.py): glazing, lamps, grille, plate, exhaust, mirrors,
interior, floor and the source materials. Every part that sits on the body is placed by ray casts against the body,
so the same code fits all six platforms; a platform json only moves the zones.

Glazing is not cut: the body cage carries its (s, ring) parameter as a UV, so a window is the set of faces inside a
parameter rectangle and its edges are iso-lines of the surface (smooth curves, no boolean slivers).
"""
import math

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

# source material: (base colour linear RGB, metallic, roughness). prepare_vehicle reads the base colours of the
# Trim/Chrome/Interior/Rim/BrakeDisc/Caliper groups into vertex colours, so these are the part colours in the game.
MATS = {
    "M_Paint": ((0.30, 0.02, 0.03), 0.6, 0.3),
    "M_Glass": ((0.05, 0.07, 0.08), 0.0, 0.05),
    "M_Lens": ((0.80, 0.82, 0.85), 0.0, 0.05),
    "M_LightFront": ((1.0, 0.97, 0.92), 0.0, 0.2),
    "M_LightRear": ((0.80, 0.02, 0.02), 0.0, 0.2),
    "M_Trim": ((0.012, 0.012, 0.013), 0.0, 0.5),
    "M_Chrome": ((0.75, 0.75, 0.76), 1.0, 0.15),
    "M_Interior": ((0.035, 0.035, 0.038), 0.0, 0.7),
    "M_Plate": ((0.9, 0.9, 0.9), 0.0, 0.4),
    "M_Tire": ((0.02, 0.02, 0.022), 0.0, 0.85),
    "M_Rim": ((0.34, 0.35, 0.37), 1.0, 0.35),  # satin gunmetal (the game re-tints the rim by CarBrands.MODEL_RIM)
    "M_BrakeDisc": ((0.30, 0.30, 0.32), 1.0, 0.45),
    "M_Caliper": ((0.80, 0.56, 0.04), 0.0, 0.4),  # Lumessa: gold calipers
    "M_WheelDisc": ((0.34, 0.35, 0.37), 1.0, 0.35),  # LOD2 wheel face (Wheel_disc_*): M_Rim
    "M_LightRearDisc": ((0.80, 0.02, 0.02), 0.0, 0.2),  # LOD2 stand-in for the tail ring: a flat glowing disc, M_LightRear
    "Valance": ((0.010, 0.010, 0.011), 0.0, 0.6),  # lower tail panel: M_Trim, its own node at LOD2 so it decimates as a flat grid
    "Frame": ((0.012, 0.012, 0.013), 0.0, 0.5),  # number-plate frame: M_Trim, dropped at LOD2
    "Pipe": ((0.012, 0.012, 0.013), 0.0, 0.5),  # exhaust inner walls: M_Trim, dropped at LOD2
    "RoofGloss": ((0.01, 0.01, 0.012), 0.0, 0.2),  # gloss black roof: M_Paint at a very dark shade (paint_shade), so it keeps the clearcoat
    "M_Carbon": ((0.012, 0.012, 0.014), 0.3, 0.3),  # Lumessa: dark roof panel
    "Arch": ((0.015, 0.015, 0.016), 0.0, 0.8),  # wheel-arch liners: M_Trim in the underbody node
    "Grille": ((0.010, 0.010, 0.011), 0.0, 0.6),  # grille floor and intake tray: M_Trim
    "Gap": ((0.03, 0.03, 0.034), 0.0, 0.6),  # door shut lines: M_Trim, a touch lighter than the black so the gap is soft
    "Seal": ((0.014, 0.014, 0.015), 0.0, 0.35),  # window seals, lamp band frame: M_Trim
    "Satin": ((0.040, 0.040, 0.043), 0.0, 0.5),  # diffuser blade, sill blade, badge plate: M_Trim, dark grey so it is not a hole
    "Slat": ((0.8, 0.8, 0.8), 0.0, 0.3),  # engine cover slats: M_Paint, dropped at LOD2
    "BumperPaint": ((0.8, 0.8, 0.8), 0.0, 0.3),  # M_Paint, LOD0 and LOD1
    "BumperFar": ((0.8, 0.8, 0.8), 0.0, 0.3),  # M_Paint, LOD2 only
    "LampBowl": ((0.16, 0.004, 0.006), 0.0, 0.3),  # unlit red bowl of the tail lamps: M_Trim
    "Leather": ((0.26, 0.115, 0.045), 0.0, 0.6),  # tan seats of the design sheet: M_Interior, the shape a player sees through the dark glass
    "MirrorGlass": ((0.15, 0.165, 0.19), 0.0, 0.1),  # M_Trim in a sky grey: reads as a mirror from behind
    "Mesh": ((0.09, 0.09, 0.095), 0.0, 0.45),  # grille mesh bars: M_Trim, a lighter grey so the mesh reads
}


def materials():
    out = {}
    for name, (col, met, rough) in MATS.items():
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*col, 1.0)
        b.inputs["Metallic"].default_value = met
        b.inputs["Roughness"].default_value = rough
        if name == "M_Paint":
            b.inputs["Coat Weight"].default_value = 1.0
            b.inputs["Coat Roughness"].default_value = 0.03
        if name in ("M_LightFront", "M_LightRear", "M_LightRearDisc"):
            b.inputs["Emission Color"].default_value = (*col, 1.0)
            b.inputs["Emission Strength"].default_value = 3.0
        out[name] = m
    return out


def new_object(name, bm, mats, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = smooth
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


class Surface:
    """Ray casts against the body (BVH of its evaluated mesh)."""

    def __init__(self, body):
        bm = bmesh.new()
        bm.from_mesh(body.data)
        self.bvh = BVHTree.FromBMesh(bm)
        bm.free()

    def hit(self, origin, direction, dist=6.0):
        loc, nor, _i, _d = self.bvh.ray_cast(Vector(origin), Vector(direction).normalized(), dist)
        return (loc, nor) if loc is not None else (None, None)

    def front(self, x, z, sign):
        """Point on the nose (sign -1, -Y) or tail (sign +1) at (x, z)."""
        return self.hit((x, 6.0 * sign, z), (0.0, -sign, 0.0), 12.0)

    def side(self, y, z, side):
        return self.hit((3.0 * side, y, z), (-side, 0.0, 0.0))


# ------------------------------------------------------------------ glazing
def split_glazing(body, zones, mats):
    """Move the body faces whose (s, ring) parameter falls in a glazing zone to a Glass object.
    zones: list of (s0, s1, v0, v1) in cage parameter units (v = ring index / ring size)."""
    uvl = body.data.uv_layers["param"]
    bm = bmesh.new()
    bm.from_mesh(body.data)
    uv = bm.loops.layers.uv["param"]
    pick = []
    for f in bm.faces:
        su = sum(lp[uv].uv.x for lp in f.loops) / len(f.loops)
        sv = sum(lp[uv].uv.y for lp in f.loops) / len(f.loops)
        if any(s0 <= su <= s1 and v0 <= sv <= v1 for (s0, s1, v0, v1) in zones):
            pick.append(f)
    gbm = bmesh.new()
    vmap = {}
    for f in pick:
        vs = []
        for v in f.verts:
            if v not in vmap:
                vmap[v] = gbm.verts.new(v.co)
            vs.append(vmap[v])
        gbm.faces.new(vs)
    bmesh.ops.delete(bm, geom=pick, context="FACES")
    bm.to_mesh(body.data)
    bm.free()
    del uvl
    print("GLASS faces %d" % len(pick))
    return new_object("Glass", gbm, [mats["M_Glass"]])


# ------------------------------------------------------------------ primitives
def rounded_rect(cx, cz, w, h, r, n=6):
    """Closed loop (x, z) of a rounded rectangle, counter-clockwise."""
    r = min(r, 0.5 * w - 1e-4, 0.5 * h - 1e-4)
    pts = []
    for (qx, qz, a0) in ((1, 1, 0.0), (-1, 1, 90.0), (-1, -1, 180.0), (1, -1, 270.0)):
        ox, oz = cx + qx * (0.5 * w - r), cz + qz * (0.5 * h - r)
        for k in range(n + 1):
            a = math.radians(a0 + 90.0 * k / n)
            pts.append((ox + r * math.cos(a), oz + r * math.sin(a)))
    return pts


def fascia_unit(bm, surf, loop, sign, layers, mat_of):
    """A flat-faced part on the nose/tail: each (depth_out, inset, slot) layer is the loop shrunk by inset and pushed
    depth_out metres out of the body surface along the travel axis. Side walls join the layers."""
    cx = sum(p[0] for p in loop) / len(loop)
    cz = sum(p[1] for p in loop) / len(loop)
    rings = []
    for (d, inset, slot) in layers:
        ring = []
        for (x, z) in loop:
            dx, dz = x - cx, z - cz
            ln = math.hypot(dx, dz) or 1.0
            px, pz = x - dx / ln * inset, z - dz / ln * inset
            loc, _n = surf.front(px, pz, sign)
            y = (loc.y if loc is not None else 2.3 * sign) + sign * d
            ring.append(bm.verts.new((px, y, pz)))
        rings.append((ring, slot))
    for (ra, sa), (rb, _sb) in zip(rings, rings[1:]):
        n = len(ra)
        for i in range(n):
            j = (i + 1) % n
            f = bm.faces.new((ra[i], ra[j], rb[j], rb[i]) if sign < 0 else (ra[j], ra[i], rb[i], rb[j]))
            f.material_index = sa
    ring, slot = rings[-1]
    f = bm.faces.new(ring if sign < 0 else list(reversed(ring)))
    f.material_index = mat_of if mat_of is not None else slot
    return f


def box(bm, c, size, slot, rot_x=0.0):
    sx, sy, sz = (0.5 * s for s in size)
    ca, sa = math.cos(rot_x), math.sin(rot_x)
    vs = []
    for dx in (-sx, sx):
        for dy in (-sy, sy):
            for dz in (-sz, sz):
                y, z = dy * ca - dz * sa, dy * sa + dz * ca
                vs.append(bm.verts.new((c[0] + dx, c[1] + y, c[2] + z)))
    for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        f = bm.faces.new([vs[i] for i in q])
        f.material_index = slot
        f.normal_update()
        if (f.calc_center_median() - Vector(c)).dot(f.normal) < 0.0:  # outward, whatever the corner order
            f.normal_flip()


def tube(bm, c, axis_y_len, r_out, r_in, slot_out, slot_in, n=24, sign=1.0):
    """Exhaust tip along Y: outer wall, lip, inner wall, dark back."""
    y0, y1 = c[1], c[1] + sign * axis_y_len
    rows = [(r_out, y0, slot_out), (r_out, y1, slot_out), (r_in, y1, slot_in), (r_in, y0 + sign * 0.02, slot_in)]
    rings = []
    for (r, y, s) in rows:
        rings.append(([bm.verts.new((c[0] + r * math.cos(2 * math.pi * k / n), y, c[2] + r * math.sin(2 * math.pi * k / n)))
                       for k in range(n)], s))
    for (ra, sa), (rb, _) in zip(rings, rings[1:]):
        for k in range(n):
            j = (k + 1) % n
            f = bm.faces.new((ra[k], ra[j], rb[j], rb[k]) if sign < 0 else (ra[j], ra[k], rb[k], rb[j]))
            f.material_index = sa
    f = bm.faces.new(rings[-1][0] if sign < 0 else list(reversed(rings[-1][0])))
    f.material_index = slot_in


def ellipsoid(bm, c, r, slot, u=16, v=10):
    tmp = bmesh.new()
    bmesh.ops.create_uvsphere(tmp, u_segments=u, v_segments=v, radius=1.0)
    m = {}
    for vt in tmp.verts:
        m[vt] = bm.verts.new((c[0] + vt.co.x * r[0], c[1] + vt.co.y * r[1], c[2] + vt.co.z * r[2]))
    for f in tmp.faces:
        bm.faces.new([m[vt] for vt in f.verts]).material_index = slot
    tmp.free()


# ------------------------------------------------------------------ nose and tail
def build_front(surf, P, mats):
    """Head lamps (dark housing, LED signature, clear lens), grille with bars, lower splitter."""
    z = P.p["front"]
    bm = bmesh.new()
    for side in (1.0, -1.0):
        x0, x1, z0, z1 = z["lamp"]
        cx, cz = side * 0.5 * (x0 + x1), 0.5 * (z0 + z1)
        loop = rounded_rect(cx, cz, x1 - x0, z1 - z0, 0.025)
        # housing (slot 1 M_Trim) 6 mm proud, LED strip (slot 2) on the housing face, lens (slot 0) 9 mm proud
        fascia_unit(bm, surf, loop, -1.0, [(0.0, 0.0, 1), (0.006, 0.0, 1)], None)
        lx0, lx1 = (x0 + 0.02, x1 - 0.02)
        strip = rounded_rect(side * 0.5 * (lx0 + lx1), z0 + 0.018, lx1 - lx0, 0.012, 0.005)
        fascia_unit(bm, surf, strip, -1.0, [(0.006, 0.0, 2), (0.008, 0.0, 2)], None)
        for k in (0.3, 0.7):  # two projector cups
            px = side * (x0 + k * (x1 - x0))
            cup = rounded_rect(px, cz + 0.008, 0.045, 0.045, 0.0225, n=5)
            fascia_unit(bm, surf, cup, -1.0, [(0.006, 0.0, 1), (0.0075, 0.004, 3)], None)
        fascia_unit(bm, surf, loop, -1.0, [(0.009, 0.0, 0), (0.0105, 0.004, 0)], None)
    lamps = new_object("Lamp_Front", bm, [mats["M_Lens"], mats["M_Trim"], mats["M_LightFront"], mats["M_Chrome"]])

    bm = bmesh.new()
    gx, gz0, gz1 = z["grille"]
    loop = rounded_rect(0.0, 0.5 * (gz0 + gz1), 2 * gx, gz1 - gz0, 0.03)
    fascia_unit(bm, surf, loop, -1.0, [(0.0, 0.0, 0), (0.004, 0.0, 0), (0.004, 0.012, 0), (0.0, 0.020, 1)], None)
    nbar = 6
    for k in range(nbar):  # horizontal bars over the dark opening
        bz = gz0 + 0.02 + (gz1 - gz0 - 0.04) * (k + 0.5) / nbar
        bar = rounded_rect(0.0, bz, 2 * gx - 0.05, 0.008, 0.003, n=2)
        fascia_unit(bm, surf, bar, -1.0, [(0.0, 0.0, 0), (0.006, 0.0, 0)], None)
    sx, sz = z["splitter"]
    sp = rounded_rect(0.0, sz, 2 * sx, 0.03, 0.01, n=3)
    fascia_unit(bm, surf, sp, -1.0, [(0.0, 0.0, 0), (0.025, 0.0, 0)], None)
    grille = new_object("Grille", bm, [mats["M_Trim"], mats["Grille"]])
    return [lamps, grille]


def build_rear(surf, P, mats):
    """Full-width LED bar, corner lamps, plate in a recess, diffuser with fins, twin exhaust tips."""
    z = P.p["rear"]
    bm = bmesh.new()
    bx, bz0, bz1 = z["bar"]
    bar = rounded_rect(0.0, 0.5 * (bz0 + bz1), 2 * bx, bz1 - bz0, 0.006, n=3)
    fascia_unit(bm, surf, bar, 1.0, [(0.0, 0.0, 1), (0.005, 0.0, 1), (0.006, 0.002, 0)], None)
    for side in (1.0, -1.0):
        x0, x1, z0, z1 = z["corner"]
        loop = rounded_rect(side * 0.5 * (x0 + x1), 0.5 * (z0 + z1), x1 - x0, z1 - z0, 0.02)
        fascia_unit(bm, surf, loop, 1.0, [(0.0, 0.0, 1), (0.007, 0.0, 1), (0.008, 0.003, 0)], None)
    lamps = new_object("Lamp_Rear", bm, [mats["M_LightRear"], mats["M_Trim"]])

    bm = bmesh.new()
    pw, ph, pz = z["plate"]
    loop = rounded_rect(0.0, pz, pw, ph, 0.006, n=2)
    fascia_unit(bm, surf, loop, 1.0, [(0.0, -0.012, 1), (0.003, -0.012, 1), (0.003, 0.0, 1), (0.004, 0.0, 0)], None)
    plate = new_object("Plate", bm, [mats["M_Plate"], mats["M_Trim"]])
    # plate UV: the front face (slot 0) spans 0..1
    me = plate.data
    uvl = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            uvl.data[li].uv = ((co.x + 0.5 * pw) / pw, (co.z - (pz - 0.5 * ph)) / ph) if p.material_index == 0 else (0.0, 0.0)

    bm = bmesh.new()
    dx, dz0, dz1 = z["diffuser"]
    loop = rounded_rect(0.0, 0.5 * (dz0 + dz1), 2 * dx, dz1 - dz0, 0.02)
    fascia_unit(bm, surf, loop, 1.0, [(0.0, 0.0, 0), (0.02, 0.0, 0)], None)
    for k in range(5):  # vertical fins
        fx = -0.6 * dx + 1.2 * dx * k / 4
        loc, _ = surf.front(fx, dz0 + 0.02, 1.0)
        y = (loc.y if loc else 2.2) + 0.03
        box(bm, (fx, y, 0.5 * (dz0 + dz1)), (0.008, 0.05, dz1 - dz0 - 0.01), 0)
    diffuser = new_object("Diffuser", bm, [mats["M_Trim"]])

    bm = bmesh.new()
    ex, ez, er = z["exhaust"]
    for side in (1.0, -1.0):
        loc, _ = surf.front(side * ex, ez, 1.0)
        y = (loc.y if loc else 2.2) - 0.05
        tube(bm, (side * ex, y, ez), 0.085, er, er - 0.006, 0, 1, sign=1.0)
    exhaust = new_object("Exhaust", bm, [mats["M_Chrome"], mats["M_Trim"]])
    return [lamps, plate, diffuser, exhaust]


def build_mirrors(surf, P, mats):
    m = P.p["mirror"]
    bm = bmesh.new()
    for side in (1.0, -1.0):
        loc, _ = surf.side(m["y"], m["z"], side)
        x = loc.x if loc else side * 0.85
        c = (x + side * 0.12, m["y"] + 0.02, m["z"] + 0.05)
        ellipsoid(bm, c, (0.075, 0.105, 0.062), 0)
        box(bm, (x + side * 0.05, m["y"] + 0.03, m["z"] + 0.02), (0.08, 0.05, 0.02), 0)
        ellipsoid(bm, (c[0], c[1] + 0.075, c[2]), (0.062, 0.03, 0.05), 1, u=12, v=6)  # glass face, rearward
    return new_object("Mirrors", bm, [mats["M_Trim"], mats["M_Chrome"]])


def build_interior(P, mats):
    """Dark cabin: floor tub, two bucket seats, dashboard, wheel, console. Only seen through the glass."""
    c = P.p["interior"]
    L = P.L
    y0, y1 = P.yc - 0.5 * L + c["s"][0] * L, P.yc - 0.5 * L + c["s"][1] * L
    zf = c["floor_z"]
    bm = bmesh.new()
    box(bm, (0.0, 0.5 * (y0 + y1), zf), (1.30, y1 - y0, 0.02), 0)  # floor
    box(bm, (0.0, y0 + 0.08, zf + 0.42), (1.36, 0.22, 0.16), 0)  # dashboard
    box(bm, (0.0, 0.5 * (y0 + y1) + 0.05, zf + 0.12), (0.20, 0.9, 0.22), 0)  # console
    for sx in (-0.34, 0.34):
        sy = y0 + c["seat_y"]
        box(bm, (sx, sy, zf + 0.12), (0.46, 0.50, 0.12), 0)  # cushion
        box(bm, (sx, sy + 0.30, zf + 0.42), (0.46, 0.10, 0.62), 0, rot_x=math.radians(-14))  # backrest
        box(bm, (sx, sy + 0.36, zf + 0.80), (0.24, 0.08, 0.14), 0, rot_x=math.radians(-14))  # headrest
    # steering wheel on the left (+X is left of a car facing -Y): torus by two rings of boxes
    wx, wy, wz = 0.34, y0 + 0.26, zf + 0.52
    n = 20
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        p0 = Vector((wx + 0.17 * math.cos(a0), wy, wz + 0.17 * math.sin(a0)))
        p1 = Vector((wx + 0.17 * math.cos(a1), wy, wz + 0.17 * math.sin(a1)))
        mid = (p0 + p1) * 0.5
        box(bm, mid, (abs(p1.x - p0.x) + 0.025, 0.03, abs(p1.z - p0.z) + 0.025), 0)
    return new_object("Interior", bm, [mats["M_Interior"]], smooth=False)


def build_floor(P, mats, z):
    bm = bmesh.new()
    box(bm, (0.0, 0.0, z), (1.40, P.L - 0.7, 0.01), 0)
    return new_object("Under", bm, [mats["Arch"]], smooth=False)
