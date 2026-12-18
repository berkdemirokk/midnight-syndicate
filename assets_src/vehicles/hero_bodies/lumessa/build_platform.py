"""Build one platform body, write a body GLB (M_Paint) and zebra renders.
blender -b --factory-startup --python build_platform.py -- <platform.json> <out_dir> [zebra]
"""
import json
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import platform_body as PB  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:]
cfg_path, out = argv[0], argv[1]
zebra = "zebra" in argv[2:]
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
cfg = json.load(open(cfg_path))
P = PB.Platform(cfg)
body = PB.build_cage(P)
PB.subdivide(body, cfg["subd_levels"])
wheels = [tuple(w) for w in cfg["wheels"]]
lip, liner = PB.arches_with_lip(body, wheels, cfg["arch"]["radius_pad"], cfg["arch"]["width"])
n_liner = len(liner.data.polygons)
# the lip is paint: join it into the body object (one M_Paint mesh, as the shipped cars)
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True)
lip.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
paint = bpy.data.materials.new("M_Paint")
paint.use_nodes = True
body.data.materials.clear()  # the boolean leaves an empty slot 0 behind
body.data.materials.append(paint)
tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
print("BODY tris %d liner faces %d dims %s" % (tris, n_liner, tuple(round(d, 3) for d in body.dimensions)))
name = cfg["platform"]
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + "_body.glb"), use_selection=True, export_format="GLB",
                          export_normals=True, export_apply=True)

if zebra:
    # glossy black body under a horizontal stripe environment: every ripple bends the stripes
    paint.node_tree.nodes.clear()
    nt = paint.node_tree
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (0.9, 0.9, 0.9, 1)  # chrome: metallic F0 is the base colour
    bsdf.inputs["Metallic"].default_value = 1.0
    bsdf.inputs["Roughness"].default_value = 0.02
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(bsdf.outputs[0], o.inputs[0])
    w = bpy.data.worlds.new("zebra")
    bpy.context.scene.world = w
    w.use_nodes = True
    wn = w.node_tree
    wn.nodes.clear()
    tc = wn.nodes.new("ShaderNodeTexCoord")
    sep = wn.nodes.new("ShaderNodeSeparateXYZ")
    mul = wn.nodes.new("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = 40.0
    sn = wn.nodes.new("ShaderNodeMath"); sn.operation = "SINE"
    gt = wn.nodes.new("ShaderNodeMath"); gt.operation = "GREATER_THAN"; gt.inputs[1].default_value = 0.0
    em = wn.nodes.new("ShaderNodeBackground")
    wo = wn.nodes.new("ShaderNodeOutputWorld")
    wn.links.new(tc.outputs["Generated"], sep.inputs[0])
    wn.links.new(sep.outputs["Z"], mul.inputs[0])
    wn.links.new(mul.outputs[0], sn.inputs[0])
    wn.links.new(sn.outputs[0], gt.inputs[0])
    wn.links.new(gt.outputs[0], em.inputs["Color"])
    wn.links.new(em.outputs[0], wo.inputs[0])
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.device = "CPU"
    sc.render.resolution_x, sc.render.resolution_y = 960, 540
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.lens = 50
    views = {"front34": (5.2, -6.0, 1.9), "side": (7.5, 0.0, 1.0), "rear34": (-5.2, 6.0, 2.0), "top": (0.01, -0.01, 9.0)}
    for vn, loc in views.items():
        cam.location = loc
        d = -__import__("mathutils").Vector(loc) + __import__("mathutils").Vector((0, 0, 0.6))
        cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(out, "zebra_%s_%s.png" % (name, vn))
        bpy.ops.render.render(write_still=True)
print("PLATFORM_DONE")
