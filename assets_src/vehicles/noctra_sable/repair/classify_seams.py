"""Classify the remaining hard normal seams on the repaired Noctra LOD0 body.

For every position whose duplicated loops carry normals more than 60 degrees apart:
  gap      - the faces at that position touch a boundary edge (panel gap / open edge): intentional
  crease   - the faces meet with a real geometric angle above the smooth limit: intentional hard edge
  defect   - the faces are smooth-connected but their normals were split: accidental, repair it
Read-only; prints counts and a few examples.
"""
import bpy
import bmesh
import math
from collections import defaultdict
from mathutils import Vector

GLB = r"C:/Users/berk/car race/.claude/worktrees/w7-vehicle/game/assets/vehicles/noctra_sable/noctra_sable_lod0.glb"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)
ob = bpy.data.objects["body"]
me = ob.data
bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
bm.faces.ensure_lookup_table()

# map position -> loop normals (precomputed once)
pos_normals = defaultdict(list)
for li in range(len(me.loops)):
    l = me.loops[li]
    v = me.vertices[l.vertex_index]
    key = (round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5))
    pos_normals[key].append(Vector(me.corner_normals[li].vector))

# map position -> faces and loops
pos_faces = defaultdict(set)
for f in bm.faces:
    for v in f.verts:
        key = (round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5))
        pos_faces[key].add(f.index)

gap = crease = defect = 0
examples = []
for key, fis in pos_faces.items():
    faces = [bm.faces[i] for i in fis]
    # loop normals at this position
    ns = pos_normals[key]
    if len(ns) < 2:
        continue
    valid = [n for n in ns if n.length > 1e-6]
    if len(valid) < 2:
        continue
    worst = max(math.degrees(valid[0].angle(n)) for n in valid[1:])
    if worst <= 60.0:
        continue
    # boundary edge among these faces?
    has_boundary = any(e.is_boundary for f in faces for e in f.edges)
    # real geometric crease: max angle between adjacent face normals in this cluster
    max_face_angle = 0.0
    for i in range(len(faces)):
        for j in range(i + 1, len(faces)):
            a, b = faces[i], faces[j]
            if set(v.index for v in a.verts) & set(v.index for v in b.verts):
                if a.normal.length > 1e-6 and b.normal.length > 1e-6:
                    max_face_angle = max(max_face_angle, math.degrees(a.normal.angle(b.normal)))
    if has_boundary:
        gap += 1
    elif max_face_angle > 35.0:
        crease += 1
    else:
        defect += 1
        if len(examples) < 8:
            examples.append((key, round(worst, 1), round(max_face_angle, 1), len(faces)))
print(f"CLASSIFY gap={gap} crease={crease} defect={defect} total={gap+crease+defect}")
for e in examples:
    print("  defect example pos=%s worst_split=%.1f max_face_angle=%.1f faces=%d" % e)
bm.free()
print("CLASSIFY_DONE")
