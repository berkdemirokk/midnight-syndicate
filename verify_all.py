"""Verify a Bosfor LOD0 GLB has no accidental normal defects (boundary gaps excluded)."""
import bpy
import math
import sys
from collections import defaultdict
from mathutils import Vector

GLB = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else None

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)

total_defects = 0
exhaust_defect = False
for ob in bpy.data.objects:
    if ob.type != "MESH":
        continue
    me = ob.data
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

    edge_use = defaultdict(int)
    for poly in me.polygons:
        vs = list(poly.vertices)
        for i in range(len(vs)):
            e = tuple(sorted((vs[i], vs[(i + 1) % len(vs)])))
            edge_use[e] += 1
    boundary_positions = set()
    for e, n in edge_use.items():
        if n == 1:
            for vi in e:
                v = me.vertices[vi]
                boundary_positions.add((round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5)))

    for key, ns in pos_normals.items():
        valid = [n for n in ns if n.length > 1e-6]
        if len(valid) < 2:
            continue
        worst = max(math.degrees(valid[0].angle(n)) for n in valid[1:])
        if worst <= 60.0:
            continue
        if key in boundary_positions:
            continue
        fis = sorted(pos_faces.get(key, set()))
        fl = [me.polygons[i] for i in fis]
        max_fa = 0.0
        for i in range(len(fl)):
            for j in range(i + 1, len(fl)):
                if set(fl[i].vertices) & set(fl[j].vertices):
                    na, nb = Vector(fl[i].normal), Vector(fl[j].normal)
                    if na.length > 1e-6 and nb.length > 1e-6:
                        max_fa = max(max_fa, math.degrees(na.angle(nb)))
        if max_fa > 35.0:
            continue
        total_defects += 1
        if ob.name.lower() == "exhaust":
            exhaust_defect = True
        if total_defects <= 5:
            print("  DEFECT", ob.name, "pos=" + str(key) + " split=" + str(round(worst, 1)) + "deg")

print("RESULT", "total_defects=" + str(total_defects), "exhaust_defect=" + str(exhaust_defect))
print("VERIFY_DONE")
