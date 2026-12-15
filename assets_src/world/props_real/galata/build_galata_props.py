"""STREET EMPIRE Galata props (Blender 5.3, deterministic, original geometry, no third-party meshes).

Run: "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_galata_props.py
Writes game/assets/world/props_real/galata/<name>.glb. Metres, Z up (exported Y up), props face -Y.
Props: galata_lantern_wall (period wall lamp, emissive glass), galata_awning (fabric awning with scalloped valance),
galata_vine_card (two-sided leaf card for climbing vines and bougainvillea), galata_barrier_chevron (race barrier
with a chevron board). Materials are flat PBR colours (no textures): the glTF carries no images.
"""
import bmesh
import math
import os
import random

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "..", "..", "game", "assets", "world", "props_real", "galata"))


def mat(name, rgb, rough=0.7, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Roughness"].default_value = rough
    if emit > 0.0:
        b.inputs["Emission Color"].default_value = (*rgb, 1.0)
        b.inputs["Emission Strength"].default_value = emit
    return m


class Build:
    """One bmesh with several material slots; every primitive is added in local prop metres."""

    def __init__(self, name, mats):
        self.name = name
        self.bm = bmesh.new()
        self.mats = mats  # list of bpy materials; index = slot

    def _mat_index(self, faces, slot):
        for f in faces:
            f.material_index = slot

    def box(self, c, s, slot, rz=0.0):
        before = set(self.bm.faces)
        r = bmesh.ops.create_cube(self.bm, size=1.0)
        ca, sa = math.cos(rz), math.sin(rz)
        for v in r["verts"]:
            x, y, z = v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]
            v.co = Vector((x * ca - y * sa + c[0], x * sa + y * ca + c[1], z + c[2]))
        self._mat_index([f for f in self.bm.faces if f not in before], slot)

    def cyl(self, c, r, h, slot, seg=10, axis="z"):
        before = set(self.bm.faces)
        r_ = bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=r, depth=h)
        for v in r_["verts"]:
            x, y, z = v.co.x, v.co.y, v.co.z
            if axis == "y":  # cylinder standing on the Y axis (e.g. a pole pointing back into the wall)
                v.co = Vector((x + c[0], z + c[1], y + c[2]))
            else:
                v.co = Vector((x + c[0], y + c[1], z + c[2]))
        self._mat_index([f for f in self.bm.faces if f not in before], slot)

    def quad(self, pts, slot, two_sided=True):
        vs = [self.bm.verts.new(Vector(p)) for p in pts]
        try:
            f = self.bm.faces.new(vs)
            f.material_index = slot
        except ValueError:
            pass
        if two_sided:
            try:
                f2 = self.bm.faces.new(list(reversed(vs)))
                f2.material_index = slot
            except ValueError:
                pass

    def finish(self):
        me = bpy.data.meshes.new(self.name)
        self.bm.normal_update()
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def export(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    path = os.path.join(OUT, ob.name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_image_format="NONE", export_tangents=False)
    print("[galata-props]", path, len(ob.data.polygons), "faces")


def fresh_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def build_lantern():
    brass = mat("M_Brass_Dark", (0.2, 0.15, 0.06), 0.35)
    glass = mat("M_Lantern_Glass", (1.0, 0.7, 0.34), 0.2, emit=4.0)
    b = Build("galata_lantern_wall", [brass, glass])
    b.box((0, 0.0, 0.02), (0.16, 0.05, 0.02), 0)      # wall plate
    # Blender -Y is glTF +Z (out of the wall), so everything the lamp carries sits at y < 0
    b.box((0, -0.12, 0.26), (0.04, 0.10, 0.24), 0)    # bracket arm
    b.box((0, -0.22, 0.46), (0.13, 0.13, 0.16), 1)    # lit glass body
    b.box((0, -0.22, 0.64), (0.16, 0.16, 0.02), 0)    # cap
    b.cyl((0, -0.22, 0.7), 0.012, 0.09, 0)            # finial
    export(b.finish())


def build_awning():
    # one material: the valance and the canopy are the same fabric (one draw per instance set)
    fabric = mat("M_Awning_Fabric", (0.45, 0.07, 0.06), 0.85)
    b = Build("galata_awning", [fabric])
    w, d = 2.0, 1.1
    # sloped canopy: front edge lower than the wall edge
    pts = [(-w / 2, 0.0, 2.6), (w / 2, 0.0, 2.6), (w / 2, -d, 2.2), (-w / 2, -d, 2.2)]
    b.quad(pts, 0)
    # scalloped valance hanging from the front edge, one pair of points per scallop
    n = 8
    for i in range(n):
        x0 = -w / 2 + i * w / n
        x1 = x0 + w / n
        xm = (x0 + x1) / 2
        b.quad([(x0, -d, 2.2), (x1, -d, 2.2), (x1, -d, 2.05), (xm, -d, 1.95), (x0, -d, 2.05)], 0)
    for i in range(n):  # thin trim strip at the wall edge
        pass
    b.box((0, -0.01, 2.6), (w / 2, 0.01, 0.01), 0)
    export(b.finish())


def build_vine_card():
    leaf = mat("M_Vine_Leaf", (0.12, 0.30, 0.10), 0.8)
    flower = mat("M_Bougainvillea", (0.72, 0.10, 0.36), 0.75)
    b = Build("galata_vine_card", [leaf, flower])
    rng = random.Random(7)
    # a 1.0 x 1.0 m card of 9 leaf quads and 3 bract quads; stays flat in the XZ plane, faces -Y
    for k in range(9):
        cx = rng.uniform(-0.45, 0.45)
        cz = rng.uniform(-0.45, 0.45)
        s = rng.uniform(0.09, 0.14)
        a = rng.uniform(0, math.pi)
        dx, dz = math.cos(a) * s, math.sin(a) * s
        b.quad([(cx - dx, -0.05, cz - dz), (cx + dz * 0.4, -0.05, cz + dx * 0.4 + 0.04), (cx + dx, -0.05, cz + dz), (cx - dz * 0.4, -0.05, cz - dx * 0.4 - 0.04)], 0)
    for k in range(3):
        cx = rng.uniform(-0.4, 0.4)
        cz = rng.uniform(-0.4, 0.4)
        b.quad([(cx - 0.06, -0.08, cz), (cx, -0.08, cz + 0.08), (cx + 0.06, -0.08, cz), (cx, -0.08, cz - 0.05)], 1)
    export(b.finish())


def build_barrier():
    # 3 material slots (was 4): one white concrete body, a black board, yellow chevrons (the red band is gone)
    white = mat("M_Barrier_White", (0.9, 0.88, 0.84), 0.6)
    board = mat("M_Chevron_Black", (0.04, 0.04, 0.04), 0.5)
    yellow = mat("M_Chevron_Yellow", (0.95, 0.72, 0.08), 0.45)
    b = Build("galata_barrier_chevron", [white, board, yellow])
    # box() takes full dimensions. Both faces point along local +X, the race direction.
    b.box((0, 0, 0.30), (1.56, 0.38, 0.60), 0)
    b.box((0, 0, 0.92), (1.52, 0.18, 0.68), 1)
    for face in (-1, 1):
        y = face * 0.096
        for x in (-0.48, 0, 0.48):
            for half in (-1, 1):
                edge = 0.92 + half * 0.26
                pts = [(x - 0.21, y, edge), (x - 0.01, y, edge),
                       (x + 0.21, y, 0.92), (x + 0.01, y, 0.92)]
                if face != half:
                    pts.reverse()
                b.quad(pts, 2, two_sided=False)
    export(b.finish())


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for fn in (build_lantern, build_awning, build_vine_card, build_barrier):
        fresh_scene()
        fn()
