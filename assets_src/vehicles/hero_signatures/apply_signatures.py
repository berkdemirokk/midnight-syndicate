"""Gives the three hero cars that share one generated platform (Aurelion = bosfor_yildirim, Lumessa = kestrel_vanta,
Kagero = noctra_sable) their own light signatures, on the shipped LOD GLBs in place (like
redesign_firestorm/add_projectors.py). References (AI sheets, reference only, never in the game):
assets_src/ai_generated/chatgpt/car_design/<name>_design_sheet.png.

All three: the old head lamp glass and emitters become dark smoked housing (M_Trim), so each car shows only its own lamp.
Aurelion: a razor-thin light blade in each housing ending in a small vertical projector; a full-width rear light bar
          joining the two tail lamps; the box roof scoop removed (every LOD). No wing (a wing made it the third winged
          car of the three and ran into its deck slab, review round 4).
Lumessa:  four stacked square lamps per side; two round ring tail lamps per side on a dark band (the old bar); keeps
          its active wing (the only "wing" node in the catalogue: CarVisual tilts it under braking).
Kagero:   a hooked L daytime light that wraps down into the bumper corner; C-shaped tail lamps on a dark band; keeps its
          GT wing.
Rear lamps lose their atlas UVs on LOD0-2 (car_materials then draws LED rows by projection): the three vehicle configs
carry "tail_cell": null so prepare_vehicle.py agrees, and test_car_licensed lists them in NO_TAIL_ATLAS.

Every new part joins an existing node and material (lamps -> lights_front / lights_rear, housings -> trim M_Trim with a
dark vertex colour): the LOD0 surface ratchet (test_car_validation) does not grow. The paint itself is not edited, but
the body is re-exported (Aurelion also loses the scoop islands): run the paint gate after (test_car_paint_surface).

ORDER: this edits the GLBs prepare_vehicle.py writes. A rebuild of these cars (rebuild_vehicles.py / prepare_vehicle.py)
drops it: run this script again after, then `py -3.10 tools/asset_factory.py register` for the changed GLBs.

Run (Blender, headless):
  blender.exe -b --factory-startup -P assets_src/vehicles/hero_signatures/apply_signatures.py -- <car_id> [lod ...]
A GLB already done carries the glTF extra "sig" on its body node and is skipped.
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

DARK = (0.025, 0.025, 0.028, 1.0)  ## vertex colour of housing faces: M_Trim takes its albedo from COLOR_0 (car_materials)
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
PROUD = 0.003  # lamp skin off the surface it is cast on
STEP = 0.008   # path resampling, m
MAX_EDGE = 0.03  # a lamp quad edge longer than this crosses a gap in the surface: dropped


def mat(name):
    m = bpy.data.materials.get(name)
    return m if m is not None else bpy.data.materials.new(name)


def union_bvh(objs):
    verts, polys = [], []
    for o in objs:
        if o is None:
            continue
        base = len(verts)
        mw = o.matrix_world
        verts += [mw @ v.co for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons]
    return BVHTree.FromPolygons(verts, polys)


def cast(bvh, x, z, rear):
    """Surface point and outward normal hit by a ray along the car axis at lateral x, height z."""
    o = Vector((x, 5.0 if rear else -5.0, z))
    d = Vector((0, -1.0 if rear else 1.0, 0))
    hit, n, _, _ = bvh.ray_cast(o, d, 10.0)
    if hit is None:
        return None
    if n.dot(d) > 0:
        n = -n
    return hit + n * PROUD, n


def resample(pts, step=STEP):
    out = [Vector((pts[0][0], pts[0][1]))]
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(a), Vector(b)
        k = max(1, int((b - a).length / step))
        out += [a.lerp(b, (i + 1) / k) for i in range(k)]
    return out


def orient(bm, f, outward):
    if f.normal.dot(outward) < 0:
        f.normal_flip()


def strip(bm, bvh, path, width, rear):
    """A lamp strip: the (x, z) path cast onto the front or rear surface, width across the path."""
    pts = resample(path)
    pairs = []
    for i, p in enumerate(pts):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, len(pts) - 1)]
        t = (b - a).normalized()
        nrm = Vector((-t.y, t.x)) * (width * 0.5)
        l, r = cast(bvh, p.x + nrm.x, p.y + nrm.y, rear), cast(bvh, p.x - nrm.x, p.y - nrm.y, rear)
        pairs.append((l, r))
    prev = None
    for l, r in pairs:
        # a ray through a gap lands far behind its neighbours: break the strip there (no stretched glowing quads)
        if l is None or r is None or (l[0] - r[0]).length > width * 3.0:
            prev = None
            continue
        if prev is not None and ((prev[0].co - l[0]).length > MAX_EDGE or (prev[1].co - r[0]).length > MAX_EDGE):
            prev = None
        cur = (bm.verts.new(l[0]), bm.verts.new(r[0]), (l[1] + r[1]).normalized())
        if prev is not None:
            f = bm.faces.new((prev[0], prev[1], cur[1], cur[0]))
            orient(bm, f, cur[2])
        prev = cur


def _too_long(q, limit=MAX_EDGE):
    return any((q[i].co - q[(i + 1) % 4].co).length > limit for i in range(4))


def patch(bm, bvh, cx, cz, w, h, rear, n=3):
    """A small square lamp: an n x n grid of rays over w x h, centred at (cx, cz)."""
    grid = []
    for j in range(n + 1):
        row = []
        for i in range(n + 1):
            c = cast(bvh, cx - w / 2 + w * i / n, cz - h / 2 + h * j / n, rear)
            row.append(c)
        grid.append(row)
    vs = [[bm.verts.new(c[0]) if c else None for c in row] for row in grid]
    for j in range(n):
        for i in range(n):
            q = (vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i])
            if None in q or _too_long(q):
                continue
            f = bm.faces.new(q)
            orient(bm, f, grid[j][i][1])


def ring(bm, bvh, cx, cz, r_in, r_out, rear, seg=28):
    inner, outer = [], []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        inner.append(cast(bvh, cx + math.cos(a) * r_in, cz + math.sin(a) * r_in, rear))
        outer.append(cast(bvh, cx + math.cos(a) * r_out, cz + math.sin(a) * r_out, rear))
    vi = [bm.verts.new(c[0]) if c else None for c in inner]
    vo = [bm.verts.new(c[0]) if c else None for c in outer]
    for k in range(seg):
        j = (k + 1) % seg
        q = (vo[k], vo[j], vi[j], vi[k])
        if None in q or _too_long(q, 0.05):
            continue
        f = bm.faces.new(q)
        orient(bm, f, outer[k][1])


def add_part(target, build, m_name, colour=(1.0, 1.0, 1.0, 1.0)):
    """Builds into a world-space bmesh, then appends to target (object-local) on its existing material slot. Every colour
    attribute of the target gets colour on the new faces (a missing layer reads as white: a pale glowing patch on M_Trim)."""
    bm = bmesh.new()
    build(bm)
    bm.transform(target.matrix_world.inverted())
    for ca in target.data.color_attributes:
        lay = bm.loops.layers.color.new(ca.name) if ca.domain == "CORNER" else bm.verts.layers.color.new(ca.name)
        if ca.domain == "CORNER":
            for f in bm.faces:
                for lp in f.loops:
                    lp[lay] = colour
        else:
            for v in bm.verts:
                v[lay] = colour
    me = target.data
    names = [m.name if m else "" for m in me.materials]
    if m_name not in names:
        me.materials.append(mat(m_name))
        names.append(m_name)
    idx = names.index(m_name)
    for f in bm.faces:
        f.material_index = idx
        f.smooth = False
    tmp = bpy.data.meshes.new("tmp")
    bm.to_mesh(tmp)
    bm.free()
    bm2 = bmesh.new()
    bm2.from_mesh(me)
    bm2.from_mesh(tmp)
    bm2.to_mesh(me)
    bm2.free()
    bpy.data.meshes.remove(tmp)


def move_faces(src, dst, m_name, pred=None):
    """Moves src faces (all, or those whose material passes pred) into dst on material m_name."""
    bm = bmesh.new()
    bm.from_mesh(src.data)
    names = [m.name if m else "" for m in src.data.materials]
    take = [f for f in bm.faces if pred is None or pred(names[f.material_index] if f.material_index < len(names) else "")]
    if not take:
        bm.free()
        return 0
    cp = bmesh.new()
    vmap = {}
    for f in take:
        vs = []
        for v in f.verts:
            if v not in vmap:
                vmap[v] = cp.verts.new(src.matrix_world @ v.co)
            vs.append(vmap[v])
        try:
            cp.faces.new(vs)
        except ValueError:
            pass
    n = len(cp.faces)
    bmesh.ops.delete(bm, geom=take, context="FACES_ONLY")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(src.data)
    bm.free()
    add_part(dst, lambda b: _copy_into(b, cp), m_name, DARK)
    cp.free()
    return n


def _copy_into(b, cp):
    vm = {}
    for v in cp.verts:
        vm[v] = b.verts.new(v.co)
    for f in cp.faces:
        b.faces.new([vm[v] for v in f.verts])


def delete_islands(obj, inside):
    """Deletes connected islands whose world bounding box passes inside(min, max)."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    mw = obj.matrix_world
    seen, kill = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        comp, stack = [], [v]
        seen.add(v.index)
        while stack:
            a = stack.pop()
            comp.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in seen:
                    seen.add(b.index)
                    stack.append(b)
        ps = [mw @ c.co for c in comp]
        mn = Vector((min(p.x for p in ps), min(p.y for p in ps), min(p.z for p in ps)))
        mx = Vector((max(p.x for p in ps), max(p.y for p in ps), max(p.z for p in ps)))
        if inside(mn, mx):
            kill += comp
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    return len(kill)



