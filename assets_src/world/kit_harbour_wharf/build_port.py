"""STREET EMPIRE - Neon Wharf container terminal kit (ship-city lane B): rubber-tyred gantry crane, corrugated sheds,
a single 40 ft container for MultiMesh yards (instance colour tints it), cast-iron mooring bollard, chain-link fence panel.
All original shapes, no real makes or logos.

blender.exe --background --factory-startup --python build_port.py

Blender Z up, X along the quay, origin = ground centre. Output ./out_port/prop_*.glb (+ _lod1) and catalog.json.
Materials are flat colour slots resolved by name in the engine (game/assets/world/kits/props/materials.json, see ship_port.py).
"""
import importlib.util
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("kb", os.path.join(HERE, "..", "kit_buildings", "build_buildings.py"))
kb = importlib.util.module_from_spec(_spec)
_argv = sys.argv
sys.argv = [_argv[0], "--", "none"]
_spec.loader.exec_module(kb)
sys.argv = _argv
Builder, Vector = kb.Builder, kb.Vector
OUT = os.path.join(HERE, "out_port")

# name -> (srgb hex, roughness, metal)
NEW_MATS = {
    "M_Container_Base": ("#D9D9D4", 0.62, 0.05),
    "M_Port_Yellow": ("#C9A21B", 0.55, 0.1),
    "M_Port_Steel": ("#6E7378", 0.5, 0.45),
    "M_Port_Dark": ("#34373D", 0.5, 0.4),
    "M_Port_Grey": ("#8A8E93", 0.55, 0.3),
    "M_Shed_Cream": ("#B9AE90", 0.7, 0.35),
    "M_Shed_Blue": ("#51708F", 0.7, 0.35),
    "M_Shed_RoofGreen": ("#3C6A58", 0.65, 0.4),
    "M_Shed_RoofGrey": ("#7C8286", 0.65, 0.4),
    "M_Door_Orange": ("#B4531C", 0.6, 0.2),
    "M_Bollard_Iron": ("#25262A", 0.6, 0.6),
    "M_Bollard_Band": ("#D9B400", 0.6, 0.1),
    "M_Fence_Wire": ("#8A9096", 0.5, 0.7),
    "M_Crane_Blue": ("#5F7B97", 0.55, 0.3),
    "M_Crane_Orange": ("#C2561E", 0.55, 0.2),
}
for _n, (_c, _r, _m) in NEW_MATS.items():
    kb.FLAT_SLOTS[_n] = dict(base=_c, rough=_r, metal=_m, emit="#000000", estr=0.0, tint=_c, uv="metres")
for _n, _c in (("M_Rubber", "#101010"), ("M_Concrete", "#8A8A88")):  # exist in the engine's prop table already
    kb.FLAT_SLOTS[_n] = dict(base=_c, rough=0.7, metal=0.0, emit="#000000", estr=0.0, tint=_c, uv="metres")


def beam(b, p0, p1, w, mat, w1=None):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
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


def cyl_y(b, cx, cy, cz, r, w, n, mat):
    """Wheel: cylinder with its axis along Y (rolls along X)."""
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        am = (a0 + a1) / 2
        p = [(cx + r * math.cos(a0), cy - w / 2, cz + r * math.sin(a0)), (cx + r * math.cos(a1), cy - w / 2, cz + r * math.sin(a1)),
             (cx + r * math.cos(a1), cy + w / 2, cz + r * math.sin(a1)), (cx + r * math.cos(a0), cy + w / 2, cz + r * math.sin(a0))]
        b.poly(p, (math.cos(am), 0, math.sin(am)), mat)
    for sy in (-1, 1):
        b.poly([(cx + r * math.cos(2 * math.pi * k / n), cy + sy * w / 2, cz + r * math.sin(2 * math.pi * k / n)) for k in range(n)], (0, sy, 0), mat)


# ---------------------------------------------------------------------------------------------- container

