"""Kagero (noctra_sable), second body (2026-12-14): the licensed "Generic Sport Coupe Car" by MMC Works (CC BY 4.0)
reshaped onto the Kagero's wheelbase, track and wheels, with its own tail, wing, roof, louvre, vents, lamps and the
Kagero wheels (wheels.py), after assets_src/ai_generated/chatgpt/car_design/kagero_design_sheet.png.
Writes the source GLB assets_src/pipeline/prepare_vehicle.py reads (noctra_sable config "build").
blender -b --factory-startup -P build_kagero_coupe.py -- <out.glb>
Space: metres, nose -Y, tail +Y, Z up, axle midpoint on Y = 0. The old parametric body stays in build_kagero.py.
"""
import json
import math
import os
import subprocess
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, HERE)
import parts as PP  # noqa: E402
import wheels as W  # noqa: E402

COUPE = os.path.join(ROOT, "assets_src", "third_party", "sketchfab_ccby", "coupe", "coupe-normalised.glb")
INGEST = os.path.join(ROOT, "assets_src", "pipeline", "ingest_configs", "kestrel_lynx.json")
OUT = sys.argv[sys.argv.index("--") + 1]

AXLE = 1.32
WHEEL = {"F": (0.85, 0.345, 0.265, 0.125), "R": (0.845, 0.355, 0.305, 0.140)}  # x, tyre radius, tyre width, rim half-width
SRC_F, SRC_R = -1.156, 1.785  # axles of the coupe
SX, SZ, DZ = 0.97, 0.96, -0.010

# ------------------------------------------------------------------ load
if not os.path.exists(COUPE):  # derived file, not in git
    subprocess.run([bpy.app.binary_path, "-b", "--factory-startup", "--disable-autoexec", "-P",
                    os.path.join(ROOT, "assets_src", "pipeline", "ingest_vehicle.py"), "--", INGEST], check=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=COUPE, merge_vertices=True)
for o in list(bpy.data.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o, do_unlink=True)
for o in bpy.data.objects:
    o.data = o.data.copy()
    o.data.transform(o.matrix_world)
    o.parent = None
    o.matrix_world.identity()
mats = PP.materials()


def extra(name, colour, rough=0.5):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*colour, 1.0)
    b.inputs["Roughness"].default_value = rough
    mats[name] = m


extra("Fin", (0.042, 0.042, 0.046))  # diffuser fins and louvre slats: they must stand off the black behind them
extra("Slat", (0.11, 0.11, 0.118))  # grille slats, deep in the shade of the mouth
extra("Aero", (0.030, 0.030, 0.033))  # wing, splitter, skirts, diffuser frame: satin black. Carbon weave mirrored the day sky as silver foil
extra("Roof", (0.04, 0.04, 0.04))  # M_Paint with a dark shade ("paint_shade" in the config): gloss black, no extra surface
extra("Seat", (0.085, 0.085, 0.092), 0.7)

# what each part of the coupe becomes; a part not named here (engine, axles, old lamps, old wheels) is left out
ROLE = [
    ("body_black-metal", "M_Trim"), ("trunk_black-metal", "M_Trim"), ("windows-trim", "M_Trim"), ("wiper", "M_Trim"),
    ("front-bumper-frame", "M_Trim"), ("front-bumper-lip", "Aero"), ("front-grille", "Grille"),
    ("hood-grill", "M_Trim"), ("side-fender-aero", "M_Carbon"),
    ("rearview-mirror.l_mirror", "M_Chrome"), ("rearview-mirror.r_mirror", "M_Chrome"), ("rearview-mirror", "Aero"),
    ("headlight-base", "M_Trim"), ("headlight-drl", "M_LightFront"), ("headlights.l_Glass", "M_Chrome"),
    ("headlights.r_Glass", "M_Chrome"), ("headlights", "M_Trim"),
    ("body_car", "M_Paint"), ("door.", "M_Paint"), ("front-bumper_", "M_Paint"), ("hood_", "M_Paint"),
    ("rear-bumper", "M_Paint"), ("side-fender.", "M_Paint"), ("trunk_car", "M_Paint"),
    ("glass-", "M_Glass"), ("window-", "M_Glass"), ("seat-", "Seat"), ("floor_mechanics", "Arch"),
    ("dashboard", "M_Interior"), ("interior", "M_Interior"), ("Plane_interior", "M_Interior"), ("steering", "M_Interior"),
]
part = {}
for o in list(bpy.data.objects):
    role = next((m for k, m in ROLE if o.name.startswith(k)), None)
    if role is None:
        bpy.data.objects.remove(o, do_unlink=True)
        continue
    o.data.materials.clear()
    o.data.materials.append(mats[role])
    for p in o.data.polygons:
        p.material_index = 0
    part.setdefault(role, []).append(o)