# ---------------------------------------------------------------- per car

def dark_housings(o):
    """Old head lamp glass and emitters -> dark M_Trim in trim; old rear emitters too when rear is set."""
    n = move_faces(o["lights_front"], o["trim"], "M_Trim") if "lights_front" in o else 0
    print("[sig] old head lamp faces to dark housing:", n)


def plain_rear(lr):
    """The new rear lamps have no atlas UVs: without a UV layer car_materials draws them as LED rows by projection."""
    while lr.data.uv_layers:
        lr.data.uv_layers.remove(lr.data.uv_layers[0])


def aurelion(o, lod):
    body, trim = o["body"], o["trim"]
    # the box roof scoop: paint islands over the windscreen header and its trim lip (every LOD: the race shadow is LOD2)
    k = delete_islands(body, lambda mn, mx: mn.z > 1.02 and abs(mn.x) < 0.19 and abs(mx.x) < 0.19 and mn.y > -0.22 and mx.y < 0.52)
    k += delete_islands(trim, lambda mn, mx: mn.z > 1.02 and abs(mn.x) < 0.19 and abs(mx.x) < 0.19 and mn.y > -0.24 and mx.y < 0.52)
    print("[sig] roof scoop verts removed:", k)
    if "lights_front" in o:
        lf = o["lights_front"]
        dark_housings(o)
        bvh = union_bvh([body, trim])
        for s in (-1.0, 1.0):
            blade = [(s * x / 100.0, 0.585 + 0.025 * ((x - 42) / 38.0) ** 2) for x in range(42, 81, 2)]
            add_part(lf, lambda bm: strip(bm, bvh, blade, 0.016, False), "M_LightFront")
            add_part(lf, lambda bm: strip(bm, bvh, [(s * 0.815, 0.52), (s * 0.815, 0.60)], 0.018, False), "M_LightFront")
    lr = o.get("lights_rear")
    if lr is not None and "M_LightRear" in [m.name for m in lr.data.materials if m]:
        bvr = union_bvh([body, trim, lr])
        add_part(lr, lambda bm: strip(bm, bvr, [(-0.62, 0.752), (0.62, 0.752)], 0.012, True), "M_LightRear")
        plain_rear(lr)
    return True


