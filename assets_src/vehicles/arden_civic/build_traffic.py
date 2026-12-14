"""Arden Civic traffic sedan: body (body.py surface engine) + glass, trim, lights, 4 wheels.
Deterministic. Writes LOD GLBs and report.json, and optionally renders.

2026-12-14: only the shell is decimated. Lamps, grille, plates and wheels are built per LOD and put on the decimated
shell afterwards: the old head lamps and grille lay 80 mm inside the nose, so no traffic car had a face, and the old LOD2
spent 690 of its 750 triangles on wheels and kept 24 for the whole body. M_LightFront is only the light itself (the game
draws it as an additive glow, traffic_models.gd); the silver reflector behind it is M_Rim and stays on parked cars.

  blender --background --factory-startup --python build_traffic.py -- <mode> <outdir>
    mode    build   LOD GLBs into out/ and report.json (no renders)
            eevee   build, then EEVEE preview renders into <outdir> (iteration)
            final   build, then Cycles renders into <outdir> (deliverable)
"""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np  # noqa: F401  (kept for parity with body.py helpers)
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import body as B  # noqa: E402

OUT = os.path.join(HERE, "out")
BUDGET = {0: 7000, 1: 2500, 2: 800}
AXLE_S = {"F": 0.92, "R": 3.67}
TRACK_X = 0.77
WHEEL_R = 0.32
HALF_W = 0.1025  # tyre width 0.205
MAT_ORDER = ["M_Paint", "M_Glass", "M_Trim", "M_LightFront", "M_LightRear", "M_Tire", "M_Rim"]
PLATE_TEXT = "34 FY 8127"  # owner rule 2026-12-08: no "Arden" a player can see
LIFT = {0: 0.009, 1: 0.014, 2: 0.024}  # how far the face parts sit off the shell, more on the coarser LODs
WHEEL_SEG = {0: 24, 1: 16, 2: 10}
REAR_Y = 4.60 + B.TAIL_DS - B.Y_OFFSET  # rear fascia plane (blender y)


def Y(s):
    """Station s to blender y."""
    return s - B.Y_OFFSET


def make_mats():
    mats = {}
    m, b = B._principled("M_Paint", B._lin((0x6F, 0x7F, 0x8C)), 0.1, 0.35)  # muted steel blue-grey
    b.inputs["Coat Weight"].default_value = 1.0
    b.inputs["Coat Roughness"].default_value = 0.05
    mats["M_Paint"] = m
    m, b = B._principled("M_Glass", B._lin((0x1E, 0x2A, 0x30)), 0.0, 0.03)  # dark smoked glass hides the cabin
    b.inputs["Alpha"].default_value = 0.85
    m.surface_render_method = "BLENDED"
    mats["M_Glass"] = m
    m, b = B._principled("M_Trim", B._lin((0x0C, 0x0C, 0x0D)), 0.0, 0.5)
    mats["M_Trim"] = m
    m, b = B._principled("M_LightFront", (0.8, 0.85, 0.9), 0.0, 0.2)
    b.inputs["Emission Color"].default_value = (0.85, 0.93, 1.0, 1.0)
    b.inputs["Emission Strength"].default_value = 0.2  # brief: low energy, lamps off by default
    mats["M_LightFront"] = m
    m, b = B._principled("M_LightRear", (0.3, 0.02, 0.02), 0.0, 0.2)
    b.inputs["Emission Color"].default_value = (1.0, 0.05, 0.04, 1.0)
    b.inputs["Emission Strength"].default_value = 0.8
    mats["M_LightRear"] = m
    m, b = B._principled("M_Tire", (0.10, 0.10, 0.11), 0.0, 0.85)
    mats["M_Tire"] = m
    m, b = B._principled("M_Rim", (0.62, 0.64, 0.68), 0.9, 0.3)
    mats["M_Rim"] = m
    mats["M_Floor"] = B._principled("M_Floor", B._lin((0x14, 0x15, 0x1A)), 0.0, 0.3)[0]
    return mats


