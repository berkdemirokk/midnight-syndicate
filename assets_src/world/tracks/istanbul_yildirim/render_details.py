"""Blender preview renders of the Yildirim detail props: details_renders/<id>.png (and <id>_lod1.png, <id>_back.png).
Run: blender -b --factory-startup --python render_details.py [-- id1 id2 ...]
Cycles CPU, 48 samples, 720x450. Colours are the Blender preview colours of each material name (the CC0 plaster, wood and
concrete textures are bound by MaterialLibrary in Godot and do not show here); vertex-colour shading is shown."""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "details_renders")
os.makedirs(OUT, exist_ok=True)
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
cat = json.load(open(os.path.join(HERE, "details_out", "catalog.json")))["items"]

CAM = {  # per prop: (azimuth deg from the front (-Y), elevation deg, distance factor, target height factor)
    "yd_mosque": [(35, 14, 1.15, 0.42), (215, 14, 1.15, 0.42)],
    "yd_school_gate": [(18, 10, 1.05, 0.35)],
    "yd_bus_shelter": [(30, 12, 1.1, 0.4), (-40, 8, 1.1, 0.4)],
}


def setup(world_col=(0.55, 0.62, 0.72)):
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 48
    sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 720, 450
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (*world_col, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.1
    sc.world = w
    sc.view_settings.view_transform = "Standard"
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, -0.01))
    pl = bpy.context.object
    m = bpy.data.materials.new("ground")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.22, 0.22, 0.23, 1)
    pl.data.materials.append(m)
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.5
    so = bpy.data.objects.new("sun", sun)
    so.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
    sc.collection.objects.link(so)


def shot(glb, name, az, el, dist_f, th):
    setup()
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=glb)
    new = [o for o in bpy.data.objects if o not in before and o.type == "MESH" and "convcolonly" not in o.name]
    for o in [o for o in bpy.data.objects if o not in before and "convcolonly" in o.name]:
        bpy.data.objects.remove(o, do_unlink=True)
    pts = [o.matrix_world @ Vector(c) for o in new for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    size = max((hi - lo).length, 1.0)
    ctr = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z + (hi.z - lo.z) * th))
    a = math.radians(az)
    d = size * dist_f
    cam_loc = ctr + Vector((math.sin(a) * d * math.cos(math.radians(el)), -math.cos(a) * d * math.cos(math.radians(el)),
                            math.sin(math.radians(el)) * d))
    cam = bpy.data.cameras.new("cam")
    cam.lens = 38
    co = bpy.data.objects.new("cam", cam)
    bpy.context.scene.collection.objects.link(co)
    co.location = cam_loc
    co.rotation_euler = (ctr - cam_loc).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = co
    bpy.context.scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("[render]", name)


for it in cat:
    if args and it["id"] not in args:
        continue
    views = CAM.get(it["id"], [(32, 16, 1.25, 0.5), (212, 16, 1.25, 0.5)])
    for k, (az, el, df, th) in enumerate(views):
        shot(os.path.join(HERE, "details_out", it["file"]), it["id"] + ("" if k == 0 else "_back%d" % k), az, el, df, th)
    shot(os.path.join(HERE, "details_out", it["lod1_file"]), it["id"] + "_lod1", views[0][0], views[0][1], views[0][2], views[0][3])