# ------------------------------------------------------------------ the new proportions
# y: the arches keep their shape (slope SZ), the cabin between them takes the shorter wheelbase.
ys = np.linspace(-2.3, 2.9, 2601)
ARCH = 0.47  # half length of an arch zone in the source


def slopes(mid):
    s = np.where(ys < SRC_F, SZ, np.where(ys > SRC_R, 0.95, mid))
    for a in (SRC_F, SRC_R):
        near = np.clip((ARCH + 0.18 - np.abs(ys - a)) / 0.18, 0.0, 1.0)
        s = np.where((ys > SRC_F) & (ys < SRC_R), np.maximum(s, mid + (SZ - mid) * near), s)
    return s


def table(mid):
    t = np.concatenate([[0.0], np.cumsum(slopes(mid)[:-1] * np.diff(ys))])
    return t - np.interp(SRC_F, ys, t) - AXLE


lo, hi = 0.6, 1.1
for _ in range(40):
    m = 0.5 * (lo + hi)
    if np.interp(SRC_R, ys, table(m)) > AXLE:
        hi = m
    else:
        lo = m
YT = table(lo)
print("cabin slope %.3f" % lo)


def step(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


ARCH_SRC = {"F": 0.0, "R": 0.0}  # arch edge radius after the plain scaling, measured below


def warp(co, fit=True):
    x, y, z = co
    s = 1.0 if x >= 0.0 else -1.0
    ax = abs(x)
    y2 = float(np.interp(y, ys, YT))
    z2 = z * SZ + DZ
    if ax > 0.74 and 0.0 < y < 0.30 and z > 0.94:  # door mirrors stay inside the width of the body
        ax = 0.74 + (ax - 0.74) * 0.72
    ax *= SX
    if fit:
        # the arches close in on the Kagero's smaller wheels
        for k, sign in (("F", -1.0), ("R", 1.0)):
            dy, dz = y2 - sign * AXLE, z2 - WHEEL[k][1]
            r = math.hypot(dy, dz)
            ra = ARCH_SRC[k]
            if ra and ax > 0.55 and 1e-4 < r < ra + 0.25:
                pull = (ra - (WHEEL[k][1] + 0.038)) * (1.0 - step(ra, ra + 0.25, r))
                kx = step(0.55, 0.75, ax)
                y2 -= dy / r * pull * kx
                z2 -= dz / r * pull * kx
        # the bumper corners step up behind the rear wheels: the tyres show under the body from behind
        w = step(0.70, 0.80, ax) * step(AXLE + 0.30, AXLE + 0.42, y2)
        if w > 0.0 and z2 < 0.60:
            z2 += w * (0.60 - z2) * 0.52
    return Vector((ax * s, y2, z2))


fend = {"F": [o for o in part["M_Paint"] if o.name.startswith("side-fender.")], "R": [o for o in part["M_Paint"] if o.name.startswith("body_car")]}
for k, sign in (("F", -1.0), ("R", 1.0)):
    rr = sorted(math.hypot(q.y - sign * AXLE, q.z - WHEEL[k][1]) for o in fend[k] for v in o.data.vertices for q in [warp(v.co, False)]
                if abs(q.x) > 0.88 and q.z > WHEEL[k][1] + 0.15 and abs(q.y - sign * AXLE) < 0.3)
    ARCH_SRC[k] = rr[0]
print("arch radius after scaling", ARCH_SRC)
for o in bpy.data.objects:
    for v in o.data.vertices:
        v.co = warp(v.co)


# ------------------------------------------------------------------ helpers
def make(name, verts, faces, mat, two_sided=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.materials.append(mats[mat])
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def tree_of(obs):
    vs, fs = [], []
    for o in obs:
        b = len(vs)
        vs += [v.co.copy() for v in o.data.vertices]
        fs += [tuple(b + i for i in p.vertices) for p in o.data.polygons]
    return BVHTree.FromPolygons(vs, fs)


def loft(name, rings, mat, closed=True, caps=True):
    """Rings of equal length joined into a tube."""
    n = len(rings[0])
    vs = [p for r in rings for p in r]
    fs = []
    for i in range(len(rings) - 1):
        for j in range(n if closed else n - 1):
            k = (j + 1) % n
            fs.append((i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j))
    if caps:
        fs.append(tuple(range(n)))
        fs.append(tuple((len(rings) - 1) * n + j for j in range(n))[::-1])
    return make(name, vs, fs, mat)


def box(name, lo_, hi_, mat):
    (x0, y0, z0), (x1, y1, z1) = lo_, hi_
    return loft(name, [[(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)] for y in (y0, y1)], mat)


paint_tree = tree_of(part["M_Paint"])


def tail_y(x, z):
    h = paint_tree.ray_cast(Vector((x, 4.0, z)), Vector((0, -1, 0)))[0]
    return h.y if h is not None else None


def recolour(obs, test, mat):
    n = 0
    for o in obs:
        for p in o.data.polygons:
            if test(p.center, p.normal):
                idx = o.data.materials.find(mats[mat].name)
                if idx < 0:
                    o.data.materials.append(mats[mat])
                    idx = len(o.data.materials) - 1
                p.material_index = idx
                n += 1
    print("recolour", mat, n)


def cut(obs, co, no):
    """A clean edge for a colour change: the faces are split along the plane."""
    for o in obs:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), dist=1e-4, plane_co=co, plane_no=no)
        bm.to_mesh(o.data)
        bm.free()


