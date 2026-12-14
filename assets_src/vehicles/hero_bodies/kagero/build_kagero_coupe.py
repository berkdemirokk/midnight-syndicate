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
mats["M_Exhaust"].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.130, 0.130, 0.134, 1.0)  # satin steel pipes, in the shade of their frame (M_Trim in the config). As polished metal they mirrored the day sky at their grazing sides: the bright blue discs of the day frames
mats["M_Exhaust"].node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 0.0  # prepare_vehicle.py dims a metal that becomes trim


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
extra("Dif", (0.0165, 0.0165, 0.0165))  # diffuser frame, blade and fin sides: dark carbon tone. Exactly neutral: the engine keeps 8 bits per channel, a blue tint this dark rounds to green. At 0.05 to 0.10 full sun turned them beige-grey plastic
extra("DifEdge", (0.060, 0.060, 0.062))  # the trailing edges only: a thin lighter line, so that it is not one black hole at night
extra("PipeLip", (0.106, 0.106, 0.110))  # rolled lip of the pipes: brushed steel that shows its own tone, no mirror, so it is no blue ring by day and not lost at night
extra("Band", (0.026, 0.026, 0.029))  # lamp band, a tone above the shadow gap round it
extra("Letter", (0.50, 0.50, 0.52))  # KAGERO on the band, handle bars: satin metal
extra("Reflector", (0.24, 0.007, 0.009))  # slim corner reflectors, unlit
extra("Seam", (0.004, 0.004, 0.004))  # shadow: the gap round the lamp band, the plate recess, behind the fins
extra("Line", (0.004, 0.004, 0.004))  # shut lines: a dark strip 1 mm over the paint, LOD0 only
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
        w = step(0.62, 0.74, ax) * step(AXLE + 0.30, AXLE + 0.42, y2)
        if w > 0.0 and z2 < 0.64:
            z2 += w * (0.64 - z2) * 0.74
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


# ------------------------------------------------------------------ two creases on the flank
def ramp(a, b, x):
    return step(a, b, x) if b > a else 1.0 - step(b, a, x)


# (z at y = 0, slope, y range faded in and out, reach above and below, outward shift at the line above and below it).
# The shoulder line undercuts: dark below a lit edge. The sill line is a shelf that faces the sky: a bright edge below a
# slightly hollow door. Only two cuts 3 mm apart per line, with the vertices near by slid onto them: more cuts left slivers
# and the mirror paint showed every one of them as a ripple.
CREASES = [
    (0.815, 0.030, (-0.62, -0.20, 1.30, 1.95), (0.11, 0.11), (0.013, -0.005)),
    (0.400, 0.085, (-0.46, -0.20, 0.90, 0.98), (0.20, 0.10), (-0.012, 0.002)),
]
FLANK = [o for o in part["M_Paint"] if o.name.startswith(("body_car", "door.", "side-fender.", "rear-bumper"))]
HALF, SLIDE = 0.0015, 0.016
for z0, slope, yr, reach, shift in CREASES:
    no = Vector((0.0, -slope, 1.0)).normalized()
    skin_tree = tree_of(FLANK)
    for o in FLANK:
        bm = bmesh.new()
        bm.from_mesh(o.data)

        def outer():
            return [f for f in bm.faces for c in [f.calc_center_median()] if f.normal.x * c.x > 0.35 and abs(c.x) > 0.78 and yr[0] - 0.02 < c.y < yr[3] + 0.02]
        for v in {v for f in outer() for v in f.verts}:
            h = v.co.z - z0 - slope * v.co.y
            if abs(h) < SLIDE and all(f.normal.x * v.co.x > 0.35 for f in v.link_faces):
                z = z0 + slope * v.co.y + math.copysign(HALF, h)
                hit = skin_tree.ray_cast(Vector((math.copysign(1.5, v.co.x), v.co.y, z)), Vector((-math.copysign(1.0, v.co.x), 0, 0)))[0]
                if hit is not None and abs(hit.x - v.co.x) < 0.02:
                    v.co = Vector((hit.x, v.co.y, z))
        for dz in (HALF, -HALF):
            fs = outer()
            if fs:
                geom = list({v for f in fs for v in f.verts}) + list({e for f in fs for e in f.edges}) + fs
                bmesh.ops.bisect_plane(bm, geom=geom, dist=2e-4, plane_co=(0, 0, z0 + dz), plane_no=no)
        skin = {v for f in outer() for v in f.verts}
        for v in bm.verts:
            x, y, z = v.co
            if abs(x) < 0.76:
                continue
            h = z - z0 - slope * y
            if v not in skin and o.name.startswith("door."):  # the inner panel steps back: it came through the hollow as black wedges
                v.co.x = math.copysign(max(abs(x) - 0.030 * max(0.0, 1.0 - abs(h) / 0.30) * ramp(yr[0], yr[1], y), 0.70), x)
                continue
            d = shift[0] * max(0.0, 1.0 - h / reach[0]) if h > 0.0 else shift[1] * max(0.0, 1.0 + h / reach[1])
            d *= ramp(yr[0], yr[1], y) * ramp(yr[3], yr[2], y) * step(0.76, 0.84, abs(x))
            v.co.x = math.copysign(min(abs(x) + d, 0.9998), x)
        bm.to_mesh(o.data)
        bm.free()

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


