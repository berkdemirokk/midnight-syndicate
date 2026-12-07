"""Gives one of the four Gallatin cars its own silhouette by reshaping the shared vinish.dev muscle-coupe body.

The four sources (Supercharged Street Machine, Muscle Coupe, Ram-Air Coupe, Shaker Hood Coupe) are one body with small
hood and grille changes. This script moves the Body vertices (smooth warps, wheels and brakes untouched: the wheel boxes,
axles and nose/tail lengths stay within a few cm) and adds a few parts, then writes a GLB that is the car's
source_file for prepare_vehicle.py. Source and result are CC BY 4.0 (vinish.dev), "modified".

Run (Blender, headless):
  blender.exe -b --factory-startup --disable-autoexec -P assets_src/pipeline/deform_vehicle.py -- <preset> <source.glb> <out.glb> [smooth_m]
smooth_m (config deform.smooth_m): radius in metres over which the warp displacement is averaged in space before it is
applied. The warps are steep functions of x (the widebody flare grows 11 cm over 10 cm of x), so they magnify the
millimetre ripples of the source shell into the wavy flank and bonnet reflections of the zebra check; the averaged
displacement keeps the source surface detail and moves it smoothly. Spatial (not per mesh island), so both sides of
a panel gap move alike.
Presets: fastback (arden_bruiser), widebody (arden_havoc), saloon (arden_ramjet), pickup (arden_shaker).
Space: Blender, Z up, nose -Y (the tail is +Y). Roof peak y 0.2, windscreen base y -0.6, tail y 2.5, belt line z 0.95.
"""
import bmesh
import bpy
import numpy as np
import sys
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

BELT = 0.95


