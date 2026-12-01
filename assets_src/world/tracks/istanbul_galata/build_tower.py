"""Kule Meydani landmark for the Karakoy - Galata track: an original round stone watchtower on a paved square (62 m
to the finial): battered base, shaft with three rows of arched windows and string courses, a corbelled gallery with an
iron railing, an arcaded drum that glows at night, an upper drum and a lead cone. Not a replica of a real tower.
Same surfaces as the mosque kit (M_Stone, M_Dome, M_Glass, M_Lamp, M_Iron, M_Paving), same baked vertex AO, so
game/world/landmarks/landmark.gdshader styles it.

Run:  blender -b --factory-startup --python assets_src/world/tracks/istanbul_galata/build_tower.py
Writes game/assets/world/istanbul_galata/landmark_tower_lod{0,1,2}.glb and landmark_tower_report.json.
Blender axes: Z up, the door faces +Y (the road side: the runtime puts the road at local -Z of the Godot node).
"""
import json
import math
import os
import sys

import bmesh
import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "assets_src", "pipeline"))
import bake_vertex_ao as ao  # noqa: E402  the kit baker (vertex colour AO, GLB export with COLOR_0)

OUT_DIR = os.path.join(REPO, "game", "assets", "world", "istanbul_galata")
MATS = ["M_Stone", "M_Dome", "M_Glass", "M_Lamp", "M_Iron", "M_Paving"]
STONE, DOME, GLASS, LAMP, IRON, PAVING = range(6)
TAU = math.pi * 2.0
SEGS = {0: 48, 1: 24, 2: 12}  # sides of the round forms per LOD
PLAZA_R = 26.0
GLASS_OFF = 0.04
FRAME_OFF = 0.38  # the surround stands this far proud of the glass: the visible reveal


def shaft_r(z):
    """Wall radius at height z: the plain base drum, then the tapering shaft."""
    if z < 4.6:
        return 9.3
    return 9.0 - 0.5 * (z - 4.6) / 30.0


class Part:
    def __init__(self, detail):
        self.bm = bmesh.new()
        self.detail = detail
        self.n = SEGS[detail]

    def face(self, pts, mat, smooth=False):
        vs = [self.bm.verts.new(p) for p in pts]
        try:
            f = self.bm.faces.new(vs)
        except ValueError:
            return
        f.material_index = mat
        f.smooth = smooth

    def lathe(self, profile, mat, smooth=True, n=None):
        """Surface of revolution about Z from (radius, z) pairs, outward faces (profile runs bottom to top)."""
        n = n or self.n
        for (r0, z0), (r1, z1) in zip(profile, profile[1:]):
            for k in range(n):
                a0, a1 = TAU * k / n, TAU * (k + 1) / n
                p = [(r0 * math.cos(a0), r0 * math.sin(a0), z0), (r0 * math.cos(a1), r0 * math.sin(a1), z0),
                     (r1 * math.cos(a1), r1 * math.sin(a1), z1), (r1 * math.cos(a0), r1 * math.sin(a0), z1)]
                if r1 < 1e-4:
                    p = p[:3]
                elif r0 < 1e-4:
                    p = [p[0], p[2], p[3]]
                self.face(p, mat, smooth)

    def lathe_at(self, cx, cy, profile, mat, n):
        """lathe() about a vertical axis through (cx, cy): the fountain."""
        first = len(self.bm.verts)
        self.bm.verts.ensure_lookup_table()
        self.lathe(profile, mat, True, n)
        self.bm.verts.ensure_lookup_table()
        for v in self.bm.verts[first:]:
            v.co.x += cx
            v.co.y += cy

    def on_wall(self, ang, u, v, r, off):
        """Point of an opening: u metres along the wall from angle ang, height v, `off` proud of radius r."""
        a = ang + u / r
        return ((r + off) * math.cos(a), (r + off) * math.sin(a), v)

    def opening(self, ang, z0, w, h, r, grow=0.26, mat=GLASS):
        """Arched window or door on the round wall: a pane on the wall and a moulded surround proud of it."""
        steps = 8 if self.detail == 0 else 4
        def loop(g):
            hw, top = w / 2 + g, z0 + h - w / 2
            pts = [(-hw, z0)] + [(-hw * math.cos(math.pi * i / steps), top + hw * math.sin(math.pi * i / steps)) for i in range(steps + 1)] + [(hw, z0)]
            return pts
        inner, outer = loop(0.0), loop(grow)
        self.face([self.on_wall(ang, -u, v, r, GLASS_OFF) for u, v in inner], mat)
        if self.detail == 2:
            return
        for i in range(len(inner) - 1):
            a, b, c, d = inner[i], inner[i + 1], outer[i + 1], outer[i]
            w3 = lambda p, off: self.on_wall(ang, -p[0], p[1], r, off)
            self.face([w3(a, FRAME_OFF), w3(d, FRAME_OFF), w3(c, FRAME_OFF), w3(b, FRAME_OFF)], STONE)  # front of the surround
            self.face([w3(a, GLASS_OFF), w3(a, FRAME_OFF), w3(b, FRAME_OFF), w3(b, GLASS_OFF)], STONE)  # reveal
            if self.detail == 0:
                self.face([w3(d, FRAME_OFF), w3(d, 0.0), w3(c, 0.0), w3(c, FRAME_OFF)], STONE)  # outer side

    def box_on(self, ang, r0, r1, half_w, z0, z1, mat):
        """Radial block (corbel, pilaster, post): from radius r0 to r1, half width half_w, between z0 and z1."""
        c, s = math.cos(ang), math.sin(ang)
        def pt(r, u, z):
            return (r * c - u * s, r * s + u * c, z)
        q = [pt(r0, -half_w, z0), pt(r1, -half_w, z0), pt(r1, half_w, z0), pt(r0, half_w, z0),
             pt(r0, -half_w, z1), pt(r1, -half_w, z1), pt(r1, half_w, z1), pt(r0, half_w, z1)]
        for idx in ((1, 2, 6, 5), (0, 1, 5, 4), (2, 3, 7, 6), (4, 5, 6, 7), (3, 2, 1, 0)):
            self.face([q[i] for i in idx], mat)


