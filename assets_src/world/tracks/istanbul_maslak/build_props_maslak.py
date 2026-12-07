"""Maslak street furniture (own models, no third-party mesh): gantry, planter, bench, bollard.

blender.exe --background --factory-startup --python build_props_maslak.py -- <out_dir>

Origin = ground centre of each prop. Blender Z up (glTF export turns it to Y up). The gantry sign faces Blender -Y
(glTF +Z); its beam runs along X, poles at x = +-10.6 m. Materials are named and mapped to textures by
game/world/istanbul_maslak/maslak_dress.gd (photo concrete, sign pictures), so the GLBs carry only names.
UV for boxes is a box projection in metres (1 UV unit = 1 m), the textures repeat. Vertex colour = weathering: concrete
is dark near the ground (road grime, splash) and the material multiplies it into the photo albedo.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
os.makedirs(OUT, exist_ok=True)

COL = {
    "M_MasPodium": (0.45, 0.45, 0.46), "M_MasGranite": (0.3, 0.3, 0.32),
    "M_MasSteel": (0.05, 0.055, 0.06), "M_MasTimber": (0.30, 0.17, 0.08), "M_MasFoliage": (0.05, 0.16, 0.05),
    "M_MasLedWarm": (1.0, 0.65, 0.3), "M_MasSignA": (0.02, 0.2, 0.1), "M_MasSignB": (0.02, 0.2, 0.1),
}
_mats = {}


def mat(name):
    if name not in _mats:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*COL[name], 1.0)
        if name == "M_MasLedWarm":
            bsdf.inputs["Emission Color"].default_value = (1.0, 0.65, 0.3, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 1.0
        _mats[name] = m
    return _mats[name]


class Mesh:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.slots = []
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.col = self.bm.loops.layers.color.new("Col")

    def _slot(self, name):
        if name not in self.slots:
            self.slots.append(name)
        return self.slots.index(name)

    def quad(self, pts, mname, uvs=None, cols=None):
        vs = [self.bm.verts.new(Vector(p)) for p in pts]
        f = self.bm.faces.new(vs)
        f.material_index = self._slot(mname)
        n = f.normal
        for i, lp in enumerate(f.loops):
            c = cols[i] if cols is not None else 1.0
            lp[self.col] = (c, c, c, 1.0)
            if uvs is not None:
                lp[self.uv].uv = uvs[i]
            else:  # box projection in metres
                p = lp.vert.co
                ax = max(range(3), key=lambda k: abs(n[k]))
                lp[self.uv].uv = {0: (p.y, p.z), 1: (p.x, p.z), 2: (p.x, p.y)}[ax]
        return f

    def box(self, c0, c1, mname, sign_uv_face=None):
        x0, y0, z0 = c0
        x1, y1, z1 = c1
        P = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
        self.quad([P[0], P[3], P[2], P[1]], mname)  # bottom
        self.quad([P[4], P[5], P[6], P[7]], mname)  # top
        if sign_uv_face:  # -Y face carries a picture: UV 0..1 (u along +X, v up)
            self.quad([P[0], P[1], P[5], P[4]], sign_uv_face, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
        else:
            self.quad([P[0], P[1], P[5], P[4]], mname)
        self.quad([P[2], P[3], P[7], P[6]], mname)  # +Y
        self.quad([P[3], P[0], P[4], P[7]], mname)  # -X
        self.quad([P[1], P[2], P[6], P[5]], mname)  # +X

    def gbox(self, c0, c1, mname, soil=0.28):
        """Concrete box whose four sides darken towards the ground: vertex colour `soil` at the foot, 1 above 0.45 m."""
        x0, y0, z0 = c0
        x1, y1, z1 = c1
        zs = [z0] + [z0 + d for d in (0.12, 0.45) if z0 + d < z1] + [z1]

        def col(z):
            return min(1.0, soil + (z - z0) / 0.45 * (1.0 - soil))

        self.quad([(x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (x1, y0, z0)], mname, cols=[soil] * 4)
        self.quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], mname)
        for a, b in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
            for k in range(len(zs) - 1):
                za, zb = zs[k], zs[k + 1]
                self.quad([(a[0], a[1], za), (b[0], b[1], za), (b[0], b[1], zb), (a[0], a[1], zb)], mname,
                          cols=[col(za), col(za), col(zb), col(zb)])

    def bar(self, p0, p1, half, mname):
        """Rectangular bar between two points (truss member)."""
        a, b = Vector(p0), Vector(p1)
        d = (b - a).normalized()
        up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
        s = d.cross(up).normalized() * half
        t = d.cross(s).normalized() * half
        c = [a - s - t, a + s - t, a + s + t, a - s + t, b - s - t, b + s - t, b + s + t, b - s + t]
        for q in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (3, 0, 4, 7), (1, 2, 6, 5)):
            self.quad([c[i] for i in q], mname)

    def cyl(self, cx, cy, z0, z1, r, mname, seg=14):
        ring0, ring1 = [], []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            ring0.append((cx + r * math.cos(a), cy + r * math.sin(a), z0))
            ring1.append((cx + r * math.cos(a), cy + r * math.sin(a), z1))
        for i in range(seg):
            j = (i + 1) % seg
            u0, u1 = i / seg * 2 * math.pi * r, (i + 1) / seg * 2 * math.pi * r
            self.quad([ring0[i], ring0[j], ring1[j], ring1[i]], mname, uvs=[(u0, z0), (u1, z0), (u1, z1), (u0, z1)])
        self.quad(ring1, mname, uvs=[(0, 0)] * seg)
        self.quad(ring0[::-1], mname, uvs=[(0, 0)] * seg)

    def finish(self):
        me = bpy.data.meshes.new(self.name)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.normal_update()
        self.bm.to_mesh(me)
        for s in self.slots:
            me.materials.append(mat(s))
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def shrub(m, c, r, rng, mname="M_MasFoliage"):
    """Low shrub: squashed noisy UV sphere appended to Mesh m."""
    bm2 = bmesh.new()
    bmesh.ops.create_uvsphere(bm2, u_segments=10, v_segments=6, radius=1.0)
    verts = []
    for v in bm2.verts:
        k = 1.0 + (rng.random() - 0.5) * 0.35
        verts.append(Vector((c[0] + v.co.x * r * k, c[1] + v.co.y * r * 0.9 * k, c[2] + max(v.co.z, -0.2) * r * 0.62 * k)))
    for f in bm2.faces:
        m.quad([verts[v.index] for v in f.verts], mname, uvs=[(0.5, 0.5)] * len(f.verts), cols=[0.55 + 0.45 * rng.random()] * len(f.verts))
    bm2.free()


def export(ob, name):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    path = os.path.join(OUT, name)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_materials="EXPORT", export_vertex_color="ACTIVE")
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("wrote", path, "tris", tris)
    bpy.data.objects.remove(ob, do_unlink=True)


# ------------------------------------------------------------------ gantry
def gantry():
    m = Mesh("maslak_gantry")
    PX, TOP = 10.6, 8.6
    # footings (concrete), base plates, poles, caps
    for sx in (-1, 1):
        x = sx * PX
        m.gbox((x - 0.55, -0.55, 0.0), (x + 0.55, 0.55, 0.38), "M_MasPodium")
        m.box((x - 0.36, -0.36, 0.38), (x + 0.36, 0.36, 0.42), "M_MasSteel")
        for bx in (-0.28, 0.28):
            for by in (-0.28, 0.28):
                m.cyl(x + bx, by, 0.42, 0.52, 0.025, "M_MasSteel", seg=6)
        m.cyl(x, 0.0, 0.42, TOP, 0.21, "M_MasSteel", seg=16)
        m.cyl(x, 0.0, TOP, TOP + 0.08, 0.25, "M_MasSteel", seg=16)
        m.cyl(x, 0.0, 6.7, 8.6, 0.285, "M_MasSteel", seg=16)  # collar where the truss lands on the pole
    # truss: 4 chords + zig-zag, two faces
    zb, zt, yh = 7.05, 8.25, 0.42
    L = PX - 0.2
    for y in (-yh, yh):
        m.bar((-L, y, zt), (L, y, zt), 0.07, "M_MasSteel")
        m.bar((-L, y, zb), (L, y, zb), 0.07, "M_MasSteel")
    n = 14
    for i in range(n):
        xa = -L + 2 * L * i / n
        xb = -L + 2 * L * (i + 1) / n
        for y in (-yh, yh):
            m.bar((xa, y, zb), (xa, y, zt), 0.035, "M_MasSteel")
            if i % 2 == 0:
                m.bar((xa, y, zb), (xb, y, zt), 0.035, "M_MasSteel")
            else:
                m.bar((xa, y, zt), (xb, y, zb), 0.035, "M_MasSteel")
        m.bar((xa, -yh, zt), (xa, yh, zt), 0.035, "M_MasSteel")  # cross ties
        m.bar((xa, -yh, zb), (xa, yh, zb), 0.035, "M_MasSteel")
    for y in (-yh, yh):
        m.bar((L, y, zb), (L, y, zt), 0.035, "M_MasSteel")
    # sign panels bolted flush to the front (-Y) chord face
    py0 = -yh - 0.07 - 0.10
    for name, cx in (("M_MasSignA", -4.9), ("M_MasSignB", 4.9)):
        w, z0, z1 = 4.8, 5.15, 7.55
        m.box((cx - w / 2, py0, z0), (cx + w / 2, py0 + 0.10, z1), "M_MasSteel", sign_uv_face=name)
        for bx in (cx - w / 2 + 0.5, cx, cx + w / 2 - 0.5):  # brackets: plate over the chord and the panel
            m.box((bx - 0.08, py0 - 0.02, zb - 0.16), (bx + 0.08, py0 + 0.13, zb + 0.16), "M_MasSteel")
            m.box((bx - 0.08, py0 - 0.02, zt - 0.16), (bx + 0.08, py0 + 0.13, zt + 0.16), "M_MasSteel")
        for ex in (cx - w / 2 + 0.04, cx + w / 2 - 0.04):  # frame edges
            m.box((ex - 0.04, py0 - 0.03, z0), (ex + 0.04, py0 + 0.1, z1), "M_MasSteel")
    export(m.finish(), "maslak_gantry.glb")


# ------------------------------------------------------------------ planter
def planter():
    rng = random.Random(7)
    m = Mesh("maslak_planter")
    L, D, H = 2.8, 0.95, 0.62
    m.gbox((-L / 2, -D / 2, 0.0), (L / 2, D / 2, H), "M_MasPodium")
    m.box((-L / 2 - 0.03, -D / 2 - 0.03, H), (L / 2 + 0.03, D / 2 + 0.03, H + 0.05), "M_MasPodium")  # cap
    m.quad([(-L / 2 + 0.06, -D / 2 + 0.06, H + 0.07), (L / 2 - 0.06, -D / 2 + 0.06, H + 0.07),
            (L / 2 - 0.06, D / 2 - 0.06, H + 0.07), (-L / 2 + 0.06, D / 2 - 0.06, H + 0.07)],
           "M_MasFoliage", uvs=[(0.5, 0.5)] * 4, cols=[0.12] * 4)  # soil
    # warm LED line recessed in the street-side face (on the wall, never free)
    m.box((-L / 2 + 0.25, -D / 2 - 0.012, 0.44), (L / 2 - 0.25, -D / 2 + 0.005, 0.47), "M_MasLedWarm")
    for i in range(5):
        x = -L / 2 + 0.35 + i * (L - 0.7) / 4
        shrub(m, (x, (rng.random() - 0.5) * 0.18, H + 0.06), 0.34 + rng.random() * 0.12, rng)
    export(m.finish(), "maslak_planter.glb")


# ------------------------------------------------------------------ bench
def bench():
    m = Mesh("maslak_bench")
    L = 1.9
    for sx in (-1, 1):
        x = sx * (L / 2 - 0.12)
        m.gbox((x - 0.1, -0.22, 0.0), (x + 0.1, 0.22, 0.42), "M_MasPodium")
    for k in range(4):
        y = -0.2 + k * 0.1
        m.box((-L / 2, y, 0.42), (L / 2, y + 0.085, 0.47), "M_MasTimber")
    for k in range(2):  # backrest, carried by two timber posts
        z = 0.62 + k * 0.12
        m.box((-L / 2 + 0.04, 0.2, z), (L / 2 - 0.04, 0.235, z + 0.09), "M_MasTimber")
    for sx in (-1, 1):
        x = sx * (L / 2 - 0.12)
        m.box((x - 0.03, 0.2, 0.42), (x + 0.03, 0.235, 0.84), "M_MasTimber")
    export(m.finish(), "maslak_bench.glb")


# ------------------------------------------------------------------ bollard
def bollard():
    m = Mesh("maslak_bollard")
    m.cyl(0, 0, 0.0, 0.05, 0.15, "M_MasSteel", seg=12)
    m.cyl(0, 0, 0.05, 0.86, 0.095, "M_MasSteel", seg=12)
    m.cyl(0, 0, 0.62, 0.68, 0.1, "M_MasLedWarm", seg=12)  # lit ring band sleeved on the body
    m.cyl(0, 0, 0.86, 0.9, 0.1, "M_MasSteel", seg=12)
    export(m.finish(), "maslak_bollard.glb")


for fn in (gantry, planter, bench, bollard):
    fn()