# ------------------------------------------------------------------ black roof between the screens
body = [o for o in part["M_Paint"] if o.name.startswith("body_car")]
recolour(part["M_Carbon"], lambda c, n: c.z < 0.30 or n.z > 0.5, "Aero")  # the weave stays on the upright vent: on the sill it mirrored the sky as a silver pipe
ROOF_X = 0.50
for sx in (1.0, -1.0):
    cut(body, (sx * ROOF_X, 0, 0), (1, 0, 0))
recolour(body, lambda c, n: abs(c.x) < ROOF_X and c.z > 1.10 and n.z > 0.4, "Roof")
lid = [o for o in part["M_Paint"] if o.name.startswith("trunk_car")]
recolour(lid, lambda c, n: abs(c.x) < ROOF_X and c.y < 1.12 and c.z > 1.10, "Roof")  # the strip above the rear screen

recolour(body, lambda c, n: abs(c.x) < 0.86 and math.hypot(c.y + AXLE, c.z - WHEEL["F"][1]) < 0.40, "M_Trim")  # inside the front wells

# ------------------------------------------------------------------ tail: gloss black band with two bracket lamps
BAND = (0.775, 0.935)  # z of its lower and upper edge at the middle
XS = np.linspace(-0.835, 0.835, 57)


def band_hi(x):
    """Upper edge: it comes down with the shoulder at the corners, where the tail turns into the haunch."""
    z, base = BAND[1], tail_y(x, BAND[0])
    while abs(x) > 0.70 and z > BAND[0] + 0.02 and (tail_y(x, z) or -9.0) < base - 0.035:
        z -= 0.004
    return z


def band_y(x, z):
    """The painted tail with the old lamp slot bridged."""
    top = band_hi(x)
    z = min(max(z, BAND[0]), top)
    a, b = tail_y(x, BAND[0]), tail_y(x, top)
    t = (z - BAND[0]) / (top - BAND[0])
    return max([a + (b - a) * t] + [h for h in (tail_y(x, min(z + d, top)) for d in (-0.009, 0.0, 0.009)) if h is not None])


def slab(name, outline_lo, outline_hi, xs, mat, proud, rows=9, sink=0.03):
    """A panel on the tail between two curves z(x), `proud` in front of the paint, with closed edges."""
    grid = []
    for x in xs:
        z0, z1 = outline_lo(x), outline_hi(x)
        col = []
        for i in range(rows + 1):
            z = z0 + (z1 - z0) * i / rows
            y = band_y(x, z)
            col.append((x, y + proud, z))
        grid.append([(x, col[0][1] - sink, z0)] + col + [(x, col[-1][1] - sink, z1)])
    return loft(name, grid, mat, closed=False, caps=False)


def band_lo(x):
    return BAND[0] + 0.012 * (1.0 - step(0.30, 0.40, abs(x)))


slab("Tail_Band", band_lo, band_hi, XS, "M_Trim", 0.008)


