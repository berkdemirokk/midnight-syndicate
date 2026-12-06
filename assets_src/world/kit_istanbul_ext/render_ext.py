"""QA preview of the Istanbul facade-attachment kit: every GLB in out/ laid in a grid, rendered.
Run: blender.exe --background --factory-startup --python render_ext.py
Writes renders/ext_preview.png (Cycles CPU, low samples: a geometry check, not a beauty shot)."""
import math
import os

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
REN = os.path.join(HERE, "renders")
os.makedirs(REN, exist_ok=True)

for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

SELECT = ["ist_chimney_a", "ist_chimney_b", "ist_dormer_a", "ist_dormer_b", "ist_parapet_2m", "ist_eave_bracket",
          "ist_ridge_finial", "ist_roof_vent", "ist_roof_tank", "ist_antenna", "ist_roof_ac", "ist_podium_bay"]
names = sorted(n[:-4] for n in os.listdir(OUT) if n.endswith(".glb") and n[:-4] in SELECT)
COLS = 4
STEP_X = 3.6
STEP_Y = 3.8
SCALE = 2.0
for i, n in enumerate(names):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, n + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    gx = float(i % COLS) * STEP_X
    gy = float(i // COLS) * STEP_Y
    roots = [o for o in new if o.parent is None]
    for o in roots:
        o.location.x += gx
        o.location.y += gy
        o.scale = (SCALE, SCALE, SCALE)

row_w = float(COLS - 1) * STEP_X
row_d = float((len(names) - 1) // COLS) * STEP_Y

# clay override: this preview checks shapes, not materials (the vertex-paint look is checked in engine)
clay = bpy.data.materials.new("Clay")
clay.use_nodes = True
clay.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.75, 0.68, 0.58, 1)
for o in bpy.data.objects:
    if o.type == "MESH":
        o.data.materials.clear()
        o.data.materials.append(clay)

# world: light grey so the silhouettes read
world = bpy.data.worlds.new("W") if bpy.context.scene.world is None else bpy.context.scene.world
bpy.context.scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.78, 0.8, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.0

# ground
bpy.ops.mesh.primitive_plane_add(size=60, location=(row_w * 0.5, row_d * 0.5, -0.02))
ground = bpy.context.object
gm = bpy.data.materials.new("Ground")
gm.use_nodes = True
gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.22, 0.2, 0.18, 1)
ground.data.materials.append(gm)

# camera and light
cam_data = bpy.data.cameras.new("Cam")
cam_data.lens = 42
cam = bpy.data.objects.new("Cam", cam_data)
bpy.context.scene.collection.objects.link(cam)
cam.location = (row_w * 0.5, -9.5, 4.6)
target = Vector((row_w * 0.5, row_d * 0.5, 1.6))
direction = target - cam.location
cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
bpy.context.scene.camera = cam

sun_data = bpy.data.lights.new("Sun", "SUN")
sun_data.energy = 3.0
sun = bpy.data.objects.new("Sun", sun_data)
bpy.context.scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), math.radians(15), math.radians(30))

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 24
scene.render.resolution_x = 1600
scene.render.resolution_y = 800
scene.render.filepath = os.path.join(REN, "ext_preview.png")
bpy.ops.render.render(write_still=True)
print("EXT preview written", scene.render.filepath)