slab("Tail_Gap", lambda x: band_lo(x) - 0.010, lambda x: band_hi(x) + 0.010, np.linspace(-0.845, 0.845, 57), "Seam", 0.0015, rows=2, sink=0.004)  # the shadow gap round the band
slab("Tail_Band", band_lo, band_hi, XS, "Band", 0.008)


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

for s in (1.0, -1.0):  # joints between the lamps and the middle panel
    ribbon("Band_Joint", path([(s * 0.385, 0.934), (s * 0.385, 0.780)]), 0.006, "Seam", 0.008, 0.0015)
GLYPH = {"K": [[(0, 0), (0, 1)], [(0.72, 1), (0.08, 0.48)], [(0.25, 0.62), (0.75, 0)]], "A": [[(0, 0), (0.40, 1), (0.80, 0)], [(0.16, 0.30), (0.64, 0.30)]],
         "G": [[(0.75, 1), (0, 1), (0, 0), (0.75, 0), (0.75, 0.50), (0.42, 0.50)]], "E": [[(0.70, 1), (0, 1), (0, 0), (0.70, 0)], [(0, 0.5), (0.60, 0.5)]],
         "R": [[(0, 0), (0, 1), (0.72, 1), (0.72, 0.45), (0, 0.45)], [(0.36, 0.45), (0.75, 0)]], "O": [[(0, 0), (0, 1), (0.75, 1)], [(0.75, 1), (0.75, 0), (0, 0)]]}
LH, LX = 0.033, -0.128  # letter height, start: from behind the name stands right of the badge


def letter_y(x, z):
    """In front of the band's ridges: half of the last letter sank into one."""
    return max(band_y(x + dx, z + dz) for dx in (-0.03, 0.0, 0.03) for dz in (-0.018, 0.0, 0.018))


for i, ch in enumerate("KAGERO"):
    for stroke in GLYPH[ch]:
        ribbon("Name", [(LX - i * 0.040 - u * LH, 0.842 + v * LH) for u, v in stroke], 0.0055, "Letter", 0.006, 0.004, letter_y)

# ------------------------------------------------------------------ rear bumper: its own volume over the hull, round a deep plate recess
PZ = (0.583, 0.698)
PX = 0.26
RX = PX + 0.050  # half width of the recess
# Stations along half the bumper: straight back over the tail up to |x| = CX, then round the corner to the wheel arch by
# the angle about (CX, CY). The hull is read at three heights; the old vent slot in the corner is bridged (convex hull).
CX, CY = 0.70, 1.72
TH = [math.radians(a) for a in range(90, -26, -5)]
HZ = (0.60, 0.66, 0.74)