def container(b, lod):
    """One 40 ft box, origin ground centre, long axis X. Ridged long sides, door end with locking bars and corner castings."""
    L, W, H = 12.19, 2.44, 2.59
    x0, y0, z0 = -L / 2, -W / 2, 0.0
    M = "M_Container_Base"
    if lod == 1:
        b.box((x0, y0, z0), (x0 + L, y0 + W, z0 + H), M)
        return
    n = 40
    pw = L / n
    for sy, ny in ((y0, -1), (y0 + W, 1)):
        for k in range(n):
            xa, xb = x0 + k * pw, x0 + (k + 1) * pw
            d0 = 0.0 if k % 2 == 0 else 0.08
            d1 = 0.08 - d0
            ya, yb = sy - ny * d0, sy - ny * d1
            b.poly([(xa, ya, z0 + 0.1), (xb, yb, z0 + 0.1), (xb, yb, z0 + H - 0.1), (xa, ya, z0 + H - 0.1)], (0, ny, 0), M)
        b.poly([(x0, sy, z0), (x0 + L, sy, z0), (x0 + L, sy, z0 + 0.1), (x0, sy, z0 + 0.1)], (0, ny, 0), M)
        b.poly([(x0, sy, z0 + H - 0.1), (x0 + L, sy, z0 + H - 0.1), (x0 + L, sy, z0 + H), (x0, sy, z0 + H)], (0, ny, 0), M)
    b.poly([(x0, y0, z0 + H), (x0 + L, y0, z0 + H), (x0 + L, y0 + W, z0 + H), (x0, y0 + W, z0 + H)], (0, 0, 1), M)
    b.poly([(x0, y0, z0), (x0, y0 + W, z0), (x0 + L, y0 + W, z0), (x0 + L, y0, z0)], (0, 0, -1), "M_Port_Dark")
    for ex, nx in ((x0, -1), (x0 + L, 1)):
        pts = [(ex, y0, z0), (ex, y0 + W, z0), (ex, y0 + W, z0 + H), (ex, y0, z0 + H)]
        b.poly(pts, (nx, 0, 0), M)
        if nx > 0:  # door end: four locking bars
            for k in range(4):
                yy = y0 + 0.22 + k * 0.58
                b.box((ex, yy, z0 + 0.18), (ex + 0.06, yy + 0.07, z0 + H - 0.18), "M_Port_Grey")
    for cx in (x0, x0 + L - 0.16):
        for cy in (y0, y0 + W - 0.16):
            for cz in (z0, z0 + H - 0.12):
                b.box((cx, cy, cz), (cx + 0.16, cy + 0.16, cz + 0.12), "M_Port_Dark")


# ---------------------------------------------------------------------------------------------- RTG

def rtg(b, lod):
    """Rubber-tyred gantry: spans 6 container rows plus a truck lane. Travels along X. Legs 9 m apart in X, 22 m across in Y,
    girder 17.5 m up, trolley with cabin and spreader, eight rubber tyres in four bogies."""
    Y = "M_Port_Yellow"
    S = "M_Port_Steel"
    gy, gx, hg = 11.0, 4.5, 17.5
    for sx in (-gx, gx):
        for sy in (-gy, gy):
            beam(b, (sx, sy, 1.2), (sx, sy, hg), 1.1, Y, 0.85)                    # leg
            beam(b, (sx, sy, 0.6), (sx, sy, 1.4), 1.6, S)                           # bogie frame
            for tx in (-0.8, 0.8):
                cyl_y(b, sx + tx, sy, 0.62, 0.62, 0.45, 10 if lod == 0 else 6, "M_Rubber")
            if lod == 0:
                beam(b, (sx, sy, 3.0), (sx * 0.6, sy * 0.8, hg - 1.0), 0.28, S)    # raked brace
    for sy in (-gy, gy):                                                            # cross girders on the legs (along X)
        beam(b, (-gx - 0.8, sy, hg), (gx + 0.8, sy, hg), 1.3, Y)
    for sx in (-gx, gx):                                                            # end beams across the span
        beam(b, (sx, -gy, hg), (sx, gy, hg), 1.5, Y)
        beam(b, (sx, -gy, 9.0), (sx, gy, 9.0), 0.5, S)
    beam(b, (-gx, -gy, hg + 0.7), (gx, -gy, hg + 0.7), 0.3, S)                      # guard rails
    beam(b, (-gx, gy, hg + 0.7), (gx, gy, hg + 0.7), 0.3, S)
    # trolley, cabin hanging at one end, spreader and a box on its hooks
    b.box((-1.6, -2.4, hg + 0.7), (1.6, 2.4, hg + 1.9), S)
    b.box((-1.3, -gy + 0.2, hg - 3.4), (1.3, -gy + 2.6, hg - 0.9), "M_Door_Orange")
    b.box((-1.1, -gy + 0.1, hg - 2.7), (1.1, -gy + 0.4, hg - 1.4), "M_Port_Dark")  # cabin window band
    for sy in (-1.0, 1.0):
        beam(b, (-0.8, sy * 0.6 + 0.0, hg - 0.3), (-0.8, sy * 0.6, 12.4), 0.09, "M_Port_Dark")
        beam(b, (0.8, sy * 0.6, hg - 0.3), (0.8, sy * 0.6, 12.4), 0.09, "M_Port_Dark")
    b.box((-3.2, -0.7, 12.0), (3.2, 0.7, 12.5), S)
    if lod == 0:
        # a lift of two containers on the spreader
        b.box((-3.0, -1.2, 9.3), (3.0, 1.2, 11.9), "M_Door_Orange")
        beam(b, (0, -gy, hg + 1.9), (0, -gy, hg + 3.0), 0.12, "M_Port_Dark")


