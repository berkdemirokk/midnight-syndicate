"""STREET EMPIRE - Neon Wharf harbour props (env-maslak-wharf lane): ship-to-shore crane, weathered container stacks,
high-mast flood light, modern davit street lamp. Kit prop format (catalog.json items, LOD1 files where heavy).

blender.exe --background --factory-startup --python build_props.py -- build

Original shapes, no real makes or logos. Only materials of the engine's prop table (M_Metal_Grey, M_Container_*, M_Lamp_Cool ...).
Blender Z up, front -Y, origin = ground centre. Output ./out_props/prop_*.glb, catalog.json.
"""
import importlib.util
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("kb", os.path.join(HERE, "..", "kit_buildings", "build_buildings.py"))
kb = importlib.util.module_from_spec(_spec)
_argv = sys.argv
sys.argv = [_argv[0], "--", "none"]
_spec.loader.exec_module(kb)
sys.argv = _argv
Builder, Vector = kb.Builder, kb.Vector
OUT = os.path.join(HERE, "out_props")
SEED = 20261201
for _n, _c, _e in (("M_Metal_Grey", "#525559", None), ("M_Metal_Dark", "#101218", None), ("M_Metal_Red", "#8C120D", None),
                   ("M_Container_Blue", "#0D2448", None), ("M_Container_Green", "#124020", None), ("M_Container_Grey", "#4D5054", None),
                   ("M_Container_Red", "#73120D", None), ("M_Concrete", "#5C5C5E", None), ("M_Lamp_Cool", "#BFD8FF", "#BFD8FF"),
                   ("M_Rubber", "#101010", None)):
    kb.FLAT_SLOTS[_n] = dict(base=_c, rough=0.6, metal=0.2, emit=_e or "#000000", estr=8.0 if _e else 0.0, tint=_c, uv="metres")