def corner_radii(z):
    r = []
    for a in TH:
        d = Vector((math.cos(a), math.sin(a), 0.0))
        h = paint_tree.ray_cast(Vector((CX, CY, z)) + d, -d)[0]
        r.append(max((h - Vector((CX, CY, z))).dot(d), 0.0) if h is not None else 0.0)
    for i in range(1, len(r)):  # a station inside the chord of any pair round it is in the slot
        for a in range(i):
            for b in range(i + 1, len(r)):
                if r[a] < 0.2 or r[b] < 0.2 or TH[a] - TH[b] > 1.6:
                    continue
                pa, pb = [Vector((math.cos(TH[k]), math.sin(TH[k]))) * r[k] for k in (a, b)]
                n = Vector((pb.y - pa.y, pa.x - pb.x)).normalized()
                c = n.dot(Vector((math.cos(TH[i]), math.sin(TH[i]))))
                if abs(c) > 1e-6:
                    r[i] = max(r[i], n.dot(pa) / c)
    return r


CR = [corner_radii(z) for z in HZ]
print("corner radii", [[round(v, 3) for v in r] for r in CR])


def station(u):
    """u = |x| on the tail, CX + (turned angle / 100 degrees) round the corner. Returns hull(z) -> (x, y) and the outward normal."""
    if u <= CX:
        return (lambda z: (u, tail_y(u, max(z, 0.58)))), (0.0, 1.0)
    a = math.radians(90.0 - 100.0 * (u - CX))
    k = min((90.0 - math.degrees(a)) / 5.0, len(TH) - 1.0)

    def at(z):
        r = [float(np.interp(k, range(len(TH)), q)) for q in CR]
        v = float(np.interp(z, HZ, r))
        return CX + v * math.cos(a), CY + v * math.sin(a)
    p, q = [(CX + float(np.interp(min(max(k + d, 0.0), len(TH) - 1.0), range(len(TH)), CR[1])) * math.cos(math.radians(90.0 - 5.0 * min(max(k + d, 0.0), len(TH) - 1.0))),
             CY + float(np.interp(min(max(k + d, 0.0), len(TH) - 1.0), range(len(TH)), CR[1])) * math.sin(math.radians(90.0 - 5.0 * min(max(k + d, 0.0), len(TH) - 1.0)))) for d in (-0.8, 0.8)]
    t = Vector((q[0] - p[0], q[1] - p[1])).normalized()
    return at, (-t.y, t.x) if -t.y * math.cos(a) + t.x * math.sin(a) > 0 else (t.y, -t.x)


U_END = CX + 1.09
U_LO = ([0.0, 0.60, 0.76, 1.10, U_END], [0.518, 0.518, 0.583, 0.596, 0.604])  # lower edge: up at the corner, the tyre shows below it
U_HI = ([0.0, 0.64, 0.86, 1.15, 1.40, U_END], [0.705, 0.705, 0.757, 0.755, 0.722, 0.650])  # upper edge: up to the lamp, down to the arch
U_OUT = ([0.0, 0.66, 0.95, 1.25, U_END], [0.044, 0.042, 0.016, 0.009, 0.007])  # how far it stands off the hull


