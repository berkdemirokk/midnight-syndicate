"""Adds real modelled detail to a source vehicle GLB (the Lodos vintage cars) and writes a GLB that is the car's
source_file for prepare_vehicle.py. Everything added uses a material the object already carries (Chrome), so the
surface and draw count of every LOD stays as it was. Source and result are CC BY 4.0 (vinish.dev), "modified".

Run (Blender, headless):
  blender.exe -b --factory-startup --disable-autoexec -P assets_src/pipeline/detail_vehicle.py -- vintage <source.glb> <out.glb>

Space: Blender, Z up, nose -Y, wheel axles along X (source of the vinish cars).
What is added (preset "vintage"):
  - headlamp and tail lamp: a chrome bezel ring around the base of every Lamp_Glass / Lens_Red island, and a chrome
    centre stud on the headlamps
  - radiator: a chrome shell frame and vertical chrome slats laid on the Grille_Dark face (ray-fitted to its depth)
  - wheels: a chrome hub-cap dome, a chrome rim bead ring and six lug nuts on the outer face of every Wheel_* object
  - windscreen: a chrome frame (top, bottom and the two posts) on the Glass island that leans forward the most
"""
import math
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

CHROME = "Chrome"


def mat_index(me, name):
    for i, m in enumerate(me.materials):
        if m and m.name == name:
            return i
    return -1


def islands(bm, idx):
    """Connected groups (by shared vertices) of the faces with material idx."""
    faces = [f for f in bm.faces if f.material_index == idx]
    seen, out = set(), []
    for f in faces:
        if f.index in seen:
            continue
        stack, grp = [f], []
        seen.add(f.index)
        while stack:
            g = stack.pop()
            grp.append(g)
            for v in g.verts:
                for h in v.link_faces:
                    if h.material_index == idx and h.index not in seen:
                        seen.add(h.index)
                        stack.append(h)
        out.append(grp)
    return out


def basis(n):
    n = n.normalized()
    a = Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((1, 0, 0))
    u = n.cross(a).normalized()
    return u, n.cross(u).normalized(), n


def finish(bm, new_faces, mat, smooth=True):
    for f in new_faces:
        f.material_index = mat
        f.smooth = smooth


def torus(bm, centre, normal, major, minor, mat, segs=28, ring=6):
    u, v, n = basis(normal)
    rings = []
    for i in range(segs):
        a = 2 * math.pi * i / segs
        d = u * math.cos(a) + v * math.sin(a)
        c = centre + d * major
        rings.append([bm.verts.new(c + d * (minor * math.cos(b)) + n * (minor * math.sin(b))) for b in
                      (2 * math.pi * j / ring for j in range(ring))])
    fs = []
    for i in range(segs):
        a, b = rings[i], rings[(i + 1) % segs]
        for j in range(ring):
            fs.append(bm.faces.new((a[j], a[(j + 1) % ring], b[(j + 1) % ring], b[j])))
    finish(bm, fs, mat)


def box(bm, centre, size, mat, rot=None):
    geom = bmesh.ops.create_cube(bm, size=1.0)["verts"]
    bmesh.ops.scale(bm, vec=size, verts=geom)
    if rot is not None:
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=rot, verts=geom)
    bmesh.ops.translate(bm, vec=centre, verts=geom)
    finish(bm, {f for g in geom for f in g.link_faces}, mat, smooth=False)


def dome(bm, centre, axis, radius, flat, mat):
    """A flattened sphere (hub cap) whose short axis runs along axis."""
    geom = bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=10, radius=radius)["verts"]
    u, v, n = basis(axis)
    m = Matrix((u, v, n)).transposed()  # columns: local x -> u, y -> v, z -> n
    bmesh.ops.scale(bm, vec=(1, 1, flat), verts=geom)
    bmesh.ops.transform(bm, matrix=m, verts=geom, space=Matrix.Identity(4))
    bmesh.ops.translate(bm, vec=centre, verts=geom)
    finish(bm, {f for g in geom for f in g.link_faces}, mat)