def ribbon(name, pts, width, mat, proud, height, at=band_y, out=1.0):
    """A raised light guide along a polyline (x, z) on the tail, with mitred corners."""
    pts = [Vector((p[0], p[1])) for p in pts]
    rings = []
    for i, p in enumerate(pts):
        d0 = (p - pts[i - 1]).normalized() if i else (pts[1] - p).normalized()
        d1 = (pts[i + 1] - p).normalized() if i + 1 < len(pts) else d0
        n0, n1 = Vector((-d0.y, d0.x)), Vector((-d1.y, d1.x))
        m = (n0 + n1).normalized()
        w = width * 0.5 / max(m.dot(n0), 0.5)
        a, b = p + m * w, p - m * w
        ya, yb = at(a.x, a.y), at(b.x, b.y)
        rings.append([(a.x, ya + out * proud, a.y), (a.x, ya + out * (proud + height), a.y),
                      (b.x, yb + out * (proud + height), b.y), (b.x, yb + out * proud, b.y)])
    return loft(name, rings, mat)


def path(corners, n=6, r=0.03):
    """Polyline with rounded corners and enough points to follow the body."""
    out = [corners[0]]
    c = [Vector(p) for p in corners]
    for i in range(1, len(c) - 1):
        a, b = (c[i - 1] - c[i]).normalized(), (c[i + 1] - c[i]).normalized()
        p0, p1 = c[i] + a * r, c[i] + b * r
        for k in range(5):
            t = k / 4
            out.append(tuple(p0 * (1 - t) ** 2 + c[i] * 2 * t * (1 - t) + p1 * t * t))
    out.append(corners[-1])
    fine = [out[0]]
    for a, b in zip(out, out[1:]):
        k = max(1, int((Vector(b) - Vector(a)).length / 0.05))
        fine += [tuple(Vector(a).lerp(Vector(b), j / k)) for j in range(1, k + 1)]
    return fine


for s, nm in ((1.0, "L"), (-1.0, "R")):
    c = [(0.40, 0.907), (0.755, 0.904), (0.803, 0.860), (0.752, 0.804), (0.47, 0.804)]
    ribbon("Lamp_" + nm, [(s * x, z) for x, z in path(c)], 0.034, "M_LightRear", 0.008, 0.012)

# ------------------------------------------------------------------ number plate in a black recess frame
PZ = (0.585, 0.700)
PX = 0.26


def plate_y(x, z):
    return max(v for v in (tail_y(x, z), tail_y(x, PZ[0]), tail_y(0.0, z)) if v is not None)


py = max(tail_y(x, z) for x in (0.0, PX) for z in PZ)
ring = []
for dx, dz, dy in ((0.035, 0.030, -0.02), (0.035, 0.030, 0.012), (0.004, 0.004, 0.012), (0.004, 0.004, 0.002)):
    x, z0, z1 = PX + dx, PZ[0] - dz, PZ[1] + dz
    ring.append([(-x, py + dy, z0), (x, py + dy, z0), (x, py + dy, z1), (-x, py + dy, z1)])
loft("Plate_Frame", ring, "M_Trim", caps=False)
make("Plate", [(-PX, py + 0.003, PZ[0]), (PX, py + 0.003, PZ[0]), (PX, py + 0.003, PZ[1]), (-PX, py + 0.003, PZ[1])], [(0, 3, 2, 1)], "M_Plate")

# ------------------------------------------------------------------ black lower bumper, fins, trapezoid exhaust
for o in part["M_Paint"]:  # the inner faces of the stepped corners are black, they flashed as white slivers
    if o.name.startswith(("rear-bumper", "body_car")):
        recolour([o], lambda c, n: abs(c.x) > 0.66 and 1.62 < c.y < (2.2 if o.name.startswith("body_car") else 1.93) and ((c.z < 0.62 and n.x * c.x < -0.05) or (c.z < 0.50 and n.z > 0.5)), "M_Trim")