def bumper_col(u, top=None):
    """One column of the bumper from its rolled lower edge over the upright face to the shelf that meets the hull."""
    at, n = station(u)
    lo_, hi_, off = [float(np.interp(u, *t)) for t in (U_LO, U_HI, U_OUT)]
    sh = min(0.034, (hi_ - lo_) * 0.4)  # height of the shelf
    roll = min(0.030, (hi_ - lo_) * 0.3)
    zs = [(lo_, -0.030 * roll / 0.030), (lo_ + roll * 0.27, -0.016 * roll / 0.030), (lo_ + roll * 0.6, -0.005 * roll / 0.030), (lo_ + roll, 0.0)]
    if top is None:
        zs += [(z, 0.0) for z in np.linspace(lo_ + roll, hi_ - sh, 3)[1:]]
        zs += [(hi_ - sh * (1.0 - t), 0.0) for t in (0.25, 0.6, 1.0)]
    else:
        zs += [(top, 0.0)]
    base = at(0.66)
    col = []
    for z, back_ in zs:
        hx, hy = at(z)
        k = step(hi_ - sh, hi_, z)
        # upright below the shelf: the hull leans in towards its lower edge, the bumper does not
        px, py_ = base[0] * (1.0 - k) + hx * k, base[1] * (1.0 - k) + hy * k
        d = off * (1.0 - k) + float(np.interp(u, (0.78, 0.86, 1.00, 1.25), (0.001, 0.006, 0.006, 0.001))) * k + back_  # over the old lip under the lamp corner
        col.append((px + n[0] * d, py_ + n[1] * d, z))
    return [(col[0][0] - n[0] * 0.05, col[0][1] - n[1] * 0.05, col[0][2])] + col


# the old lower corner goes: the tyre stands free behind the new one
for o in part["M_Paint"]:
    if o.name.startswith(("rear-bumper", "body_car")):
        bm = bmesh.new()
        bm.from_mesh(o.data)
        dead = []
        for f in bm.faces:
            c = f.calc_center_median()
            if abs(c.x) > 0.56 and c.y > 1.60 and (c.z < (0.555 if abs(c.x) < 0.66 else (0.640 if c.y > 1.64 else 0.606)) or (0.80 < abs(c.x) < 0.875 and c.y > 1.95 and c.z < 0.748)):
                dead.append(f)
        bmesh.ops.delete(bm, geom=dead, context="FACES")
        bm.to_mesh(o.data)
        bm.free()
US = np.concatenate([[RX, RX + 0.008], np.linspace(RX + 0.06, CX, 5), np.linspace(CX + 0.05, CX + 0.65, 14), np.linspace(CX + 0.74, U_END, 5)])
for s in (1.0, -1.0):
    g = [bumper_col(u) for u in US]
    g[0] = [(x, y - 0.007, z) for x, y, z in g[0]]  # chamfer to the recess
    g = [[(x - 0.006, y - 0.075, z) for x, y, z in g[0]]] + g
    g = g + [[(x - 0.04, y, z) for x, y, z in g[-1]]]
    loft("Bumper_Side", [[(s * x, y, z) for x, y, z in r] for r in g], "M_Paint", closed=False, caps=False)
    rim = [bumper_col(u)[0] for u in US if u > 0.55]  # dark floor inside the corner: nobody looks up into the shell
    make("Corner_Floor", [(s * x, y, z + 0.012) for x, y, z in rim] + [(s * 0.55, 1.68, 0.612), (s * 0.55, rim[0][1], 0.60)], [tuple(range(len(rim) + 2))], "Arch")
CHIN = 0.566  # top of the bumper under the plate
g = [[(math.copysign(p[0], x), p[1], p[2]) for p in bumper_col(abs(x), CHIN - 0.005)] for x in np.linspace(-RX, RX, 15)]
shelf = [[(r[-1][0], r[-1][1] - 0.007, CHIN), (r[-1][0], r[-1][1] - 0.09, CHIN + 0.004)] for r in g]
loft("Bumper_Chin", [r + q[:1] for r, q in zip(g, shelf)], "M_Paint", closed=False, caps=False)
loft("Chin_Shelf", shelf, "Seam", closed=False, caps=False)  # the floor of the plate recess: in paint it mirrored the sky as a pale line
# the recess: a dark tub with a sloped rim, the plate in front of its back wall
back = max(tail_y(x, z) for x in (0.0, RX) for z in (0.58, 0.66)) + 0.004
ring = []
for dx, zt, zb, y in ((0.004, 0.752, CHIN, 2.112), (-0.006, 0.742, CHIN + 0.002, back + 0.020), (-0.016, 0.728, CHIN + 0.006, back)):
    x = RX + dx
    ring.append([(-x, y - (0.0 if y < 2.11 else 0.0), zb), (x, y, zb), (x, max(y, tail_y(0, zt) + 0.002), zt), (-x, max(y, tail_y(0, zt) + 0.002), zt)])