def lumessa(o, lod):
    lr = o["lights_rear"]
    if "M_LightRear" not in [m.name for m in lr.data.materials if m]:
        return False  # LOD3: the rear lamp is plain glass
    body, trim = o["body"], o["trim"]
    if "lights_front" in o:
        lf = o["lights_front"]
        dark_housings(o)
        bvh = union_bvh([body, trim])
        for s in (-1.0, 1.0):
            for k in range(4):
                add_part(lf, lambda bm: patch(bm, bvh, s * 0.745, 0.505 + k * 0.05, 0.036, 0.036, False), "M_LightFront")
    print("[sig] old rear lamp to dark band:", move_faces(lr, trim, "M_Trim"))
    bvr = union_bvh([body, trim])
    for s in (-1.0, 1.0):
        for cx in (0.43, 0.58):  # 0.645 sat on the corner curve: rays missed and the outer rings broke open
            add_part(lr, lambda bm: ring(bm, bvr, s * cx, 0.715, 0.02, 0.05, True), "M_LightRear")
    plain_rear(lr)
    return True


def kagero(o, lod):
    lr = o["lights_rear"]
    if "M_LightRear" not in [m.name for m in lr.data.materials if m]:
        return False
    body, trim = o["body"], o["trim"]
    if "lights_front" in o:
        lf = o["lights_front"]
        dark_housings(o)
        bvh = union_bvh([body, trim])
        for s in (-1.0, 1.0):
            hook = [(s * 0.50, 0.668), (s * 0.70, 0.655), (s * 0.79, 0.636), (s * 0.815, 0.60), (s * 0.82, 0.50), (s * 0.815, 0.42)]
            add_part(lf, lambda bm: strip(bm, bvh, hook, 0.016, False), "M_LightFront")
    print("[sig] old rear lamp to dark band:", move_faces(lr, trim, "M_Trim"))
    bvr = union_bvh([body, trim])
    for s in (-1.0, 1.0):
        c = [(s * 0.34, 0.715), (s * 0.34, 0.758), (s * 0.70, 0.758), (s * 0.775, 0.735), (s * 0.79, 0.715),
             (s * 0.775, 0.695), (s * 0.70, 0.672), (s * 0.34, 0.672), (s * 0.34, 0.715)]
        add_part(lr, lambda bm: strip(bm, bvr, c, 0.014, True), "M_LightRear")
    plain_rear(lr)
    return True