def _bm_obj(name, bm, mats, recalc=True):
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def trim_parts(mats):
    """Handles, mirrors and the dark cabin volume (decimated with the shell)."""
    bt, bp = bmesh.new(), bmesh.new()
    for sx in (1, -1):
        B._box(bp, (sx * 0.92, Y(2.00), 0.98), 0.06, 0.10, 0.08)  # mirror (body paint), kept inside 1.90 m overall
        for s in (2.42, 3.22):
            B._box(bt, (sx * 0.905, Y(s), 0.78), 0.02, 0.14, 0.035)  # door handle pad
    # cabin: dark matte interior volume (floor/seat mass, up to just above the belt line), no seat or dash detail
    B._box(bt, (0.0, Y(2.95), 0.60), 1.28, 1.90, 0.60)
    for sx in (1, -1):  # seat backs and rear shelf: dark mass behind the glass so the greenhouse is not hollow
        B._box(bt, (sx * 0.36, Y(2.80), 0.98), 0.44, 0.14, 0.40)
    B._box(bt, (0.0, Y(3.62), 0.98), 1.20, 0.16, 0.40)
    return [
        _bm_obj("trim", bt, [mats["M_Trim"]]),
        _bm_obj("mirrors", bp, [mats["M_Paint"]]),
    ]


def nose_point(shell, u, z, off):
    """Point on the nose at lateral position u (metres along the nose, + is the car's left) and height z, off metres
    outside the shell. Up to 0.70 m the ray runs along the car, beyond it the ray turns round the corner of the nose."""
    ax, sx = abs(u), math.copysign(1.0, u)
    a = max(0.0, ax - 0.70) / 0.20
    d = Vector((sx * math.sin(a), -math.cos(a), 0.0))
    aim = Vector((sx * min(ax, 0.70), -2.07, z))
    hit, nrm, _i, _d = shell.ray_cast(aim + d * 0.6, -d)
    if hit is None:
        hit, nrm = aim + d * 0.2, d
    if nrm.dot(d) < 0.0:
        nrm = -nrm
    return hit + nrm * off


def patch(bm, shell, u0, u1, zlo, zhi, nu, off, nz=1):
    """Strip on the nose from u0 to u1; zlo and zhi are (inboard, outboard) heights of its lower and upper edge."""
    rows = []
    for i in range(nu + 1):
        t = i / nu
        lo, hi = (e[0] + (e[1] - e[0]) * t for e in (zlo, zhi))
        rows.append([bm.verts.new(nose_point(shell, u0 + (u1 - u0) * t, lo + (hi - lo) * k / nz, off)) for k in range(nz + 1)])
    for p, q in zip(rows, rows[1:]):
        for k in range(nz):
            f = [p[k], q[k], q[k + 1], p[k + 1]]
            bm.faces.new(f if u1 > u0 else f[::-1])


def quad_rear(bm, x0, x1, z0, z1, y):
    bm.faces.new([bm.verts.new(c) for c in ((x1, y, z0), (x0, y, z0), (x0, y, z1), (x1, y, z1))])


