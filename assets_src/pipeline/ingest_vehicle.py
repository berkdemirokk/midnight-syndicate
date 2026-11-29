"""Factory front end: turns any downloaded car (.glb/.gltf/.blend/.fbx/.obj) into the source layout prepare_vehicle.py
expects: metres, Z up, nose -Y, four joined wheel meshes named Wheel_FL/FR/RL/RR with a straight axle (steer, camber
and spin taken out), tyres on Z = 0, node transforms baked. Downloads are untrusted data: scripts never run.

Run (Blender, headless):
  blender.exe -b --factory-startup --disable-autoexec -P assets_src/pipeline/ingest_vehicle.py -- <ingest.json>
Config (paths relative to the repo root):
  source        downloaded file
  out           normalised GLB (the vehicle config's source_file)
  wheels        {"Wheel_FL": [name prefixes or parent names], ...}: every mesh under or matching them joins that wheel
  nose          "-Y" (default), "+Y", "+X" or "-X": where the nose points after import
  length_m      optional: uniform scale so the car is this long
  drop          optional: object name prefixes to delete (logos, ground planes, cameras' props)
  drop_materials optional: material names whose faces are deleted
  axle_materials optional: material names whose vertices find the axle (default: all wheel vertices)
  decimate_objects optional: {object name part: collapse ratio} for over-dense small parts
Prints INGEST_REPORT {json}: size, wheel centres and radii, triangles and area per material.
"""
import bpy
import json
import math
import os
import sys
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
NOSE_TO_MINUS_Y = {"-Y": 0.0, "+Y": math.pi, "+X": -math.pi / 2, "-X": math.pi / 2}  # rotation about Z


def rel(p):
    return p if os.path.isabs(p) else os.path.join(ROOT, p)


def load(path):
    ext = os.path.splitext(path)[1].lower()
    if ext == ".blend":
        bpy.ops.wm.open_mainfile(filepath=path, use_scripts=False)
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if ext in (".glb", ".gltf"):
            bpy.ops.import_scene.gltf(filepath=path)
        elif ext == ".fbx":
            bpy.ops.import_scene.fbx(filepath=path)
        elif ext == ".obj":
            bpy.ops.wm.obj_import(filepath=path)
        else:
            raise SystemExit("unsupported source type " + ext)


def bake_meshes():
    """Every visible mesh (and curve/surface) as a plain mesh in world space; modifiers applied; the rest removed."""
    dg = bpy.context.evaluated_depsgraph_get()
    made = []
    for o in list(bpy.context.scene.objects):
        if o.type not in ("MESH", "CURVE", "SURFACE", "FONT") or o.hide_render:
            continue
        ev = o.evaluated_get(dg)
        try:
            me = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
        except RuntimeError:
            continue
        if not me.polygons:
            continue
        m = o.matrix_world.copy()
        me.transform(m)
        if m.determinant() < 0.0:
            me.flip_normals()
        chain, p = [o.name], o.parent
        while p:
            chain.append(p.name)
            p = p.parent
        made.append((o.name, me, chain))
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    out = []
    for name, me, chain in made:
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        out.append((ob, chain))
    return out


def join(obs, name):
    with bpy.context.temp_override(active_object=obs[0], selected_editable_objects=obs, selected_objects=obs):
        bpy.ops.object.join()
    obs[0].name = name
    obs[0].data.name = name
    return obs[0]


def straighten(ob, axle_mats):
    """Rotates a joined wheel about its centre so the axle is X. The axle is the direction of least spread."""
    me = ob.data
    use = None
    if axle_mats:
        slots = {i for i, m in enumerate(me.materials) if m and m.name in axle_mats}
        use = {vi for f in me.polygons if f.material_index in slots for vi in f.vertices}
    pts = np.array([v.co[:] for i, v in enumerate(me.vertices) if use is None or i in use])
    lo, hi = pts.min(axis=0), pts.max(axis=0)
    _w, vecs = np.linalg.eigh(np.cov((pts - pts.mean(axis=0)).T))
    axle = Vector(vecs[:, 0])
    if axle.x < 0.0:
        axle = -axle
    centre = Vector((lo + hi) / 2)
    rot = axle.rotation_difference(Vector((1.0, 0.0, 0.0))).to_matrix().to_4x4()
    me.transform(Matrix.Translation(centre) @ rot @ Matrix.Translation(-centre))
    xs = [v.co for i, v in enumerate(me.vertices) if use is None or i in use]
    lo = Vector((min(p.x for p in xs), min(p.y for p in xs), min(p.z for p in xs)))
    hi = Vector((max(p.x for p in xs), max(p.y for p in xs), max(p.z for p in xs)))
    return (lo + hi) / 2, max(hi.y - lo.y, hi.z - lo.z) / 2, hi.x - lo.x, math.degrees(axle.angle(Vector((1, 0, 0))))


