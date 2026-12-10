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


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def components(bm):
    """Connected vertex groups (by edges) of the whole mesh."""
    seen, out = set(), []
    for v0 in bm.verts:
        if v0.index in seen:
            continue
        stack, comp = [v0], []
        seen.add(v0.index)
        while stack:
            v = stack.pop()
            comp.append(v)
            for e in v.link_edges:
                w = e.other_vert(v)
                if w.index not in seen:
                    seen.add(w.index)
                    stack.append(w)
        out.append(comp)
    return out


def fender_groups(bm, axles):
    """Vertex groups of the separate fender shells (outboard paint islands over an axle, > 1 m long) plus the small
    plates inside their box (inner walls, arch lips); the headlamp mounts stand above the fender top and stay."""
    comps = components(bm)
    boxes = []
    for c in comps:
        xs = [abs(v.co.x) for v in c]
        ys = [v.co.y for v in c]
        zs = [v.co.z for v in c]
        boxes.append((min(xs), max(xs), min(ys), max(ys), min(zs), max(zs)))
    fenders = [i for i, b in enumerate(boxes) if b[0] > 0.5 and b[1] > 0.84 and b[3] - b[2] > 1.0
               and any(b[2] < yc < b[3] for yc in axles)]
    groups = []
    for i in fenders:
        b = boxes[i]
        side = 1.0 if comps[i][0].co.x > 0 else -1.0
        verts = list(comps[i])
        for j, c in enumerate(boxes):
            if j in fenders or c[0] < 0.5 or comps[j][0].co.x * side < 0:
                continue
            if c[2] > b[2] - 0.05 and c[3] < b[3] + 0.05 and c[5] <= b[5] + 0.01:
                verts += comps[j]
        groups.append(verts)
    return groups


def shape_vintage(bm, roof, axles, paint):
    """Takes the toy look out of the Lodos vintage body (scorecard 2026-12-08 gap 3, "cartoonish"):
    - fenders: the separate fender shells sit 8 cm lower over each axle (the source left ~18 cm of air over the
      tyre, so the arches read as bulging domes over small wheels), 35 % less outboard flare and the outer tips
      (a pinched, lumpy vertex fan in the source) 55 % shorter (a vertex smoothing pass
      was tried and crumpled the double-shell fender ends);
    - panel gaps: the open seams between paint panels close to about 4 mm (they were 1-2 cm dark bands);
    - roof (the wagon only): the greenhouse above the belt is 8 % lower."""
    moved = 0
    for grp in fender_groups(bm, axles):
        uniq = list({v.index: v for v in grp}.values())
        for v in uniq:
            yc = min(axles, key=lambda a: abs(v.co.y - a))
            wy = math.exp(-((v.co.y - yc) / 0.62) ** 2)
            wz = smoothstep(0.50, 0.82, v.co.z)
            v.co.z -= 0.08 * wy * wz
            dy = v.co.y - yc
            if (dy < 0) == (yc < 0):  # the tip also hangs below the bumper: its low edge folds up toward it
                wt = smoothstep(0.30, 0.50, abs(dy))
                if v.co.z < 0.56:
                    v.co.z = v.co.z + (0.56 - v.co.z) * 0.8 * wt
            if abs(dy) > 0.45 and (dy < 0) == (yc < 0):  # the outer tip (nose / tail end): a pinched, lumpy fan in
                v.co.y = yc + math.copysign(0.45 + (abs(dy) - 0.45) * 0.45, dy)  # the source, pulled in to the bumper
            ax = abs(v.co.x)
            if ax > 0.82:
                v.co.x = math.copysign(0.82 + (ax - 0.82) * 0.65, v.co.x)
        moved += len(uniq)
    if roof:
        for v in bm.verts:
            if v.co.z > 1.08 and v.co.y > -0.6:
                v.co.z = 1.08 + (v.co.z - 1.08) * 0.92
    seams = close_seams(bm, paint)
    return moved, seams


def tailgate(bm, me, z_top=1.08, gap_w=0.006, gap_d=0.004, rim_w=0.025, panel_d=0.008):
    """The wagon tailgate (scorecard round 3: "a flat board"): the lower tailgate, the rear-facing wood below the
    hatch glass, sits gap_d behind the body inside a gap_w dark shut line, and its Wood_Panel infill sits panel_d deeper
    again inside a rim_w sloped wood moulding (the frame-and-panel build of a real woodie tailgate)."""
    panel, frame = mat_index(me, "Wood_Panel"), mat_index(me, "Wood_Frame")
    gap = mat_index(me, "Trim")
    gap = gap if gap >= 0 else mat_index(me, "Chassis")
    if min(panel, frame, gap) < 0:
        return 0, 0
    tail_y = max(v.co.y for f in bm.faces if f.material_index in (panel, frame) for v in f.verts)

    def rear(mats):
        return [f for f in bm.faces if f.material_index in mats and f.normal.y > 0.6
                and f.calc_center_median().y > tail_y - 0.12 and f.calc_center_median().z < z_top]

    shut = bmesh.ops.inset_region(bm, faces=rear((panel, frame)), thickness=gap_w, depth=-gap_d,
                                  use_even_offset=True, use_boundary=True)["faces"]
    for f in shut:
        f.material_index = gap
    rim = bmesh.ops.inset_region(bm, faces=rear((panel,)), thickness=rim_w, depth=-panel_d,
                                 use_even_offset=True, use_boundary=True)["faces"]
    for f in rim:
        f.material_index = frame
    return len(shut), len(rim)


def close_seams(bm, paint, target=0.004, reach=0.025):
    """Every open border vertex of a paint panel that faces a border vertex of another panel across a tangential gap
    (wider than target, closer than reach, same facing) moves half of the extra width toward it; both sides do,
    so the seam ends up about target wide. Shell thickness (an offset along the normal) is not a seam."""
    from mathutils.kdtree import KDTree
    border = [v for v in bm.verts if v.is_boundary and v.link_faces and all(f.material_index == paint for f in v.link_faces)]
    if not border:
        return 0
    comp_of = {}
    for k, c in enumerate(components(bm)):
        for v in c:
            comp_of[v.index] = k
    kd = KDTree(len(border))
    for i, v in enumerate(border):
        kd.insert(v.co, i)
    kd.balance()
    moves = []
    for v in border:
        n = v.normal
        best = None
        for co, i, d in kd.find_range(v.co, reach):
            w = border[i]
            if comp_of[w.index] == comp_of[v.index] or d <= target:
                continue
            if w.normal.dot(n) < 0.7 or abs((co - v.co).dot(n)) > 0.35 * d:
                continue
            if best is None or d < best[1]:
                best = (co, d)
        if best is not None:
            co, d = best
            moves.append((v, (co - v.co).normalized() * ((d - target) / 2)))
    for v, dv in moves:
        v.co += dv
    return len(moves)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    preset, src, out = argv[0], argv[1], argv[2]
    assert preset in ("vintage", "vintage_wagon", "vintage_open")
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
    shaped = (0, 0)
    if preset != "vintage":
        axles = sorted({round(sum(v.co.y for v in w.data.vertices) / len(w.data.vertices), 3) for w in wheels})
        shaped = shape_vintage(bm, preset == "vintage_wagon", [axles[0], axles[-1]],
                               next(i for i, m in enumerate(me.materials) if m and m.name.startswith("Paint_")))
        print("SHAPE axles=%s fender_verts=%d seam_verts=%d" % (axles, shaped[0], shaped[1]))
        if preset == "vintage_wagon":
            print("TAILGATE shut_faces=%d rim_faces=%d" % tailgate(bm, me))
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