def build(p):
    d = p.detail
    # square: paving disc with a rim, three steps up to the tower, lamp posts
    n_sq = max(p.n, 24)
    p.lathe([(PLAZA_R, -0.3), (PLAZA_R, 0.15)], STONE, smooth=False, n=n_sq)
    # paving pattern: a stone kerb band, a paved ring, a thin stone course, the main paving, a stone course at the steps
    for r_out, r_in, mat in ((PLAZA_R, 24.6, STONE), (24.6, 21.6, PAVING), (21.6, 21.1, STONE), (21.1, 14.4, PAVING), (14.4, 0.0, STONE)):
        p.lathe([(r_out, 0.15), (r_in, 0.15)], mat, smooth=False, n=n_sq)
    if d < 2:
        for k in range(16):  # sixteen stone rays across the main paving
            p.box_on(TAU * k / 16, 14.4, 21.1, 0.22, 0.15, 0.17, STONE)
        for k in range(10):  # stone benches on the road half of the square, between the lamp posts
            a = math.pi / 2 + (k - 4.5) * TAU / 24
            if abs(k - 4.5) > 1.0:  # the fountain stands on the axis
                p.box_on(a, 22.3, 22.9, 1.05, 0.15, 0.6, STONE)
                p.box_on(a, 22.2, 23.0, 1.15, 0.6, 0.68, STONE)
    # fountain in front of the door, on the axis to the road: basin, water, pedestal, bowl, finial
    n_f = {0: 20, 1: 12, 2: 8}[d]
    fy = 18.2
    p.lathe_at(0.0, fy, [(2.9, 0.15), (2.9, 0.78), (2.55, 0.78), (2.55, 0.56)], STONE, n_f)
    p.lathe_at(0.0, fy, [(2.55, 0.56), (0.0, 0.56)], GLASS, n_f)
    if d < 2:
        p.lathe_at(0.0, fy, [(0.5, 0.56), (0.32, 0.9), (0.28, 1.55), (1.2, 1.85), (1.25, 2.0), (1.05, 2.0), (1.0, 1.92)], STONE, n_f)
        p.lathe_at(0.0, fy, [(1.0, 1.92), (0.0, 1.92)], GLASS, n_f)
        p.lathe_at(0.0, fy, [(0.16, 1.92), (0.12, 2.5), (0.3, 2.62), (0.0, 2.9)], STONE, 8)
    for i, r in enumerate((13.0, 12.0, 11.0)):
        p.lathe([(r, 0.15 + 0.2 * i), (r, 0.35 + 0.2 * i), (r - 1.0, 0.35 + 0.2 * i)], STONE, smooth=False)
    if d < 2:
        for k in range(12):
            a = TAU * (k + 0.5) / 12
            p.box_on(a, 20.0, 20.16, 0.08, 0.15, 4.2, IRON)
            p.box_on(a, 19.86, 20.3, 0.22, 4.2, 4.75, LAMP)
    # battered base, torus, shaft with two string courses
    p.lathe([(9.3, 0.75), (9.3, 4.0), (9.5, 4.1), (9.5, 4.5), (9.0, 4.6)], STONE)
    prof = [(9.0, 4.6)]
    for zc in (14.0, 25.0):
        r = shaft_r(zc)
        prof += [(r, zc - 0.25), (r + 0.2, zc - 0.2), (r + 0.2, zc + 0.2), (r, zc + 0.25)]
    prof += [(8.5, 34.6)]
    p.lathe(prof, STONE)
    # door (road side, +Y) and three rows of eight windows, rows staggered
    p.opening(math.pi / 2, 0.75, 2.4, 3.2, shaft_r(2.0) + 0.02, grow=0.4, mat=IRON)
    if d < 2:
        p.box_on(math.pi / 2, 9.0, 9.4, 0.3, 5.4, 5.8, LAMP)
    for row, (zc, w, h) in enumerate(((8.6, 1.3, 2.6), (18.2, 1.3, 2.9), (28.6, 1.5, 3.2))):
        for k in range(8):
            a = TAU * (k + 0.5 * (row % 2)) / 8 + TAU / 16
            if row == 0 and abs(((a - math.pi / 2 + math.pi) % TAU) - math.pi) < 0.3:
                continue  # the door is here
            p.opening(a, zc, w, h, shaft_r(zc + h / 2) + 0.02)
    # corbelled gallery: brackets, walkway slab, railing
    n_c = 32 if d == 0 else (16 if d == 1 else 0)
    for k in range(n_c):
        a = TAU * k / n_c
        p.box_on(a, 8.45, 9.25, 0.22, 34.7, 35.5, STONE)
        p.box_on(a, 8.45, 9.85, 0.22, 35.5, 36.0, STONE)
    p.lathe([(8.5, 34.6), (8.7, 35.9), (10.0, 36.0), (10.0, 36.35), (7.9, 36.35)], STONE, smooth=False)
    if d < 2:
        for k in range(32 if d == 0 else 16):
            p.box_on(TAU * k / (32 if d == 0 else 16), 9.82, 9.9, 0.04, 36.35, 37.45, IRON)
        for z in (36.9, 37.45):
            p.lathe([(9.9, z - 0.04), (9.9, z + 0.04)], IRON, smooth=False)
            p.lathe([(9.82, z + 0.04), (9.82, z - 0.04)], IRON, smooth=False)
    # arcaded drum: fourteen tall arches, pilasters between, cornice
    p.lathe([(7.9, 36.35), (7.9, 42.3), (8.1, 42.4), (8.7, 42.9), (8.7, 43.3), (7.2, 43.3)], STONE)
    for k in range(14):
        a = TAU * k / 14
        p.opening(a, 37.0, 1.7, 4.4, 7.92, grow=0.24)
        if d < 2:
            p.box_on(a + TAU / 28, 7.9, 8.22, 0.3, 36.35, 42.3, STONE)
    # upper drum with sixteen small windows, eave, cone and finial
    p.lathe([(7.2, 43.3), (7.2, 46.9), (7.9, 47.2), (7.9, 47.5)], STONE)
    if d < 2:
        for k in range(16):
            p.opening(TAU * (k + 0.5) / 16, 44.2, 0.8, 1.7, 7.22, grow=0.16)
    p.lathe([(8.2, 47.45), (8.2, 47.6), (7.5, 48.0), (0.35, 63.4)], DOME)
    p.lathe([(0.35, 63.4), (0.55, 63.7), (0.55, 64.1), (0.12, 64.6), (0.1, 66.2), (0.0, 66.4)], LAMP, n=8)
    # flood lamps under the gallery
    if d == 0:
        for k in range(8):
            p.box_on(TAU * (k + 0.5) / 8, 8.6, 8.95, 0.18, 33.6, 33.9, LAMP)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = [bpy.data.materials.new(n) for n in MATS]
    os.makedirs(OUT_DIR, exist_ok=True)
    report = {"generator": "assets_src/world/tracks/istanbul_galata/build_tower.py", "lods": {}}
    for detail in (0, 1, 2):
        p = Part(detail)
        build(p)
        bmesh.ops.remove_doubles(p.bm, verts=p.bm.verts, dist=1e-4)  # welded: the round walls shade smooth
        mesh = bpy.data.meshes.new("landmark_tower_lod%d" % detail)
        p.bm.normal_update()
        p.bm.to_mesh(mesh)
        p.bm.free()
        for m in mats:
            mesh.materials.append(m)
        mesh.set_sharp_from_angle(angle=math.radians(40.0))
        obj = bpy.data.objects.new(mesh.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        path = os.path.join(OUT_DIR, mesh.name + ".glb")
        stats = ao.bake_ao([obj], cell_m=None) if detail < 2 else None
        ao.export_glb_ao(path, [obj])
        mesh.calc_loop_triangles()
        report["lods"][str(detail)] = {"tris": len(mesh.loop_triangles), "ao": stats}
        print("[tower] lod%d tris=%d" % (detail, len(mesh.loop_triangles)))
        bpy.data.objects.remove(obj)
        bpy.data.meshes.remove(mesh)
    with open(os.path.join(OUT_DIR, "landmark_tower_report.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)


if __name__ == "__main__":
    main()
