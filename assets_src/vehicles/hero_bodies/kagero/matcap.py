import bpy, sys
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:]
src, prefix = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_x, sc.render.resolution_y = 1400, 800
sh = sc.display.shading
sh.light = "MATCAP"
sh.studio_light = "check_rim_dark.exr" if "check_rim_dark.exr" in [s.name for s in bpy.context.preferences.studio_lights] else sh.studio_light
sh.color_type = "SINGLE"; sh.single_color = (0.75, 0.75, 0.78)
w = bpy.data.worlds.new("w"); w.color = (0.3, 0.3, 0.33); sc.world = w
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
views = {"f34": (5.0, -6.0, 1.9), "r34": (5.0, 6.0, 2.0), "side": (9.0, 0.0, 0.8), "top34": (3.0, -4.0, 5.0)}
target = Vector((0, 0.0, 0.65))
cam.data.lens = 42
for name, pos in views.items():
    cam.location = Vector(pos)
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = "%s_mc_%s.png" % (prefix, name)
    bpy.ops.render.render(write_still=True)
print([s.name for s in bpy.context.preferences.studio_lights if s.type=='MATCAP'][:30])
