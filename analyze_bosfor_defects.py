"""Locate the single accidental normal-seam defect on each Bosfor LOD0."""
import bpy
import math
import sys
from collections import defaultdict
from mathutils import Vector

GLB = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else None
if not GLB:
    print("USAGE: blender --python this.py -- <glb>")
    sys.exit(2)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)

objs = [o for o in bpy.data.objects if o.type == "MESH"]
print("MESH_OBJECTS:", [o.name for o in objs], flush=True)
sys.stdout.flush()

for ob in objs:
    me = ob.data
    print("  MESH:", ob.name, "loops:", len(me.loops), "verts:", len(me.vertices), "polys:", len(me.polygons), flush=True)
    if len(me.loops) == 0:
        continue

    pos_normals = defaultdict(list)
    for li in range(len(me.loops)):
        l = me.loops[li]
        v = me.vertices[l.vertex_index]
        key = (round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5))
        pos_normals[key].append((li, Vector(me.corner_normals[li].vector)))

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

    defect_count = 0
    for key, ns in sorted(pos_normals.items()):
        valid = [(li, n) for li, n in ns if n.length > 1e-6]
        if len(valid) < 2:
            continue
        worst = max(math.degrees(valid[0][1].angle(n[1])) for n in valid[1:])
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
        defect_count += 1
        loop_ids = [li for li, _ in valid]
        print("  DEFECT pos=" + str(key) + " split=" + str(round(worst, 1)) + "deg faces=" + str(len(fis)) + " loops=" + str(loop_ids), flush=True)
    print("  " + ob.name + " defect_count=" + str(defect_count), flush=True)

print("DEFECT_ANALYSIS_DONE", flush=True)