loft("Plate_Tub", ring, "Seam", closed=True, caps=False)
make("Plate_Back", [ring[-1][0], ring[-1][1], ring[-1][2], ring[-1][3]], [(0, 3, 2, 1)], "Seam")
py = max(tail_y(x, PZ[1]) for x in (0.0, PX)) + 0.006
fr = []
for d, dy in ((0.008, -0.02), (0.008, 0.004), (0.001, 0.004), (0.001, 0.0)):
    x, z0, z1 = PX + d, PZ[0] - d, PZ[1] + d
    fr.append([(-x, py + dy, z0), (x, py + dy, z0), (x, py + dy, z1), (-x, py + dy, z1)])
loft("Plate_Frame", fr, "Band", caps=False)
make("Plate", [(-PX, py + 0.001, PZ[0]), (PX, py + 0.001, PZ[0]), (PX, py + 0.001, PZ[1]), (-PX, py + 0.001, PZ[1])], [(0, 3, 2, 1)], "M_Plate")

# ------------------------------------------------------------------ diffuser: shadow gap, satin frame, fins, two pipes inside it
for o in part["M_Paint"]:  # the inner faces of the stepped corners are black, they flashed as white slivers
    if o.name.startswith(("rear-bumper", "body_car")):
        recolour([o], lambda c, n: abs(c.x) > 0.60 and 1.62 < c.y < (2.2 if o.name.startswith("body_car") else 1.93) and ((c.z < 0.66 and n.x * c.x < -0.05) or (c.z < 0.60 and n.z > 0.5)), "M_Trim")
for s in (1.0, -1.0):  # dark behind the stepped corner: no daylight between the bumper and the wheel well
    loft("Corner_Back", [[(s * x, 1.70, 0.585), (s * x, 1.72, 0.585), (s * x, 1.72, 0.74), (s * x, 1.70, 0.74)] for x in (0.55, 0.90)], "Arch")
DW = 0.64  # half width of the diffuser: the whole tread of the tyre stands beside it
DX = np.linspace(-DW, DW, 23)


def sweep(x):
    return 0.05 * (abs(x) / DW) ** 4


def lower(name, prof, mat, xs=DX):
    """A lower-bumper panel: the (y, z) profile swept across the tail, its ends swept forward with the corners."""
    loft(name, [[(x, y - sweep(x), z) for y, z in prof] for x in xs], mat, closed=True, caps=True)


for o in part["M_Paint"]:  # the old skin below the new bumper goes: it stood in front of the diffuser once that moved in
    bm = bmesh.new()
    bm.from_mesh(o.data)
    dead = [f for f in bm.faces if abs(f.calc_center_median().x) < 0.64 and f.calc_center_median().y > 1.80 and f.calc_center_median().z < 0.56]
    print("OLD SKIN", o.name, len(dead), [tuple(round(g([v.co[i] for f in dead for v in f.verts]), 3) for g in (min, max)) for i in range(3)] if dead else "")
    bmesh.ops.delete(bm, geom=dead, context="FACES")
    bm.to_mesh(o.data)
    bm.free()
lower("Dif_Gap", [(1.93, 0.560), (2.062, 0.556), (2.060, 0.500), (1.93, 0.500)], "Seam", np.linspace(-0.60, 0.60, 13))
# 2026-12-14, third pass: 15 percent lower to the eye (blade edge 0.186 to 0.222 m, ledge 0.512 to 0.500) and 6 cm further in than the bumper's old tray
lower("Dif_Ledge", [(1.93, 0.500), (2.046, 0.500), (2.056, 0.494), (2.054, 0.476), (2.042, 0.470), (1.93, 0.470)], "Dif")
lower("Dif_Face", [(1.90, 0.49), (1.985, 0.48), (1.935, 0.25), (1.85, 0.23)], "Seam", np.linspace(-0.60, 0.60, 13))
FOOT = np.linspace(-0.622, 0.622, 23)  # the blade ends at the feet of the leaning end plates
lower("Dif_Blade", [(1.60, 0.185), (1.98, 0.256), (2.066, 0.250), (2.080, 0.243), (2.076, 0.229), (1.98, 0.220), (1.60, 0.160)], "Dif", FOOT)
lower("Dif_Blade_Edge", [(2.070, 0.250), (2.081, 0.2445), (2.081, 0.2395), (2.070, 0.239)], "DifEdge", FOOT)