def beam(b, p0, p1, w, mat, w1=None):
    """Square-section member between two points (w at p0, w1 at p1), side quads and end caps."""
    p0, p1 = Vector(p0), Vector(p1)
    d = (p1 - p0)
    ln = d.length
    if ln < 1e-6:
        return
    d = d / ln
    up = Vector((0, 0, 1)) if abs(d.z) < 0.95 else Vector((1, 0, 0))
    u = d.cross(up).normalized()
    v = d.cross(u).normalized()
    w1 = w if w1 is None else w1
    c0 = [p0 + u * s1 * w / 2 + v * s2 * w / 2 for s1, s2 in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    c1 = [p1 + u * s1 * w1 / 2 + v * s2 * w1 / 2 for s1, s2 in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for k in range(4):
        k2 = (k + 1) % 4
        n = (c0[k] + c0[k2] + c1[k] + c1[k2]) / 4 - (p0 + p1) / 2
        b.poly([c0[k], c0[k2], c1[k2], c1[k]], n, mat)
    b.poly(c1, d, mat)
    b.poly(c0, -d, mat)


def lattice(b, a, c, w, mat, panels, lod, chord=0.45):
    """Two-chord lattice girder in the plane spanned by a->c and X, with zig-zag diagonals."""
    a, c = Vector(a), Vector(c)
    for dx in (-w / 2, w / 2):
        beam(b, a + Vector((dx, 0, 0)), c + Vector((dx, 0, 0)), chord, mat)
    if lod:
        return
    for k in range(panels):
        p = a + (c - a) * (k / panels)
        q = a + (c - a) * ((k + 1) / panels)
        beam(b, p + Vector((-w / 2, 0, 0)), q + Vector((w / 2, 0, 0)), chord * 0.5, mat)
        beam(b, p + Vector((w / 2, 0, 0)), q + Vector((-w / 2, 0, 0)), chord * 0.5, mat)


def crane(lod):
    """Ship-to-shore container crane, boom raised, boom axis along Y (towards the water = +Y here, front -Y faces the road)."""
    b = Builder()
    G, M, R = "M_Metal_Grey", "M_Metal_Grey", "M_Metal_Red"
    gx, yf, yb = 15.0, 7.0, -7.0          # half rail gauge, water-side and land-side leg lines
    hp = 36.0                              # portal beam height
    for sx in (-gx, gx):
        for y in (yf, yb):
            beam(b, (sx, y, 0.0), (sx, y, hp), 2.0, G, 1.4)
            b.box((sx - 1.2, y - 1.2, 0.0), (sx + 1.2, y + 1.2, 0.8), "M_Concrete")
        if lod == 0:
            beam(b, (sx, yb, 0.0), (sx, yf, hp), 0.55, G)
            beam(b, (sx, yf, 0.0), (sx, yb, hp), 0.55, G)
        beam(b, (sx, yb, hp * 0.5), (sx, yf, hp * 0.5), 0.7, G)
        beam(b, (sx, yb, hp), (sx, yf, hp), 2.0, G)
    for y in (yf, yb):
        beam(b, (-gx, y, hp), (gx, y, hp), 2.0, G)
        beam(b, (-gx, y, hp * 0.5), (gx, y, hp * 0.5), 0.7, G)
    # machinery house on the portal
    b.box((-8.0, yb - 5.0, hp), (8.0, yf + 1.0, hp + 5.5), M)
    b.box((-8.2, yb - 5.2, hp + 5.5), (8.2, yf + 1.2, hp + 5.8), "M_Metal_Dark")
    b.box((-3.0, yb - 5.3, hp + 1.0), (3.0, yb - 5.0, hp + 4.0), R)
    # A-frame, back stays, fore stays, boom raised 32 degrees
    ax, ay, az = 0.0, 0.5, hp + 22.0
    for sx in (-gx + 3.0, gx - 3.0):
        beam(b, (sx, yf - 0.5, hp + 5.5), (sx * 0.4, ay, az), 1.6, G, 0.8)
        beam(b, (sx, yb + 0.5, hp + 5.5), (sx * 0.4, ay, az), 1.6, G, 0.8)
    pivot = Vector((0.0, yf + 0.5, hp + 5.0))
    ang = math.radians(34.0)
    blen = 62.0
    tip = pivot + Vector((0.0, blen * math.cos(ang), blen * math.sin(ang)))
    # boom as one lattice with real width (two chords 6 m apart)
    nrm = Vector((0.0, -math.sin(ang), math.cos(ang)))
    npan = 12
    for dx in (-3.0, 3.0):
        for off in (0.0, 3.2):
            beam(b, pivot + nrm * off + Vector((dx, 0, 0)), tip + nrm * off + Vector((dx, 0, 0)), 0.9, G, 0.6)
    if lod == 0:
        for k in range(npan + 1):
            pk = pivot + (tip - pivot) * (k / npan)
            for dx in (-3.0, 3.0):
                beam(b, pk + Vector((dx, 0, 0)), pk + nrm * 3.2 + Vector((dx, 0, 0)), 0.45, G)
            beam(b, pk + Vector((-3.0, 0, 0)), pk + Vector((3.0, 0, 0)), 0.45, G)
            if k < npan:
                pn = pivot + (tip - pivot) * ((k + 1) / npan)
                for dx in (-3.0, 3.0):
                    beam(b, pk + Vector((dx, 0, 0)), pn + nrm * 3.2 + Vector((dx, 0, 0)), 0.4, G)
    beam(b, (0.0, ay, az), (0.0, tip.y, tip.z + 1.0), 0.6, G)            # fore stay
    # back stay: ties down to the rear of the machinery house (it ended 15 m out in the air on two hanging posts before)
    beam(b, (0.0, ay, az), (0.0, yb - 4.0, hp + 5.8), 0.9, G)
    b.box((-2.5, yb - 5.2, hp + 5.8), (2.5, yb - 3.0, hp + 8.4), "M_Metal_Dark")  # counterweight on the house roof
    # tip, red aircraft lights, cabin hanging under the trolley rail
    b.box((-0.4, tip.y - 0.4, tip.z + 1.0), (0.4, tip.y + 0.4, tip.z + 1.8), "M_Aircraft_Red")
    b.box((-0.4, ay - 0.4, az), (0.4, ay + 0.4, az + 0.8), "M_Aircraft_Red")
    # trolley cab: hung from the boom's lower chord by two posts (it floated 10 m below the boom before)
    b.box((-3.0, yf + 8.0, hp + 6.6), (3.0, yf + 11.5, hp + 9.6), "M_Metal_Dark")
    for px in (-2.4, 2.4):
        beam(b, (px, yf + 9.6, hp + 9.5), (px, yf + 9.6, hp + 11.4), 0.7, G)
    lights = [dict(pos_godot=[0.0, round(tip.z + 1.4, 2), round(-tip.y, 2)], color=[1.0, 0.23, 0.19], energy=3.0, range=40.0, type="omni", direction_godot=None),
              dict(pos_godot=[0.0, round(az + 0.5, 2), round(-ay, 2)], color=[1.0, 0.23, 0.19], energy=3.0, range=40.0, type="omni", direction_godot=None)]
    # the boom reaches over the water towards the road (front = -Y), so mirror the build about the XZ plane
    for mat, polys in b.parts.items():
        b.parts[mat] = [([Vector((p.x, -p.y, p.z)) for p in pts][::-1], uvs[::-1]) for pts, uvs in polys]
    for lt in lights:
        lt["pos_godot"][2] = -lt["pos_godot"][2]
    return b, lights


def container(b, x0, y0, z0, L, rng, mat):
    """One 40 ft box laid along X: corrugated long sides (real zig-zag relief), end with door bars and cam locks, corner castings."""
    W, H = 2.44, 2.59
    n = int(L / 0.25)
    pw = L / n
    for sy, ny in ((y0, -1), (y0 + W, 1)):
        for k in range(n):
            xa, xb = x0 + k * pw, x0 + (k + 1) * pw
            d0 = 0.0 if k % 2 == 0 else 0.07
            d1 = 0.07 - d0
            ya, yb = sy - ny * d0, sy - ny * d1
            b.poly([(xa, ya, z0 + 0.1), (xb, yb, z0 + 0.1), (xb, yb, z0 + H - 0.1), (xa, ya, z0 + H - 0.1)], (0, ny, 0), mat)
    b.poly([(x0, y0, z0 + H), (x0 + L, y0, z0 + H), (x0 + L, y0 + W, z0 + H), (x0, y0 + W, z0 + H)], (0, 0, 1), mat)
    b.poly([(x0, y0, z0), (x0, y0 + W, z0), (x0 + L, y0 + W, z0), (x0 + L, y0, z0)], (0, 0, -1), "M_Metal_Dark")
    for ex, nx in ((x0, -1), (x0 + L, 1)):
        b.poly([(ex, y0, z0), (ex, y0 + W, z0), (ex, y0 + W, z0 + H), (ex, y0, z0 + H)] if nx > 0 else [(ex, y0, z0), (ex, y0, z0 + H), (ex, y0 + W, z0 + H), (ex, y0 + W, z0)], (nx, 0, 0), mat)
        for k in range(4):   # door locking bars
            yy = y0 + 0.2 + k * 0.62
            xa, xb = (ex, ex + 0.05) if nx > 0 else (ex - 0.05, ex)
            b.box((xa, yy, z0 + 0.15), (xb, yy + 0.06, z0 + H - 0.15), "M_Metal_Grey")
    for cx in (x0, x0 + L - 0.16):
        for cy in (y0, y0 + W - 0.16):
            for cz in (z0, z0 + H - 0.12):
                b.box((cx, cy, cz), (cx + 0.16, cy + 0.16, cz + 0.12), "M_Metal_Dark")


MATS = ["M_Container_Grey", "M_Container_Blue", "M_Container_Red", "M_Container_Green", "M_Container_Grey", "M_Container_Blue"]


def stack(kind, lod):
    b = Builder()
    rng = random.Random(SEED + hash(kind) % 1000)
    cfg = {"a": (3, 2, 4, 12.2), "b": (4, 2, 3, 12.2), "c": (2, 3, 5, 12.2)}[kind]
    cols, rows, tiers, L = cfg
    for r in range(rows):
        for c in range(cols):
            hh = rng.randint(max(1, tiers - 2), tiers)
            m = rng.choice(MATS)
            for t in range(hh):
                if lod == 1:
                    b.box((c * (L + 0.4), r * 2.6, t * 2.59), (c * (L + 0.4) + L, r * 2.6 + 2.44, (t + 1) * 2.59), m)
                else:
                    container(b, c * (L + 0.4), r * 2.6, t * 2.59, L, rng, rng.choice(MATS) if rng.random() < 0.25 else m)
    return b, []


def highmast(lod):
    b = Builder()
    H = 28.0
    beam(b, (0, 0, 0), (0, 0, H), 0.9, "M_Metal_Grey", 0.45)
    b.box((-1.0, -1.0, 0.0), (1.0, 1.0, 0.8), "M_Concrete")
    b.box((-2.4, -2.4, H), (2.4, 2.4, H + 0.35), "M_Metal_Dark")       # lamp ring
    lights = []
    for k in range(8):
        a = math.radians(45 * k)
        x, y = 2.2 * math.cos(a), 2.2 * math.sin(a)
        b.box((x - 0.5, y - 0.3, H - 0.35), (x + 0.5, y + 0.3, H), "M_Lamp_Cool")
    for a in (0.0, 120.0, 240.0):
        r = math.radians(a)
        lights.append(dict(pos_godot=[round(2.2 * math.cos(r), 2), H - 0.4, round(-2.2 * math.sin(r), 2)], color=[0.88, 0.93, 1.0], energy=9.0, range=30.0,
                           type="spot", direction_godot=[0, -1, 0]))
    return b, lights


def davit(lod):
    """Modern street light: 10.5 m galvanised pole, curved davit arm 3 m to the road side (-Y), flat LED head."""
    b = Builder()
    H = 10.5
    beam(b, (0, 0, 0), (0, 0, H), 0.28, "M_Metal_Grey", 0.16)
    b.box((-0.3, -0.3, 0.0), (0.3, 0.3, 0.6), "M_Concrete")
    pts = [(0, 0, H - 0.3), (0, -0.7, H + 0.35), (0, -1.6, H + 0.7), (0, -2.5, H + 0.7)]
    for p, q in zip(pts[:-1], pts[1:]):
        beam(b, p, q, 0.14, "M_Metal_Grey")
    b.box((-0.32, -3.35, H + 0.55), (0.32, -2.45, H + 0.72), "M_Metal_Dark")
    b.box((-0.28, -3.3, H + 0.5), (0.28, -2.5, H + 0.55), "M_Lamp_Cool")
    lights = [dict(pos_godot=[0.0, H + 0.45, 2.9], color=[0.85, 0.92, 1.0], energy=12.0, range=28.0, type="spot", direction_godot=[0, -1, 0])]
    return b, lights


PROPS = [
    ("harbour_crane_sts", "bay", crane, "STS container crane, boom raised, red aircraft lights"),
    ("harbour_container_stack_a", "bay", lambda l: stack("a", l), "Weathered container stack 3x2, ragged tiers"),
    ("harbour_container_stack_b", "bay", lambda l: stack("b", l), "Weathered container stack 4x2, low"),
    ("harbour_container_stack_c", "bay", lambda l: stack("c", l), "Weathered container stack 2x3, tall"),
    ("harbour_lamp_highmast", "lamp", highmast, "28 m high mast, eight LED floods, three spots"),
    ("lamp_davit_led", "lamp", davit, "Modern davit street light, single flat LED head"),
]


def build_one(pid, cat, fn, notes, lod):
    kb.clear_scene()
    root = kb.bpy.data.objects.new(pid, None)
    kb.bpy.context.scene.collection.objects.link(root)
    bl, lights = fn(lod)
    obj = kb.mesh_object(pid, bl, root)
    name = "prop_%s%s.glb" % (pid, "_lod1" if lod else "")
    kb.export_glb(os.path.join(OUT, name), root, [obj])
    (x0, x1), (y0, y1), (z0, z1) = kb.bounds(bl)
    return name, bl, lights, (x1 - x0, z1 - z0, y1 - y0)


def main():
    os.makedirs(OUT, exist_ok=True)
    items = []
    for pid, cat, fn, notes in PROPS:
        name, bl, lights, size = build_one(pid, cat, fn, notes, 0)
        has_lod1 = cat == "bay"
        lod1_name, lod1_tris = None, None
        if has_lod1:
            lod1_name, b1, _, _ = build_one(pid, cat, fn, notes, 1)[0:4]
            lod1_tris = b1.total_tris()
        mats = sorted(bl.parts.keys())
        items.append(dict(id=pid, category=cat, file=name, size=[round(size[0], 3), round(size[1], 3), round(size[2], 3)], tris=bl.total_tris(),
                          lod1_tris=lod1_tris, lod1_file=lod1_name, collider_tris=0, materials=mats, lights=lights,
                          emissive=bool(lights), mount="ground", notes=notes))
        print("BUILT", pid, bl.total_tris(), "lod1", lod1_tris, "size", [round(s, 1) for s in size])
    json.dump({"coords": "godot_y_up", "source": "assets_src/world/kit_harbour_wharf/build_props.py", "items": items},
              open(os.path.join(OUT, "catalog.json"), "w"), indent=1)


main()
