"""Istanbul facade attachments (cumba bay windows, iron balconies with shutters, cornice, downpipe, awnings).
Run: blender.exe -b --factory-startup --python build_ext.py   (deterministic, no random)
Writes GLBs to out/. Convention (as the other Istanbul kit files): wall plane is y = 0, the part sticks out toward -Y
(Godot +Z after export), z is up, origin at the floor line of the opening, x centred. All geometry is original.
"""
import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")

MATS = {  # name: (base colour, roughness, metallic)
    "M_ext_timber": ((0.62, 0.5, 0.36, 1), 0.75, 0.0),
    "M_ext_trim": ((0.72, 0.68, 0.6, 1), 0.7, 0.0),
    "M_ext_glass": ((0.0, 0.0, 0.2, 1), 0.08, 0.2),
    "M_ext_roof": ((0.42, 0.16, 0.1, 1), 0.85, 0.0),
    "M_ext_iron": ((0.05, 0.05, 0.055, 1), 0.55, 0.7),
    "M_ext_stone": ((0.5, 0.45, 0.38, 1), 0.9, 0.0),
    "M_ext_shutter": ((0.18, 0.32, 0.25, 1), 0.7, 0.0),
    "M_ext_canvas_a": ((0.62, 0.1, 0.08, 1), 0.9, 0.0),
    "M_ext_canvas_b": ((0.86, 0.82, 0.7, 1), 0.9, 0.0),
    "M_ext_canvas_c": ((0.1, 0.2, 0.42, 1), 0.9, 0.0),
    "M_ext_pipe": ((0.3, 0.3, 0.3, 1), 0.5, 0.6),
}