DX = np.linspace(-0.73, 0.73, 25)
for s in (1.0, -1.0):  # dark behind the stepped corner: no daylight between the bumper and the wheel well
    loft("Corner_Back", [[(s * x, 1.70, 0.34), (s * x, 1.72, 0.34), (s * x, 1.72, 0.70), (s * x, 1.70, 0.70)] for x in (0.55, 0.90)], "Arch")
    skin = [(0.89, 1.71), (0.935, 1.715), (0.930, 1.80), (0.912, 1.88)]  # and along the inside of the quarter: the road showed through the slot
    side = make("Corner_Side", [(s * x, y, z) for z in (0.425, 0.70) for x, y in skin], [(i, i + 1, i + 5, i + 4) for i in range(3)], "Arch")
    if side.data.polygons[1].normal.x * s > 0:
        side.data.flip_normals()  # one-sided: it is seen from the middle of the car


def lower(name, prof, mat, xs=DX):
    """A lower-bumper panel: the (y, z) profile swept across the tail, its ends swept forward with the corners."""
    loft(name, [[(x, y - 0.06 * (abs(x) / 0.73) ** 4, z) for y, z in prof] for x in xs], mat, closed=True, caps=True)


lower("Dif_Ledge", [(1.93, 0.545), (2.075, 0.520), (2.100, 0.500), (2.098, 0.478), (2.03, 0.470), (1.93, 0.470)], "Aero")
lower("Dif_Face", [(1.95, 0.49), (2.035, 0.48), (2.020, 0.25), (1.95, 0.24)], "Aero")
lower("Dif_Blade", [(1.72, 0.200), (2.00, 0.236), (2.088, 0.224), (2.092, 0.206), (2.00, 0.190), (1.72, 0.180)], "Aero")
for s in (1.0, -1.0):
    for x in (0.25, 0.46, 0.725):  # the outer fin closes the side of the diffuser
        dy = -0.06 * (x / 0.73) ** 4
        pr = [(2.00 if x < 0.7 else 1.72, 0.480), (2.092, 0.482), (2.070, 0.38), (2.104, 0.200), (2.070, 0.165), (1.72 if x > 0.7 else 2.00, 0.190)]
        lean = 0.10 if x < 0.7 else -0.10  # the fins spread towards the road, the outer pair closes in
        loft("Dif_Fin", [[(s * (x + dx + (0.48 - z) * lean), y + dy, z) for y, z in pr] for dx in (-0.012, 0.012)], "Fin")
EX_Z, EX_Y = (0.275, 0.435), 2.145


def trapeze(inset, y):
    z0, z1 = EX_Z[0] + inset, EX_Z[1] - inset
    b, t = 0.100 - inset * 0.8, 0.150 - inset * 1.2
    return [(-b, y, z0), (b, y, z0), (t, y, z1), (-t, y, z1)]


loft("Exhaust_Rim", [trapeze(0.0, 1.99), trapeze(0.0, EX_Y - 0.004), trapeze(0.004, EX_Y), trapeze(0.015, EX_Y), trapeze(0.019, EX_Y - 0.006), trapeze(0.019, 2.06)],
     "M_Exhaust", caps=False)
make("Exhaust_Bore", trapeze(0.016, 2.062), [(0, 1, 2, 3)], "Grille")

# ------------------------------------------------------------------ bonnet louvre, corner intakes with light blades
def down(x, y):
    return paint_tree.ray_cast(Vector((x, y, 2.0)), Vector((0, 0, -1)))[0].z


def louvre_w(y):
    return 0.40 + (y + 0.66) * 0.25  # narrower towards the nose


LY = (-1.06, -0.66)
loft("Louvre", [[(x * louvre_w(y), y, down(x * louvre_w(y), y) + dz) for x, dz in
                 [(-1.0, -0.01)] + [(t, 0.003) for t in np.linspace(-1.0, 1.0, 13)] + [(1.0, -0.01)]] for y in np.linspace(LY[0], LY[1], 13)],
     "M_Trim", closed=False, caps=False)
for i in range(6):
    y = LY[0] + 0.035 + i * 0.066
    w = louvre_w(y) - 0.03
    loft("Slat", [[(x, y, down(x, y) + 0.004), (x, y + 0.050, down(x, y + 0.05) + 0.020), (x, y + 0.054, down(x, y + 0.054) + 0.014), (x, y + 0.010, down(x, y + 0.01) + 0.002)]
                  for x in np.linspace(-w, w, 11)], "Fin")


def nose_y(x, z):
    h = paint_tree.ray_cast(Vector((x, -4.0, z)), Vector((0, 1, 0)))[0]
    return h.y if h is not None else -1.7


