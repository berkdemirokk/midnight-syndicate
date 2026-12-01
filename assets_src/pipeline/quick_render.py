"""Fast Workbench preview of a car GLB (front 3/4, side, rear 3/4) for shape iteration. Not evidence of in-game look.
  blender.exe -b --factory-startup -P assets_src/pipeline/quick_render.py -- <car.glb> <out_prefix>
Writes <out_prefix>_front34.png, _side.png, _rear34.png (Blender space: Z up, nose -Y)."""
import bpy
import math
import sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src, prefix = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_x, sc.render.resolution_y = 960, 540
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "MATERIAL"
sc.display.shading.show_cavity = True
sc.render.film_transparent = False
w = bpy.data.worlds.new("w")
w.color = (0.25, 0.27, 0.3)
sc.world = w
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.lens = 40
views = {"front34": (5.0, -6.2, 2.2), "side": (8.0, 0.0, 1.0), "rear34": (5.0, 6.2, 2.2)}
target = Vector((0, 0.0, 0.65))
for name, pos in views.items():
    cam.location = Vector(pos)
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = "%s_%s.png" % (prefix, name)
    bpy.ops.render.render(write_still=True)
