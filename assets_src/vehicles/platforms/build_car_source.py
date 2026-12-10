"""Build a full platform car as a source GLB for assets_src/pipeline/prepare_vehicle.py: body (M_Paint), Glass,
lamps, grille, plate, diffuser, exhaust, mirrors, interior, arch liners (Arch) and Wheel_FL..RR / Brake_FL..RR from
assets_src/vehicles/kestrel_gtr/wheels.py at the platform's wheel positions. Optional Cycles studio renders.
blender -b --factory-startup --python build_car_source.py -- <platform.json> <out.glb> [render_dir]
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "kestrel_gtr"))
import platform_body as PB  # noqa: E402
import platform_parts as PP  # noqa: E402
import wheels as W  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:]
cfg_path, out_glb = argv[0], argv[1]
render_dir = argv[2] if len(argv) > 2 else None
bpy.ops.wm.read_factory_settings(use_empty=True)
cfg = json.load(open(cfg_path))
P = PB.Platform(cfg)
mats = PP.materials()

body = PB.build_cage(P)
PB.subdivide(body, cfg["subd_levels"])
wheel_pos = [tuple(w) for w in cfg["wheels"]]
lip, liner = PB.arches_with_lip(body, wheel_pos, cfg["arch"]["radius_pad"], cfg["arch"]["width"])
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True)
lip.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = "Body"
body.data.materials.clear()
body.data.materials.append(mats["M_Paint"])
liner.name = "Arch_Liner"
liner.data.materials.append(mats["Arch"])

glass = PP.split_glazing(body, cfg["glazing"], mats)
surf = PP.Surface(body)
parts = PP.build_front(surf, P, mats) + PP.build_rear(surf, P, mats)
parts.append(PP.build_mirrors(surf, P, mats))
parts.append(PP.build_interior(P, mats))

# wheels and brakes: the kestrel_gtr builders at this platform's positions
fx, fw, fh = cfg["wheel_parts"]["front"]
rx, rw, rh = cfg["wheel_parts"]["rear"]
(_, fy, fr), (_, ry, rr) = cfg["wheels"][0], cfg["wheels"][2]
W.WHEELS.clear()
W.WHEELS.update({
    "wheel_FL": (fx, fy, fr, fw, fh, False), "wheel_FR": (-fx, fy, fr, fw, fh, False),
    "wheel_RL": (rx, ry, rr, rw, rh, True), "wheel_RR": (-rx, ry, rr, rw, rh, True),
})
wheels, brakes = W.build_all(mats)
for o in wheels + brakes:
    o.name = o.name[0].upper() + o.name[1:]  # Wheel_FL, Brake_FL: the names prepare_vehicle reads
    for p in o.data.polygons:
        p.use_smooth = True

objs = [o for o in bpy.data.objects if o.type == "MESH"]
# source names must not collide with the engine names prepare_vehicle creates (Blender would make M_Paint.001)
for m in list(mats.values()):
    m.name = "S_" + m.name
for o in objs:
    o.data.name = "src_" + o.name
tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
print("TRIS", json.dumps(tris), "total", sum(tris.values()))
os.makedirs(os.path.dirname(os.path.abspath(out_glb)), exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=out_glb, export_format="GLB", use_selection=True, export_apply=True,
                          export_normals=True, export_materials="EXPORT")
print("SOURCE", out_glb, os.path.getsize(out_glb))

if render_dir:
    os.makedirs(render_dir, exist_ok=True)
    sc = bpy.context.scene
    w = bpy.data.worlds.new("studio")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    sky = w.node_tree.nodes.new("ShaderNodeTexSky")
    sky.sky_type = "HOSEK_WILKIE" if hasattr(sky, "sky_type") and "HOSEK_WILKIE" in [i.identifier for i in sky.bl_rna.properties["sky_type"].enum_items] else sky.sky_type
    w.node_tree.links.new(sky.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = 0.6
    floor = bpy.data.objects.new("floor", bpy.data.meshes.new("floor"))
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=30.0)
    bm.to_mesh(floor.data)
    bm.free()
    fm = bpy.data.materials.new("floor")
    fm.use_nodes = True
    fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.05, 0.05, 0.055, 1)
    fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.35
    floor.data.materials.append(fm)
    sc.collection.objects.link(floor)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(50), 0, math.radians(35))
    sc.collection.objects.link(sun)
    for (loc, en) in (((0, 0, 6), 1500.0), ((-5, -4, 3), 600.0)):
        a = bpy.data.objects.new("area", bpy.data.lights.new("area", "AREA"))
        a.data.energy = en
        a.data.size = 4.0
        a.location = loc
        a.rotation_euler = (Vector((0, 0, 0.5)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(a)
    lb = mats["M_Lens"].node_tree.nodes["Principled BSDF"]  # review renders only: a clear lens (the game has its own)
    lb.inputs["Transmission Weight"].default_value = 1.0
    lb.inputs["Roughness"].default_value = 0.02
    gb = mats["M_Glass"].node_tree.nodes["Principled BSDF"]
    gb.inputs["Transmission Weight"].default_value = 0.85
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 48
    sc.cycles.device = "CPU"
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    sc.view_settings.view_transform = "AgX"
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.lens = 50
    views = {"front34": (4.6, -5.6, 1.5), "side": (7.2, 0.0, 0.9), "rear34": (-4.6, 5.6, 1.6), "front": (0.0, -7.5, 0.9)}
    for vn, loc in views.items():
        cam.location = loc
        cam.rotation_euler = (Vector((0, 0, 0.55)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(render_dir, "car_%s.png" % vn)
        bpy.ops.render.render(write_still=True)
print("CAR_SOURCE_DONE")