class Part:
    def __init__(self):
        self.faces = {}  # mat -> list of (verts list of Vector, faces list of index tuples)

    def add(self, mat, verts, faces):
        self.faces.setdefault(mat, []).append((verts, faces))

    def box(self, mat, size, loc, rot=(0, 0, 0)):
        sx, sy, sz = size
        m = Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4()
        v = [m @ Vector((x * sx / 2, y * sy / 2, z * sz / 2)) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
        f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        self.add(mat, v, f)

    def frustum(self, mat, x0, x1, y0, y1, z0, top_x0, top_x1, top_y0, top_y1, z1):
        v = [Vector(p) for p in [(x0, y0, z0), (x1, y0, z0), (x0, y1, z0), (x1, y1, z0),
                                  (top_x0, top_y0, z1), (top_x1, top_y0, z1), (top_x0, top_y1, z1), (top_x1, top_y1, z1)]]
        self.add(mat, v, [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)])

    def cyl(self, mat, r, h, loc, seg=8):
        v = []
        for z in (0, h):
            for i in range(seg):
                a = 2 * math.pi * i / seg
                v.append(Vector((loc[0] + r * math.cos(a), loc[1] + r * math.sin(a), loc[2] + z)))
        f = [(i, (i + 1) % seg, seg + (i + 1) % seg, seg + i) for i in range(seg)]
        f.append(tuple(reversed(range(seg))))
        f.append(tuple(range(seg, 2 * seg)))
        self.add(mat, v, f)

    def export(self, name):
        for o in list(bpy.data.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        obj_mesh = bpy.data.meshes.new(name)
        obj = bpy.data.objects.new(name, obj_mesh)
        bpy.context.scene.collection.objects.link(obj)
        bm = bmesh.new()
        lay = bm.loops.layers.color.new("Paint")
        if "M_ext_body" not in bpy.data.materials:
            m = bpy.data.materials.new("M_ext_body")
            m.use_nodes = True
            vc = m.node_tree.nodes.new("ShaderNodeVertexColor")
            vc.layer_name = "Paint"
            m.node_tree.links.new(vc.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
            m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.8
        obj_mesh.materials.append(bpy.data.materials["M_ext_body"])
        for mat, shells in self.faces.items():
            c = MATS[mat][0]
            col = (c[0], c[1], c[2], 1.0)  # glass is the pure blue (0, 0, 0.2): the game shader finds it by that
            for verts, faces in shells:
                bv = [bm.verts.new(p) for p in verts]
                shell_faces = []
                for f in faces:
                    try:
                        fc = bm.faces.new([bv[i] for i in f])
                        for lp in fc.loops:
                            lp[lay] = col
                        shell_faces.append(fc)
                    except ValueError:
                        pass
                bmesh.ops.recalc_face_normals(bm, faces=shell_faces)
        bm.to_mesh(obj_mesh)
        bm.free()
        for ca in list(obj_mesh.color_attributes):
            if ca.name != "Paint":
                obj_mesh.color_attributes.remove(ca)
        obj_mesh.color_attributes.active_color = obj_mesh.color_attributes["Paint"]
        for p in obj_mesh.polygons:
            p.use_smooth = False
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        os.makedirs(OUT, exist_ok=True)
        path = os.path.join(OUT, name + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                                  export_yup=True)
        tris = sum(len(p.vertices) - 2 for p in obj_mesh.polygons)
        print("EXT %s tris=%d mats=%d" % (name, tris, len(obj_mesh.materials)))
        return tris


def window(p, cx, y, z0, w, h, depth=0.07, mullion=True, shutters=False):
    """Timber window frame with recessed glass, sill and lintel, centred at cx on plane y (sticking toward -Y)."""
    fr = 0.07
    p.box("M_ext_glass", (w - 2 * fr, 0.02, h - 2 * fr), (cx, y - 0.02, z0 + h / 2))
    p.box("M_ext_trim", (w, depth, fr), (cx, y - depth / 2, z0 + fr / 2))
    p.box("M_ext_trim", (w, depth, fr), (cx, y - depth / 2, z0 + h - fr / 2))
    p.box("M_ext_trim", (fr, depth, h), (cx - w / 2 + fr / 2, y - depth / 2, z0 + h / 2))
    p.box("M_ext_trim", (fr, depth, h), (cx + w / 2 - fr / 2, y - depth / 2, z0 + h / 2))
    if mullion:
        p.box("M_ext_trim", (0.04, depth * 0.8, h - 2 * fr), (cx, y - depth * 0.4, z0 + h / 2))
        p.box("M_ext_trim", (w - 2 * fr, depth * 0.8, 0.035), (cx, y - depth * 0.4, z0 + h * 0.66))
    p.box("M_ext_stone", (w + 0.18, 0.13, 0.05), (cx, y - 0.065, z0 - 0.025))  # projecting sill
    p.box("M_ext_stone", (w + 0.16, 0.1, 0.09), (cx, y - 0.05, z0 + h + 0.045))  # lintel
    if shutters:
        for s in (-1, 1):
            p.box("M_ext_shutter", (w * 0.5, 0.035, h), (cx + s * (w / 2 + w * 0.26), y - 0.04, z0 + h / 2))
            for k in range(1, 9):
                p.box("M_ext_shutter", (w * 0.5, 0.05, 0.012), (cx + s * (w / 2 + w * 0.26), y - 0.065, z0 + h * k / 9))


def pyramid_roof(p, cx, y_back, y_front, half_w_back, half_w_front, z, rise, over=0.18):
    # hipped tile cap over a bay: closed solid with a thin apex ridge
    x0b, x1b = cx - half_w_back - over, cx + half_w_back + over
    x0f, x1f = cx - half_w_front - over, cx + half_w_front + over
    yb, yf = y_back + over * 0.5, y_front - over
    r = 0.12
    p.frustum("M_ext_roof", min(x0b, x0f), max(x1b, x1f), yf, yb, z, cx - r, cx + r, (yf + yb) / 2 - r, (yf + yb) / 2 + r, z + rise)
    p.box("M_ext_trim", (max(x1b, x1f) - min(x0b, x0f) + 0.02, 0.05, 0.05), (cx, yf, z + 0.025))  # eave board


def cumba(name, width, proj, height, bays, shutters=False, rise=0.7):
    """Three-sided timber bay on stepped corbels with a tiled cap. width = bay width on the wall."""
    p = Part()
    z0 = 0.0
    side = proj * 0.85  # angled return panels
    front_w = width - 2 * side * 0.7
    # floor slab and stepped corbel beams (the characteristic cumba underside)
    p.box("M_ext_timber", (width + 0.1, proj + 0.05, 0.14), (0, -proj / 2, z0 - 0.07))
    for i, step in enumerate((0.55, 0.4, 0.25)):
        p.box("M_ext_timber", (width * (0.92 - i * 0.18), step * proj * 1.1, 0.1), (0, -step * proj * 0.55, z0 - 0.19 - i * 0.1))
    for s in (-1, 1):  # diagonal brackets under each corner
        p.box("M_ext_timber", (0.1, proj * 1.0, 0.1), (s * (width / 2 - 0.12), -proj * 0.5, z0 - 0.42), (math.radians(38), 0, 0))
    # body: front panel + two angled returns
    wall_t = 0.09
    p.box("M_ext_timber", (front_w, wall_t, height), (0, -proj + wall_t / 2, z0 + height / 2))
    for s in (-1, 1):
        run = math.hypot(side * 0.7, proj - 0.02)
        ang = math.atan2(proj, side * 0.7 * 1.0)
        # angled panel from the wall corner (s*width/2, 0) to the front panel end (s*front_w/2, -proj)
        mid = Vector((s * (width / 2 + front_w / 2) / 2, -proj / 2, z0 + height / 2))
        yaw = math.atan2(-proj, s * (front_w / 2 - width / 2))
        L = math.hypot(proj, width / 2 - front_w / 2)
        p.box("M_ext_timber", (L, wall_t, height), mid, (0, 0, yaw))
    # window rhythm on the front panel and the returns
    n = bays
    ww = (front_w - 0.2) / n - 0.1
    for i in range(n):
        cx = -front_w / 2 + 0.1 + (i + 0.5) * (front_w - 0.2) / n
        window(p, cx, -proj, z0 + 0.35, ww, height - 0.75, shutters=False)
    for s in (-1, 1):
        mid_x = s * (width / 2 + front_w / 2) / 2
        yaw = math.atan2(-proj, s * (front_w / 2 - width / 2))
        L = math.hypot(proj, width / 2 - front_w / 2)
        # small return window: a thin frame sitting on the angled panel
        c = Vector((mid_x, -proj / 2, 0))
        p.box("M_ext_glass", (L * 0.55, 0.02, height - 0.9), (c.x, c.y, z0 + height / 2), (0, 0, yaw))
        p.box("M_ext_trim", (L * 0.62, 0.06, 0.06), (c.x, c.y, z0 + 0.4), (0, 0, yaw))
        p.box("M_ext_trim", (L * 0.62, 0.06, 0.06), (c.x, c.y, z0 + height - 0.42), (0, 0, yaw))
    # corner posts, frieze under the cap
    for s in (-1, 1):
        p.box("M_ext_trim", (0.1, 0.1, height), (s * front_w / 2, -proj + 0.03, z0 + height / 2))
    p.box("M_ext_trim", (width + 0.14, proj + 0.1, 0.12), (0, -proj / 2, z0 + height + 0.06))
    pyramid_roof(p, 0, 0.0, -proj, width / 2, front_w / 2, z0 + height + 0.12, rise)
    return p.export(name)


def balcony(name, width, proj, shutters):
    p = Part()
    # slab on two stone consoles
    p.box("M_ext_stone", (width + 0.1, proj, 0.12), (0, -proj / 2, -0.06))
    for s in (-1, 1):
        p.box("M_ext_stone", (0.16, proj * 0.8, 0.28), (s * (width / 2 - 0.2), -proj * 0.4, -0.26))
        p.frustum("M_ext_stone", s * (width / 2 - 0.2) - 0.08, s * (width / 2 - 0.2) + 0.08, -0.3, 0.0, -0.46, s * (width / 2 - 0.2) - 0.05, s * (width / 2 - 0.2) + 0.05, -0.1, 0.0, -0.3)
    # iron railing: posts, rails, balusters
    h = 1.0
    for s in (-1, 1):
        p.box("M_ext_iron", (0.05, 0.05, h), (s * (width / 2 - 0.03), -proj + 0.03, h / 2))
        p.box("M_ext_iron", (0.04, proj - 0.04, 0.04), (s * (width / 2 - 0.03), -proj / 2, h))
        p.box("M_ext_iron", (0.025, proj - 0.04, 0.025), (s * (width / 2 - 0.03), -proj / 2, 0.08))
    p.box("M_ext_iron", (width - 0.02, 0.05, 0.05), (0, -proj + 0.03, h))
    p.box("M_ext_iron", (width - 0.02, 0.03, 0.03), (0, -proj + 0.03, 0.08))
    nb = int(width / 0.13)
    for i in range(nb):
        x = -width / 2 + 0.06 + (i + 0.5) * (width - 0.12) / nb
        p.box("M_ext_iron", (0.022, 0.022, h - 0.08), (x, -proj + 0.03, h / 2 + 0.0))
    for i in range(0, nb, 4):  # scroll diamonds
        x = -width / 2 + 0.06 + (i + 0.5) * (width - 0.12) / nb
        p.box("M_ext_iron", (0.11, 0.03, 0.11), (x, -proj + 0.03, 0.5), (0, math.radians(45), 0))
    # door behind: frame, glass, optional open louvred shutters
    dw = min(1.1, width * 0.5)
    p.box("M_ext_glass", (dw - 0.1, 0.02, 2.0), (0, -0.03, 1.1))
    p.box("M_ext_trim", (dw, 0.07, 0.08), (0, -0.04, 2.14))
    for s in (-1, 1):
        p.box("M_ext_trim", (0.08, 0.07, 2.2), (s * dw / 2, -0.04, 1.1))
    p.box("M_ext_trim", (0.04, 0.05, 2.0), (0, -0.05, 1.1))
    p.box("M_ext_stone", (dw + 0.3, 0.08, 0.1), (0, -0.04, 2.25))
    if shutters:
        for s in (-1, 1):
            cx = s * (dw / 2 + 0.28)
            p.box("M_ext_shutter", (0.52, 0.035, 2.15), (cx, -0.09, 1.1), (0, 0, s * 0.35))
            for k in range(1, 12):
                p.box("M_ext_shutter", (0.52, 0.05, 0.014), (cx, -0.11, 0.18 * k), (0, 0, s * 0.35))
    return p.export(name)


def cornice(name):
    p = Part()
    p.box("M_ext_stone", (1.0, 0.1, 0.18), (0, -0.05, 0.09))
    p.box("M_ext_stone", (1.0, 0.24, 0.12), (0, -0.12, 0.24))
    p.box("M_ext_stone", (1.0, 0.36, 0.1), (0, -0.18, 0.35))
    for i in range(10):  # dentils
        p.box("M_ext_stone", (0.06, 0.12, 0.09), (-0.45 + i * 0.1, -0.16, 0.14))
    p.box("M_ext_trim", (1.0, 0.4, 0.05), (0, -0.2, 0.425))
    return p.export(name)


def downpipe(name):
    p = Part()
    p.cyl("M_ext_pipe", 0.04, 1.0, (0, -0.08, 0.0))
    p.box("M_ext_pipe", (0.06, 0.06, 0.05), (0, -0.04, 0.5))  # bracket
    return p.export(name)


def awning(name, width, proj, mat_a, mat_b):
    p = Part()
    drop = 0.55  # slope: high at wall, low at the valance
    n = 10
    sw = width / n
    ang = math.atan2(drop, proj)
    L = math.hypot(proj, drop)
    for i in range(n):
        x = -width / 2 + (i + 0.5) * sw
        p.box(mat_a if i % 2 == 0 else mat_b, (sw, L, 0.025), (x, -proj / 2, drop / 2 + 0.0), (ang, 0, 0))
        p.box(mat_a if i % 2 == 0 else mat_b, (sw, 0.03, 0.22), (x, -proj - 0.01, 0.0 + 0.0))  # valance strip
    for s in (-1, 1):  # side arms
        p.box("M_ext_iron", (0.025, L, 0.025), (s * width / 2, -proj / 2, drop / 2 - 0.03), (ang, 0, 0))
    p.box("M_ext_iron", (width, 0.04, 0.04), (0, -0.02, drop + 0.02))
    return p.export(name)


# -------------------------------------------------------------------------------------- roofscape
# Real roof geometry for the photo rows: the silhouette against the sky that a painted roof band
# cannot give. Each piece is a self-contained module placed on the roofline by
# game/world/street_fronts/street_detail.gd; origin at the base, wall plane y = 0, out toward -Y.


def gable(p, mat, x0, x1, y0, y1, z0, rise):
    """Triangular prism cap (a dormer's or a parapet pier's little roof): two slopes, two gable ends."""
    ym = (y0 + y1) / 2
    v = [Vector((x0, y0, z0)), Vector((x1, y0, z0)), Vector((x1, y1, z0)), Vector((x0, y1, z0)),
         Vector((x0, ym, z0 + rise)), Vector((x1, ym, z0 + rise))]
    p.add(mat, v, [(0, 1, 5, 4), (3, 4, 5, 2), (0, 4, 3), (1, 2, 5)])


def chimney(name, w, d, h, pots):
    """Brick stack on a stone plinth, corbelled bands, a stone crown and terracotta pots."""
    p = Part()
    p.box("M_ext_stone", (w + 0.18, d + 0.18, 0.12), (0, 0, 0.06))
    p.box("M_ext_roof", (w, d, h * 0.55), (0, 0, 0.12 + h * 0.275))
    p.box("M_ext_roof", (w * 0.9, d * 0.9, h * 0.45), (0, 0, 0.12 + h * 0.775))
    for k in (0.42, 0.78):
        p.box("M_ext_stone", (w + 0.07, d + 0.07, 0.05), (0, 0, 0.12 + h * k))
    p.box("M_ext_stone", (w + 0.16, d + 0.16, 0.09), (0, 0, h + 0.165))
    for i in range(pots):
        x = (i - (pots - 1) / 2) * (w * 0.5)
        p.cyl("M_ext_trim", 0.085, 0.045, (x, 0, h + 0.21), seg=6)
        p.cyl("M_ext_roof", 0.07, 0.26, (x, 0, h + 0.21), seg=6)
    return p.export(name)


def dormer(name, w, h, depth, rise):
    """Gabled dormer on the front slope: cheeks going back into the roof, a recessed window, a tiled cap."""
    p = Part()
    for s in (-1, 1):  # cheeks
        p.box("M_ext_trim", (0.1, depth, h), (s * (w / 2 - 0.05), depth / 2, h / 2))
    p.box("M_ext_trim", (w, depth, 0.1), (0, depth / 2, 0.05))  # floor
    p.box("M_ext_glass", (w - 0.26, 0.02, h - 0.38), (0, 0.1, h / 2 + 0.06))  # glass, set back
    p.box("M_ext_trim", (w, 0.09, 0.09), (0, 0.03, h - 0.045))  # head
    p.box("M_ext_trim", (w, 0.09, 0.09), (0, 0.03, 0.16))  # sill rail
    p.box("M_ext_trim", (0.07, 0.07, h - 0.3), (0, 0.03, h / 2 + 0.02))  # mullion
    p.box("M_ext_trim", (w - 0.2, 0.06, 0.05), (0, 0.03, h * 0.62))  # transom
    p.box("M_ext_stone", (w + 0.16, 0.2, 0.07), (0, -0.06, 0.1))  # projecting sill
    gable(p, "M_ext_roof", -w / 2 - 0.12, w / 2 + 0.12, -0.14, depth + 0.1, h, rise)
    p.box("M_ext_trim", (w + 0.26, 0.05, 0.09), (0, -0.14, h - 0.045))  # eave board
    return p.export(name)


def parapet(name, length):
    """Flat-roof parapet module: wall, coping, and a pier at one end (the next module continues it)."""
    p = Part()
    p.box("M_ext_trim", (length, 0.22, 0.72), (0, 0.11, 0.36))
    p.box("M_ext_stone", (length, 0.34, 0.09), (0, 0.11, 0.765))
    p.box("M_ext_stone", (0.16, 0.3, 0.9), (length / 2 - 0.08, 0.11, 0.45))
    return p.export(name)


def eave_bracket(name):
    """Carved timber corbel under the eave: a wall plate, a rafter tail reaching the eave edge and a brace."""
    p = Part()
    p.box("M_ext_timber", (0.2, 0.12, 0.46), (0, 0.06, -0.23))
    p.box("M_ext_timber", (0.13, 0.8, 0.13), (0, -0.4, -0.065))
    p.box("M_ext_timber", (0.1, 0.5, 0.1), (0, -0.25, -0.32), (math.radians(40), 0, 0))
    return p.export(name)


def ridge_finial(name):
    """Terracotta ridge ornament: a tapered drum on a little tile cap."""
    p = Part()
    p.box("M_ext_roof", (0.26, 0.26, 0.07), (0, 0, 0.035))
    p.cyl("M_ext_roof", 0.1, 0.3, (0, 0, 0.07), seg=6)
    p.cyl("M_ext_trim", 0.055, 0.16, (0, 0, 0.37), seg=6)
    return p.export(name)


def roof_vent(name):
    """Galvanised roof vent: base flange, stack, rain cap."""
    p = Part()
    p.box("M_ext_iron", (0.28, 0.28, 0.05), (0, 0, 0.025))
    p.cyl("M_ext_pipe", 0.06, 0.42, (0, 0, 0.05), seg=6)
    p.frustum("M_ext_iron", -0.11, 0.11, -0.11, 0.11, 0.47, -0.07, 0.07, -0.07, 0.07, 0.55)
    return p.export(name)


def roof_tank(name):
    """Galvanised water tank on four legs with a short ladder."""
    p = Part()
    p.frustum("M_ext_pipe", -0.45, 0.45, -0.45, 0.45, 0.5, -0.32, 0.32, -0.32, 0.32, 1.18)
    p.box("M_ext_pipe", (0.66, 0.66, 0.05), (0, 0, 1.2))
    p.box("M_ext_pipe", (0.16, 0.16, 0.06), (0, 0, 1.26))
    for x in (-0.28, 0.28):
        for y in (-0.28, 0.28):
            p.box("M_ext_iron", (0.055, 0.055, 0.5), (x, y, 0.25))
    p.box("M_ext_iron", (0.035, 0.035, 0.75), (0.52, -0.42, 0.85))
    for k in range(2):
        p.box("M_ext_iron", (0.28, 0.035, 0.03), (0.38, -0.42, 0.62 + k * 0.24))
    return p.export(name)


def antenna(name):
    """TV aerial on a flat roof: mast, three cross arms, base plate."""
    p = Part()
    p.box("M_ext_iron", (0.5, 0.5, 0.04), (0, 0, 0.02))
    p.box("M_ext_iron", (0.05, 0.05, 2.2), (0, 0, 1.14))
    for k in range(3):
        p.box("M_ext_iron", (0.9 - k * 0.2, 0.03, 0.03), (0, 0, 1.5 + k * 0.28))
    return p.export(name)


def roof_ac(name):
    """Rooftop air-conditioning condenser on a stand."""
    p = Part()
    p.box("M_ext_pipe", (0.82, 0.5, 0.55), (0, 0, 0.36))
    p.box("M_ext_iron", (0.5, 0.02, 0.38), (0, -0.26, 0.36))
    for x in (-0.3, 0.3):
        p.box("M_ext_iron", (0.08, 0.42, 0.08), (x, 0, 0.04))
    return p.export(name)


def podium_bay(name, bay_w):
    """One bay of a tower podium over the shopfront: two stone pilasters, a dark mezzanine band, an
    entablature with a projecting cornice. Sits from PODIUM_Y0 up, wall plane y = 0."""
    p = Part()
    y0 = 0.0
    h = 2.3
    for s in (-1, 1):
        p.box("M_ext_stone", (0.32, 0.42, h + 0.5), (s * (bay_w / 2 - 0.16), -0.21, y0 + (h + 0.5) / 2))
        p.box("M_ext_stone", (0.42, 0.52, 0.16), (s * (bay_w / 2 - 0.16), -0.24, y0 + h + 0.58))
        p.box("M_ext_stone", (0.4, 0.5, 0.14), (s * (bay_w / 2 - 0.16), -0.23, y0 + 0.07))
    p.box("M_ext_glass", (bay_w - 0.5, 0.02, h - 0.2), (0, 0.06, y0 + h / 2 + 0.1))
    p.box("M_ext_trim", (bay_w - 0.4, 0.06, 0.05), (0, 0.03, y0 + h * 0.48))
    p.box("M_ext_stone", (bay_w, 0.58, 0.3), (0, -0.27, y0 + h + 0.78))  # entablature
    p.box("M_ext_stone", (bay_w, 0.72, 0.11), (0, -0.33, y0 + h + 0.99))  # cornice
    p.box("M_ext_trim", (bay_w, 0.5, 0.05), (0, -0.22, y0 + h + 0.68))
    return p.export(name)


def main():
    t = 0
    t += cumba("ist_cumba_a", 2.6, 0.95, 2.45, 2)
    t += cumba("ist_cumba_b", 3.3, 1.05, 2.6, 3)
    t += cumba("ist_cumba_c", 1.9, 0.8, 2.35, 1)
    t += balcony("ist_balcony_a", 2.2, 0.85, False)
    t += balcony("ist_balcony_b", 3.0, 0.95, True)
    t += cornice("ist_cornice_1m")
    t += downpipe("ist_downpipe_1m")
    # roofscape (wave 12): the silhouette pieces
    t += chimney("ist_chimney_a", 0.7, 0.55, 1.35, 2)
    t += chimney("ist_chimney_b", 0.95, 0.7, 1.6, 3)
    t += dormer("ist_dormer_a", 1.5, 1.35, 1.1, 0.55)
    t += dormer("ist_dormer_b", 1.05, 1.2, 0.9, 0.45)
    t += parapet("ist_parapet_2m", 2.0)
    t += eave_bracket("ist_eave_bracket")
    t += ridge_finial("ist_ridge_finial")
    t += roof_vent("ist_roof_vent")
    t += roof_tank("ist_roof_tank")
    t += antenna("ist_antenna")
    t += roof_ac("ist_roof_ac")
    t += podium_bay("ist_podium_bay", 3.0)
    print("EXT total tris", t)


main()
