"""Firestorm redesign: original "Noctra" wheels (5 twin spokes, centre-lock nut) and vented brakes.

build_wheels() runs inside Blender after the body steps. It measures the old wheels, deletes them,
then builds Wheel_FL/FR/RL/RR and Brake_FL/FR/RL/RR as real (non-mirrored) meshes, origin at the
wheel centre, spin axis Y. Geometry is built with the axle along X (outboard = +X) and then turned
to Y with a pure rotation.
"""
import math

import bpy
import bmesh
from mathutils import Vector

OLD_TYRES = {"FL": "Circle.002", "FR": "Circle.005", "RL": "Circle.008", "RR": "Circle.011"}
OLD_OTHER = ["Circle", "Circle.003", "Circle.006", "Circle.009",
             "Circle.001", "Circle.004", "Circle.007", "Circle.010",
             "Plane.041", "Plane.042", "Plane.043", "Plane.044"]
SEG = 56
SHARP = math.radians(35.0)

MATS = {  # name: preview colour, metallic, roughness
    "fs_tyre": ((0.02, 0.02, 0.02), 0.0, 0.85),
    "fs_rim": ((0.16, 0.16, 0.17), 0.9, 0.35),
    "fs_rim_face": ((0.55, 0.56, 0.58), 0.95, 0.22),
    "fs_chrome": ((0.9, 0.9, 0.92), 1.0, 0.1),
    "fs_brake_disc": ((0.45, 0.45, 0.47), 0.8, 0.45),
    "fs_caliper": ((0.75, 0.05, 0.04), 0.2, 0.35),
}


def _mat(name):
    m = bpy.data.materials.get(name)
    if m is None:
        col, met, rough = MATS[name]
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*col, 1)
        b.inputs["Metallic"].default_value = met
        b.inputs["Roughness"].default_value = rough
        m.diffuse_color = (*col, 1)
    return m


# ------------------------------------------------------------------ measure + delete
def _measure(ob, dg):
    e = ob.evaluated_get(dg)
    me = e.to_mesh()
    vs = [ob.matrix_world @ v.co for v in me.vertices]
    e.to_mesh_clear()
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    c = (lo + hi) * 0.5
    return {"c": c, "R": (hi.z - lo.z) * 0.5, "W": hi.y - lo.y}


def _delete_old():
    dg = bpy.context.evaluated_depsgraph_get()
    spec = {k: _measure(bpy.data.objects[n], dg) for k, n in OLD_TYRES.items()}
    for n in list(OLD_TYRES.values()) + OLD_OTHER:
        ob = bpy.data.objects.get(n)
        if ob is None:
            continue
        me = ob.data
        bpy.data.objects.remove(ob, do_unlink=True)
        if me and me.users == 0:
            bpy.data.meshes.remove(me)
    return spec


# ------------------------------------------------------------------ builders (axle along X)
def lathe(bm, prof, n, mi, close=True):
    """Revolve a closed (x, r) loop about X. r ~ 0 points collapse to one vertex."""
    rings = []
    for x, r in prof:
        if r < 1e-9:
            rings.append([bm.verts.new((x, 0.0, 0.0))])
        else:
            rings.append([bm.verts.new((x, r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n)))
                          for j in range(n)])
    K = len(rings)
    for k in range(K):
        A, B = rings[k], rings[(k + 1) % K]
        if len(A) == 1 and len(B) == 1:
            continue
        for j in range(n):
            j1 = (j + 1) % n
            if len(A) == 1:
                f = bm.faces.new([A[0], B[j], B[j1]])
            elif len(B) == 1:
                f = bm.faces.new([A[j], A[j1], B[0]])
            else:
                f = bm.faces.new([A[j], A[j1], B[j1], B[j]])
            f.material_index = mi


def tyre_profile(R, W, rr):
    hw = 0.5 * W
    sw = R - rr                      # sidewall height
    half = [
        (hw * 0.80, rr + 0.002),     # bead, hugging the rim lip
        (hw * 0.90, rr + 0.012),
        (hw * 0.97, rr + 0.30 * sw),
        (hw * 1.00, rr + 0.58 * sw),  # bulged sidewall, widest point
        (hw * 0.98, R - 0.026),
        (hw * 0.92, R - 0.013),      # rounded shoulder
        (hw * 0.80, R - 0.004),
        (hw * 0.62, R - 0.0005),
    ]
    tread = [(hw * 0.50, R), (hw * 0.36, R)]
    gx, gw, gd = hw * 0.26, 0.006, 0.005   # one shallow groove each side of the centre
    right = half + tread + [(gx + gw, R), (gx + gw, R - gd), (gx - gw, R - gd), (gx - gw, R)]
    right += [(hw * 0.10, R)]
    outer = right + [(-x, r) for x, r in reversed(right)]
    inner = [(-hw * 0.80, rr + 0.002 - 0.001), (hw * 0.80, rr + 0.002 - 0.001)]
    return outer + inner


