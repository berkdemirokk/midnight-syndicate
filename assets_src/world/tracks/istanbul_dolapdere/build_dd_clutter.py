"""STREET EMPIRE - Dolapdere wall clutter kit: the things bolted onto every old Istanbul facade.

Run (Blender 5.3, deterministic, CPU only), from the repo root:
  blender.exe --background --factory-startup --python assets_src/world/tracks/istanbul_dolapdere/build_dd_clutter.py
Writes game/assets/world/istanbul_dolapdere/dd_clutter.glb with one mesh node per piece (DolapdereDressing places them with
MultiMeshes in distance cells, so a piece is one draw per cell, never one node per wall):
  ac_unit    split-AC outdoor unit 0.82 x 0.56 x 0.30 m: bevelled casing, recessed round fan grille with guard rings and
             spokes, side louvres, two wall brackets under it and a condensate pipe; origin at the wall, centre of the back face
  downpipe   1 m of 0.10 m drainpipe with a bracket band at the top; origin at the bottom, the dressing scales Y to the eave
  shoe       drainpipe shoe (bend out at the foot) so the pipe does not stop in mid-air
  box        electricity junction box 0.34 x 0.44 x 0.13 m with lid lip, hinge and a conduit stub
  conduit    1 m of 0.025 m cable conduit, along +X, origin at the left end (scaled X along the wall)
Conventions: Blender metres, Z up, the wall is the XZ plane at y = 0 and every piece stands proud of it toward -Y (glTF +Z,
the facade front in Godot). Material names already exist in the shipped materials.json (MaterialLibrary binds them):
M_Apt_AC, M_Metal_Painted, M_Metal_Rusty (three, so a merged cell is three draws).
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
OUT = os.path.join(REPO, "game", "assets", "world", "istanbul_dolapdere", "dd_clutter.glb")


def mat(name):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    return m


def new_obj(name):
    me = bpy.data.meshes.new(name)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


class B:
    """bmesh builder with one material slot per name."""

    def __init__(self, ob):
        self.ob, self.bm, self.slots = ob, bmesh.new(), {}

    def slot(self, name):
        if name not in self.slots:
            self.ob.data.materials.append(mat(name))
            self.slots[name] = len(self.slots)
        return self.slots[name]

    def box(self, c, s, m, bevel=0.0):
        r = bmesh.ops.create_cube(self.bm, size=1.0)
        vs = r["verts"]
        bmesh.ops.scale(self.bm, vec=Vector(s), verts=vs)
        bmesh.ops.translate(self.bm, vec=Vector(c), verts=vs)
        faces = list({f for v in vs for f in v.link_faces})
        if bevel > 0:
            edges = list({e for v in vs for e in v.link_edges})
            res = bmesh.ops.bevel(self.bm, geom=edges, offset=bevel, segments=1, affect="EDGES")
            faces = list(set(faces) | set(res["faces"]))
        k = self.slot(m)
        for f in faces:
            if f.is_valid:
                f.material_index = k

    def cyl(self, p0, p1, r, m, seg=8, cap=True):
        p0, p1 = Vector(p0), Vector(p1)
        d = p1 - p0
        res = bmesh.ops.create_cone(self.bm, cap_ends=cap, segments=seg, radius1=r, radius2=r, depth=d.length)
        vs = res["verts"]
        rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
        bmesh.ops.transform(self.bm, matrix=Matrix.Translation((p0 + p1) / 2) @ rot, verts=vs)
        k = self.slot(m)
        for f in {f for v in vs for f in v.link_faces}:
            f.material_index = k

    def ring(self, c, axis, r, t, m, seg=16):
        """torus-ish guard ring as a short tube of square section: seg boxes around the axis."""
        c = Vector(c)
        for i in range(seg):
            a0, a1 = 2 * math.pi * i / seg, 2 * math.pi * (i + 1) / seg
            p0 = c + Vector((math.cos(a0) * r, 0, math.sin(a0) * r))
            p1 = c + Vector((math.cos(a1) * r, 0, math.sin(a1) * r))
            self.cyl(p0, p1, t, m, seg=4, cap=False)

    def done(self):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=1e-5)
        self.bm.normal_update()
        self.bm.to_mesh(self.ob.data)
        self.bm.free()
        for p in self.ob.data.polygons:
            p.use_smooth = False


def ac_unit():
    ob = new_obj("ac_unit")
    b = B(ob)
    W, H, D = 0.82, 0.56, 0.30
    y0 = -0.06  # stand-off from the wall on the brackets
    b.box((0, y0 - D / 2, 0), (W, D, H), "M_Apt_AC", bevel=0.018)
    # fan grille: dark recessed disc, two guard rings and four spokes, on the left two thirds of the front
    fx, fz, fr = -0.12, 0.0, 0.21
    yf = y0 - D - 0.002
    b.cyl((fx, yf + 0.004, fz), (fx, yf - 0.001, fz), fr, "M_Metal_Rusty", seg=16)
    b.ring((fx, yf - 0.012, fz), "y", fr, 0.006, "M_Metal_Painted", seg=16)
    b.ring((fx, yf - 0.012, fz), "y", fr * 0.55, 0.005, "M_Metal_Painted", seg=12)
    for a in (0.785, 2.356):
        dx, dz = math.cos(a) * fr, math.sin(a) * fr
        b.cyl((fx - dx, yf - 0.012, fz - dz), (fx + dx, yf - 0.012, fz + dz), 0.005, "M_Metal_Painted", seg=4, cap=False)
    # side louvres on the right third (thin slats proud of the face)
    for i in range(7):
        z = -0.2 + i * 0.066
        b.box((0.27, yf - 0.006, z), (0.2, 0.012, 0.012), "M_Apt_AC")
    # wall brackets (L angles) and the condensate pipe
    for x in (-0.3, 0.3):
        b.box((x, -0.18, -H / 2 - 0.02), (0.035, 0.36, 0.035), "M_Metal_Rusty")
        b.cyl((x, -0.02, -H / 2 - 0.36), (x, -0.33, -H / 2 - 0.03), 0.014, "M_Metal_Rusty", seg=4)
    b.cyl((W / 2 - 0.05, y0 - 0.05, -H / 2), (W / 2 - 0.05, y0 - 0.05, -H / 2 - 0.9), 0.009, "M_Metal_Painted", seg=4)
    b.done()


def downpipe():
    ob = new_obj("downpipe")
    b = B(ob)
    y = -0.09
    b.cyl((0, y, 0), (0, y, 1.0), 0.05, "M_Metal_Painted", seg=8, cap=False)
    b.box((0, y, 0.92), (0.12, 0.12, 0.04), "M_Metal_Rusty")
    b.box((0, -0.02, 0.92), (0.03, 0.06, 0.03), "M_Metal_Rusty")
    b.done()


def shoe():
    ob = new_obj("shoe")
    b = B(ob)
    y = -0.09
    b.cyl((0, y, 0.35), (0, y, 0.12), 0.05, "M_Metal_Painted", seg=8, cap=False)
    b.cyl((0, y, 0.12), (0, y - 0.16, 0.02), 0.05, "M_Metal_Painted", seg=8)
    b.done()


def box():
    ob = new_obj("box")
    b = B(ob)
    b.box((0, -0.065, 0), (0.34, 0.13, 0.44), "M_Metal_Painted", bevel=0.01)
    b.box((0, -0.133, 0), (0.30, 0.008, 0.40), "M_Metal_Painted")
    b.box((-0.16, -0.135, 0.12), (0.02, 0.02, 0.06), "M_Metal_Rusty")
    b.box((-0.16, -0.135, -0.12), (0.02, 0.02, 0.06), "M_Metal_Rusty")
    b.cyl((0.08, -0.05, -0.22), (0.08, -0.05, -0.8), 0.018, "M_Metal_Painted", seg=6)
    b.cyl((-0.06, -0.05, 0.22), (-0.06, -0.05, 0.7), 0.014, "M_Metal_Painted", seg=6)
    b.done()


def conduit():
    ob = new_obj("conduit")
    b = B(ob)
    b.cyl((0, -0.03, 0), (1.0, -0.03, 0), 0.0125, "M_Metal_Painted", seg=5, cap=False)
    b.box((0.5, -0.015, 0), (0.02, 0.03, 0.03), "M_Metal_Painted")
    b.done()


def main():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    ac_unit()
    downpipe()
    shoe()
    box()
    conduit()
    tris = 0
    for o in bpy.data.objects:
        n = sum(len(p.vertices) - 2 for p in o.data.polygons)
        tris += n
        print("piece", o.name, n, "tris", [m.name for m in o.data.materials])
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True,
                              export_materials="PLACEHOLDER")
    print("wrote", OUT, tris, "tris")


main()
