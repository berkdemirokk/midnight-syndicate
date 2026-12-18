"""Workbench contact sheet of a car GLB: 6 views. blender -b --factory-startup -P preview.py -- car.glb out_prefix"""
import bpy, sys
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:]
src, prefix = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_x, sc.render.resolution_y = 1400, 800
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "MATERIAL"
sc.display.shading.show_cavity = True
sc.display.shading.studio_light = "studio.sl" if False else sc.display.shading.studio_light
w = bpy.data.worlds.new("w"); w.color = (0.55, 0.57, 0.6); sc.world = w
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
views = {"f34": ((4.2, -5.2, 1.6), 38, (0, -0.6, .55)), "side": ((8.0, 0.0, 0.7), 32, (0, 0, .62)), "r34": ((4.2, 5.2, 1.7), 38, (0, 0.6, .6)),
         "front": ((0.0, -7.0, 0.6), 35, (0, -2, .5)), "rear": ((0.0, 7.0, 0.8), 35, (0, 2, .6)), "top": ((0.01, -0.01, 9.0), 40, (0, 0, .65)),
         "nose": ((2.3, -4.0, 0.8), 50, (0.1, -2.1, 0.45)), "tail": ((2.4, 4.4, 1.0), 50, (0.1, 1.9, 0.6)),
         "cab": ((3.4, -1.0, 1.6), 55, (0.0, 0.0, 1.0)), "flank": ((4.5, -0.6, 0.55), 40, (0, -0.3, 0.55))}
for name, (pos, lens, tg) in views.items():
    target = Vector(tg)
    cam.data.lens = lens
    cam.location = Vector(pos)
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = "%s_%s.png" % (prefix, name)
    bpy.ops.render.render(write_still=True)