CARS = {"bosfor_yildirim": aurelion, "kestrel_vanta": lumessa, "noctra_sable": kagero}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    car = argv[0]
    lods = [int(a) for a in argv[1:]] or [0, 1, 2, 3]
    cfg = json.load(open(os.path.join(ROOT, "assets_src", "pipeline", "vehicle_configs", car + ".json"), encoding="utf-8"))
    for lod in lods:
        path = os.path.join(ROOT, "game", "assets", "vehicles", car, "%s_lod%d.glb" % (car, lod))
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=path)
        o = {ob.name: ob for ob in bpy.data.objects if ob.type == "MESH"}
        missing = [k for k in ("body", "trim", "lights_rear") if k not in o]
        if missing:
            print("[sig] skip lod%d: no %s" % (lod, missing))
            continue
        if o["body"].get("sig") == 1:
            print("[sig] skip lod%d: already applied" % lod)
            continue
        print("[sig] %s lod%d nodes %s" % (car, lod, sorted(o)))
        if not CARS[car](o, lod):
            print("[sig] lod%d: nothing to change" % lod)
            continue
        o["body"]["sig"] = 1
        bpy.ops.object.select_all(action="DESELECT")
        for ob in bpy.data.objects:
            ob.select_set(True)
        bpy.ops.export_scene.gltf(
            filepath=path, export_format="GLB", use_selection=True, export_copyright=cfg["copyright"],
            export_materials="EXPORT", export_extras=True, export_apply=False, export_yup=True,
            export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        )
        print("[sig] wrote", path)


main()