def fin(name, x, pr, edge, w, lean=0.0):
    """An upright plate at x, w thick. edge = its trailing line, 3 mm proud in the lighter tone. lean: how far in the foot stands."""
    def at(s, dx, y, z):
        return (s * (x + dx - lean * (0.47 - z) / 0.22), y - sweep(x), z)
    for s in (1.0, -1.0):
        loft(name, [[at(s, dx, y, z) for y, z in pr] for dx in (-w / 2, w / 2)], "Dif")
        loft(name + "_Edge", [[at(s, dx, y, z) for y, z in edge + [(y - 0.004, z) for y, z in edge[::-1]]] for dx in (-w / 2 - 0.001, w / 2 + 0.001)], "DifEdge")


for s in (1.0, -1.0):
    make("Dif_Side", [(s * 0.585, 1.70, 0.20), (s * 0.585, 1.97, 0.23), (s * 0.60, 2.00, 0.60), (s * 0.60, 1.70, 0.60)], [(0, 1, 2, 3) if s > 0 else (3, 2, 1, 0)], "Arch")
TRAIL = [(2.040, 0.472), (2.046, 0.38), (2.062, 0.249)]  # trailing line of the fins, from the ledge to the blade
for x in (0.235, 0.36, 0.49):
    fin("Dif_Fin", x, [(1.95, 0.472), *TRAIL, (1.90, 0.232)], [(y + 0.0035, z) for y, z in TRAIL], 0.010)
# the outer one is an end plate: it leans in and sweeps down towards the wheel and hides the liner's edge
fin("Dif_End", 0.634, [(1.60, 0.255), (1.78, 0.282), (1.92, 0.345), (1.96, 0.480), (2.044, 0.480), TRAIL[1], (2.072, 0.250), (2.068, 0.226), (1.60, 0.158)],
    [(2.0475, 0.478), (2.0495, 0.38), (2.0755, 0.250)], 0.012, 0.018)
EX_Z, EX_Y = (0.292, 0.440), 2.050


def trapeze(inset, y):
    z0, z1 = EX_Z[0] + inset, EX_Z[1] - inset
    b, t = 0.140 - inset * 0.8, 0.185 - inset * 1.2
    return [(-b, y, z0), (b, y, z0), (t, y, z1), (-t, y, z1)]


loft("Exhaust_Rim", [trapeze(0.0, 1.93), trapeze(0.0, EX_Y - 0.004), trapeze(0.004, EX_Y)], "Dif", caps=False)
loft("Exhaust_Edge", [trapeze(0.004, EX_Y), trapeze(0.008, EX_Y)], "DifEdge", caps=False)
loft("Exhaust_Wall", [trapeze(0.008, EX_Y), trapeze(0.012, EX_Y - 0.006), trapeze(0.012, 1.97)], "Dif", caps=False)
make("Exhaust_Bore", trapeze(0.010, 1.972), [(0, 1, 2, 3)], "Seam")
PIPE_X, PIPE_Z, PIPE_Y = 0.076, 0.366, 2.078  # the tips stand 2.8 cm proud of the frame; "tail_pipes" in the config (nitro flames) follows PIPE_Y


def tube(s, stations):
    return [[(s * PIPE_X + r * math.cos(a), y, PIPE_Z + r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 25)[:-1]] for r, y in stations]


