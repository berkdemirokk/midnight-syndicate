"""Repair the single exhaust-mesh normal defect on each Bosfor LOD0.

Process:
  1. Weld coincident shell verts only near the defect position (remove_doubles).
  2. Clear custom split normals (customdata_custom_splitnormals_clear).
  3. Set all exhaust polygons to smooth shading.
  4. Export GLB WITH normals (default) so tangents are preserved.

Usage: blender --background --factory-startup --python this.py -- <glb_in> <glb_out>
"""
import bpy
import bmesh
import math
import sys
from mathutils import Vector

if "--" not in sys.argv:
    print("USAGE: blender --python this.py -- <glb_in> <glb_out>")
    sys.exit(2)
a = sys.argv.index("--")
GLB_IN, GLB_OUT = sys.argv[a + 1], sys.argv[a + 2]

TARGET = Vector((0.34, 0.04, 1.12))
RADIUS = 0.08

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB_IN)

objs = [o for o in bpy.data.objects if o.type == "MESH"]
exhaust = None
for ob in objs:
    if ob.name.lower() == "exhaust":
        exhaust = ob
        break
if exhaust is None:
    print("NO_EXHAUST_MESH", GLB_IN)
    sys.exit(1)

me = exhaust.data
tris_before = len(me.polygons)
verts_before = len(me.vertices)
mats_before = [m.name for m in me.materials]

context = bpy.context
bpy.ops.object.select_all(action="DESELECT")
exhaust.select_set(True)
context.view_layer.objects.active = exhaust
bpy.ops.object.mode_set(mode="EDIT")

# 1. Weld coincident shell verts near the defect position.
bm = bmesh.from_edit_mesh(me)
mw = exhaust.matrix_world
for v in bm.verts:
    v.select = (mw @ v.co - TARGET).length < RADIUS
bm.select_flush(True)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)

# 2. Clear custom split normals.
bpy.ops.mesh.customdata_custom_splitnormals_clear()

bmesh.update_edit_mesh(me)
bpy.ops.object.mode_set(mode="OBJECT")

# 3. Smooth-shade all exhaust polygons.
for p in me.polygons:
    p.use_smooth = True
me.update()

print("EXHAUST_REPAIRED", GLB_IN)
print("has_custom_normals:", me.has_custom_normals)
print("tris_before=" + str(tris_before) + " tris_after=" + str(len(me.polygons)))
print("verts_before=" + str(verts_before) + " verts_after=" + str(len(me.vertices)))
print("materials_preserved=" + str([m.name for m in me.materials] == mats_before))

# 4. Export WITH normals (default) so tangents are preserved.
bpy.ops.export_scene.gltf(filepath=GLB_OUT, export_format="GLB")
print("EXPORTED", GLB_OUT)
