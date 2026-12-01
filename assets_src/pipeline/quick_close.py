"""Workbench close-up of a car GLB from an arbitrary camera (shape debugging).
  blender.exe -b --factory-startup -P assets_src/pipeline/quick_close.py -- <car.glb> <out.png> cx cy cz tx ty tz [lens]
Blender space: Z up, nose -Y."""
import bpy
import sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src, out = argv[0], argv[1]
v = [float(x) for x in argv[2:8]]
lens = float(argv[8]) if len(argv) > 8 else 50.0
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_x, sc.render.resolution_y = 960, 540
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "MATERIAL"
w = bpy.data.worlds.new("w")
w.color = (0.25, 0.27, 0.3)
sc.world = w
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.lens = lens
cam.location = Vector(v[:3])
cam.rotation_euler = (Vector(v[3:6]) - cam.location).to_track_quat("-Z", "Y").to_euler()
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
