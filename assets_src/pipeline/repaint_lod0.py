"""Re-smooths the M_Paint corner normals of a shipped car LOD0 GLB in place (geometry, UVs, colours, nodes kept).

For cars whose CC BY source GLB is not on the build machine (the vinish.dev incoming2 sources are gitignored and
absent): the same paint recipe prepare_vehicle.py applies at build time (paint_passes, paint_minor_share,
paint_unify_deg), run on the welded positions of the shipped mesh. The functions are taken from prepare_vehicle.py
itself (ast), so the two cannot drift. Mesh work only, no rendering.

Run (Blender, headless, one car per process):
  blender.exe -b --factory-startup -P assets_src/pipeline/repaint_lod0.py -- <car_id> [--passes=10 --unify=30 --minor=0.35]
Reads the copyright line from vehicle_configs/<car_id>.json, rewrites game/assets/vehicles/<car_id>/<car_id>_lod0.glb
and prints the paint noise p99 before and after (an approximation of CarPaintMetrics.noise; CI runs the real gate).
"""
import ast
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
COS_PANEL = math.cos(math.radians(30.0))  # CarPaintMetrics.PANEL_DEG


def recipe_functions():
    src = open(os.path.join(HERE, "prepare_vehicle.py"), encoding="utf-8").read()
    keep = {"smooth_paint", "unify_corners", "weight_minor_corners", "SMOOTH_COS", "SMOOTH_PASSES", "SMOOTH_NEIGHBOUR",
            "MINOR_GROUP_COS", "MINOR_ADOPT_COS"}
    body = []
    for node in ast.parse(src).body:
        if isinstance(node, ast.FunctionDef) and node.name in keep:
            body.append(node)
        elif isinstance(node, ast.Assign) and any(isinstance(t, ast.Name) and t.id in keep for t in node.targets):
            body.append(node)
    ns = {"math": math, "Vector": Vector}
    exec(compile(ast.Module(body=body, type_ignores=[]), "prepare_vehicle.py", "exec"), ns)
    return ns["smooth_paint"]


def is_paint(me, p):
    m = me.materials[p.material_index] if me.materials else None
    return m is not None and m.name.startswith("M_Paint")


def noise_p99(objs):
    """Per glTF vertex (position + normal), angle to the mean of its same-panel triangle neighbours."""
    devs = []
    for o in objs:
        me = o.data
        me.calc_loop_triangles()
        cn = [Vector(c.vector) for c in me.corner_normals]
        acc = {}
        for t in me.loop_triangles:
            if not is_paint(me, me.polygons[t.polygon_index]):
                continue
            ls = list(t.loops)
            for k in range(3):
                a = ls[k]
                key = (me.loops[a].vertex_index, tuple(round(x, 4) for x in cn[a]))
                s = acc.setdefault(key, [cn[a], Vector()])
                for m in (1, 2):
                    b = ls[(k + m) % 3]
                    if cn[a].dot(cn[b]) >= COS_PANEL:
                        s[1] += cn[b]
        devs += [math.degrees(n.angle(s.normalized())) if s.length > 0 else 0.0 for n, s in acc.values()]
    devs.sort()
    return devs[min(len(devs) - 1, int(len(devs) * 0.99))] if devs else -1.0


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    car_id = argv[0]
    opt = dict(a[2:].split("=", 1) for a in argv[1:] if a.startswith("--") and "=" in a)
    passes, unify, minor = int(opt.get("passes", 10)), float(opt.get("unify", 30)), float(opt.get("minor", 0.35))
    import json
    cfg = json.load(open(os.path.join(HERE, "vehicle_configs", car_id + ".json"), encoding="utf-8"))
    path = os.path.join(ROOT, "game", "assets", "vehicles", car_id, car_id + "_lod0.glb")
    smooth_paint = recipe_functions()

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    objs = [o for o in bpy.data.objects if o.type == "MESH" and any(m and m.name.startswith("M_Paint") for m in o.data.materials)]
    before = noise_p99(objs)
    for o in objs:
        me = o.data
        verts = [v.co.copy() for v in me.vertices]
        faces = [(list(p.vertices), "M_Paint" if is_paint(me, p) else "other") for p in me.polygons]
        out = smooth_paint(verts, faces, minor, unify, passes)
        old = [Vector(c.vector) for c in me.corner_normals]
        loops = []
        for fi, p in enumerate(me.polygons):
            if fi in out:
                loops.extend(out[fi])
            else:
                loops.extend(old[li] for li in p.loop_indices)
        me.normals_split_custom_set(loops)
        print("[repaint] %s: %d paint faces of %d" % (o.name, len(out), len(me.polygons)))
    after = noise_p99(objs)

    bpy.ops.object.select_all(action="DESELECT")
    for o in bpy.data.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_copyright=cfg["copyright"],
        export_materials="EXPORT", export_extras=False, export_apply=False, export_yup=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False,
    )
    print("REPAINT %s noise_p99 %.1f -> %.1f (passes %d unify %g minor %g)" % (car_id, before, after, passes, unify, minor))


main()
