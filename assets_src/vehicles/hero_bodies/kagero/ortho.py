"""Orthographic Workbench renders aligned to the design-sheet crops (side 409 px/m, front/rear 618 px/m).
blender -b --factory-startup -P ortho.py -- car.glb out_prefix"""
import bpy, sys, math
argv = sys.argv[sys.argv.index("--") + 1:]
src, prefix = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.film_transparent = True
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "SINGLE"
sc.display.shading.single_color = (0.9, 0.2, 0.2)
sc.view_settings.view_transform = "Standard"
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = "ORTHO"
def shot(name, loc, rot, res, scale):
    cam.location = loc; cam.rotation_euler = rot
    cam.data.ortho_scale = scale
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.filepath = "%s_%s.png" % (prefix, name)
    bpy.ops.render.render(write_still=True)
shot("side", (10, -0.0996, 0.699), (math.radians(90), 0, math.radians(90)), (1890, 660), 1890 / 422.0)
