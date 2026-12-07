"""Repair the Noctra Sable LOD0 body normals in Blender.

Measured defect (director, 2026-12-06): the shipped body has 471 positions whose
duplicated vertices carry split normals more than 60 degrees apart, plus 1,325 split
30-60 degrees: the shading seam shows as broken reflection continuity along the shell.

Fix: weld only coincident vertices INSIDE the body shell (merge by distance, small
epsilon), then rebuild smooth normals with an angle limit so intentional hard edges
(shoulder crease >35 deg) stay hard. Panel gaps are real geometry gaps (boundary
edges), not coincident duplicates, so they are not welded.

Writes the repaired GLB over the runtime asset and keeps the original beside it.
"""
import bpy
import bmesh
import math
import os
import shutil
from collections import defaultdict
from mathutils import Vector

ROOT = r"C:/Users/berk/car race/.claude/worktrees/w7-vehicle"
SRC = os.path.join(ROOT, "game/assets/vehicles/noctra_sable/noctra_sable_lod0.glb")
KEEP = os.path.join(ROOT, "assets_src/vehicles/noctra_sable/repair/original_noctra_sable_lod0.glb")
OUT = SRC
WELD_EPS_M = 1e-4          # 0.1 mm: coincident seam duplicates only
SMOOTH_ANGLE_DEG = 35.0    # intentional creases (shoulder) stay hard

os.makedirs(os.path.dirname(KEEP), exist_ok=True)
if not os.path.exists(KEEP):
    shutil.copy2(SRC, KEEP)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)

report = []

def seam_stats(me):
    pos_normals = defaultdict(list)
    for poly in me.polygons:
        for li in poly.loop_indices:
            loop = me.loops[li]
            v = me.vertices[loop.vertex_index]
            key = (round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5))
            pos_normals[key].append(Vector(loop.normal))
    hard = soft = 0
    for key, ns in pos_normals.items():
        if len(ns) < 2:
            continue
        ang = max(math.degrees(ns[0].angle(n)) for n in ns[1:] if n.length > 1e-6)
        if ang > 60.0:
            hard += 1
        elif ang > 30.0:
            soft += 1
    return hard, soft

for ob in list(bpy.data.objects):
    if ob.type != 'MESH' or ob.name != 'body':
        continue
    me = ob.data
    before_hard, before_soft = seam_stats(me)
    v_before, p_before = len(me.vertices), len(me.polygons)

    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=WELD_EPS_M)
    bm.to_mesh(me)
    bm.free()
    me.update()

    # Rebuild smooth shading with an angle limit: hard edges stay hard.
    for p in me.polygons:
        p.use_smooth = True
    if hasattr(me, "set_sharp_from_angle"):
        me.set_sharp_from_angle(angle=math.radians(SMOOTH_ANGLE_DEG))
    else:
        # Blender 5.x: shade_smooth_by_angle operator on the object
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(SMOOTH_ANGLE_DEG))
    # drop the imported custom split normals so the rebuilt ones are used
    try:
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    except Exception as e:
        print("clear split normals:", e)
    me.update()

    after_hard, after_soft = seam_stats(me)
    report.append((ob.name, v_before, len(me.vertices), p_before, len(me.polygons),
                   before_hard, after_hard, before_soft, after_soft))

for r in report:
    print(f"REPAIR {r[0]}: verts {r[1]} -> {r[2]}, polys {r[3]} -> {r[4]}, "
          f"seams>60 {r[5]} -> {r[6]}, seams30-60 {r[7]} -> {r[8]}")

bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=False)
print("EXPORTED", OUT)
print("REPAIR_DONE")