# the splitter sits close under the bumper and the mouth has a floor: nothing hangs, no view up into the nose
for o in part["Aero"]:
    if o.name.startswith("front-bumper-lip"):
        for v in o.data.vertices:
            v.co.z += 0.028 * (1.0 - step(0.55, 0.72, abs(v.co.x)))
FLOOR = [(0.70, -1.88), (0.70, -2.02), (0.60, -2.065), (0.42, -2.12), (0.22, -2.155), (0.0, -2.175)]
make("Mouth_Floor", [(x, y, 0.236) for x, y in FLOOR] + [(-x, y, 0.236) for x, y in FLOOR[-2::-1]], [tuple(range(11))], "Roof")
make("Splitter_Tray", [(x * 0.97, y + 0.01, 0.226) for x, y in FLOOR] + [(-x * 0.97, y + 0.01, 0.226) for x, y in FLOOR[-2::-1]], [tuple(range(11))], "Aero")
grille = tree_of(part["Grille"])
for i in range(5):  # slats in the grille mouth
    z = 0.345 + 0.036 * i
    row = []
    for x in np.linspace(-0.43, 0.43, 15):
        h = grille.ray_cast(Vector((x, -4.0, z)), Vector((0, 1, 0)))[0]
        if h is not None:
            row.append([(x, h.y - 0.004, z - 0.005), (x, h.y - 0.036, z - 0.003), (x, h.y - 0.036, z + 0.005), (x, h.y - 0.004, z + 0.009)])
    if len(row) > 2:
        loft("Grille_Slat", row, "Slat")
BACK = [(-0.74, -1.95), (-0.665, -1.975), (-0.60, -1.93), (0.60, -1.93), (0.665, -1.975), (0.74, -1.95)]
make("Mouth_Back", [(x, y, 0.24) for x, y in BACK] + [(x, y, 0.60 if abs(x) < 0.65 else 0.49) for x, y in BACK], [(i, i + 1, i + 7, i + 6) for i in range(5)], "Grille")

INTAKE = [(0.645, 0.462), (0.905, 0.512), (0.915, 0.300), (0.715, 0.300)]  # (x, z) corners of the black corner intake
BLADE = [(0.880, 0.590), (0.922, 0.500), (0.918, 0.320)]  # light blade on its outer edge
for s in (1.0, -1.0):
    def bridged(x, z, s=s):
        """The bumper with its fold bridged: the foremost of the paint round the point."""
        return min(nose_y(s * min(abs(x) + dx, 0.945), z + dz) for dx in (-0.03, 0.0, 0.03) for dz in (-0.03, 0.0, 0.03))

    grid = []
    for t in np.linspace(0.0, 1.0, 9):
        a, b = Vector(INTAKE[0]).lerp(Vector(INTAKE[3]), t), Vector(INTAKE[1]).lerp(Vector(INTAKE[2]), t)
        row = [a.lerp(b, u) for u in np.linspace(0.0, 1.0, 9)]
        row_y = [nose_y(s * p.x, p.y) for p in row]
        row_y = [y if y < -1.75 else max(v for v in row_y if v < -1.75) for y in row_y]  # a ray past the corner met the fender
        grid.append([(s * p.x, y - 0.012, p.y) for p, y in zip(row, row_y)])
    loft("Intake", grid, "M_Trim", closed=False, caps=False)
    ribbon("Blade_Seat", path([(s * x, z) for x, z in BLADE]), 0.044, "M_Trim", -0.03, 0.034, bridged, -1.0)
    ribbon("Blade_Light", path([(s * x, z) for x, z in [(0.885, 0.580), (0.922, 0.500), (0.918, 0.335)]]), 0.024, "M_LightFront", 0.004, 0.010, bridged, -1.0)

# ------------------------------------------------------------------ wing on two solid uprights
WZ, WY, WX, CH = 1.175, 1.99, 0.86, 0.25
deck = tree_of(part["M_Paint"] + part["M_Trim"] + part["M_Glass"])


def foil(x, dz, chord, y0):
    """Aerofoil section, leading edge at y0, the trailing edge turned up."""
    up = [(0.0, 0.0), (0.06, 0.016), (0.25, 0.026), (0.55, 0.024), (0.85, 0.028), (1.0, 0.046)]
    dn = [(1.0, 0.038), (0.85, 0.012), (0.55, -0.006), (0.25, -0.008), (0.06, -0.007)]
    return [(x, y0 + t * chord, WZ + dz + h * chord / CH) for t, h in up + dn]


