"""Classify normal seams on every shipped car LOD0 (read-only).

A position with loops split more than 60 degrees is:
  gap    - it touches a boundary edge (panel gap / open edge): intentional
  crease - adjacent faces truly meet at more than 35 degrees: intentional hard edge
  defect - smooth-connected faces whose normals were split: accidental
Prints one line per car with a summary and the worst defect count.
"""
import bpy
import bmesh
import math
import os
from collections import defaultdict
from mathutils import Vector

ROOT = r"C:/Users/berk/car race/.claude/worktrees/w7-vehicle/game/assets/vehicles"
cars = sorted(d for d in os.listdir(ROOT) if os.path.isdir(os.path.join(ROOT, d)) and d != "shared")
rows = []
for car in cars:
    glb = os.path.join(ROOT, car, car + "_lod0.glb")
    if not os.path.exists(glb):
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    try:
        bpy.ops.import_scene.gltf(filepath=glb)
    except Exception as e:
        print("IMPORT_FAIL", car, e)
        continue
    gap = crease = defect = 0
    for ob in bpy.data.objects:
        if ob.type != "MESH":
            continue
        me = ob.data
        if len(me.loops) == 0:
            continue
        pos_normals = defaultdict(list)
        for li in range(len(me.loops)):
            l = me.loops[li]
            v = me.vertices[l.vertex_index]
            key = (round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5))
            pos_normals[key].append(Vector(me.corner_normals[li].vector))
        pos_faces = defaultdict(set)
        for poly in me.polygons:
            for vi in poly.vertices:
                v = me.vertices[vi]
                key = (round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5))
                pos_faces[key].add(poly.index)
        boundary_positions = set()
        for e in me.edges:
            a = me.vertices[e.vertices[0]]
            b = me.vertices[e.vertices[1]]
            # a boundary edge in the split sense: count faces using it
            pass
        # boundary edges via polygons: an edge used by one face only
        edge_use = defaultdict(int)
        for poly in me.polygons:
            vs = list(poly.vertices)
            for i in range(len(vs)):
                e = tuple(sorted((vs[i], vs[(i + 1) % len(vs)])))
                edge_use[e] += 1
        for e, n in edge_use.items():
            if n == 1:
                for vi in e:
                    v = me.vertices[vi]
                boundary_positions.add((round(me.vertices[e[0]].co.x, 5), round(me.vertices[e[0]].co.y, 5), round(me.vertices[e[0]].co.z, 5)))
                boundary_positions.add((round(me.vertices[e[1]].co.x, 5), round(me.vertices[e[1]].co.y, 5), round(me.vertices[e[1]].co.z, 5)))
        for key, ns in pos_normals.items():
            valid = [n for n in ns if n.length > 1e-6]
            if len(valid) < 2:
                continue
            worst = max(math.degrees(valid[0].angle(n)) for n in valid[1:])
            if worst <= 60.0:
                continue
            if key in boundary_positions:
                gap += 1
                continue
            fis = pos_faces.get(key, set())
            max_fa = 0.0
            fl = [me.polygons[i] for i in fis]
            for i in range(len(fl)):
                for j in range(i + 1, len(fl)):
                    if set(fl[i].vertices) & set(fl[j].vertices):
                        na, nb = Vector(fl[i].normal), Vector(fl[j].normal)
                        if na.length > 1e-6 and nb.length > 1e-6:
                            max_fa = max(max_fa, math.degrees(na.angle(nb)))
            if max_fa > 35.0:
                crease += 1
            else:
                defect += 1
    rows.append((car, gap, crease, defect))
    print(f"SEAMS {car}: gap={gap} crease={crease} defect={defect}")

bad = [r for r in rows if r[3] > 0]
print(f"SEAMS_TOTAL cars={len(rows)} with_defects={len(bad)} defects={sum(r[3] for r in bad)}")
for r in sorted(bad, key=lambda r: -r[3])[:10]:
    print(f"SEAMS_WORST {r[0]} defect={r[3]}")
print("CLASSIFY_ALL_DONE")
