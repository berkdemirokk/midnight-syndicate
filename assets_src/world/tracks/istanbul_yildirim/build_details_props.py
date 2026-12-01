"""Yildirim neighbourhood detail props (Blender 5.3, deterministic, original geometry).

Run: blender -b --factory-startup --python build_details_props.py
Writes details_out/prop_yd_<id>.glb (+ _lod1.glb) and details_out/catalog.json, details_out/materials.json.

Props: dolmus (minibus), bus shelter, school gate, neighbourhood mosque, market stall (3 colourways), delivery van
(2 colourways). Coordinates: Blender metres, Z up, origin on the ground at the footprint centre, the prop faces -Y
(= Godot +Z, the CityBuilder "front"); vehicles point their nose along -Y. LOD0 and LOD1 are separate builds of the same
prop (fewer segments, no small parts). Colliders are "-convcolonly" boxes in the LOD0 file only.
Materials: names are bound by CityBuilder through MaterialLibrary (textured CC0 walls and wood from the existing kits,
M_YD_* paints from details_out/materials.json). Every mesh carries baked vertex colours (dirt and ambient gradient) that the
library's StandardMaterial3D multiplies into the albedo.
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "kit_props"))
import build_props as bp  # noqa: E402
from build_props import Geo, box, cyl, put, tube  # noqa: E402

OUT = os.path.join(HERE, "details_out")
os.makedirs(OUT, exist_ok=True)

# ----------------------------------------------------------------------------- materials
# name -> (Blender preview colour, roughness, metallic). Godot binds the same names from the materials.json files.
EXISTING = {
    "M_Plaster_Cream": ((0.89, 0.84, 0.70), 0.85, 0.0),   # kits/istanbul (CC0 beige_wall_001)
    "M_Plaster_Ochre": ((0.72, 0.57, 0.31), 0.85, 0.0),   # kits/istanbul (CC0 clay_plaster)
    "M_Concrete_Smooth": ((0.55, 0.55, 0.55), 0.8, 0.0),  # kits/buildings (CC0 brushed_concrete_03)
    "M_Wood_Planks": ((0.35, 0.22, 0.12), 0.8, 0.0),      # kits/buildings (CC0 dark_wooden_planks)
    "M_Metal_Dark": ((0.05, 0.055, 0.065), 0.45, 0.6),
    "M_Metal_Grey": ((0.32, 0.34, 0.36), 0.5, 0.5),
    "M_Metal_Green": ((0.08, 0.2, 0.14), 0.5, 0.3),
    "M_Metal_Red": ((0.55, 0.07, 0.05), 0.45, 0.2),
    "M_Rubber": ((0.02, 0.02, 0.022), 0.9, 0.0),
    "M_Collider": ((0.5, 0.5, 0.5), 0.9, 0.0),
    "M_Chevron_White": ((0.92, 0.92, 0.9), 0.25, 0.0),
    "M_Awning_A": ((0.55, 0.08, 0.06), 0.7, 0.0),
    "M_Awning_B": ((0.85, 0.82, 0.74), 0.7, 0.0),
    "M_Apt_AwningGreen": ((0.17, 0.35, 0.23), 0.9, 0.0),  # yildirim/kit
    "M_Apt_AwningBlue": ((0.15, 0.27, 0.44), 0.9, 0.0),   # yildirim/kit
}
NEW = {  # M_YD_*: written to details_out/materials.json, shipped to game/assets/world/yildirim/details/
    "M_YD_Yellow": ((0.90, 0.64, 0.07), 0.38, 0.1),
    "M_YD_Turquoise": ((0.04, 0.50, 0.52), 0.4, 0.1),
    "M_YD_Cream": ((0.88, 0.83, 0.66), 0.45, 0.05),
    "M_YD_VanWhite": ((0.80, 0.82, 0.84), 0.42, 0.1),
    "M_YD_VanBlue": ((0.10, 0.22, 0.46), 0.42, 0.1),
    "M_YD_Chrome": ((0.62, 0.64, 0.67), 0.28, 0.85),
    "M_YD_Glass": ((0.10, 0.17, 0.21), 0.06, 0.15),
    "M_YD_BoardBlue": ((0.05, 0.17, 0.38), 0.5, 0.05),
    "M_YD_Lead": ((0.33, 0.37, 0.39), 0.5, 0.55),
    "M_YD_Gold": ((0.78, 0.58, 0.14), 0.35, 0.8),
    "M_YD_FruitRed": ((0.72, 0.07, 0.05), 0.55, 0.0),
    "M_YD_FruitOrange": ((0.95, 0.42, 0.05), 0.55, 0.0),
    "M_YD_FruitGreen": ((0.35, 0.58, 0.10), 0.6, 0.0),
    "M_YD_FruitYellow": ((0.95, 0.78, 0.12), 0.55, 0.0),
    "M_YD_FruitPurple": ((0.32, 0.09, 0.34), 0.5, 0.0),
}


def define_materials():
    for table in (EXISTING, NEW):
        for name, (col, rough, metal) in table.items():
            bp.mdef(name, col, rough, metal)


# ----------------------------------------------------------------------------- geometry helpers
V3 = Vector


def quad(p0, p1, p2, p3, mat, n_hint):
    """One quad, wound so its normal faces n_hint."""
    a, b, c = V3(p0), V3(p1), V3(p2)
    n = (b - a).cross(c - a)
    f = (0, 1, 2, 3) if n.dot(V3(n_hint)) >= 0 else (3, 2, 1, 0)
    return Geo().add([p0, p1, p2, p3], [f], mat, False)


def dquad(p0, p1, p2, p3, mat):
    """Double-sided quad (awning cloth seen from above and below)."""
    g = Geo()
    g.add([p0, p1, p2, p3], [(0, 1, 2, 3), (3, 2, 1, 0)], mat, False)
    return g


def poly_face(pts, mat, n_hint):
    """Flat convex polygon (fan), normal toward n_hint."""
    a, b, c = V3(pts[0]), V3(pts[1]), V3(pts[2])
    n = (b - a).cross(c - a)
    idx = list(range(len(pts)))
    if n.dot(V3(n_hint)) < 0:
        idx.reverse()
    return Geo().add(pts, [tuple(idx)], mat, False)


def lathe(profile, sides, mat, smooth=True, cap_bottom=True):
    """Solid of revolution about Z. profile = [(r, z), ...] bottom to top; r = 0 at an end closes it to a point."""
    V, F, sm = [], [], []
    ring = []
    for r, z in profile:
        if r <= 1e-6:
            ring.append(len(V))
            V.append((0.0, 0.0, z))
        else:
            ring.append(len(V))
            for i in range(sides):
                a = 2 * math.pi * i / sides
                V.append((r * math.cos(a), r * math.sin(a), z))
    for j in range(len(profile) - 1):
        r0, r1 = profile[j][0], profile[j + 1][0]
        for i in range(sides):
            i2 = (i + 1) % sides
            if r0 <= 1e-6 and r1 <= 1e-6:
                continue
            if r0 <= 1e-6:
                F.append((ring[j], ring[j + 1] + i2, ring[j + 1] + i))
            elif r1 <= 1e-6:
                F.append((ring[j] + i, ring[j] + i2, ring[j + 1]))
            else:
                F.append((ring[j] + i, ring[j] + i2, ring[j + 1] + i2, ring[j + 1] + i))
            sm.append(smooth)
    if cap_bottom and profile[0][0] > 1e-6:
        c = len(V)
        V.append((0.0, 0.0, profile[0][1]))
        for i in range(sides):
            F.append((c, ring[0] + (i + 1) % sides, ring[0] + i))
            sm.append(False)
    return Geo().add(V, F, mat, sm)


def prism_x(poly, x0, x1, mat):
    return bp.prism_x(poly, x0, x1, mat)


def text_geo(s, mat, width, centre, U, V, N, res=2):
    """Flat text (font outline filled) of the given width, centred on `centre`; U text right, V text up, N face normal."""
    gv, gf, W, H, _z0, _z1 = bp.glyph(s, 0.0, 0.0, res, "FRONT")
    sc = width / W
    U, V, N = V3(U).normalized(), V3(V).normalized(), V3(N).normalized()
    c = V3(centre)
    pts = [tuple(c + U * ((x - W / 2) * sc) + V * ((y - H / 2) * sc)) for x, y, _z in gv]
    g = Geo()
    # glyph faces come out facing +Z of the glyph plane, which maps to N (U x V = N)
    g.add(pts, [tuple(f) for f in gf], mat, False)
    return g, H * sc


def at_xf(g, loc=(0, 0, 0), rz=0.0):
    out = Geo()
    out.merge(g, Matrix.Translation(V3(loc)) @ Matrix.Rotation(math.radians(rz), 4, "Z"))
    return out


# ----------------------------------------------------------------------------- scene export machinery
def shade_fn(kind):
    def f(co):
        h = (math.sin(co.x * 12.9898 + co.y * 78.233 + co.z * 37.719) * 43758.5453) % 1.0
        if kind == "veh":
            g = 0.70 + 0.30 * min(1.0, max(0.0, co.z) / 0.9)
        else:
            g = 0.76 + 0.24 * min(1.0, max(0.0, co.z) / 2.0)
        g *= 1.0 + 0.07 * (h - 0.5)
        return min(1.0, g)
    return f


NO_SHADE = ("M_YD_Glass", "M_Chevron_White")


def make_mesh_object(name, geo, shade):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in geo.v], [], geo.f)
    me.update()
    names = []
    for m in geo.m:
        if m not in names:
            names.append(m)
    for m in names:
        me.materials.append(bp.bmat(m))
    idx = {m: i for i, m in enumerate(names)}
    for p, m, s in zip(me.polygons, geo.m, geo.s):
        p.material_index = idx[m]
        p.use_smooth = bool(s)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    col = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    for p in me.polygons:
        n = p.normal
        ax = max(range(3), key=lambda k: abs(n[k]))
        mname = names[p.material_index]
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            if ax == 0:
                uvl.data[li].uv = (co.y, co.z)
            elif ax == 1:
                uvl.data[li].uv = (co.x, co.z)
            else:
                uvl.data[li].uv = (co.x, co.y)
            g = 1.0 if mname in NO_SHADE else shade(co)
            col.data[li].color = (g, g, g, 1.0)
    me.color_attributes.active_color = col
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def tri_count(ob):
    me = ob.data
    me.calc_loop_triangles()
    return len(me.loop_triangles)


def export(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_tangents=False, export_image_format="NONE", export_yup=True,
                              export_vertex_color="ACTIVE")


def bounds_godot(geo):
    xs = [v.x for v in geo.v]
    ys = [v.y for v in geo.v]
    zs = [v.z for v in geo.v]
    return [round(max(xs) - min(xs), 3), round(max(zs) - min(zs), 3), round(max(ys) - min(ys), 3)]


def build_prop(pid, spec):
    """spec: dict(builder=callable(lod)->(Geo, [collider Geo]), shade=kind, category=..., fp=(hx, hz))."""
    shade = shade_fn(spec["shade"])
    res = {}
    for lod in (0, 1):
        for o in list(bpy.data.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        geo, cols = spec["builder"](lod)
        root = bpy.data.objects.new(pid, None)
        bpy.context.scene.collection.objects.link(root)
        vis = make_mesh_object(pid if lod == 0 else pid + "_lod1", geo, shade)
        vis.parent = root
        objs = [root, vis]
        ctris = 0
        if lod == 0:
            for k, cg in enumerate(cols):
                co = make_mesh_object("%s_col%d-convcolonly" % (pid, k), cg, lambda c: 1.0)
                co.parent = root
                ctris += tri_count(co)
                objs.append(co)
        tris = tri_count(vis)
        if lod == 0:
            export(os.path.join(OUT, "prop_yd_%s.glb" % pid), objs)
            res.update(tris=tris, collider_tris=ctris, size=bounds_godot(geo),
                       materials=sorted(set(geo.m)))
        else:
            export(os.path.join(OUT, "prop_yd_%s_lod1.glb" % pid), objs)
            res["lod1_tris"] = tris
    res.update(id="yd_" + pid, file="prop_yd_%s.glb" % pid, lod1_file="prop_yd_%s_lod1.glb" % pid,
               category=spec["category"], footprint_half=list(spec["fp"]), note=spec.get("note", ""))
    print("[details]", pid, res["tris"], res["lod1_tris"], res["collider_tris"], res["size"])
    return res


# ----------------------------------------------------------------------------- vehicles
def wheel(x, y, z, r, w, lod, hub=True):
    g = Geo()
    sides = 16 if lod == 0 else 6
    tyre = cyl(r, w, "M_Rubber", sides=sides, rings=1, z0=-w / 2)
    put(g, tyre, c=(x, y, z), ry=90)
    if hub and lod == 0:
        sx = 1 if x > 0 else -1
        rim = cyl(r * 0.62, 0.03, "M_YD_Chrome", sides=16, rings=1, z0=0.0)
        put(g, rim, c=(x + sx * (w / 2 - 0.005), y, z), ry=90)
        cap = cyl(r * 0.2, 0.05, "M_Metal_Dark", sides=8, rings=1, z0=0.0)
        put(g, cap, c=(x + sx * (w / 2 + 0.02), y, z), ry=90)
        for k in range(5):
            a = 2 * math.pi * k / 5
            g.merge(box((0.03, 0.05, 0.05), (x + sx * (w / 2 + 0.03), y + r * 0.4 * math.cos(a), z + r * 0.4 * math.sin(a)), "M_YD_Chrome"))
    return g


def vehicle(L, W, H, lod, body_mat, cab_front_y, roof_end_y, hood_h, band_mat, band_z, cargo_windows, route_text,
            roof_mat=None, nose_win=True, rear_doors=False, seams=()):
    """Shared van / minibus body. L along Y (nose at -L/2), W along X, H roof height. cab_front_y: Y of the windscreen foot
    (cowl), roof_end_y: Y where the windscreen meets the roof."""
    g = Geo()
    hl, hw = L / 2.0, W / 2.0
    sill = 0.45
    # main body (convex): sill, rear with rounded top corner, roof, raked windscreen down to the cowl
    A = [(cab_front_y, sill), (hl - 0.05, sill), (hl, sill + 0.12), (hl, H - 0.18), (hl - 0.14, H),
         (roof_end_y, H), (cab_front_y, hood_h + 0.06)]
    g.merge(prism_x(A, -hw, hw, body_mat))
    # bonnet
    B = [(-hl, sill + 0.05), (cab_front_y + 0.02, sill), (cab_front_y + 0.02, hood_h + 0.06),
         (-hl + 0.55, hood_h - 0.02), (-hl, hood_h - 0.2)]
    g.merge(prism_x(B, -hw + 0.04, hw - 0.04, body_mat))
    # undercarriage
    g.merge(box((W - 0.2, L - 0.5, 0.22), (0, 0, 0.36), "M_Metal_Dark"))
    # wheels (arch shadows first)
    wy_f, wy_r = -hl + 1.0, hl - 1.05
    r = 0.38
    for sx in (-1, 1):
        for wy in (wy_f, wy_r):
            g.merge(wheel(sx * (hw - 0.1), wy, r, r, 0.26, lod))
            if lod == 0:
                pts = [(sx * (hw + 0.004), wy + 0.5 * math.cos(math.radians(a)), 0.36 + 0.5 * math.sin(math.radians(a)))
                       for a in range(0, 181, 15)]
                g.merge(poly_face(pts, "M_Metal_Dark", (sx, 0, 0)))
    off = 0.012
    # colour band along the sides and the rear (dolmus: turquoise)
    if band_mat is not None:
        for sx in (-1, 1):
            g.merge(box((0.03, hl - 0.05 - (cab_front_y + 0.05) + 0.0, 0.34), (sx * (hw + off), (hl - 0.05 + cab_front_y + 0.05) / 2, band_z), band_mat))
        g.merge(box((W - 0.06, 0.03, 0.34), (0, hl + off, band_z), band_mat))
    if roof_mat:
        rl = (hl - 0.18) - (roof_end_y + 0.05)
        g.merge(box((W - 0.14, rl, 0.05), (0, (hl - 0.18 + roof_end_y + 0.05) / 2, H + 0.02), roof_mat))
    # glazing: windscreen, side windows, rear window
    ws0 = (-hw + 0.1, cab_front_y - 0.012, hood_h + 0.12)
    ws1 = (hw - 0.1, cab_front_y - 0.012, hood_h + 0.12)
    top_y = roof_end_y - 0.012
    n_ws = (0, -1.0, 0.45)
    g.merge(quad(ws0, ws1, (hw - 0.1, top_y, H - 0.1), (-hw + 0.1, top_y, H - 0.1), "M_YD_Glass", n_ws))
    z0, z1 = band_z + 0.34 / 2 + 0.07, H - 0.16
    for sx in (-1, 1):
        xs = sx * (hw + off + 0.005)
        ys0 = cab_front_y + 0.22
        for (a, b) in cargo_windows:
            ya, yb = a, b
            g.merge(quad((xs, ya, z0), (xs, yb, z0), (xs, yb, z1), (xs, ya, z1), "M_YD_Glass", (sx, 0, 0)))
    g.merge(quad((-hw + 0.18, hl + off + 0.004, band_z + 0.34 / 2 + 0.12), (hw - 0.18, hl + off + 0.004, band_z + 0.34 / 2 + 0.12),
                 (hw - 0.18, hl + off + 0.004, H - 0.2), (-hw + 0.18, hl + off + 0.004, H - 0.2), "M_YD_Glass", (0, 1, 0)))
    if lod == 0:
        # bumpers, grille, lamps, mirrors, number plates
        g.merge(box((W - 0.05, 0.16, 0.2), (0, -hl - 0.02, 0.5), "M_Metal_Dark"))
        g.merge(box((W - 0.05, 0.16, 0.2), (0, hl + 0.03, 0.5), "M_Metal_Dark"))
        g.merge(box((0.9, 0.03, 0.34), (0, -hl - 0.005, hood_h - 0.45), "M_Metal_Dark"))
        for sx in (-1, 1):
            g.merge(box((0.3, 0.05, 0.16), (sx * (hw - 0.3), -hl - 0.015, hood_h - 0.38), "M_YD_Chrome"))
            g.merge(box((0.12, 0.04, 0.34), (sx * (hw - 0.14), hl + 0.015, H - 0.9), "M_Metal_Red"))
            g.merge(box((0.1, 0.18, 0.16), (sx * (hw + 0.1), cab_front_y + 0.05, hood_h + 0.35), "M_Metal_Dark"))
            g.merge(box((0.03, 0.04, 0.3), (sx * (hw + off), cab_front_y + 0.04, 0.9), "M_Metal_Dark"))
        g.merge(box((0.5, 0.02, 0.12), (0, hl + 0.015, 0.78), "M_Chevron_White"))
        for sy in seams:
            for sx in (-1, 1):
                g.merge(box((0.014, 0.014, H - sill - 0.25), (sx * (hw + off + 0.002), sy, (H + sill) / 2 - 0.05), "M_Metal_Dark"))
        g.merge(box((W - 0.3, 0.2, 0.04), (0, roof_end_y + 0.8, H + 0.04), "M_YD_Cream"))  # roof vent
        if rear_doors:
            g.merge(box((0.02, 0.02, H - 0.9), (0, hl + off + 0.002, sill + 0.55 + (H - 0.9) / 2), "M_Metal_Dark"))
            # sliding door and handle line on both sides
            for sx in (-1, 1):
                g.merge(box((0.02, 0.02, H - 1.0), (sx * (hw + off + 0.002), 0.35, sill + 0.5 + (H - 1.0) / 2), "M_Metal_Dark"))
                g.merge(box((0.03, 0.18, 0.05), (sx * (hw + off + 0.004), 0.55, 1.15), "M_Metal_Dark"))
    # route board on the roof edge over the windscreen
    if route_text:
        bw = W - 0.34
        board = box((bw, 0.05, 0.3), (0, roof_end_y - 0.12, H + 0.17), "M_YD_BoardBlue")
        g.merge(board)
        if lod == 0:
            tg, th = text_geo(route_text, "M_Chevron_White", bw - 0.16, (0, roof_end_y - 0.12 - 0.028, H + 0.17),
                              (1, 0, 0), (0, 0, 1), (0, -1, 0), res=2)
            g.merge(tg)
    return g


def p_dolmus(lod):
    L, W, H = 6.0, 2.0, 2.4
    g = vehicle(L, W, H, lod, "M_YD_Yellow", cab_front_y=-1.95, roof_end_y=-1.45, hood_h=1.2, band_mat="M_YD_Turquoise",
                band_z=0.93, cargo_windows=[(-1.2, -0.25), (-0.1, 0.85), (0.95, 1.9), (2.0, 2.75)],
                route_text="BAYRAMPASA - TOPKAPI", roof_mat="M_YD_Cream", seams=(-1.72, -0.7, 0.4, 1.45, 2.55))
    col = box((W, L, 2.3), (0, 0, 1.2), "M_Collider")
    return g, [col]


def p_van(body, band, trim):
    def build(lod):
        L, W, H = 5.2, 2.0, 2.3
        g = vehicle(L, W, H, lod, body, cab_front_y=-1.15, roof_end_y=-0.65, hood_h=1.12, band_mat=band, band_z=0.95,
                    cargo_windows=[(-1.0, -0.2)], route_text=None, rear_doors=True, seams=(-1.12, 1.7))
        col = box((W, L, 2.25), (0, 0, 1.18), "M_Collider")
        return g, [col]
    return build


# ----------------------------------------------------------------------------- bus shelter
def p_shelter(lod):
    g = Geo()
    hx, hy = 1.7, 0.75
    posts = [(-hx, hy), (hx, hy), (-hx, -hy), (hx, -hy)] if lod == 0 else [(-hx, hy), (hx, hy), (-hx, -hy), (hx, -hy)]
    for x, y in posts:
        g.merge(box((0.08, 0.08, 2.55), (x, y, 1.275), "M_Metal_Grey"))
    # sloped roof, high at the back (+Y), overhanging the front
    roof = [(-hy - 0.35, 2.52), (hy + 0.15, 2.64), (hy + 0.15, 2.76), (-hy - 0.35, 2.64)]
    g.merge(prism_x(roof, -hx - 0.25, hx + 0.25, "M_Metal_Dark"))
    g.merge(box((2 * hx + 0.5, 0.06, 0.14), (0, -hy - 0.35, 2.68), "M_Metal_Grey"))
    # glass: back wall (three panes), two sides
    if lod == 0:
        for k in range(3):
            xc = -hx + (2 * hx) * (k + 0.5) / 3
            g.merge(box((2 * hx / 3 - 0.06, 0.025, 1.78), (xc, hy, 1.32), "M_YD_Glass"))
        for sx in (-1, 1):
            g.merge(box((0.025, 2 * hy - 0.1, 1.78), (sx * hx, 0, 1.32), "M_YD_Glass"))
        g.merge(box((2 * hx, 0.07, 0.06), (0, hy, 0.4), "M_Metal_Grey"))
        g.merge(box((2 * hx, 0.07, 0.06), (0, hy, 2.25), "M_Metal_Grey"))
        for sx in (-1, 1):
            g.merge(box((0.07, 2 * hy, 0.06), (sx * hx, 0, 2.25), "M_Metal_Grey"))
        for xx in (-hx / 3, hx / 3):
            g.merge(box((0.05, 0.06, 1.85), (xx, hy, 1.32), "M_Metal_Grey"))
        # bench: three oak slats and two legs, plus a lean rail
        for k in range(3):
            g.merge(box((2.3, 0.14, 0.04), (0, hy - 0.2 - k * 0.17, 0.48), "M_Wood_Planks"))
        for sx in (-1, 1):
            g.merge(box((0.05, 0.5, 0.46), (sx * 1.0, hy - 0.37, 0.23), "M_Metal_Dark"))
        g.merge(box((2.3, 0.04, 0.12), (0, hy - 0.06, 0.95), "M_Wood_Planks"))
        # timetable box on the back glass (blue plate with stripes, no logo)
        g.merge(box((0.5, 0.03, 0.7), (hx * 0.62, hy - 0.04, 1.55), "M_YD_BoardBlue"))
        for k in range(4):
            g.merge(box((0.36, 0.005, 0.05), (hx * 0.62, hy - 0.058, 1.78 - k * 0.14), "M_Chevron_White"))
        # litter bin, gutter, downpipe, base plates, bench arm rests
        put(g, cyl(0.17, 0.62, "M_Metal_Green", sides=12, rings=1, z0=0.0), c=(-hx - 0.35, hy - 0.2, 0.0))
        put(g, cyl(0.19, 0.05, "M_Metal_Dark", sides=12, rings=1, z0=0.62), c=(-hx - 0.35, hy - 0.2, 0.0))
        g.merge(box((2 * hx + 0.5, 0.08, 0.08), (0, hy + 0.17, 2.6), "M_Metal_Grey"))
        put(g, cyl(0.025, 2.55, "M_Metal_Grey", sides=8, rings=1, cap=False), c=(hx + 0.12, hy + 0.15, 0.0))
        for x, y in posts:
            g.merge(box((0.16, 0.16, 0.025), (x, y, 0.0125), "M_Metal_Dark"))
        for sx in (-1, 1):
            g.merge(box((0.05, 0.4, 0.04), (sx * 1.13, hy - 0.37, 0.7), "M_Metal_Dark"))
    else:
        g.merge(box((2 * hx, 0.025, 1.78), (0, hy, 1.32), "M_YD_Glass"))
        for sx in (-1, 1):
            g.merge(box((0.025, 2 * hy - 0.1, 1.78), (sx * hx, 0, 1.32), "M_YD_Glass"))
        g.merge(box((2.3, 0.5, 0.06), (0, hy - 0.3, 0.45), "M_Wood_Planks"))
    # route sign pole beside the shelter
    px = hx + 0.55
    pole = cyl(0.035, 3.1, "M_Metal_Grey", sides=8 if lod == 0 else 4, rings=1, cap=lod == 0)
    put(g, pole, c=(px, -0.2, 0.0))
    plate = cyl(0.27, 0.03, "M_YD_BoardBlue", sides=16 if lod == 0 else 8, rings=1)
    put(g, plate, c=(px, -0.2 - 0.0, 2.85), rx=90)
    # the disc faces -Y after rx=90 about X: its axis was +Z, now -Y
    if lod == 0:
        tg, _h = text_geo("DURAK", "M_Chevron_White", 0.38, (px, -0.2 - 0.018, 2.86), (1, 0, 0), (0, 0, 1), (0, -1, 0))
        g.merge(tg)
        g.merge(box((0.5, 0.03, 0.22), (px, -0.2, 2.45), "M_YD_BoardBlue"))
        tg, _h = text_geo("BAYRAMPASA", "M_Chevron_White", 0.42, (px, -0.2 - 0.018, 2.45), (1, 0, 0), (0, 0, 1), (0, -1, 0))
        g.merge(tg)
    base = cyl(0.14, 0.08, "M_Concrete_Smooth", sides=8 if lod == 0 else 4, rings=1)
    put(g, base, c=(px, -0.2, 0.0))
    cols = [box((2 * hx + 0.5, 1.6, 2.7), (0, 0, 1.35), "M_Collider"), box((0.2, 0.2, 3.0), (px, -0.2, 1.5), "M_Collider")]
    return g, cols


# ----------------------------------------------------------------------------- school gate
def p_school(lod):
    g = Geo()
    half = 7.2
    gate_hw = 2.0                      # gate opening half width
    wall_t = 0.34
    wall_h = 0.85
    rail_h = 1.2
    pw = 0.55                          # gate posts
    spacing = 0.13 if lod == 0 else 1.1
    # wall runs either side of the gate, ochre render with concrete coping
    for sx in (-1, 1):
        x0, x1 = sx * (gate_hw + pw), sx * half
        xc, wl = (x0 + x1) / 2, abs(x1 - x0)
        g.merge(box((wl, wall_t, wall_h), (xc, 0, wall_h / 2), "M_Plaster_Ochre"))
        g.merge(box((wl + 0.04, wall_t + 0.08, 0.07), (xc, 0, wall_h + 0.035), "M_Concrete_Smooth"))
        g.merge(box((wl, 0.06, 0.06), (xc, 0, wall_h + rail_h + 0.03), "M_Metal_Green"))
        g.merge(box((wl, 0.06, 0.05), (xc, 0, wall_h + 0.1), "M_Metal_Green"))
        n = max(2, int(wl / spacing))
        for k in range(n + 1):
            x = x0 + (x1 - x0) * k / n
            b = cyl(0.014, rail_h, "M_Metal_Green", sides=4, rings=1, cap=False, z0=wall_h + 0.07)
            put(g, b, c=(x, 0, 0))
        # intermediate brick-style pilasters
        step = 3.1
        k = 0
        while lod == 0:
            x = sx * (gate_hw + pw + 0.35 + k * step)
            if abs(x) > half - 0.2:
                break
            g.merge(box((0.3, wall_t + 0.1, wall_h + 0.42), (x, 0, (wall_h + 0.42) / 2), "M_Plaster_Ochre"))
            g.merge(box((0.38, wall_t + 0.16, 0.06), (x, 0, wall_h + 0.45), "M_Concrete_Smooth"))
            put(g, bp.sphere(0.12, "M_Concrete_Smooth", seg=8, rings=4), c=(x, 0, wall_h + 0.6))
            k += 1
        # end pier
        g.merge(box((0.5, 0.5, 1.9), (sx * (half + 0.05), 0, 0.95), "M_Plaster_Ochre"))
        g.merge(box((0.6, 0.6, 0.08), (sx * (half + 0.05), 0, 1.94), "M_Concrete_Smooth"))
        if lod == 0:
            put(g, bp.sphere(0.16, "M_Concrete_Smooth", seg=8, rings=4), c=(sx * (half + 0.05), 0, 2.15))
    # gate posts, lintel board
    post_h = 3.15
    for sx in (-1, 1):
        xp = sx * (gate_hw + pw / 2)
        g.merge(box((pw, 0.5, post_h), (xp, 0, post_h / 2), "M_Plaster_Ochre"))
        g.merge(box((pw + 0.12, 0.62, 0.1), (xp, 0, post_h + 0.05), "M_Concrete_Smooth"))
        g.merge(box((pw + 0.08, 0.56, 0.28), (xp, 0, 0.14), "M_Concrete_Smooth"))
        if lod == 0:
            cap = lathe([(0.3, post_h + 0.1), (0.2, post_h + 0.25), (0.0, post_h + 0.48)], 4, "M_Concrete_Smooth", False)
            put(g, cap, c=(xp, 0, 0), rz=45)
    # blue name board spanning the posts with white lettering
    bw = 2 * gate_hw
    bh = 0.7
    bz = post_h - 0.5
    g.merge(box((bw, 0.12, bh), (0, 0, bz), "M_YD_BoardBlue"))
    g.merge(box((bw + 0.0, 0.14, 0.05), (0, 0, bz + bh / 2 + 0.025), "M_Concrete_Smooth"))
    g.merge(box((bw + 0.0, 0.14, 0.05), (0, 0, bz - bh / 2 - 0.025), "M_Concrete_Smooth"))
    if lod == 0:
        tg, th = text_geo("CINARLI ILKOKULU", "M_Chevron_White", bw - 0.5, (0, -0.07, bz), (1, 0, 0), (0, 0, 1), (0, -1, 0), res=2)
        g.merge(tg)
    else:
        g.merge(box((bw - 0.5, 0.01, 0.22), (0, -0.065, bz), "M_Chevron_White"))
    # double gate (closed): two leaves with frame, rails and bars
    leaf = gate_hw - 0.04
    gh = 2.0
    for sx in (-1, 1):
        xc = sx * (leaf / 2 + 0.02)
        if lod == 1:
            g.merge(box((leaf, 0.05, gh), (xc, -0.05, 0.35 + gh / 2), "M_Metal_Green"))
            continue
        g.merge(box((leaf, 0.05, 0.08), (xc, -0.05, 0.35), "M_Metal_Green"))
        g.merge(box((leaf, 0.05, 0.08), (xc, -0.05, 0.35 + gh), "M_Metal_Green"))
        g.merge(box((0.07, 0.05, gh), (sx * (leaf + 0.02), -0.05, 0.35 + gh / 2), "M_Metal_Green"))
        g.merge(box((0.07, 0.05, gh), (sx * 0.02, -0.05, 0.35 + gh / 2), "M_Metal_Green"))
        nb = max(2, int(leaf / (0.13 if lod == 0 else 1.0)))
        for k in range(1, nb):
            x = sx * 0.02 + sx * leaf * k / nb
            b = cyl(0.014, gh, "M_Metal_Green", sides=4, rings=1, cap=False, z0=0.35)
            put(g, b, c=(x, -0.05, 0.0))
        if lod == 0:
            # diamond ornament and handle
            g.merge(box((0.3, 0.04, 0.3), (xc, -0.07, 1.4), "M_Metal_Green"))
    # step threshold
    g.merge(box((2 * gate_hw + 0.2, 0.9, 0.12), (0, -0.55, 0.06), "M_Concrete_Smooth"))
    cols = [box((2 * half + 0.6, 0.6, 2.2), (0, 0, 1.1), "M_Collider")]
    return g, cols


# ----------------------------------------------------------------------------- mosque
def arch_pts(cx, z0, w, hrect, steps, y):
    """Outline of an arched window in the XZ plane at plane y (x right, z up): rectangle then semicircle."""
    r = w / 2
    pts = [(cx - r, y, z0), (cx + r, y, z0)]
    pts += [(cx + r, y, z0 + hrect)]
    for k in range(1, steps):
        a = math.pi * k / steps
        pts.append((cx + r * math.cos(a), y, z0 + hrect + r * math.sin(a)))
    pts.append((cx - r, y, z0 + hrect))
    return pts


def arch_window(cx, z0, w, hrect, steps, y, n, lod):
    """Framed arched window on a wall plane y facing direction n (0, +-1, 0) or (+-1,0,0 handled by caller)."""
    g = Geo()
    sgn = n[1]
    out = Geo()
    if lod == 0:
        frame = arch_pts(cx, z0 - 0.08, w + 0.24, hrect + 0.08, steps, y + sgn * 0.012)
        g.merge(poly_face(frame, "M_Concrete_Smooth", n))
    glass = arch_pts(cx, z0, w, hrect, steps, y + sgn * 0.024)
    g.merge(poly_face(glass, "M_YD_Glass", n))
    if lod == 0:
        g.merge(box((w, 0.012, 0.03), (cx, y + sgn * 0.034, z0 + hrect * 0.55), "M_Metal_Dark"))
        g.merge(box((0.03, 0.012, hrect + w / 2 - 0.05), (cx, y + sgn * 0.034, z0 + (hrect + w / 2) / 2), "M_Metal_Dark"))
    return g


def p_mosque(lod):
    g = Geo()
    hw = 5.0                                   # hall 10 x 10
    wall0, wall1 = 0.4, 7.2
    # plinth sunk into the slope, hall walls, cornice
    g.merge(box((2 * hw + 0.8, 2 * hw + 0.8, 2.0), (0, 0, -0.6), "M_Concrete_Smooth"))
    g.merge(box((2 * hw, 2 * hw, wall1 - wall0), (0, 0, (wall0 + wall1) / 2), "M_Plaster_Cream"))
    g.merge(box((2 * hw + 0.5, 2 * hw + 0.5, 0.35), (0, 0, wall1 + 0.05), "M_Concrete_Smooth"))
    g.merge(box((2 * hw + 0.2, 2 * hw + 0.2, 0.5), (0, 0, wall1 + 0.45), "M_Plaster_Cream"))
    g.merge(box((2 * hw + 0.4, 2 * hw + 0.4, 0.1), (0, 0, wall1 + 0.75), "M_Concrete_Smooth"))
    if lod == 0:
        # frieze of small corbels under the cornice, all four sides
        nd = 16
        for k in range(nd):
            u = -hw + (2 * hw) * (k + 0.5) / nd
            for (ax, ay, w_, d_) in ((u, -hw - 0.1, 0.32, 0.16), (u, hw + 0.1, 0.32, 0.16), (-hw - 0.1, u, 0.16, 0.32), (hw + 0.1, u, 0.16, 0.32)):
                g.merge(box((w_, d_, 0.22), (ax, ay, wall1 - 0.12), "M_Concrete_Smooth"))
    # corner pilasters
    if lod == 0:
        for sx in (-1, 1):
            for sy in (-1, 1):
                g.merge(box((0.7, 0.7, wall1 - wall0 + 0.1), (sx * (hw - 0.02), sy * (hw - 0.02), (wall0 + wall1) / 2 + 0.02),
                            "M_Concrete_Smooth"))
    # drum and dome: 12-sided drum, hemisphere dome, lead finish, finial with crescent
    dz0 = wall1 + 0.8
    drum_r, drum_h = 2.5, 1.8
    sides = 12 if lod == 0 else 8
    g.merge(lathe([(drum_r + 0.3, dz0), (drum_r + 0.3, dz0 + 0.18), (drum_r, dz0 + 0.18), (drum_r, dz0 + drum_h)],
                  sides, "M_Plaster_Cream", False))
    dome_r = 2.65
    prof = [(dome_r, dz0 + drum_h)]
    steps = 5 if lod == 0 else 3
    for k in range(1, steps + 1):
        a = (math.pi / 2) * k / steps
        prof.append((dome_r * math.cos(a), dz0 + drum_h + dome_r * 0.95 * math.sin(a)))
    prof[-1] = (0.0, prof[-1][1])
    g.merge(lathe(prof, 16 if lod == 0 else 8, "M_YD_Lead", True, cap_bottom=False))
    top = prof[-1][1]
    g.merge(lathe([(0.1, top - 0.05), (0.07, top + 0.35), (0.04, top + 0.8)], 6 if lod == 0 else 4, "M_YD_Gold", False))
    if lod == 0:
        # crescent: an open ring (270 degrees) in the XZ plane near the finial tip
        pts = []
        for k in range(10):
            a = math.radians(40 + 280 * k / 9)
            pts.append((0.2 * math.cos(a), 0.0, top + 0.7 + 0.2 * math.sin(a)))
        g.merge(tube(pts, 0.018, "M_YD_Gold", sides=4))
        # arched drum windows
        for k in range(sides):
            a = 2 * math.pi * k / sides
            g.merge(poly_face([(drum_r * 1.002 * math.cos(a) - 0.2 * math.sin(a), drum_r * 1.002 * math.sin(a) + 0.2 * math.cos(a), dz0 + 0.5),
                               (drum_r * 1.002 * math.cos(a) + 0.2 * math.sin(a), drum_r * 1.002 * math.sin(a) - 0.2 * math.cos(a), dz0 + 0.5),
                               (drum_r * 1.002 * math.cos(a) + 0.2 * math.sin(a), drum_r * 1.002 * math.sin(a) - 0.2 * math.cos(a), dz0 + 1.3),
                               (drum_r * 1.002 * math.cos(a), drum_r * 1.002 * math.sin(a), dz0 + 1.55),
                               (drum_r * 1.002 * math.cos(a) - 0.2 * math.sin(a), drum_r * 1.002 * math.sin(a) + 0.2 * math.cos(a), dz0 + 1.3)],
                              "M_YD_Glass", (math.cos(a), math.sin(a), 0)))
    # arched windows on all four walls; the entrance (front, -Y) has a recessed portal under a small portico
    wz0, wh, ww = 2.3, 2.2, 1.0
    st = 5 if lod == 0 else 3
    def wall_windows(face, xs):
        for x in xs:
            if face == "front":
                g.merge(arch_window(x, wz0, ww, wh, st, -hw, (0, -1, 0), lod))
            elif face == "back":
                g.merge(arch_window(x, wz0, ww, wh, st, hw, (0, 1, 0), lod))
    wall_windows("front", (-3.4, 3.4) if lod == 0 else (-3.4, 3.4))
    wall_windows("back", (-3.2, 0.0, 3.2))
    # side walls: rotate a window row built on the front face by +-90 degrees about Z
    for sgn, rot in ((1, 90), (-1, -90)):
        row = Geo()
        for x in (-3.2, 0.0, 3.2):
            row.merge(arch_window(x, wz0, ww, wh, st, -hw, (0, -1, 0), lod))
        g.merge(row, Matrix.Rotation(math.radians(rot), 4, "Z"))
    # portico: two columns, canopy, steps, dark door
    g.merge(box((2.0, 0.05, 3.0), (0, -hw - 0.02, 1.9), "M_Metal_Dark"))
    g.merge(box((2.5, 0.12, 0.12), (0, -hw - 0.04, 3.45), "M_Concrete_Smooth"))
    g.merge(box((3.4, 1.7, 0.22), (0, -hw - 0.95, 3.7), "M_Concrete_Smooth"))
    g.merge(box((3.6, 1.8, 0.1), (0, -hw - 0.95, 3.86), "M_YD_Lead"))
    for sx in (-1, 1):
        col = cyl(0.17, 3.3, "M_Plaster_Cream", sides=8 if lod == 0 else 4, rings=1, cap=lod == 0, z0=0.4)
        put(g, col, c=(sx * 1.4, -hw - 1.55, 0))
    g.merge(box((3.2, 1.0, 0.18), (0, -hw - 1.1, 0.34), "M_Concrete_Smooth"))
    g.merge(box((3.4, 0.5, 0.12), (0, -hw - 1.5, 0.22), "M_Concrete_Smooth"))
    # minaret at the back-left corner: square base, 12-sided shaft, balcony with railing, upper shaft, lead cone, finial
    mx, my = -hw - 0.2, hw - 0.6
    g.merge(box((1.7, 1.7, 5.0), (mx, my, 2.0), "M_Plaster_Cream"))
    g.merge(box((1.9, 1.9, 0.2), (mx, my, 4.6), "M_Concrete_Smooth"))
    sh = 12 if lod == 0 else 8
    shaft = lathe([(0.62, 4.7), (0.58, 9.0), (0.54, 12.6)], sh, "M_Plaster_Cream", False, cap_bottom=False)
    put(g, shaft, c=(mx, my, 0))
    if lod == 0:
        for z in (6.2, 8.5, 10.6):
            put(g, lathe([(0.60, z), (0.64, z + 0.07), (0.60, z + 0.14)], 12, "M_Concrete_Smooth", False, cap_bottom=False), c=(mx, my, 0))
    bal_z = 12.6
    put(g, lathe([(0.55, bal_z - 0.15), (1.0, bal_z), (1.0, bal_z + 0.2), (0.0, bal_z + 0.2)], sh, "M_Concrete_Smooth", False,
                 cap_bottom=False), c=(mx, my, 0))
    nb = 12 if lod == 0 else 8
    for k in range(nb):
        a = 2 * math.pi * k / nb
        if lod == 0:
            g.merge(box((0.05, 0.05, 0.85), (mx + 0.9 * math.cos(a), my + 0.9 * math.sin(a), bal_z + 0.62), "M_YD_Gold"))
    ring = [(mx + 0.9 * math.cos(2 * math.pi * k / nb), my + 0.9 * math.sin(2 * math.pi * k / nb), bal_z + 1.05) for k in range(nb)]
    g.merge(tube(ring, 0.035, "M_Concrete_Smooth", sides=4, closed=True))
    if lod == 1:
        put(g, lathe([(0.9, bal_z + 0.2), (0.9, bal_z + 1.05)], nb, "M_Concrete_Smooth", False, cap_bottom=False), c=(mx, my, 0))
    put(g, lathe([(0.44, bal_z + 0.2), (0.4, bal_z + 3.4)], sh, "M_Plaster_Cream", False, cap_bottom=False), c=(mx, my, 0))
    put(g, lathe([(0.62, bal_z + 3.4), (0.46, bal_z + 3.6), (0.0, bal_z + 5.6)], sh, "M_YD_Lead", True), c=(mx, my, 0))
    put(g, lathe([(0.04, bal_z + 5.5), (0.03, bal_z + 6.0)], 4, "M_YD_Gold", False), c=(mx, my, 0))
    cols = [box((2 * hw + 0.8, 2 * hw + 0.8, wall1 + 1.0), (0, 0, (wall1 - 0.6) / 2), "M_Collider"),
            box((1.9, 1.9, 5.0), (mx, my, 2.0), "M_Collider")]
    return g, cols


# ----------------------------------------------------------------------------- market stall
FRUIT = ["M_YD_FruitRed", "M_YD_FruitOrange", "M_YD_FruitGreen", "M_YD_FruitYellow", "M_YD_FruitPurple"]


def crate(cx, cy, cz, w, d, h, fruit, lod, nrow=3, ncol=2, size=0.075):
    g = Geo()
    g.merge(box((w, d, h), (cx, cy, cz + h / 2), "M_Wood_Planks"))
    if lod == 0:
        g.merge(box((w + 0.02, 0.02, 0.05), (cx, cy - d / 2, cz + h + 0.0), "M_Wood_Planks"))
        g.merge(box((w + 0.02, 0.02, 0.05), (cx, cy + d / 2, cz + h + 0.0), "M_Wood_Planks"))
        k = 0
        for i in range(nrow):
            for j in range(ncol):
                x = cx - w / 2 + w * (i + 0.5) / nrow
                y = cy - d / 2 + d * (j + 0.5) / ncol
                fr = bp.sphere(size, fruit, seg=6, rings=3)
                put(g, fr, c=(x, y, cz + h + size * 0.55 + (0.03 if (i + j) % 2 else 0.0)))
    else:
        g.merge(box((w - 0.04, d - 0.04, 0.12), (cx, cy, cz + h + 0.05), fruit))
    return g


def p_stall(colour_idx):
    awn = [("M_Awning_A", "M_Awning_B"), ("M_Apt_AwningGreen", "M_Awning_B"), ("M_Apt_AwningBlue", "M_Awning_B")][colour_idx]
    f0 = colour_idx

    def build(lod):
        g = Geo()
        W = 2.5
        hx = W / 2
        # four steel posts: tall at the back (+Y), shorter at the front (-Y)
        for sx in (-1, 1):
            g.merge(box((0.05, 0.05, 2.3), (sx * hx, 0.6, 1.15), "M_Metal_Grey"))
            g.merge(box((0.05, 0.05, 1.9), (sx * hx, -0.9, 0.95), "M_Metal_Grey"))
        # trestle table with cloth skirt and board
        g.merge(box((W - 0.1, 0.85, 0.05), (0, -0.2, 0.88), "M_Wood_Planks"))
        g.merge(box((W - 0.1, 0.04, 0.5), (0, -0.62, 0.62), awn[1]))
        if lod == 0:
            for sx in (-1, 1):
                g.merge(box((0.05, 0.6, 0.86), (sx * (hx - 0.2), -0.2, 0.43), "M_Metal_Grey"))
        # striped awning, double sided, plus valance
        n = 8 if lod == 0 else 4
        yb, zb, yf, zf = 0.7, 2.32, -1.15, 1.9
        for k in range(n):
            x0 = -hx - 0.1 + (W + 0.2) * k / n
            x1 = -hx - 0.1 + (W + 0.2) * (k + 1) / n
            m = awn[k % 2]
            g.merge(dquad((x0, yb, zb), (x1, yb, zb), (x1, yf, zf), (x0, yf, zf), m))
            if lod == 0:
                g.merge(dquad((x0, yf, zf), (x1, yf, zf), (x1, yf - 0.02, zf - 0.22), (x0, yf - 0.02, zf - 0.22), m))
        # back cloth
        g.merge(dquad((-hx, 0.7, 1.2), (hx, 0.7, 1.2), (hx, 0.7, zb), (-hx, 0.7, zb), awn[1]))
        # produce: three crates on the table, two on the ground
        order = [f0 % 5, (f0 + 1) % 5, (f0 + 2) % 5, (f0 + 3) % 5, (f0 + 4) % 5]
        for k in range(3):
            g.merge(crate(-0.82 + k * 0.82, -0.25, 0.9, 0.7, 0.6, 0.14, FRUIT[order[k]], lod, nrow=3, ncol=2))
        g.merge(crate(-0.7, 0.35, 0.0, 0.6, 0.4, 0.3, FRUIT[order[3]], lod, nrow=3, ncol=2))
        g.merge(crate(0.0, 0.35, 0.0, 0.6, 0.4, 0.3, FRUIT[order[4]], lod, nrow=3, ncol=2))
        g.merge(crate(0.7, 0.35, 0.0, 0.6, 0.4, 0.3, FRUIT[order[0]], lod, nrow=3, ncol=2))
        # a price board on a stick
        if lod == 0:
            g.merge(box((0.4, 0.02, 0.28), (hx - 0.35, -0.55, 1.1), "M_YD_BoardBlue"))
            tg, _h = text_geo("TAZE", "M_Chevron_White", 0.3, (hx - 0.35, -0.565, 1.1), (1, 0, 0), (0, 0, 1), (0, -1, 0))
            g.merge(tg)
        cols = [box((W, 1.7, 0.95), (0, -0.1, 0.48), "M_Collider")]
        return g, cols
    return build


# ----------------------------------------------------------------------------- registry
SPECS = [
    ("dolmus", dict(builder=p_dolmus, shade="veh", category="circuit", fp=(1.15, 3.1),
                    note="minibus 6.0 x 2.0 x 2.4 m, route board BAYRAMPASA - TOPKAPI")),
    ("bus_shelter", dict(builder=p_shelter, shade="arch", category="furniture", fp=(2.4, 0.95),
                         note="glass bus shelter with bench and route sign pole")),
    ("school_gate", dict(builder=p_school, shade="arch", category="circuit", fp=(7.8, 0.65),
                         note="school entrance wall, railing, posts, gate, sign CINARLI ILKOKULU")),
    ("mosque", dict(builder=p_mosque, shade="arch", category="circuit", fp=(6.4, 7.2),
                    note="neighbourhood mosque 10 x 10 m hall, dome on drum, 18 m minaret")),
    ("market_stall_a", dict(builder=p_stall(0), shade="arch", category="furniture", fp=(1.4, 1.2),
                            note="pazar stall, red and cream awning")),
    ("market_stall_b", dict(builder=p_stall(1), shade="arch", category="furniture", fp=(1.4, 1.2),
                            note="pazar stall, green and cream awning")),
    ("market_stall_c", dict(builder=p_stall(2), shade="arch", category="furniture", fp=(1.4, 1.2),
                            note="pazar stall, blue and cream awning")),
    ("delivery_van", dict(builder=p_van("M_YD_VanWhite", "M_YD_Turquoise", None), shade="veh", category="circuit", fp=(1.1, 2.7),
                          note="panel delivery van, white")),
    ("delivery_van_blue", dict(builder=p_van("M_YD_VanBlue", "M_YD_Cream", None), shade="veh", category="circuit", fp=(1.1, 2.7),
                               note="panel delivery van, blue")),
]


def main():
    bp.OUT = OUT
    define_materials()
    items = []
    for pid, spec in SPECS:
        items.append(build_prop(pid, spec))
    with open(os.path.join(OUT, "catalog.json"), "w", encoding="utf-8") as f:
        json.dump({"coords": "godot_y_up", "source": "assets_src/world/tracks/istanbul_yildirim/build_details_props.py",
                   "items": items}, f, indent=2)
    mats = {}
    for name, (col, rough, metal) in NEW.items():
        mats[name] = {"base_color": "#%02X%02X%02X" % tuple(int(round(min(1, c) ** (1 / 2.2) * 255)) for c in col),
                      "roughness": rough, "metallic": metal, "emission_color": "#000000", "emission_strength": 0.0,
                      "uv": "kit UVs (metres)", "licence": "project-owned", "source": "flat paint; vertex-colour dirt gradient in the GLB"}
    with open(os.path.join(OUT, "materials.json"), "w", encoding="utf-8") as f:
        json.dump({"coords": "godot_y_up", "generator": "build_details_props.py",
                   "notes": "New names only (M_YD_*). Textured walls, wood and metal come from the other materials.json files.",
                   "materials": mats}, f, indent=2)
    print("[details] done", len(items))


main()
