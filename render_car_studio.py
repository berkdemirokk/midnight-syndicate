"""Studio render of a car GLB, one fixed rig, for before/after comparison.

blender --background --factory-startup --python render_car_studio.py -- <glb> <out_prefix>
"""
import bpy
import math
import os
import sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
GLB, PREFIX = argv[0], argv[1]
OUT = os.path.dirname(PREFIX)
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)

# bounding box of all meshes
pts = []
for ob in bpy.data.objects:
    if ob.type == 'MESH':
        for c in ob.bound_box:
            pts.append(ob.matrix_world @ Vector(c))
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
ctr = (lo + hi) / 2
size = max((hi - lo).length, 1.0)

# floor
bpy.ops.mesh.primitive_plane_add(size=size * 6, location=(ctr.x, ctr.y, lo.z - 0.001))
floor = bpy.context.active_object
fm = bpy.data.materials.new("Floor")
fm.use_nodes = True
bsdf = fm.node_tree.nodes["Principled BSDF"]
bsdf.inputs["Base Color"].default_value = (0.03, 0.03, 0.035, 1)
bsdf.inputs["Roughness"].default_value = 0.18
floor.data.materials.append(fm)

# world
w = bpy.data.worlds.new("W")
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.012, 0.014, 0.02, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
bpy.context.scene.world = w

# three area lights: cool key, long strip side, warm rim
def area(name, loc, rot, energy, color, size_x, size_y):
    d = bpy.data.lights.new(name, 'AREA')
    d.energy = energy
    d.color = color
    d.size = size_x
    d.shape = 'RECTANGLE'
    d.size_y = size_y
    ob = bpy.data.objects.new(name, d)
    bpy.context.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    return ob

L = size
area("Key", (ctr.x - L * 0.9, ctr.y - L * 0.7, ctr.z + L * 1.2), (math.radians(48), 0, math.radians(-36)), 900 * L * L, (0.92, 0.96, 1.0), L * 1.2, L * 0.6)
area("Strip", (ctr.x - L * 1.4, ctr.y, ctr.z + L * 0.35), (math.radians(75), 0, math.radians(-90)), 500 * L * L, (1.0, 0.97, 0.94), L * 1.6, L * 0.22)
area("Rim", (ctr.x + L * 0.9, ctr.y + L * 0.9, ctr.z + L * 0.8), (math.radians(55), 0, math.radians(140)), 700 * L * L, (1.0, 0.82, 0.6), L * 0.9, L * 0.5)

# camera
cam_data = bpy.data.cameras.new("Cam")
cam_data.lens = 60
cam = bpy.data.objects.new("Cam", cam_data)
bpy.context.collection.objects.link(cam)
bpy.context.scene.camera = cam

sc = bpy.context.scene
sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x = 1200
sc.render.resolution_y = 675
sc.render.film_transparent = False
try:
    sc.eevee.taa_render_samples = 32
except Exception:
    pass

views = {
    "front34": (Vector((-1.35, -1.5, 0.55)), 0),
    "rear34": (Vector((1.35, 1.5, 0.55)), 0),
    "side": (Vector((-2.0, 0.0, 0.3)), 0),
    "zebra": (Vector((-1.1, -1.3, 0.9)), 1),
}
for name, (dirv, zebra) in views.items():
    pos = ctr + dirv * size * 0.75
    cam.location = pos
    look = ctr - pos
    cam.rotation_euler = look.to_track_quat('-Z', 'Y').to_euler()
    # zebra: swap the strip for a black/white striped emissive panel to show reflection continuity
    strip = bpy.data.objects["Strip"]
    if zebra:
        img = bpy.data.images.new("Zebra", 512, 512)
        px = []
        for y in range(512):
            for x in range(512):
                v = 1.0 if ((x // 32) % 2 == 0) else 0.02
                px.extend((v, v, v, 1.0))
        img.pixels = px
        zm = bpy.data.materials.new("ZebraMat")
        zm.use_nodes = True
        nt = zm.node_tree
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        em = nt.nodes.new("ShaderNodeEmission")
        em.inputs["Strength"].default_value = 6.0
        nt.links.new(tex.outputs["Color"], em.inputs["Color"])
        out_n = nt.nodes["Material Output"]
        nt.links.new(em.outputs["Emission"], out_n.inputs["Surface"])
        strip.data.materials.clear()
        strip.data.materials.append(zm)
        strip.data.shape = 'RECTANGLE'
        strip.data.size = size * 1.4
        strip.data.size_y = size * 0.5
    sc.render.filepath = f"{PREFIX}{name}.png"
    bpy.ops.render.render(write_still=True)
    print("RENDERED", sc.render.filepath)
print("RENDER_DONE")