# ---------------------------------------------------------------------------------------------- shed

def shed(b, lod, wall, roof, L=56.0, D=24.0):
    """Corrugated warehouse: concrete plinth, ridged wall cladding, shallow gable roof with ridged sheets, roll-up doors, vent ridge."""
    xa, xb, ya, yb = -L / 2, L / 2, -D / 2, D / 2
    H, R = 7.2, 10.2
    b.box((xa - 0.2, ya - 0.2, 0.0), (xb + 0.2, yb + 0.2, 0.9), "M_Concrete")
    pitch = 0.5 if lod == 0 else 4.0
    n = max(2, int(L / pitch))
    for sy, ny in ((ya, -1), (yb, 1)):                                              # long walls
        for k in range(n):
            x0, x1 = xa + (xb - xa) * k / n, xa + (xb - xa) * (k + 1) / n
            d0 = 0.0 if k % 2 == 0 else 0.1
            d1 = 0.1 - d0
            if lod:
                d0 = d1 = 0.0
            b.poly([(x0, sy - ny * d0, 0.9), (x1, sy - ny * d1, 0.9), (x1, sy - ny * d1, H), (x0, sy - ny * d0, H)], (0, ny, 0), wall)
    for ex, nx in ((xa, -1), (xb, 1)):                                              # gable ends
        b.poly([(ex, ya, 0.9), (ex, yb, 0.9), (ex, yb, H), (ex, 0, R), (ex, ya, H)] if nx > 0 else
               [(ex, ya, 0.9), (ex, ya, H), (ex, 0, R), (ex, yb, H), (ex, yb, 0.9)], (nx, 0, 0), wall)
    # roll-up doors on the +X gable end and three on the long wall facing -Y
    for k in range(3):
        cy = ya + D * (k + 0.5) / 3
        b.box((xb, cy - 3.0, 0.9), (xb + 0.15, cy + 3.0, 6.0), "M_Door_Orange")
        b.box((xb, cy - 3.3, 6.0), (xb + 0.25, cy + 3.3, 6.35), "M_Port_Grey")
    for k in range(4):
        cx = xa + L * (k + 0.5) / 4
        b.box((cx - 2.5, ya - 0.15, 0.9), (cx + 2.5, ya, 5.2), "M_Door_Orange")
    # clerestory light band below the eaves on the yard side
    if lod == 0:
        for k in range(8):
            cx = xa + L * (k + 0.5) / 8
            b.box((cx - 2.2, ya - 0.1, 5.7), (cx + 2.2, ya, 6.7), "M_Port_Dark")
    # roof: two ridged slopes
    nr = max(2, int(L / (0.6 if lod == 0 else 8.0)))
    for sy, ny in ((ya, -1), (yb, 1)):
        for k in range(nr):
            x0, x1 = xa + (xb - xa) * k / nr, xa + (xb - xa) * (k + 1) / nr
            lift = 0.0 if lod or k % 2 == 0 else 0.08
            p0, p1 = (x0, sy + ny * -0.5, H), (x1, sy + ny * -0.5, H)
            q0, q1 = (x0, 0.0, R + lift), (x1, 0.0, R + lift)
            nn = (0, ny * -(R - H) / (D / 2), 1)
            b.poly([p0, p1, q1, q0], nn, roof)
    # ridge vent cap and eave gutters
    b.box((xa, -0.7, R), (xb, 0.7, R + 0.7), roof)
    if lod == 0:
        b.box((xa, ya - 0.7, H - 0.1), (xb, ya - 0.5, H + 0.15), "M_Port_Grey")
        b.box((xa, yb + 0.5, H - 0.1), (xb, yb + 0.7, H + 0.15), "M_Port_Grey")


# ---------------------------------------------------------------------------------------------- bollard / fence

def bollard(b, lod):
    b.box((-0.45, -0.45, 0.0), (0.45, 0.45, 0.12), "M_Concrete")
    b.prism(0.0, 0.0, 0.12, 0.3, 0.38, 10 if lod == 0 else 6, "M_Bollard_Iron")
    b.prism(0.0, 0.0, 0.5, 0.36, 0.08, 10 if lod == 0 else 6, "M_Bollard_Iron")
    b.prism(0.0, 0.0, 0.3, 0.315, 0.1, 10 if lod == 0 else 6, "M_Bollard_Band")