def cylinder(bm, centre, axis, radius, depth, mat, segs=10):
    geom = bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=radius, radius2=radius, depth=depth)["verts"]
    u, v, n = basis(axis)
    bmesh.ops.transform(bm, matrix=Matrix((u, v, n)).transposed(), verts=geom, space=Matrix.Identity(4))
    bmesh.ops.translate(bm, vec=centre, verts=geom)
    finish(bm, {f for g in geom for f in g.link_faces}, mat)


def island_axis(grp):
    n = Vector()
    for f in grp:
        n += f.normal * f.calc_area()
    return n.normalized() if n.length > 1e-9 else Vector((0, -1, 0))


def lamp_bezels(bm, me, glass_name, studs):
    gi, ci = mat_index(me, glass_name), mat_index(me, CHROME)
    if gi < 0 or ci < 0:
        return 0
    count = 0
    for grp in islands(bm, gi):
        verts = {v for f in grp for v in f.verts}
        if len(verts) < 12:
            continue
        n = island_axis(grp)
        centre = sum((v.co for v in verts), Vector()) / len(verts)
        ts = [(v.co - centre).dot(n) for v in verts]
        t_min = min(ts)
        base = [v for v, t in zip(verts, ts) if t < t_min + 0.02]
        bc = sum((v.co for v in base), Vector()) / len(base)
        radius = sum(((v.co - bc) - n * (v.co - bc).dot(n)).length for v in base) / len(base)
        if not 0.02 < radius < 0.3:
            continue
        torus(bm, bc, n, radius * 1.04, 0.011, ci)
        if studs:
            tip = max(verts, key=lambda v: (v.co - centre).dot(n)).co
            dome(bm, tip - n * 0.004, n, 0.022, 0.5, ci)
        count += 1
    return count


def grille(bm, me):
    gi, ci = mat_index(me, "Grille_Dark"), mat_index(me, CHROME)
    if gi < 0 or ci < 0:
        return 0
    done = 0
    for grp in islands(bm, gi):
        verts = [v.co.copy() for f in grp for v in f.verts]
        mn = Vector((min(p.x for p in verts), min(p.y for p in verts), min(p.z for p in verts)))
        mx = Vector((max(p.x for p in verts), max(p.y for p in verts), max(p.z for p in verts)))
        w, h = mx.x - mn.x, mx.z - mn.z
        if mn.y > -1.2 or not (0.18 < w < 0.9 and 0.15 < h < 0.9):  # the radiator face only: at the nose, a sensible size
            continue
        tree = BVHTree.FromBMesh(bm, epsilon=0.0)
        cz = (mn.z + mx.z) / 2

        def depth(x, z):
            hit = tree.ray_cast(Vector((x, mn.y - 1.0, z)), Vector((0, 1, 0)), 1.2)
            return (hit[0].y if hit[0] is not None else mn.y)

        n = max(5, int(w / 0.032))
        for i in range(n):
            x = mn.x + w * (i + 0.5) / n
            box(bm, Vector((x, depth(x, cz) - 0.004, cz)), Vector((0.007, 0.012, h * 0.92)), ci)
        t = 0.016
        for z in (mn.z - t / 2, mx.z + t / 2):
            box(bm, Vector(((mn.x + mx.x) / 2, depth((mn.x + mx.x) / 2, cz) - 0.006, z)), Vector((w + 2 * t, 0.02, t)), ci)
        for x in (mn.x - t / 2, mx.x + t / 2):
            box(bm, Vector((x, depth((mn.x + mx.x) / 2, cz) - 0.006, cz)), Vector((t, 0.02, h + 2 * t)), ci)
        done += 1
    return done