blade = []
for x in np.linspace(-WX, WX, 25):
    k = abs(x) / WX
    blade.append(foil(x, 0.012 * (1.0 - k * k), CH - 0.03 * k ** 3, WY - 0.02 - CH * 0.5 + 0.05 * k * k))
loft("Wing_Blade", blade, "Aero")
for s in (1.0, -1.0):
    prof = [(-0.15, -0.055), (-0.10, 0.055), (0.15, 0.085), (0.15, -0.02), (0.05, -0.06)]
    loft("Wing_End", [[(s * (WX + dx), WY + a, WZ + b) for a, b in prof] for dx in (-0.004, 0.012)], "Aero")
    rings = []
    ux = 0.47
    top = (WY - 0.10, WY + 0.04, WZ + 0.004)
    foot_y = (WY - 0.17, WY - 0.01)
    fz = [deck.ray_cast(Vector((s * ux, y, 2.0)), Vector((0, 0, -1)))[0].z - 0.015 for y in foot_y]
    for t in (0.0, 0.35, 0.7, 1.0):
        e = t * t
        a = (foot_y[0] + (top[0] - foot_y[0]) * e, fz[0] + (top[2] - fz[0]) * t)
        b = (foot_y[1] + (top[1] - foot_y[1]) * e, fz[1] + (top[2] - fz[1]) * t)
        rings.append([(s * ux - 0.013, a[0], a[1]), (s * ux + 0.013, a[0], a[1]), (s * ux + 0.013, b[0], b[1]), (s * ux - 0.013, b[0], b[1])])
    loft("Wing_Post", rings, "M_Trim")

# ------------------------------------------------------------------ closed wheel wells
for k, sign, wall in (("F", -1.0, 0.50), ("R", 1.0, 0.62)):
    r = WHEEL[k][1] + 0.052
    for s in (1.0, -1.0):
        vs, fs = [], []
        n = 28
        for j in range(n + 1):
            a = math.radians(-32 + 244 * j / n)
            low = min(1.0, max(0.0, (-4.0 - math.degrees(math.asin(math.sin(a)))) / 14.0))  # under the sill the liner draws back to its wall: its ends stood out as black shards beside the tyres
            for x, rad in ((0.93 + (wall + 0.01 - 0.93) * low, r), (wall, r), (wall, 0.0)):
                vs.append((s * x, sign * AXLE + rad * math.cos(a), WHEEL[k][1] + rad * math.sin(a)))
        for j in range(n):
            a, b = 3 * j, 3 * (j + 1)
            fs += [(a, b, b + 1, a + 1), (a + 1, b + 1, b + 2, a + 2)]
        make("Arch_" + k, vs, fs, "Arch")

# ------------------------------------------------------------------ wheels
W.SIDEWALL = 0.068
W.SEG = 72
W.WHEELS.clear()
for k, sign in (("F", -1.0), ("R", 1.0)):
    x, r, w, h = WHEEL[k]
    W.WHEELS["wheel_%sL" % k] = (x, sign * AXLE, r, w, h, k == "R")
    W.WHEELS["wheel_%sR" % k] = (-x, sign * AXLE, r, w, h, k == "R")
wheels, brakes = W.build_all(mats)
for o in wheels + brakes:
    o.name = o.name[0].upper() + o.name[1:]

# ------------------------------------------------------------------ shade, name, export
objs = [o for o in bpy.data.objects if o.type == "MESH"]
for o in objs:
    with bpy.context.temp_override(active_object=o, object=o, selected_objects=[o]):
        if o.data.has_custom_normals:
            bpy.ops.mesh.customdata_custom_splitnormals_clear()
    for p in o.data.polygons:
        p.use_smooth = True
    o.data.set_sharp_from_angle(angle=math.radians(35.0))
for m in mats.values():
    m.name = "S_" + m.name
for o in objs:
    o.data.name = "src_" + o.name
tris = {}
for o in objs:
    for p in o.data.polygons:
        nm = o.data.materials[p.material_index].name
        tris[nm] = tris.get(nm, 0) + len(p.vertices) - 2
print("TRIS", json.dumps(tris), sum(tris.values()))
pts = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
print("BOX", [[round(f(p[i] for p in pts), 3) for i in range(3)] for f in (min, max)])
os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_apply=True, export_normals=True, export_materials="EXPORT")
print("SOURCE", OUT, os.path.getsize(OUT))