def sm(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def cabin_window(y):
    """1 over the cabin (y -0.5 .. 1.7), fading to 0 at the bonnet and the boot."""
    return sm((y + 0.9) / 0.5) * (1.0 - sm((y - 1.7) / 0.5))


def fastback(a):
    w = cabin_window(a[:, 1])
    up = a[:, 2] > BELT
    a[up, 2] = BELT + (a[up, 2] - BELT) * (1.0 - 0.07 * w[up])  # roof 7 % lower (test_car_bruiser keeps the height within 3 % of the brief)
    # the upper rear body slides back: a long shallow fastback instead of the stubby notch
    k = sm((a[:, 2] - 1.0) / 0.25) * sm((a[:, 1] - 0.4) / 0.9) * (1.0 - sm((a[:, 1] - 1.9) / 0.25))
    a[:, 1] += 0.28 * k
    return a


def widebody(a):
    w = cabin_window(a[:, 1])
    up = a[:, 2] > BELT
    a[up, 2] = BELT + (a[up, 2] - BELT) * (1.0 - 0.07 * w[up])
    # fender flares: the outer shell around both axles grows 11 cm per side; the door sill between stays near stock
    y = a[:, 1]
    front = np.exp(-((y + 1.45) / 0.75) ** 2)
    rear = np.exp(-((y - 1.34) / 0.80) ** 2)
    mid = 0.25 * sm((y + 1.85) / 0.45) * (1.0 - sm((y - 1.05) / 0.45))  # the sill between the axles: a smooth shoulder, no step at the wheel arches
    flare = np.maximum(np.maximum(front, rear), mid)
    outer = sm((np.abs(a[:, 0]) - 0.78) / 0.10)
    height = sm((a[:, 2] - 0.30) / 0.15) * (1.0 - sm((a[:, 2] - 1.02) / 0.20))
    a[:, 0] += np.sign(a[:, 0]) * 0.11 * flare * outer * height
    # a low shark nose
    a[:, 2] -= 0.045 * sm((-a[:, 1] - 1.7) / 0.7) * sm((a[:, 2] - 0.5) / 0.3)
    return a


NOTCH_Y0, NOTCH_Y1 = 1.95, 2.17  # the rear window stands between these two y values; behind it the boot deck is flat


def saloon(a):
    w = cabin_window(a[:, 1])
    up = a[:, 2] > BELT
    a[up, 2] = BELT + (a[up, 2] - BELT) * (1.0 + 0.08 * w[up])  # a tall greenhouse
    k = sm((a[:, 2] - 1.05) / 0.25) * sm((a[:, 1] - 0.2) / 0.8) * (1.0 - sm((a[:, 1] - 1.7) / 0.2))
    a[:, 1] += 0.45 * k  # the roof runs back over the rear seats: a long greenhouse
    a[:, 2] += 0.025 * sm((-a[:, 1] - 1.2) / 0.8) * sm((a[:, 2] - 0.6) / 0.25)  # a blunt, upright nose
    # notch: above the belt line everything behind NOTCH_Y0 sinks onto the deck, so the rear window is nearly upright and a short boot follows
    drop = sm((a[:, 1] - NOTCH_Y0) / (NOTCH_Y1 - NOTCH_Y0))
    hi = a[:, 2] > BELT
    a[hi, 2] = BELT + 0.012 + (a[hi, 2] - BELT) * (1.0 - drop[hi])
    return a


def pickup(a):
    w = cabin_window(a[:, 1])
    up = a[:, 2] > BELT
    a[up, 2] = BELT + (a[up, 2] - BELT) * (1.0 + 0.06 * w[up])
    f = 1.0 - sm((a[:, 1] - 0.40) / 0.45)  # behind the cab everything above the deck sinks to it
    deck = 0.93
    hi = a[:, 2] > deck
    a[hi, 2] = deck + (a[hi, 2] - deck) * f[hi]
    return a


PRESETS = {"fastback": fastback, "widebody": widebody, "saloon": saloon, "pickup": pickup}
INTERIOR = ("Glass", "Frit", "Skin_Tan", "Carpet", "Headliner", "Seat", "Screens", "Screen_Edge", "Speaker", "Belt_Red",
            "Pedal", "Wiper", "Seal", "Gap")


def smooth_corner(me, centre, radius, passes=10):
    """Laplacian-smooths the PAINT vertices around one point (a source flaw: the bonnet corner of the Supercharged Street
    Machine pinches into a small flap at the front fenders). Only vertices whose faces are all paint move, and they average
    over paint neighbours only, so the panel gap and seal strips keep their place. Weight falls off to 0 at the radius."""
    mats = [m.name if m else "" for m in me.materials]
    bm = bmesh.new()
    bm.from_mesh(me)

    def is_paint(f):
        n = mats[f.material_index]
        return n.startswith("Paint_") and n != "Paint_Black"

    cx, cy, cz = centre
    near = []
    for v in bm.verts:
        d = ((abs(v.co.x) - cx) ** 2 + (v.co.y - cy) ** 2 + (v.co.z - cz) ** 2) ** 0.5
        if d < radius and v.link_faces and all(is_paint(f) for f in v.link_faces):
            near.append((v, 1.0 - d / radius))
    for _ in range(passes):
        new = []
        for v, w in near:
            nb = [e.other_vert(v).co for e in v.link_edges if all(is_paint(f) for f in e.link_faces)]
            if nb:
                avg = sum(nb, v.co * 0) / len(nb)
                new.append(v.co.lerp(avg, 0.7 * min(1.0, w * 2.0)))
            else:
                new.append(v.co.copy())
        for (v, _w), c in zip(near, new):
            v.co = c
    bm.to_mesh(me)
    bm.free()
    print("smoothed %d paint vertices around %s" % (len(near), centre))


def smooth_displacement(orig, a, radius):
    """Each vertex moves by the weighted mean warp displacement of every vertex within radius (smooth falloff)."""
    from mathutils.kdtree import KDTree
    n = len(orig)
    kd = KDTree(n)
    for i in range(n):
        kd.insert(orig[i], i)
    kd.balance()
    d = a - orig
    out = np.empty_like(d)
    for i in range(n):
        hits = kd.find_range(orig[i], radius)
        idx = np.fromiter((h[1] for h in hits), dtype=np.int64, count=len(hits))
        w = (1.0 - (np.fromiter((h[2] for h in hits), dtype=np.float64, count=len(hits)) / radius) ** 2) ** 2 + 1e-9
        out[i] = (d[idx] * w[:, None]).sum(axis=0) / w.sum()
    return orig + out


def add_box(bm, centre, size, mat_index):
    geom = bmesh.ops.create_cube(bm, size=1.0)["verts"]
    bmesh.ops.scale(bm, vec=size, verts=geom)
    bmesh.ops.translate(bm, vec=centre, verts=geom)
    faces = {f for v in geom for f in v.link_faces}
    for f in faces:
        f.material_index = mat_index
        f.smooth = False


def add_parts(preset, body, a_orig):
    mats = [m.name if m else "" for m in body.data.materials]
    bm = bmesh.new()
    bm.from_mesh(body.data)
    paint = next((i for i, n in enumerate(mats) if n.startswith("Paint_") and n != "Paint_Black"), 0)
    black = mats.index("Paint_Black") if "Paint_Black" in mats else 0
    if preset == "widebody":  # GT wing (blade on two uprights) and wide side skirts under the flares
        add_box(bm, (0, 2.12, 1.20), (1.62, 0.34, 0.035), black)
        for x in (-0.50, 0.50):
            add_box(bm, (x, 2.14, 1.09), (0.05, 0.16, 0.22), black)
        for x in (-0.93, 0.93):
            add_box(bm, (x, 0.0, 0.30), (0.06, 1.55, 0.10), black)
    elif preset == "pickup":  # bed: raised side rails with caps and dark inner walls, bulkhead, tailgate with seams and handle, ribbed liner
        z0, h = 0.935, 0.26
        for x in (-0.82, 0.82):
            add_box(bm, (x, 1.70, z0 + h / 2), (0.12, 1.40, h), paint)
            add_box(bm, (x, 1.70, z0 + h + 0.008), (0.15, 1.42, 0.02), black)  # rail cap
            add_box(bm, (x * 0.923, 1.70, z0 + h / 2 - 0.01), (0.012, 1.34, h - 0.04), black)  # inner wall liner, visible from above
        add_box(bm, (0, 1.04, z0 + h / 2 + 0.03), (1.76, 0.10, h + 0.06), paint)
        add_box(bm, (0, 2.38, z0 + h / 2), (1.76, 0.08, h), paint)
        add_box(bm, (0, 1.71, z0 + 0.004), (1.52, 1.28, 0.01), black)
        for x in (-0.55, -0.33, -0.11, 0.11, 0.33, 0.55):  # liner ribs
            add_box(bm, (x, 1.71, z0 + 0.012), (0.035, 1.22, 0.012), paint)
        add_box(bm, (0, 2.423, z0 + h * 0.42), (1.76, 0.006, 0.010), black)  # tailgate seams: one across, two at the posts
        for x in (-0.80, 0.80):
            add_box(bm, (x, 2.423, z0 + h / 2), (0.010, 0.006, h), black)
        add_box(bm, (0, 2.425, z0 + h * 0.78), (0.20, 0.012, 0.030), black)  # latch handle
    elif preset == "saloon":  # rear doors: a shut line behind them, a handle, a glass pillar, a deck lip
        tree = BVHTree.FromBMesh(bm)

        def side_x(x_from, y, z):
            hit = tree.ray_cast(Vector((x_from, y, z)), Vector((-1 if x_from > 0 else 1, 0, 0)), 3.0)
            return hit[0].x if hit[0] is not None else None

        for sgn in (-1.0, 1.0):
            for y, z, size in ((1.72, 0.70, (0.012, 0.010, 0.52)), (0.86, 1.08, (0.012, 0.030, 0.26))):
                x = side_x(2.0 * sgn, y, z)
                if x is not None:
                    add_box(bm, (x - sgn * 0.003, y, z), size, black)
            x = side_x(2.0 * sgn, 1.52, 0.80)
            if x is not None:
                add_box(bm, (x - sgn * 0.006, 1.52, 0.80), (0.014, 0.13, 0.022), black)
        add_box(bm, (0, 2.46, BELT + 0.036), (1.50, 0.08, 0.026), paint)
    bm.to_mesh(body.data)
    bm.free()


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    preset, src, out = argv[0], argv[1], argv[2]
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
    body = bpy.data.objects["Body"]
    me = body.data
    n = len(me.vertices)
    a = np.empty(n * 3, dtype=np.float32)
    me.vertices.foreach_get("co", a)
    a = a.reshape(n, 3).astype(np.float64)
    orig = a.copy()
    a = PRESETS[preset](a)
    if len(argv) > 3 and float(argv[3]) > 0.0:
        a = smooth_displacement(orig, a, float(argv[3]))
        print("displacement averaged over %.3f m" % float(argv[3]))
    me.vertices.foreach_set("co", a.astype(np.float32).reshape(-1))
    if preset == "pickup":  # glass and cabin furniture flattened onto the bed floor would z-fight: delete those faces
        mats = [m.name if m else "" for m in me.materials]
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.verts.ensure_lookup_table()
        dead = []
        for f in bm.faces:
            if mats[f.material_index] in INTERIOR and all(orig[v.index, 1] > 0.80 and orig[v.index, 2] > 0.93 for v in f.verts):
                dead.append(f)
        bmesh.ops.delete(bm, geom=dead, context="FACES")
        bm.to_mesh(me)
        bm.free()
        print("pickup: deleted %d cabin faces behind the cab" % len(dead))
    if preset == "saloon":  # glass and cabin furniture the notch flattened onto the boot deck would z-fight: delete those faces
        mats = [m.name if m else "" for m in me.materials]
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.verts.ensure_lookup_table()
        dead = [f for f in bm.faces if mats[f.material_index] in INTERIOR and all(a[v.index, 1] > NOTCH_Y1 and orig[v.index, 2] > BELT + 0.02 for v in f.verts)]
        bmesh.ops.delete(bm, geom=dead, context="FACES")
        bm.to_mesh(me)
        bm.free()
        print("saloon: deleted %d faces on the boot deck" % len(dead))
    me.update()
    add_parts(preset, body, orig)
    me.update()
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=False)
    print("DEFORM %s -> %s" % (preset, out))


main()