def build_wheel_bm(R, W, rear):
    """Wheel with the axle along X, outboard = +X. Returns bmesh (tyre mi0, rim 1, face 2, nut 3)."""
    bm = bmesh.new()
    rr = round(R * 0.70, 4)          # rim lip radius
    hrw = 0.092                      # rim half width
    lathe(bm, tyre_profile(R, W, rr), SEG, 0)
    # barrel: visible lip, deep well, solid shell
    lathe(bm, [(hrw, rr), (hrw, rr - 0.012), (hrw - 0.018, rr - 0.028), (-hrw + 0.020, rr - 0.028),
               (-hrw, rr - 0.012), (-hrw, rr)], SEG, 1)
    xh = hrw - 0.040 - (0.006 if rear else 0.0)       # hub face; rear is dished a little deeper
    xr = hrw - 0.014                                    # spoke face at the barrel
    # hub plate and centre cap
    lathe(bm, [(xh - 0.016, 0.0), (xh - 0.016, 0.066), (xh - 0.002, 0.066), (xh + 0.003, 0.058),
               (xh + 0.003, 0.0)], 40, 1)
    # centre-lock nut (hex) in chrome
    lathe(bm, [(xh + 0.003, 0.0), (xh + 0.003, 0.032), (xh + 0.014, 0.032), (xh + 0.020, 0.024),
               (xh + 0.020, 0.0)], 6, 3)
    # 5 twin spokes
    r0, r1 = 0.048, rr - 0.020
    for p in range(5):
        thc = math.pi / 2 + 2 * math.pi * p / 5
        for sg in (1, -1):
            rings = []
            for i in range(5):
                t = i / 4
                r = r0 + (r1 - r0) * t
                x = xh + (xr - xh) * t ** 1.7
                th = thc + sg * (0.07 + 0.07 * t)
                w = 0.038 - 0.010 * t
                tv = (-math.sin(th), math.cos(th))
                ring = []
                for sa, sb in ((1, 1), (1, -1), (-1, -1), (-1, 1)):
                    ring.append(bm.verts.new((x + sb * 0.008, r * math.cos(th) + sa * 0.5 * w * tv[0],
                                              r * math.sin(th) + sa * 0.5 * w * tv[1])))
                rings.append(ring)
            fs = []
            for i in range(4):
                for k in range(4):
                    fs.append(bm.faces.new([rings[i][k], rings[i][(k + 1) % 4],
                                            rings[i + 1][(k + 1) % 4], rings[i + 1][k]]))
            fs.append(bm.faces.new(rings[0]))
            fs.append(bm.faces.new(list(reversed(rings[-1]))))
            for f in fs:
                f.material_index = 1
    return bm


def build_brake_bm(R, rear, s):
    """Vented disc + caliper, axle along X. s = +1 (left) / -1 (right): world +X maps to local +/-Y."""
    bm = bmesh.new()
    rr = R * 0.70
    rd = rr - 0.042
    gd = 0.020
    lathe(bm, [(0.032, 0.035), (0.032, 0.070), (0.014, 0.076), (0.014, rd), (0.004, rd),
               (0.004, rd - gd), (-0.004, rd - gd), (-0.004, rd), (-0.014, rd), (-0.014, 0.076),
               (-0.014, 0.035)], 36, 0)
    for k in range(12):  # vanes bridging the vent slot
        a = 2 * math.pi * k / 12
        cy, sy = math.cos(a), math.sin(a)
        rm = rd - gd * 0.5
        ctr = (rm * cy, rm * sy)
        vs = []
        for sx in (-1, 1):
            for st in (-1, 1):
                for sr in (-1, 1):
                    vs.append(bm.verts.new((sx * 0.0045,
                                            ctr[0] + st * 0.003 * -sy + sr * 0.5 * gd * cy,
                                            ctr[1] + st * 0.003 * cy + sr * 0.5 * gd * sy)))
        for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            bm.faces.new([vs[i] for i in q]).material_index = 0
    # caliper: bevelled block on the upper rear quadrant, inside the rim
    a = math.radians(40.0)
    ry, rz = s * math.cos(a), math.sin(a)       # radial direction in (y, z)
    ty, tz = -rz * s, ry * s                      # tangent (orthonormal)
    ty, tz = -rz, ry
    box = bmesh.new()
    bmesh.ops.create_cube(box, size=1.0)
    for v in box.verts:
        ax = -0.026 + (v.co.x + 0.5) * 0.064    # x -0.026 .. 0.038
        tn = v.co.y * 0.095
        rd_ = (rd - 0.052) + (v.co.z + 0.5) * 0.060   # radial rd-0.052 .. rd+0.008
        v.co = (ax, ry * rd_ + ty * tn, rz * rd_ + tz * tn)
    bmesh.ops.bevel(box, geom=list(box.edges), offset=0.008, segments=1, affect="EDGES")
    vm = {v: bm.verts.new(v.co) for v in box.verts}
    for f in box.faces:
        bm.faces.new([vm[v] for v in f.verts]).material_index = 1
    box.free()
    return bm


def _finalize(name, bm, mats, loc, side, rr_lim=0.0):
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    for f in bm.faces:  # two-tone: spoke faces looking outboard
        if f.material_index == 1 and f.normal.x > 0.5 and f.calc_center_median().length < rr_lim:
            f.material_index = 2
    # turn axle X -> Y: left outboard = -Y, right outboard = +Y (pure rotations about Z)
    for v in bm.verts:
        x, y, z = v.co
        v.co = (y, -x, z) if side == "L" else (-y, x, z)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > SHARP:
            e.smooth = False
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    bm.free()
    for m in mats:
        me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    bpy.context.scene.collection.objects.link(ob)
    return ob, tris


def build_wheels():
    spec = _delete_old()
    out = {}
    for k in ("FL", "FR", "RL", "RR"):
        d = spec[k]
        side, rear = k[1], k[0] == "R"
        loc = tuple(d["c"])
        R, W = d["R"], d["W"]
        s = 1 if side == "L" else -1
        w, wt = _finalize("Wheel_" + k, build_wheel_bm(R, W, rear),
                          [_mat("fs_tyre"), _mat("fs_rim"), _mat("fs_rim_face"), _mat("fs_chrome")], loc, side,
                          rr_lim=R * 0.70 - 0.02)
        b, bt = _finalize("Brake_" + k, build_brake_bm(R, rear, s),
                          [_mat("fs_brake_disc"), _mat("fs_caliper")], loc, side)
        out[k] = {"wheel": w, "brake": b, "wheel_tris": wt, "brake_tris": bt, "old": d}
    return out
