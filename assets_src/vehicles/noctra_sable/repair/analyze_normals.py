"""Deep normal/orientation analysis of a car GLB, to classify accidental vs intentional splits.

Usage:
  blender.exe --background --factory-startup --python analyze_normals.py -- <in.glb> <out.json>

For every mesh object it reports:
  - faces whose winding disagrees with their corner normals (dot < 0)
  - coincident-vertex pairs: histogram of the smallest face-normal angle (theta_f) between
    the two sides against the corner-normal angle (theta_n) there, by same/different material
  - per-vertex max split inside one vertex (loops of the same vertex)
  - island statistics incl. closed islands with negative volume
"""
import json
import math
import sys

import bpy
from mathutils import Vector

BUCKETS = [0, 10, 20, 30, 40, 50, 60, 90, 180]


def ang(a, b):
    la, lb = a.length, b.length
    if la < 1e-9 or lb < 1e-9:
        return 0.0
    return math.degrees(math.acos(max(-1.0, min(1.0, a.dot(b) / (la * lb)))))


def bucket(v):
    for i in range(len(BUCKETS) - 1):
        if v <= BUCKETS[i + 1]:
            return "%d-%d" % (BUCKETS[i], BUCKETS[i + 1])
    return "180+"


def analyze(obj, me):
    me.update()
    cn = me.corner_normals
    loops = me.loops
    polys = me.polygons
    rep = {"object": obj.name}
    loop_face = [0] * len(loops)
    for p in polys:
        for li in range(p.loop_start, p.loop_start + p.loop_total):
            loop_face[li] = p.index
    face_cn = {}
    for p in polys:
        acc = Vector()
        for li in p.loop_indices:
            acc += Vector(cn[li].vector)
        face_cn[p.index] = acc.normalized() if acc.length > 1e-12 else Vector()

    disagree = 0
    disagree_area = 0.0
    for p in polys:
        if p.normal.dot(face_cn[p.index]) < 0.0:
            disagree += 1
            disagree_area += p.area
    rep["faces_winding_vs_normal_disagree"] = disagree
    rep["faces_winding_vs_normal_disagree_area"] = round(disagree_area, 4)

    # ---- islands
    edge_faces = {}
    for p in polys:
        vs = list(p.vertices)
        for i in range(len(vs)):
            a, b = vs[i], vs[(i + 1) % len(vs)]
            edge_faces.setdefault((min(a, b), max(a, b)), []).append(p.index)
    parent = list(range(len(polys)))

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    for fs in edge_faces.values():
        if len(fs) == 2:
            ra, rb = find(fs[0]), find(fs[1])
            if ra != rb:
                parent[ra] = rb
    groups = {}
    for p in polys:
        groups.setdefault(find(p.index), []).append(p.index)
    vol = {}
    closed = {}
    for root, members in groups.items():
        v = 0.0
        cl = True
        for fi in members:
            p = polys[fi]
            vs = [me.vertices[i].co for i in p.vertices]
            for t in range(1, len(vs) - 1):
                v += vs[0].dot(vs[t].cross(vs[t + 1])) / 6.0
            pvs = list(p.vertices)
            for i in range(len(pvs)):
                a, b = pvs[i], pvs[(i + 1) % len(pvs)]
                if len(edge_faces[(min(a, b), max(a, b))]) != 2:
                    cl = False
        vol[root] = v
        closed[root] = cl
    rep["islands"] = len(groups)
    rep["closed_islands"] = sum(1 for c in closed.values() if c)
    rep["closed_islands_negative_volume"] = sum(1 for r, c in closed.items() if c and vol[r] < 0)
    rep["open_islands"] = sum(1 for c in closed.values() if not c)

    # ---- coincident vertices
    clusters = {}
    for v in me.vertices:
        k = (round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5))
        clusters.setdefault(k, []).append(v.index)
    vert_loops = {}
    for li, lp in enumerate(loops):
        vert_loops.setdefault(lp.vertex_index, []).append(li)
    vmat = {}
    for li, lp in enumerate(loops):
        vmat.setdefault(lp.vertex_index, set()).add(polys[loop_face[li]].material_index)
    cat = {}
    pair_positions = 0
    for vis in clusters.values():
        if len(vis) < 2:
            continue
        pair_positions += 1
        for i in range(len(vis)):
            for j in range(i + 1, len(vis)):
                same_mat = vmat[vis[i]] == vmat[vis[j]]
                best_tf, best_tn = None, None
                for l1 in vert_loops[vis[i]]:
                    f1 = loop_face[l1]
                    for l2 in vert_loops[vis[j]]:
                        f2 = loop_face[l2]
                        if f1 == f2:
                            continue
                        tf = ang(polys[f1].normal, polys[f2].normal)
                        tn = ang(Vector(cn[l1].vector), Vector(cn[l2].vector))
                        if best_tf is None or tf < best_tf - 1e-6 or (abs(tf - best_tf) <= 1e-6 and tn > best_tn):
                            best_tf, best_tn = tf, tn
                if best_tf is None:
                    continue
                key = ("same" if same_mat else "diff", bucket(best_tf), bucket(best_tn))
                cat[key] = cat.get(key, 0) + 1
    rep["coincident_positions"] = pair_positions
    rep["pair_categories"] = {"|".join(k): v for k, v in sorted(cat.items())}
    max_internal = 0.0
    internal_gt60 = 0
    for vi, lis in vert_loops.items():
        if len(lis) < 2:
            continue
        mx = 0.0
        for i in range(len(lis)):
            for j in range(i + 1, len(lis)):
                mx = max(mx, ang(Vector(cn[lis[i]].vector), Vector(cn[lis[j]].vector)))
        max_internal = max(max_internal, mx)
        if mx > 60.0:
            internal_gt60 += 1
    rep["verts_with_internal_split_gt60"] = internal_gt60
    rep["max_internal_split"] = round(max_internal, 2)
    return rep


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    src, dst = argv[0], argv[1]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    report = []
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            report.append(analyze(obj, obj.data))
    with open(dst, "w") as f:
        json.dump(report, f, indent=1)
    for r in report:
        print("== %s: disagree=%d area=%.3f islands=%d closed=%d closed_neg=%d open=%d internal>60=%d" % (
            r["object"], r["faces_winding_vs_normal_disagree"], r["faces_winding_vs_normal_disagree_area"],
            r["islands"], r["closed_islands"], r["closed_islands_negative_volume"], r["open_islands"],
            r["verts_with_internal_split_gt60"]))
        for k, v in r["pair_categories"].items():
            print("    %-26s %d" % (k, v))


main()