for s in (1.0, -1.0):
    # the inner wall is black. It was polished metal and mirrored the sky: the bright blue discs of the day frames
    loft("Pipe", tube(s, ((0.047, 1.974), (0.047, PIPE_Y - 0.012), (0.0505, PIPE_Y - 0.007), (0.0505, PIPE_Y - 0.003))), "M_Exhaust", caps=False)
    loft("Pipe_Lip", tube(s, ((0.0505, PIPE_Y - 0.003), (0.047, PIPE_Y), (0.042, PIPE_Y - 0.001), (0.039, PIPE_Y - 0.005))), "PipeLip", caps=False)
    loft("Pipe_Wall", tube(s, ((0.039, PIPE_Y - 0.005), (0.038, 1.976))), "Seam", caps=False)
    make("Pipe_Bore", tube(s, ((0.039, 1.977),))[0], [tuple(range(24))], "Seam")

# ------------------------------------------------------------------ shut lines, door handles
hull = tree_of([o for o in bpy.data.objects if o.type == "MESH" and o.data.materials and o.data.materials[0] == mats["M_Paint"]])


def seam(name, pts, width=0.006, proud=0.0012, gap=0.02, mat="Line", closed=False):
    """A dark strip on the paint along a 3D polyline near it."""
    pts = [Vector(p) for p in pts] + ([Vector(pts[0])] if closed else [])
    fine = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        k = max(1, int((b - a).length / gap))
        fine += [a.lerp(b, j / k) for j in range(1, k + 1)]
    snap = [hull.find_nearest(p)[:2] for p in fine]
    rows = []
    for i, (p, n) in enumerate(snap):
        t = (snap[min(i + 1, len(snap) - 1)][0] - snap[max(i - 1, 0)][0]).normalized()
        w = n.cross(t).normalized() * width * 0.5
        rows.append([q + m * proud for q, m in (hull.find_nearest(p + w * k)[:2] for k in (-1.0, 0.0, 1.0))])
    ob = loft(name, rows, mat, closed=False, caps=False)
    if sum(f.normal.dot(hull.find_nearest(f.center)[1]) for f in ob.data.polygons) < 0.0:
        ob.data.flip_normals()


def curve(pts, n=8):
    """Catmull-Rom through the points."""
    P = [Vector(p) for p in pts]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for k in range(n):
            t = k / n
            out.append(0.5 * (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t ** 3))
    return out + [P[-2]]


def edge_seams(obs, width=0.005):
    """A dark strip along the outer edge of a source panel (door, boot lid): its gap was too thin to draw."""
    vs, fs = [], []
    for o in obs:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        for e in bm.edges:
            sk = [f for f in e.link_faces if hull.find_nearest(f.calc_center_median() + f.normal * 0.02)[0] is not None and (f.normal.z > 0.55 or abs(f.normal.x) > 0.6)]
            if not sk or (len(e.link_faces) == 2 and e.link_faces[0].normal.dot(e.link_faces[1].normal) > 0.6):
                continue
            f = max(sk, key=lambda q: q.calc_area())
            mid = (e.verts[0].co + e.verts[1].co) * 0.5
            if any(abs(mid.z - z0 - k * mid.y) < 0.013 for z0, k, *_ in CREASES) and abs((e.verts[1].co - e.verts[0].co).normalized().z) < 0.3:
                continue  # a flank crease, not the panel's edge
            if hull.ray_cast(mid + f.normal * 0.004, f.normal, 0.5)[0] is not None:
                continue  # an inner edge
            away = (mid - f.calc_center_median())
            d = (e.verts[1].co - e.verts[0].co).normalized()
            away = (away - d * away.dot(d) - f.normal * away.dot(f.normal)).normalized()
            b = len(vs)
            lift_ = f.normal * 0.0012
            vs += [e.verts[0].co + lift_ - away * 0.001, e.verts[1].co + lift_ - away * 0.001, e.verts[1].co + lift_ + away * width, e.verts[0].co + lift_ + away * width]
            n = (vs[b + 1] - vs[b]).cross(vs[b + 2] - vs[b])
            fs.append((b, b + 1, b + 2, b + 3) if n.dot(f.normal) > 0 else (b, b + 3, b + 2, b + 1))
        bm.free()
    me = bpy.data.meshes.new("Panel_Seam")
    me.from_pydata([tuple(v) for v in vs], [], fs)
    me.materials.append(mats["Line"])
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("Panel_Seam", me))
    print("panel seams", len(fs))