def windscreen(bm, me):
    gi, ci = mat_index(me, "Glass"), mat_index(me, CHROME)
    if gi < 0 or ci < 0:
        return 0
    best = None
    for grp in islands(bm, gi):
        n = island_axis(grp)
        if n.y < -0.35 and abs(n.x) < 0.3 and n.z > 0.2:  # faces forward and up: the windscreen
            area = sum(f.calc_area() for f in grp)
            if best is None or area > best[0]:
                best = (area, grp, n)
    if best is None:
        return 0
    _a, grp, n = best
    pts = [v.co.copy() for f in grp for v in f.verts]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    u, v, nn = basis(n)
    # pane plane: across = X, up the pane = the in-plane vector closest to Z
    up = (Vector((0, 0, 1)) - nn * nn.z).normalized()
    across = Vector((1, 0, 0))
    ctr = (mn + mx) / 2
    w = mx.x - mn.x
    top = max(pts, key=lambda p: p.z)
    bot = min(pts, key=lambda p: p.z)
    length = (top - bot).dot(up)
    t = 0.022
    rot = Matrix((across, up, nn)).transposed()
    for z_pt in (top, bot):
        box(bm, Vector((ctr.x, z_pt.y, z_pt.z)) + nn * 0.004, Vector((w + t, t, t)), ci, rot=rot)
    for x in (mn.x, mx.x):
        mid = (top + bot) / 2
        box(bm, Vector((x, mid.y, mid.z)) + nn * 0.004, Vector((t, length * 1.0, t)), ci, rot=rot)
    return 1


def wheel_detail(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    ci = mat_index(ob.data, CHROME)
    if ci < 0:
        bm.free()
        return 0
    xs = [v.co.x for v in bm.verts]
    sgn = 1.0 if (min(xs) + max(xs)) > 0 else -1.0
    outer = max(abs(x) for x in xs)
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    cy, cz = (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2
    rad = (max(zs) - min(zs)) / 2
    axis = Vector((sgn, 0, 0))
    face_x = outer - 0.005
    # the chrome part of the wheel: radius of its outermost ring decides where the rim bead goes
    chrome_r = max(math.hypot(v.co.y - cy, v.co.z - cz) for f in bm.faces if f.material_index == ci for v in f.verts)
    dome(bm, Vector((sgn * face_x, cy, cz)), axis, rad * 0.16, 0.45, ci)
    torus(bm, Vector((sgn * (face_x - 0.004), cy, cz)), axis, min(chrome_r, rad * 0.78) * 0.97, 0.008, ci, segs=36)
    for k in range(6):
        a = 2 * math.pi * k / 6
        cylinder(bm, Vector((sgn * (face_x - 0.003), cy + math.cos(a) * rad * 0.24, cz + math.sin(a) * rad * 0.24)), axis,
                 0.011, 0.014, ci, segs=8)
    bm.to_mesh(ob.data)
    bm.free()
    return 1


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    preset, src, out = argv[0], argv[1], argv[2]
    assert preset == "vintage"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    for o in bpy.data.objects:
        o.data = o.data.copy()
        o.data.transform(o.matrix_world)
        o.matrix_world = Matrix.Identity(4)
        o.parent = None
    wheels = [o for o in bpy.data.objects if o.name.startswith("Wheel_")]
    body = max((o for o in bpy.data.objects if o not in wheels), key=lambda o: len(o.data.vertices))
    me = body.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    n_head = lamp_bezels(bm, me, "Lamp_Glass", True)
    n_tail = lamp_bezels(bm, me, "Lens_Red", False)
    n_grille = grille(bm, me)
    n_screen = windscreen(bm, me)
    bm.to_mesh(me)
    bm.free()
    n_wheels = sum(wheel_detail(w) for w in wheels)
    print("DETAIL head=%d tail=%d grille=%d screen=%d wheels=%d" % (n_head, n_tail, n_grille, n_screen, n_wheels))
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=False)
    print("DETAIL %s -> %s" % (preset, out))


main()