def fence(b, lod):
    """12 m chain-link panel: three posts, top rail, bottom rail, diamond mesh as a grid of thin wires, three barbed-wire strands on a slanted arm."""
    L, H = 12.0, 2.4
    for px in (-L / 2, 0.0, L / 2):
        beam(b, (px, 0, 0.0), (px, 0, H + 0.2), 0.12, "M_Fence_Wire")
        beam(b, (px, 0, H + 0.2), (px, -0.35, H + 0.65), 0.07, "M_Fence_Wire")
    beam(b, (-L / 2, 0, H), (L / 2, 0, H), 0.07, "M_Fence_Wire")
    beam(b, (-L / 2, 0, 0.1), (L / 2, 0, 0.1), 0.07, "M_Fence_Wire")
    for k in range(3):
        beam(b, (-L / 2, -0.35 * (k + 1) / 3, H + 0.2 + 0.15 * (k + 1)), (L / 2, -0.35 * (k + 1) / 3, H + 0.2 + 0.15 * (k + 1)), 0.02, "M_Fence_Wire")
    if lod == 1:
        return
    step = 0.5
    k = 0
    while k * step <= L:
        x = -L / 2 + k * step
        beam(b, (x, 0, 0.1), (min(x + 1.2, L / 2), 0, H), 0.018, "M_Fence_Wire")
        beam(b, (x, 0, H), (min(x + 1.2, L / 2), 0, 0.1), 0.018, "M_Fence_Wire")
        k += 1


def sts(b, lod):
    """The wharf kit's quay crane (build_props.crane, same geometry) repainted: light blue-grey steel, orange panels, mid-grey
    machinery roof (the kit's own flat colours read black from the road). Full size: 30 m gauge, 62 m boom."""
    path = os.path.join(HERE, "build_props.py")
    src = open(path, encoding="utf-8").read().split("\nPROPS = [")[0]
    ns = {"__file__": path}
    saved = sys.argv
    exec(compile(src, "build_props_head", "exec"), ns)
    sys.argv = saved
    cb, _lights = ns["crane"](lod)
    remap = {"M_Metal_Grey": "M_Crane_Blue", "M_Metal_Red": "M_Crane_Orange", "M_Metal_Dark": "M_Port_Dark"}
    for mat, polys in cb.parts.items():
        b.parts.setdefault(remap.get(mat, mat), []).extend(polys)


PROPS = [
    ("port_sts", "bay", sts, "Quay crane repainted for the container terminal, boom raised"),
    ("port_container", "bay", container, "40 ft container, ridged sides, tinted per instance (vertex colour white base)"),
    ("port_rtg", "bay", rtg, "Rubber-tyred gantry crane, yellow, lift on the spreader"),
    ("port_shed_a", "bay", lambda b, lod: shed(b, lod, "M_Shed_Cream", "M_Shed_RoofGreen"), "56x24 m corrugated shed, cream walls, green roof"),
    ("port_shed_b", "bay", lambda b, lod: shed(b, lod, "M_Shed_Blue", "M_Shed_RoofGrey", 44.0, 22.0), "44x22 m corrugated shed, blue walls, grey roof"),
    ("port_bollard", "lamp", bollard, "Cast-iron mooring bollard with a yellow band"),
    ("port_fence", "lamp", fence, "12 m chain-link panel with a barbed arm"),
]


def build_one(pid, fn, lod):
    kb.clear_scene()
    root = kb.bpy.data.objects.new(pid, None)
    kb.bpy.context.scene.collection.objects.link(root)
    bl = Builder()
    fn(bl, lod)
    obj = kb.mesh_object(pid, bl, root)
    name = "prop_%s%s.glb" % (pid, "_lod1" if lod else "")
    kb.export_glb(os.path.join(OUT, name), root, [obj])
    (x0, x1), (y0, y1), (z0, z1) = kb.bounds(bl)
    return name, bl, (x1 - x0, z1 - z0, y1 - y0)


def main():
    os.makedirs(OUT, exist_ok=True)
    items = []
    for pid, cat, fn, notes in PROPS:
        name, bl, size = build_one(pid, fn, 0)
        name1, b1, _ = build_one(pid, fn, 1)
        items.append(dict(id=pid, category=cat, file=name, size=[round(s, 3) for s in size], tris=bl.total_tris(),
                          lod1_tris=b1.total_tris(), lod1_file=name1, collider_tris=0, materials=sorted(bl.parts.keys()),
                          lights=[], emissive=False, mount="ground", notes=notes))
        print("BUILT", pid, bl.total_tris(), "lod1", b1.total_tris(), "size", [round(s, 1) for s in size])
    json.dump({"coords": "godot_y_up", "source": "assets_src/world/kit_harbour_wharf/build_port.py", "items": items},
              open(os.path.join(OUT, "catalog.json"), "w"), indent=1)
    json.dump({n: dict(base=c, roughness=r, metallic=m) for n, (c, r, m) in NEW_MATS.items()}, open(os.path.join(OUT, "materials.json"), "w"), indent=1)


main()