edge_seams([o for o in part["M_Paint"] if o.name.startswith("door.")])
LID = [v.co for o in part["M_Paint"] if o.name.startswith("trunk_car") for v in o.data.vertices]
for s in (1.0, -1.0):
    # bumper to quarter panel: from the lamp forward, then down to the wheel arch
    edge = [bumper_col(u)[-1] for u in US if u > 0.36]
    seam("Bumper_Seam", [(s * x, y, z + 0.004) for x, y, z in edge], 0.007, 0.002)
    side = []
    for y in np.linspace(1.50, 2.01, 12):  # boot lid to quarter panel, over the source's hairline gap
        near = [(abs(c.x), c.z) for c in LID if abs(c.y - y) < 0.03 and c.x * s > 0.6]  # only the rim: an inner point drew the strip across the lid
        if near:
            side.append((y, *max(near)))

    def over(x, y, s=s):
        """The highest paint round the point: on one sample the strip sank in here and there."""
        return max(h.z for dx in (-0.006, 0.0, 0.006) for dy in (-0.010, 0.0, 0.010) for h in [hull.ray_cast(Vector((s * (x + dx), y + dy, 1.16)), Vector((0, 0, -1)))[0]] if h is not None) + 0.0015

    loft("Lid_Seam", [[(s * (x - 0.002), y, over(x - 0.002, y)), (s * (x + 0.005), y, over(x + 0.005, y))] for y, x, z in side], "Line", closed=False, caps=False)
    for w, pr, m, u0, u1 in ((0.028, 0.0012, "Line", 0.50, 0.80), (0.015, 0.003, "Reflector", 0.507, 0.793)):  # slim corner reflector in a dark slot
        seam("Reflector", [(s * p[0], p[1], 0.618 + 0.10 * (u - 0.5)) for u in np.linspace(u0, u1, 9) for p in [bumper_col(u)[5]]], w, pr, mat=m)
    # flush door handle: a dark pocket and a painted bar in front of it
    seam("Handle_Pocket", [(s * 0.95, 0.40, 0.772), (s * 0.95, 0.60, 0.778)], 0.036, 0.0015)
    seam("Handle_Bar", [(s * 0.95, 0.415, 0.774), (s * 0.95, 0.585, 0.779)], 0.024, 0.010, mat="Dif")
seam("Fuel_Flap", [(-0.93, 1.36 + 0.075 * math.cos(a), 0.912 + 0.043 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 33)[:-1]], 0.005, closed=True)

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
    r0 = WHEEL[k][1] + 0.052
    for s in (1.0, -1.0):
        vs, fs = [], []
        n = 28
        for j in range(n + 1):
            a = math.radians((-32 if k == "F" else -30.5) + (244 if k == "F" else 242.5) * j / n)
            r = r0 - (0.028 * min(1.0, max(0.0, (-12.0 - math.degrees(a)) / 12.0)) if k == "R" else 0.0)  # its foot draws in: a black tooth hung below the diffuser
            low = min(1.0, max(0.0, ((24.0 if k == "R" and math.cos(a) > 0.0 else -4.0) - math.degrees(math.asin(math.sin(a)))) / 14.0))  # under the sill the liner draws back to its wall: its ends stood out as black shards beside the tyres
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
for o in wheels:  # the rear tyres reach 3 cm further inboard: a wide tread from behind, the same outer edge and wheel centre
    if o.name.startswith("wheel_R"):
        s = 1.0 if o.location.x > 0.0 else -1.0
        tyre = {i for p in o.data.polygons if p.material_index == 0 for i in p.vertices}
        for i in tyre:
            v = o.data.vertices[i]
            if v.co.x * s < -0.03:
                v.co.x -= s * 0.03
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
