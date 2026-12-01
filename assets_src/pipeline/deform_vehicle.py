"""Gives one of the four Gallatin cars its own silhouette by reshaping the shared vinish.dev muscle-coupe body.

The four sources (Supercharged Street Machine, Muscle Coupe, Ram-Air Coupe, Shaker Hood Coupe) are one body with small
hood and grille changes. This script moves the Body vertices (smooth warps, wheels and brakes untouched: the wheel boxes,
axles and nose/tail lengths stay within a few cm) and adds a few parts, then writes a GLB that is the car's
source_file for prepare_vehicle.py. Source and result are CC BY 4.0 (vinish.dev), "modified".

Run (Blender, headless):
  blender.exe -b --factory-startup --disable-autoexec -P assets_src/pipeline/deform_vehicle.py -- <preset> <source.glb> <out.glb>
Presets: fastback (arden_bruiser), widebody (arden_havoc), saloon (arden_ramjet), pickup (arden_shaker).
Space: Blender, Z up, nose -Y (the tail is +Y). Roof peak y 0.2, windscreen base y -0.6, tail y 2.5, belt line z 0.95.
"""
import bmesh
import bpy
import numpy as np
import sys
from mathutils import Matrix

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
    mid = 0.25
    flare = np.maximum(np.maximum(front, rear), mid * (y > -1.45) * (y < 1.34))
    outer = sm((np.abs(a[:, 0]) - 0.78) / 0.10)
    height = sm((a[:, 2] - 0.30) / 0.15) * (1.0 - sm((a[:, 2] - 1.02) / 0.20))
    a[:, 0] += np.sign(a[:, 0]) * 0.11 * flare * outer * height
    # a low shark nose
    a[:, 2] -= 0.045 * sm((-a[:, 1] - 1.7) / 0.7) * sm((a[:, 2] - 0.5) / 0.3)
    return a


def saloon(a):
    w = cabin_window(a[:, 1])
    up = a[:, 2] > BELT
    a[up, 2] = BELT + (a[up, 2] - BELT) * (1.0 + 0.08 * w[up])  # a tall greenhouse
    k = sm((a[:, 2] - 1.05) / 0.25) * sm((a[:, 1] - 0.2) / 0.8) * (1.0 - sm((a[:, 1] - 1.7) / 0.2))
    a[:, 1] += 0.45 * k  # the roof runs back over the rear seats: a notchback
    a[:, 2] += 0.025 * sm((-a[:, 1] - 1.2) / 0.8) * sm((a[:, 2] - 0.6) / 0.25)  # a blunt, upright nose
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
    elif preset == "pickup":  # bed: two side rails, bulkhead behind the cab, tailgate, dark liner
        z0, h = 0.935, 0.20
        for x in (-0.82, 0.82):
            add_box(bm, (x, 1.70, z0 + h / 2), (0.12, 1.40, h), paint)
        add_box(bm, (0, 1.04, z0 + h / 2 + 0.03), (1.76, 0.10, h + 0.06), paint)
        add_box(bm, (0, 2.38, z0 + h / 2), (1.76, 0.08, h), paint)
        add_box(bm, (0, 1.71, z0 + 0.004), (1.52, 1.28, 0.01), black)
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
    me.update()
    add_parts(preset, body, orig)
    me.update()
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=False)
    print("DEFORM %s -> %s" % (preset, out))


main()