def main():
    cfg = json.load(open(sys.argv[sys.argv.index("--") + 1], encoding="utf-8"))
    load(rel(cfg["source"]))
    items = bake_meshes()
    drop = tuple(cfg.get("drop", []))
    wheels = {k: [] for k in ("Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR")}
    for ob, chain in items:
        if drop and any(n.startswith(drop) for n in chain):
            bpy.data.objects.remove(ob, do_unlink=True)
            continue
        for key, ratio in cfg.get("decimate_objects", {}).items():  # over-dense small parts (wipers, pads) before the LOD pass
            if key in ob.name:
                mod = ob.modifiers.new("dec", "DECIMATE")
                mod.ratio = ratio
                with bpy.context.temp_override(active_object=ob, object=ob):
                    bpy.ops.object.modifier_apply(modifier=mod.name)
                break
        for w, keys in cfg["wheels"].items():
            if any(n.startswith(tuple(keys)) for n in chain):
                wheels[w].append(ob)
                break
    for w, obs in wheels.items():
        if not obs:
            raise SystemExit("no mesh matched wheel %s" % w)
    spin = Matrix.Rotation(NOSE_TO_MINUS_Y[cfg.get("nose", "-Y")], 4, "Z")
    for o in bpy.data.objects:
        o.data.transform(spin)
    dm = set(cfg.get("drop_materials", []))
    if dm:
        import bmesh
        for o in bpy.data.objects:
            idx = {i for i, m in enumerate(o.data.materials) if m and m.name in dm}
            if idx:
                bm = bmesh.new(); bm.from_mesh(o.data)
                bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in idx], context="FACES")
                bm.to_mesh(o.data); bm.free()
    report = {"wheels": {}}
    radius_min_z = 1e9
    for w, obs in wheels.items():
        ob = join(obs, w)
        c, r, width, off = straighten(ob, set(cfg.get("axle_materials", [])))
        report["wheels"][w] = {"centre": [round(v, 3) for v in c], "radius": round(r, 3), "width": round(width, 3), "straightened_deg": round(off, 1)}
        radius_min_z = min(radius_min_z, c.z - r)
    ys = [(o.matrix_world @ Vector(b)).y for o in bpy.data.objects for b in o.bound_box]
    scale = cfg["length_m"] / (max(ys) - min(ys)) if cfg.get("length_m") else 1.0
    fix = Matrix.Scale(scale, 4) @ Matrix.Translation((0.0, 0.0, -radius_min_z))
    for o in bpy.data.objects:
        o.data.transform(fix)
    pts = [o.matrix_world @ Vector(b) for o in bpy.data.objects for b in o.bound_box]
    report["size_m"] = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
    report["scale"] = round(scale, 4)
    mats = {}
    for o in bpy.data.objects:
        o.data.calc_loop_triangles()
        for f in o.data.polygons:
            m = o.data.materials[f.material_index] if f.material_index < len(o.data.materials) else None
            e = mats.setdefault(m.name if m else "<none>", [0, 0.0])
            e[0] += len(f.vertices) - 2
            e[1] += f.area
    report["materials"] = {k: [v[0], round(v[1], 3)] for k, v in sorted(mats.items(), key=lambda kv: -kv[1][1])}
    report["tris"] = sum(v[0] for v in mats.values())
    out = rel(cfg["out"])
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_apply=False, export_yup=True)
    print("INGEST_REPORT " + json.dumps(report))


main()