def face_parts(mats, shell_ob, lvl):
    """Head lamps, grille, intake, tail lamps and both plates, laid on the shell of this LOD."""
    shell = BVHTree.FromPolygons([v.co.copy() for v in shell_ob.data.vertices], [p.vertices[:] for p in shell_ob.data.polygons])
    off, n = LIFT[lvl], {0: 8, 1: 6, 2: 4}[lvl]
    bt, bf, br, bm = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()  # trim, head light, tail light, silver
    nz = 2  # the corner of the nose bulges between the lamp's upper and lower edge
    for sx in (1, -1):
        patch(bt, shell, sx * 0.37, sx * 0.90, (0.480, 0.505), (0.605, 0.625), n, off, nz)  # head lamp housing
        for u0, u1, k0, k1 in ((0.385, 0.625, 0.0, 0.45), (0.650, 0.885, 0.53, 1.0)):  # main lamp, corner lamp
            lo = (0.494 + 0.023 * k0, 0.494 + 0.023 * k1)
            hi = (0.592 + 0.020 * k0, 0.592 + 0.020 * k1)
            patch(bm, shell, sx * u0, sx * u1, lo, hi, max(1, n // 2), off * 1.6, nz)  # reflector
            patch(bf, shell, sx * u0, sx * u1, lo, hi, max(1, n // 2), off * 2.2, nz)  # the light itself
        B._box(bt, (sx * 0.52, REAR_Y + 0.002, 0.74), 0.50, 0.016, 0.125)  # tail lamp bezel
        B._box(br, (sx * 0.605, REAR_Y + 0.010, 0.74), 0.27, 0.014, 0.085)  # tail lens, outer
        B._box(br, (sx * 0.395, REAR_Y + 0.010, 0.74), 0.13, 0.014, 0.085)  # tail lens, inner
        if lvl < 2:
            B._box(bt, (sx * 0.465, REAR_Y + 0.012, 0.74), 0.016, 0.014, 0.085)  # divider between the lens halves
    patch(bt, shell, -0.36, 0.36, (0.485, 0.485), (0.600, 0.600), n, off)  # grille
    patch(bt, shell, -0.80, 0.80, (0.305, 0.305), (0.355, 0.355), n, off)  # lower intake
    if lvl < 2:
        for z in (0.512, 0.540, 0.568):
            patch(bm, shell, -0.345, 0.345, (z, z), (z + 0.009, z + 0.009), 2, off * 1.6)  # grille bars
    patch(bt, shell, -0.275, 0.275, (0.368, 0.368), (0.472, 0.472), 2, off)  # front plate holder
    patch(bm, shell, -0.26, 0.26, (0.378, 0.378), (0.462, 0.462), 2, off * 1.6)  # front plate
    B._box(bt, (0.0, REAR_Y + 0.005, 0.26), 1.20, 0.02, 0.05)  # rear bumper trim
    quad_rear(bt, -0.275, 0.275, 0.468, 0.572, REAR_Y + 0.010)  # rear plate holder
    quad_rear(bm, -0.26, 0.26, 0.478, 0.562, REAR_Y + 0.016)  # rear plate
    for b in (bt, br):
        bmesh.ops.recalc_face_normals(b, faces=[f for f in b.faces if len(f.edges) and all(len(e.link_faces) == 2 for e in f.edges)])
    obs = [_bm_obj(nm, b, [mats[m]], False) for nm, b, m in (("face_trim", bt, "M_Trim"), ("lamps_front", bf, "M_LightFront"),
                                                            ("lamps_rear", br, "M_LightRear"), ("face_silver", bm, "M_Rim"))]
    if lvl < 2:
        front_y = nose_point(shell, 0.0, 0.42, off * 2.2).y
        obs += [plate_text(mats, REAR_Y + 0.019, 0.52, 180.0, lvl), plate_text(mats, front_y, 0.42, 0.0, lvl)]
    return obs


def plate_text(mats, y, z, turn, lvl):
    """Istanbul-style plate text, dark on the silver plate, reading left to right from outside the car."""
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.object.text_add(location=(0.0, y, z), rotation=(math.radians(90), 0.0, math.radians(turn)))
    ob = bpy.context.active_object
    ob.name = "plate_text"
    ob.data.body = PLATE_TEXT
    ob.data.size = 0.085
    ob.data.resolution_u = 2 if lvl == 0 else 1
    ob.data.align_x = "CENTER"
    ob.data.align_y = "CENTER"
    bpy.ops.object.convert(target="MESH")
    ob = bpy.context.active_object
    ob.data.materials.clear()
    ob.data.materials.append(mats["M_Trim"])
    return ob


def _spoke(bm, x0, yc, th, rc=0.095, hu=0.095, hv=0.024, hx=0.006):
    """Radial spoke box on the wheel face at x0, angle th in the (y, z) plane."""
    cy, cz = yc + rc * math.cos(th), WHEEL_R + rc * math.sin(th)
    uy, uz = math.cos(th), math.sin(th)
    ty, tz = -uz, uy
    vs = []
    for dx in (-hx, hx):
        for a in (-hu, hu):
            for b in (-hv, hv):
                vs.append(bm.verts.new((x0 + dx, cy + a * uy + b * ty, cz + a * uz + b * tz)))
    return [bm.faces.new([vs[i] for i in q])
            for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]


def wheel_obj(name, xc, yc, mats, lvl):
    """One revolved tyre (M_Tire) with a dished rim on both faces and five outer spokes (M_Rim). Axis along x, centre at
    height WHEEL_R. LOD1 and LOD2 have fewer segments and no inner face, LOD2 no spokes."""
    seg = WHEEL_SEG[lvl]
    sgo = math.copysign(1.0, xc)  # outward face
    prof = ((0.20, -HALF_W), (0.32, -0.07), (0.32, 0.07), (0.20, HALF_W))
    if lvl > 0:
        prof = ((0.32, -0.07 * sgo), (0.32, 0.07 * sgo), (0.20, HALF_W * sgo))
    bm = bmesh.new()
    V = []
    for r, xa in prof:
        V.append([bm.verts.new((xc + xa, yc + r * math.cos(2 * math.pi * k / seg),
                                WHEEL_R + r * math.sin(2 * math.pi * k / seg))) for k in range(seg)])
    n = len(prof)
    for i in range(n if lvl == 0 else n - 1):
        j = (i + 1) % n
        for k in range(seg):
            k1 = (k + 1) % seg
            bm.faces.new([V[i][k], V[i][k1], V[j][k1], V[j][k]]).material_index = 0
    for ring, (r, xa) in ((V[0], prof[0]), (V[-1], prof[-1])) if lvl == 0 else ((V[-1], prof[-1]),):
        sg = math.copysign(1.0, xa)
        if lvl < 2:  # silver lip, then a dark dish so that the silver spokes read as spokes
            lip = [bm.verts.new((xc + xa, yc + 0.183 * math.cos(2 * math.pi * k / seg),
                                 WHEEL_R + 0.183 * math.sin(2 * math.pi * k / seg))) for k in range(seg)]
            for k in range(seg):
                k1 = (k + 1) % seg
                bm.faces.new([ring[k], ring[k1], lip[k1], lip[k]]).material_index = 1
            ring = lip
        hub = bm.verts.new((xc + xa - sg * (0.045 if lvl < 2 else 0.02), yc, WHEEL_R))
        for k in range(seg):
            bm.faces.new([hub, ring[k], ring[(k + 1) % seg]]).material_index = 2 if lvl < 2 else 1
    for q in range(5 if lvl < 2 else 0):
        th = 2 * math.pi * q / 5 + math.pi / 5
        for f in _spoke(bm, xc + sgo * (HALF_W - 0.014), yc, th):
            f.material_index = 1
    return _bm_obj(name, bm, [mats["M_Tire"], mats["M_Rim"], mats["M_Trim"]])


def wheels(mats, lvl):
    out = []
    for sx in (1, -1):
        for tag in ("F", "R"):
            out.append(wheel_obj("wheel_%s%s" % ("L" if sx > 0 else "R", tag),
                                 sx * TRACK_X, Y(AXLE_S[tag]), mats, lvl))
    return out


def build_body(mats):
    body = B.build_shell()
    B.cut_panel_lines(body)
    rows = B.checks(body)  # dimension guard, raises if off by more than 3 percent
    under = B.cut_arches(body)
    B._cut_dlo_edges(body)
    glass = B.split_glazing(body)
    body.data.materials.clear()
    body.data.materials.append(mats["M_Paint"])
    body.data.materials.append(mats["M_Trim"])
    glass.data.materials.clear()
    glass.data.materials.append(mats["M_Glass"])
    under.data.materials.clear()
    under.data.materials.append(mats["M_Trim"])
    return [body, glass, under], rows


def smooth_apply(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    for m in list(ob.modifiers):  # bake the smoothing modifier so GLB export keeps it
        bpy.ops.object.modifier_apply(modifier=m.name)


def join_all(parts, name):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in parts:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    ob.data.name = name
    return ob


def order_mats(ob):
    me = ob.data
    remap = [MAT_ORDER.index(m.name) for m in me.materials]
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)  # weld body/underbody/glass seams
    bm.to_mesh(me)
    bm.free()
    me.update()
    idx = [remap[p.material_index] for p in me.polygons]
    # Blender 5.3: materials.clear() resets every face's material_index to 0 (verified), which
    # collapsed the whole car onto M_Paint. Re-slot in place instead, then set the indices.
    while len(me.materials) < len(MAT_ORDER):
        me.materials.append(None)
    for i, n in enumerate(MAT_ORDER):
        me.materials[i] = bpy.data.materials[n]
    for p, k in zip(me.polygons, idx):
        p.material_index = k


def tri_count(ob):
    me = ob.data
    me.calc_loop_triangles()
    return len(me.loop_triangles)


def decimated_copy(src, name, target):
    """Collapse-decimate a copy of src until its triangle count is within [0.85, 1.0] of target."""
    ratio = min(1.0, target / tri_count(src))
    last = None
    for _ in range(8):
        me = src.data.copy()
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        mod = ob.modifiers.new("decimate", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = ratio
        mod.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=mod.name)
        n = tri_count(ob)
        print("DECIMATE %s ratio %.4f tris %d target %d" % (name, ratio, n, target))
        if target * 0.85 <= n <= target:
            if last is not None:
                bpy.data.objects.remove(last, do_unlink=True)
            return ob
        if last is not None:
            bpy.data.objects.remove(last, do_unlink=True)
        last = ob
        ratio = min(1.0, ratio * target / n * 0.99)
    print("DECIMATE %s: budget window not hit, kept %d tris" % (name, tri_count(last)))
    return last


def transfer_normals(dst, src):
    """Copy the full-resolution shading normals onto a decimated LOD: collapse decimation leaves
    streaks and wrinkles on the smooth body otherwise."""
    bpy.context.view_layer.objects.active = dst
    for p in dst.data.polygons:
        p.use_smooth = True
    mod = dst.modifiers.new("normals", "DATA_TRANSFER")
    mod.object = src
    mod.use_loop_data = True
    mod.data_types_loops = {"CUSTOM_NORMAL"}
    mod.loop_mapping = "POLYINTERP_NEAREST"
    try:
        bpy.ops.object.modifier_apply(modifier=mod.name)
    except RuntimeError as e:
        print("NORMAL TRANSFER failed:", e)
        dst.modifiers.remove(mod)


def make_lod(src, lvl, mats):
    """Shell decimated to what the budget leaves after this LOD's wheels and face parts, then everything joined."""
    name = "arden_civic_lod%d" % lvl
    trial = wheels(mats, lvl) + face_parts(mats, src, lvl)
    for ob in trial:
        ob.data.calc_loop_triangles()
    extra = sum(len(ob.data.loop_triangles) for ob in trial)
    for ob in trial:
        bpy.data.objects.remove(ob, do_unlink=True)
    ob = decimated_copy(src, name, BUDGET[lvl] - extra)
    transfer_normals(ob, src)
    parts = wheels(mats, lvl) + face_parts(mats, ob, lvl)
    for p in parts:
        smooth_apply(p)
    ob = join_all([ob] + parts, name)
    order_mats(ob)
    return ob, True


def export_glb(ob, path):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=False)


def set_cycles(sc, samples):
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.device = "CPU"
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        for dev_type in ("OPTIX", "CUDA", "HIP", "METAL", "ONEAPI"):
            try:
                prefs.compute_device_type = dev_type
                prefs.get_devices()
                gpus = [d for d in prefs.devices if d.type != "CPU"]
                if gpus:
                    for d in prefs.devices:
                        d.use = d.type != "CPU"
                    sc.cycles.device = "GPU"
                    print("GPU device", dev_type, [d.name for d in gpus])
                    break
            except Exception as ex:  # reported, falls back to CPU
                print("GPU probe", dev_type, str(ex)[:160])
    except Exception as ex:
        print("cycles prefs", str(ex)[:160])
    print("Cycles device", sc.cycles.device)


def render(mode, outdir, mats):
    sc, cam, tgt = B.setup_scene({"M_Floor": mats["M_Floor"]})
    os.makedirs(outdir, exist_ok=True)
    B.RENDER_DIR = outdir
    if mode == "final":
        set_cycles(sc, 96)
        views = ["front34", "rear34", "side", "top"]
    else:
        views = ["front34", "rear34", "side", "top"]
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
    sc.render.resolution_percentage = 100
    paths = B.render_views(sc, cam, {k: B.VIEWS[k] for k in views})
    B.contact_sheet([paths[k] for k in views], os.path.join(outdir, "contact_sheet.png"))
    return paths


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    mode = argv[0] if argv else "build"
    outdir = argv[1] if len(argv) > 1 else os.path.join(HERE, "renders")
    os.makedirs(OUT, exist_ok=True)

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    mats = make_mats()
    body_parts, rows = build_body(mats)
    parts = body_parts + trim_parts(mats)
    for ob in parts:
        smooth_apply(ob)
    full = join_all(parts, "arden_full")
    order_mats(full)
    print("FULL tris", tri_count(full))

    lods = {}
    report_lods = {}
    for lvl in (0, 1, 2):
        ob, dec = make_lod(full, lvl, mats)
        n = tri_count(ob)
        used = sorted({ob.data.materials[p.material_index].name for p in ob.data.polygons})
        lods[lvl] = ob
        report_lods[lvl] = {"tris": n, "budget": BUDGET[lvl], "within_budget": n <= BUDGET[lvl],
                            "decimated": dec, "verts": len(ob.data.vertices), "materials": used}
        print("LOD%d tris %d budget %d decimated %s" % (lvl, n, BUDGET[lvl], dec))

    d = lods[0].dimensions
    bpy.data.objects.remove(full, do_unlink=True)
    for lvl in (0, 1, 2):
        path = os.path.join(OUT, "arden_civic_lod%d.glb" % lvl)
        export_glb(lods[lvl], path)
        print("GLB", path)
    for lvl in (1, 2):
        bpy.data.objects.remove(lods[lvl], do_unlink=True)

    report = {
        "name": "arden_civic",
        "units": "metres, blender Z up (glTF Y up in the GLBs)",
        "dims_lod0": {"width_x": round(d.x, 3), "length_y": round(d.y, 3), "height_z": round(d.z, 3),
                      "brief": {"width_x": 1.80, "length_y": 4.60, "height_z": 1.45}},
        "lods": report_lods,
        "materials": MAT_ORDER,
        "checks": [{"name": r[0], "value": r[1], "target": r[2], "err_pct": r[3], "ok": r[4]} for r in rows],
        "checks_dims_lod0_ok": bool(abs(d.x - 1.80) / 1.80 <= 0.03 and abs(d.y - 4.60) / 4.60 <= 0.03
                                    and abs(d.z - 1.45) / 1.45 <= 0.03),
    }
    with open(os.path.join(HERE, "report.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)
    print("REPORT", json.dumps(report["dims_lod0"]), json.dumps({k: v["tris"] for k, v in report_lods.items()}))

    if mode in ("eevee", "final"):
        paths = render(mode, outdir, mats)
        print("RENDERS", paths)
    print("BUILD_DONE", mode)


if __name__ == "__main__":
    main()
