"""Ortakoy-style waterfront mosque, original design (Blender 5.3, procedural, deterministic).

Run:  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_mosque_v2.py

A square prayer hall on a stepped plinth: two storeys of set-in arched windows in stepped archivolt surrounds, pilaster
strips, a stringcourse, dentil row and three-step cornice under a baluster parapet. Four octagonal corner turrets with
their own windows and small domes. A 16-sided attic and drum with arched windows carry a ribbed hemispherical lead dome
and a glazed lantern. Two slender fluted minarets stand at the rear corners: square pedestal, octagon, fluted shaft,
two corbelled balconies with baluster parapets and a conical lead cap.

Frame (Blender, Z up; glTF turns Z into Godot Y and Blender -Y into Godot +Z):
  origin ground centre of the hall; the front (portal side, towards the road) faces Blender -Y = Godot +Z.
  hall 24 x 24 m, drum top 22.8 m, dome apex 30.5 m, finial tip ~36 m, minaret tips ~50.6 m.

Materials (names read by game/world/landmarks/landmarks.gd): M_Stone pale limestone, M_Dome lead, M_Glass lit windows,
M_Lamp lit rings and finial, M_Iron rails and spires.
"""
# ---- shared kit helpers (copied into each build script so every script stands alone) ----
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.geometry import tessellate_polygon

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT_DIR = os.path.join(REPO, "game", "assets", "world", "kits", "landmarks")
sys.path.insert(0, os.path.join(REPO, "assets_src", "pipeline"))
import bake_vertex_ao as ao  # noqa: E402

TAU = math.tau


def arch_loop(w, h, steps, grow=0.0, drop=0.0):
    """Round-headed opening in (u, v): rectangle of height h with a semicircular head of radius w/2 + grow. CCW. The point
    count depends only on steps, so loops of different grow pair by index."""
    r = w / 2 + grow
    pts = [(-r, -drop), (r, -drop), (r, h)]
    for j in range(1, steps):
        a = math.pi * j / steps
        pts.append((r * math.cos(a), h + r * math.sin(a)))
    pts.append((-r, h))
    return pts


class Frame:
    """Vertical wall plane: origin (cx, cy) at height base, u along (tx, ty), offset along the outward normal (nx, ny)."""

    def __init__(self, cx, cy, tx, ty, nx, ny, base):
        self.cx, self.cy, self.tx, self.ty, self.nx, self.ny, self.base = cx, cy, tx, ty, nx, ny, base
        self.n3 = Vector((nx, ny, 0.0))

    def at(self, u, v, off):
        return Vector((self.cx + self.tx * u + self.nx * off, self.cy + self.ty * u + self.ny * off, self.base + v))

    @staticmethod
    def polar(cx, cy, ang, apothem, base):
        """Frame of a polygon side whose outward normal points along angle ang, at distance apothem from (cx, cy)."""
        c, s = math.cos(ang), math.sin(ang)
        return Frame(cx + apothem * c, cy + apothem * s, -s, c, c, s, base)


class Part:
    """One bmesh with per-face material indices, explicit UVs where given and planar UVs elsewhere. detail 0/1/2 = LOD."""

    def __init__(self, detail, uv_m=3.0):
        self.bm = bmesh.new()
        self.detail = detail
        self.uv_m = uv_m
        self.uv = {}

    def _new(self, verts, mat, hint, smooth, uvs):
        try:
            f = self.bm.faces.new(verts)
        except ValueError:
            return None
        f.material_index = mat
        f.smooth = smooth
        if hint is not None:
            f.normal_update()
            if f.normal.dot(Vector(hint)) < 0.0:
                f.normal_flip()
        if uvs:
            self.uv[f] = dict(zip(verts, uvs))
        return f

    def poly(self, pts, mat, hint=None, smooth=False, uvs=None):
        return self._new([self.bm.verts.new(tuple(p)) for p in pts], mat, hint, smooth, uvs)

    def box(self, x0, x1, y0, y1, z0, z1, mat, bottom=True):
        P = self.poly
        if bottom:
            P([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], mat, (0, 0, -1))
        P([(x0, y0, z1), (x0, y1, z1), (x1, y1, z1), (x1, y0, z1)], mat, (0, 0, 1))
        P([(x0, y0, z0), (x0, y0, z1), (x1, y0, z1), (x1, y0, z0)], mat, (0, -1, 0))
        P([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], mat, (0, 1, 0))
        P([(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], mat, (-1, 0, 0))
        P([(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)], mat, (1, 0, 0))

    def lbox(self, fr, u0, u1, v0, v1, o0, o1, mat, bottom=True):
        """Box in a wall frame: u along the wall, v up, offset o0..o1 out from the wall."""
        c = [fr.at(u0, v0, o0), fr.at(u1, v0, o0), fr.at(u1, v1, o0), fr.at(u0, v1, o0),
             fr.at(u0, v0, o1), fr.at(u1, v0, o1), fr.at(u1, v1, o1), fr.at(u0, v1, o1)]
        up = Vector((0.0, 0.0, 1.0))
        n3 = fr.n3
        t3 = (c[1] - c[0]).normalized()
        P = self.poly
        P([c[4], c[5], c[6], c[7]], mat, n3)
        P([c[0], c[3], c[2], c[1]], mat, -n3)
        P([c[3], c[7], c[6], c[2]], mat, up)
        if bottom:
            P([c[0], c[1], c[5], c[4]], mat, -up)
        P([c[0], c[4], c[7], c[3]], mat, -t3)
        P([c[1], c[2], c[6], c[5]], mat, t3)

    def lathe(self, prof, segs, mat, cx=0.0, cy=0.0, a0=0.0, flute=None, smooth=True, uv_ref=None):
        """Surface of revolution of prof = [(r, z), ...] listed bottom to top along the OUTSIDE (outward is on the right of
        the walking direction). flute = (count, amp) modulates the radius. Rings are shared between neighbouring profile
        segments only where the turn is gentle (<32 deg), so steps stay crisp and curves stay smooth."""
        n = len(prof)
        norms, cum = [], [0.0]
        for i in range(n - 1):
            dr, dz = prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1]
            ln = math.hypot(dr, dz) or 1.0
            norms.append((dz / ln, -dr / ln))
            cum.append(cum[-1] + ln)
        rref = uv_ref or max(1.0, max(p[0] for p in prof))
        cs = [(math.cos(a0 + TAU * k / segs), math.sin(a0 + TAU * k / segs)) for k in range(segs)]

        def ring(i):
            r, z = prof[i]
            if r < 1e-6:
                v = self.bm.verts.new((cx, cy, z))
                return [v] * segs
            out = []
            for k in range(segs):
                m = 1.0 + (flute[1] * math.cos(flute[0] * TAU * k / segs) if flute else 0.0)
                out.append(self.bm.verts.new((cx + r * m * cs[k][0], cy + r * m * cs[k][1], z)))
            return out

        lo = ring(0)
        for i in range(n - 1):
            hi = ring(i + 1)
            for k in range(segs):
                k1 = (k + 1) % segs
                vs = [lo[k], lo[k1], hi[k1], hi[k]]
                uniq = [v for j, v in enumerate(vs) if v is not vs[(j + 1) % 4]]
                if len(uniq) < 3:
                    continue
                am = a0 + TAU * (k + 0.5) / segs
                hint = (norms[i][0] * math.cos(am), norms[i][0] * math.sin(am), norms[i][1])
                u0, u1 = k / segs * TAU * rref / self.uv_m, (k + 1) / segs * TAU * rref / self.uv_m
                v0, v1 = cum[i] / self.uv_m, cum[i + 1] / self.uv_m
                uvm = {vs[0]: (u0, v0), vs[1]: (u1, v0), vs[2]: (u1, v1), vs[3]: (u0, v1)}
                f = self._new(uniq, mat, hint, smooth, None)
                if f is not None:
                    self.uv[f] = {v: uvm[v] for v in uniq}
            if i + 1 < n - 1:
                gentle = norms[i][0] * norms[i + 1][0] + norms[i][1] * norms[i + 1][1] > 0.85
                lo = hi if gentle else ring(i + 1)

    def tube(self, pts, radii, sides, mat, uv_len=None):
        """Round tube along a polyline; radii is a number or one radius per point. Smooth shaded, open ends."""
        rr = radii if isinstance(radii, (list, tuple)) else [radii] * len(pts)
        rings, cum = [], [0.0]
        for i, p in enumerate(pts):
            a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
            t = (b - a).normalized()
            ref = Vector((0.0, 0.0, 1.0)) if abs(t.z) < 0.95 else Vector((0.0, 1.0, 0.0))
            s = t.cross(ref).normalized()
            nn = s.cross(t)
            rings.append([p + (s * math.cos(TAU * k / sides) + nn * math.sin(TAU * k / sides)) * rr[i]
                          for k in range(sides)])
            if i:
                cum.append(cum[-1] + (p - pts[i - 1]).length)
        vr = [[self.bm.verts.new(tuple(q)) for q in ring] for ring in rings]
        um = uv_len or self.uv_m
        for i in range(len(pts) - 1):
            for k in range(sides):
                k1 = (k + 1) % sides
                vs = [vr[i][k], vr[i][k1], vr[i + 1][k1], vr[i + 1][k]]
                mid = (rings[i][k] + rings[i][k1] + rings[i + 1][k] + rings[i + 1][k1]) * 0.25
                f = self._new(vs, mat, mid - pts[i], True, None)
                if f is not None:
                    u0, u1 = cum[i] / um, cum[i + 1] / um
                    self.uv[f] = {vs[0]: (u0, k / sides), vs[1]: (u0, (k + 1) / sides),
                                  vs[2]: (u1, (k + 1) / sides), vs[3]: (u1, k / sides)}

    def loft(self, rings, mat, smooth=False, cap_top=False, cap_bottom=False):
        """Skin between rings (lists of points, same count), consecutive rings along the loft direction. Rings are
        reordered to run counter-clockwise seen from the direction of travel, which makes the skin face outward."""
        direction = rings[-1][0] - rings[0][0]
        centre = sum(rings[0], Vector((0.0, 0.0, 0.0))) / len(rings[0])
        direction = sum(rings[-1], Vector((0.0, 0.0, 0.0))) / len(rings[-1]) - centre
        area = Vector((0.0, 0.0, 0.0))
        r0 = rings[0]
        for i in range(len(r0)):
            area += (r0[i] - centre).cross(r0[(i + 1) % len(r0)] - centre)
        rings = [list(r) if area.dot(direction) >= 0.0 else list(reversed(r)) for r in rings]
        n = len(rings[0])
        for i in range(len(rings) - 1):
            a, b = rings[i], rings[i + 1]
            for k in range(n):
                k1 = (k + 1) % n
                self.poly([a[k], a[k1], b[k1], b[k]], mat, None, smooth)
        for ring, sgn in ((rings[-1], 1.0), (rings[0], -1.0)):
            if (sgn > 0 and cap_top) or (sgn < 0 and cap_bottom):
                self.cap(ring, mat, direction * sgn)

    def cap(self, ring, mat, hint):
        tri = tessellate_polygon([list(ring)])
        for t in tri:
            self.poly([ring[t[0]], ring[t[1]], ring[t[2]]], mat, hint)

    def facade(self, fr, u0, u1, v0, v1, wins, mat, gmat):
        """A wall rectangle (u0..u1, v0..v1) in frame fr with set-in arched windows. wins = list of
        (cu, bv, w, h, prof); prof = [(grow, off, face), ...] runs from the glass outward to the wall, face says which way
        the strip looks ('c' toward the opening, 'o' away from it, 'n' out of the wall). prof[0] off is the glass depth;
        the wall hole is the last grow. Detail 2 skips the holes and lays flat glass on the wall."""
        steps = (8, 4, 3)[self.detail]
        n3 = fr.n3
        if self.detail >= 2:
            self.poly([fr.at(u0, v0, 0), fr.at(u1, v0, 0), fr.at(u1, v1, 0), fr.at(u0, v1, 0)], mat, n3)
            for cu, bv, w, h, prof in wins:
                lp = arch_loop(w, h, steps)
                self.poly([fr.at(cu + u, bv + v, 0.05) for u, v in lp], gmat, n3)
            return
        outer = [Vector((u0, v0, 0)), Vector((u1, v0, 0)), Vector((u1, v1, 0)), Vector((u0, v1, 0))]
        holes = []
        for cu, bv, w, h, prof in wins:
            g = prof[-1][0]
            holes.append([Vector((cu + u, bv + v, 0)) for u, v in arch_loop(w, h, steps, g, g)])
        flat = outer + [p for hl in holes for p in hl]
        for t in tessellate_polygon([outer] + holes):
            self.poly([fr.at(flat[i].x, flat[i].y, 0) for i in t], mat, n3)
        for cu, bv, w, h, prof in wins:
            cen = fr.at(cu, bv + h * 0.5, 0)
            for i in range(len(prof) - 1):
                g0, o0, _ = prof[i]
                g1, o1, face = prof[i + 1]
                l0 = arch_loop(w, h, steps, g0, g0)
                l1 = arch_loop(w, h, steps, g1, g1)
                m = len(l0)
                for j in range(m):
                    j1 = (j + 1) % m
                    q = [fr.at(cu + l0[j][0], bv + l0[j][1], o0), fr.at(cu + l0[j1][0], bv + l0[j1][1], o0),
                         fr.at(cu + l1[j1][0], bv + l1[j1][1], o1), fr.at(cu + l1[j][0], bv + l1[j][1], o1)]
                    mid = (q[0] + q[1] + q[2] + q[3]) * 0.25
                    toward = Vector((cen.x, cen.y, cen.z)) - mid
                    toward = toward - n3 * toward.dot(n3)
                    hint = n3 if face == "n" else (toward if face == "c" else -toward)
                    self.poly(q, mat, hint)
            g0, o0, _ = prof[0]
            self.poly([fr.at(cu + u, bv + v, o0) for u, v in arch_loop(w, h, steps, g0, g0)], gmat, n3)

    def finish(self, name):
        """Planar UVs for the faces that have none, then a mesh. Returns (mesh, triangle count)."""
        bm = self.bm
        bm.normal_update()
        layer = bm.loops.layers.uv.new("UVMap")
        s = self.uv_m
        for f in bm.faces:
            m = self.uv.get(f)
            nrm = f.normal
            ax, ay, az = abs(nrm.x), abs(nrm.y), abs(nrm.z)
            for lp in f.loops:
                if m is not None and lp.vert in m:
                    lp[layer].uv = m[lp.vert]
                    continue
                p = lp.vert.co
                if az >= ax and az >= ay:
                    lp[layer].uv = (p.x / s, p.y / s)
                elif ax >= ay:
                    lp[layer].uv = (p.y / s, p.z / s)
                else:
                    lp[layer].uv = (p.x / s, p.z / s)
        tris = sum(len(f.verts) - 2 for f in bm.faces)
        per = {}
        for f in bm.faces:
            per[f.material_index] = per.get(f.material_index, 0) + len(f.verts) - 2
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        return mesh, tris, per


def make_mat(name, col, rough=0.8, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    m.diffuse_color = col
    return m


def tint_corners(obj, mat_idx, fn):
    """Multiply the baked AO colour of faces in mat_idx by fn(position) -> (r, g, b). Gives the stone / steel a per-vertex
    variation (courses, weathering) on top of the ambient occlusion."""
    me = obj.data
    ca = me.color_attributes["Col"]
    buf = [0.0] * (len(me.loops) * 4)
    ca.data.foreach_get("color", buf)
    for p in me.polygons:
        if p.material_index not in mat_idx:
            continue
        for li in p.loop_indices:
            t = fn(me.vertices[me.loops[li].vertex_index].co)
            for c in range(3):
                buf[li * 4 + c] *= t[c]
    ca.data.foreach_set("color", buf)
    me.update()


def hash01(*ints):
    h = 2166136261
    for i in ints:
        h = ((h ^ (int(i) & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    return h / 4294967295.0


def run(prefix, make_part, mats, mat_names, ao_cells, budgets, tint, extra, uv_m, script_name):
    """Build the three LODs, bake AO, export GLBs, write the report. Returns the report dict."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bl = [make_mat(*m) for m in mats]
    os.makedirs(OUT_DIR, exist_ok=True)
    report = {"generator": "assets_src/world/kit_landmarks/" + script_name, "name": prefix,
              "frame": "origin ground centre, glTF Y up, metres", "budgets": dict(zip("012", budgets)),
              "materials": {m[0]: [round(c, 3) for c in m[1][:3]] for m in mats}, "lods": {}}
    ok = True
    for detail in (0, 1, 2):
        part = make_part(detail)
        mesh, tris, per = part.finish("%s_lod%d" % (prefix, detail))
        for m in bl:
            mesh.materials.append(m)
        obj = bpy.data.objects.new("%s_lod%d" % (prefix, detail), mesh)
        bpy.context.scene.collection.objects.link(obj)
        path = os.path.join(OUT_DIR, "%s_lod%d.glb" % (prefix, detail))
        stats = ao.bake_ao([obj], cell_m=ao_cells[detail])
        if tint:
            tint_corners(obj, tint[0], tint[1])
        ao.export_glb_ao(path, [obj])
        mesh.calc_loop_triangles()
        after = len(mesh.loop_triangles)
        if detail == 0:
            bb = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
            mn = Vector((min(b.x for b in bb), min(b.y for b in bb), min(b.z for b in bb)))
            mx = Vector((max(b.x for b in bb), max(b.y for b in bb), max(b.z for b in bb)))
            report["bounds_blender_xyz"] = {"min": [round(c, 2) for c in mn], "max": [round(c, 2) for c in mx]}
            report["size_godot_xyz_m"] = {"x": round(mx.x - mn.x, 2), "y_up": round(mx.z - mn.z, 2),
                                          "z": round(mx.y - mn.y, 2)}
        within = after <= budgets[detail]
        ok = ok and within
        report["lods"][str(detail)] = {
            "tris": tris, "tris_after_ao": after, "budget": budgets[detail], "within_budget": within,
            "ao": stats, "materials_used": sorted(mat_names[i] for i in per),
            "tris_per_material": {mat_names[i]: c for i, c in sorted(per.items())},
            "file": os.path.relpath(path, REPO).replace("\\", "/")}
        print("[%s] lod%d tris=%d after_ao=%d budget=%d %s" % (prefix, detail, tris, after, budgets[detail],
                                                               "OK" if within else "OVER BUDGET"))
        bpy.data.objects.remove(obj)
        bpy.data.meshes.remove(mesh)
    report.update(extra)
    with open(os.path.join(OUT_DIR, prefix + "_report.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)
    if not ok:
        print("[%s] WARNING: over budget" % prefix)
    return report
# ---- end shared helpers ----


STONE, DOME, GLASS, LAMP, IRON = range(5)
MAT_NAMES = ["M_Stone", "M_Dome", "M_Glass", "M_Lamp", "M_Iron"]
MATS = [("M_Stone", (0.86, 0.82, 0.74, 1.0), 0.85, 0.0), ("M_Dome", (0.40, 0.46, 0.47, 1.0), 0.5, 0.35),
        ("M_Glass", (0.10, 0.14, 0.20, 1.0), 0.15, 0.0), ("M_Lamp", (1.0, 0.85, 0.55, 1.0), 0.3, 0.0),
        ("M_Iron", (0.10, 0.10, 0.11, 1.0), 0.6, 0.4)]

H = 12.0                 # hall half width
PLINTH = 1.0             # plinth top
WALL_V = 13.4            # wall height above the plinth (cornice starts at z 14.4)
CORNICE_Z = PLINTH + WALL_V
DRUM_R = 7.4
DOME_R = 7.7
MIN_X, MIN_Y = 16.5, 9.0
BAYS = (-7.2, -3.6, 0.0, 3.6, 7.2)       # window bay centres along each hall wall (5 bays: a quicker rhythm than 3; the
                                         # corner turrets cover the wall past x 9)
PILASTERS = (-5.4, -1.8, 1.8, 5.4)       # narrow pilaster strips between the bays (the front skips the two beside the portal)


def prof(depth, detail):
    """Window surround profiles, from the glass outward."""
    if detail == 0:
        return [(0.0, -depth, "-"), (0.0, 0.28, "c"), (0.16, 0.28, "n"), (0.16, 0.14, "o"), (0.38, 0.14, "n"),
                (0.38, 0.0, "o")]
    return [(0.0, -depth, "-"), (0.0, 0.2, "c"), (0.3, 0.2, "n"), (0.3, 0.0, "o")]


def baluster_ring(p, cx, cy, r, z0, z1, n, mat=STONE, w=0.16):
    for k in range(n):
        a = TAU * k / n
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        p.box(x - w, x + w, y - w, y + w, z0, z1, mat, bottom=False)


def build_plinth(p):
    p.box(-14.6, 14.6, -14.6, 14.6, 0.0, 0.5, STONE, bottom=False)
    p.box(-13.6, 13.6, -13.6, 13.6, 0.5, PLINTH, STONE, bottom=False)
    # front steps to the portal
    for i in range(3):
        p.box(-4.0 - (2 - i) * 0.4, 4.0 + (2 - i) * 0.4, -15.8 + i * 0.4, -14.6, 0.0, 0.17 * (i + 1), STONE, bottom=False)


def hall_wall(p, ang_idx):
    d = p.detail
    fr = [Frame(0, -H, 1, 0, 0, -1, PLINTH), Frame(H, 0, 0, 1, 1, 0, PLINTH),
          Frame(0, H, -1, 0, 0, 1, PLINTH), Frame(-H, 0, 0, -1, -1, 0, PLINTH)][ang_idx]
    front = ang_idx == 0
    wins = []
    for cu in BAYS:
        if front and cu == 0.0:
            wins.append((cu, 6.9, 2.2, 3.6, prof(0.7, d)))                  # tall upper arch over the portal
            wins.append((cu, 0.15, 2.6, 3.8, prof(0.9, d)))                 # portal, glazed
        else:
            wins.append((cu, 6.9, 1.9, 3.6, prof(0.7, d)))                  # tall upper arches
            wins.append((cu, 1.8, 1.6, 2.4, prof(0.55, d)))                 # lower arched windows
    p.facade(fr, -H, H, 0.0, WALL_V, wins, STONE, GLASS)
    if d == 2:
        return
    # base course, stringcourse, pilaster strips with capitals, dentils
    p.lbox(fr, -H, H, 0.0, 0.9, 0.0, 0.22, STONE)
    p.lbox(fr, -H, H, 5.75, 6.15, 0.0, 0.24, STONE)
    for cu in PILASTERS:
        if front and abs(cu) < 2.0:
            continue
        p.lbox(fr, cu - 0.32, cu + 0.32, 0.9, 11.9, 0.0, 0.34, STONE)
        p.lbox(fr, cu - 0.45, cu + 0.45, 11.9, 12.6, 0.0, 0.48, STONE)
        p.lbox(fr, cu - 0.45, cu + 0.45, 0.6, 0.9, 0.0, 0.48, STONE)
    if d == 0:
        u = -H + 0.5
        while u < H - 0.3:
            p.lbox(fr, u, u + 0.45, 12.7, 13.4, 0.0, 0.42, STONE)
            u += 0.95
    else:
        p.lbox(fr, -H, H, 12.7, 13.4, 0.0, 0.36, STONE)


def build_hall(p):
    build_plinth(p)
    for i in range(4):
        hall_wall(p, i)
    z = CORNICE_Z
    # the steps overhang: without undersides the sky showed through them from the street
    p.box(-H - 0.55, H + 0.55, -H - 0.55, H + 0.55, z, z + 0.4, STONE)
    p.box(-H - 0.85, H + 0.85, -H - 0.85, H + 0.85, z + 0.4, z + 0.8, STONE)
    p.box(-H - 1.15, H + 1.15, -H - 1.15, H + 1.15, z + 0.8, z + 1.2, STONE)
    top = z + 1.2
    # parapet: rail on balusters
    p.box(-H - 1.0, H + 1.0, -H - 1.0, H + 1.0, top, top + 0.15, STONE)
    if p.detail >= 2:
        return top + 1.15
    if p.detail == 0:
        step = 1.25
        n = int(2 * (H + 0.8) / step)
        for i in range(n + 1):
            c = -H - 0.8 + i * step
            for (x, y) in ((c, -H - 0.8), (c, H + 0.8), (-H - 0.8, c), (H + 0.8, c)):
                p.box(x - 0.14, x + 0.14, y - 0.14, y + 0.14, top + 0.15, top + 1.0, STONE, bottom=False)
    else:
        for (x0, x1, y0, y1) in ((-H - 1.0, H + 1.0, -H - 0.9, -H - 0.7), (-H - 1.0, H + 1.0, H + 0.7, H + 0.9),
                                 (-H - 0.9, -H - 0.7, -H - 1.0, H + 1.0), (H + 0.7, H + 0.9, -H - 1.0, H + 1.0)):
            p.box(x0, x1, y0, y1, top + 0.15, top + 1.0, STONE, bottom=False)
    p.box(-H - 1.0, H + 1.0, -H - 1.0, H + 1.0, top + 1.0, top + 1.15, STONE)
    return top + 1.15


def polygon_wall(p, cx, cy, n, circ_r, z0, height, wins_fn, mat=STONE, faces=None):
    """n-sided polygon wall with windows built by wins_fn(width) on every side (or only on faces)."""
    ap = circ_r * math.cos(math.pi / n)
    wid = 2 * circ_r * math.sin(math.pi / n)
    for k in range(n):
        ang = TAU * (k + 0.5) / n
        fr = Frame.polar(cx, cy, ang, ap, z0)
        wins = wins_fn(wid) if (faces is None or k in faces) else []
        p.facade(fr, -wid / 2, wid / 2, 0.0, height, wins, mat, GLASS)
    return ap


def build_drum_and_dome(p, z0):
    d = p.detail
    n = 16
    # attic ring and stepped base
    p.lathe([(8.9, z0), (8.9, z0 + 0.9), (8.5, z0 + 1.0), (8.5, z0 + 1.3)], n, STONE, smooth=False)
    p.lathe([(8.5, z0 + 1.3), (8.0, z0 + 1.3)], n, STONE, smooth=False)
    zd = z0 + 1.3
    dh = 5.2

    def wins(wid):
        return [(0.0, 1.3, 1.3, 2.0, prof(0.55, d))] if d < 2 else [(0.0, 1.3, 1.3, 2.0, None)]
    polygon_wall(p, 0, 0, n, DRUM_R, zd, dh, wins)
    zc = zd + dh
    # drum cornice and dome base
    p.lathe([(DRUM_R + 0.1, zc), (DRUM_R + 0.45, zc + 0.01), (DRUM_R + 0.45, zc + 0.45), (DRUM_R + 0.8, zc + 0.45),
             (DRUM_R + 0.8, zc + 0.9), (DOME_R + 0.2, zc + 0.9)], n, STONE, smooth=False)
    zb = zc + 0.9
    segs = (40, 24, 12)[d]
    rings = (14, 8, 5)[d]
    dome = []
    for i in range(rings + 1):
        a = (math.pi / 2) * i / rings
        dome.append((DOME_R * math.cos(a), zb + DOME_R * math.sin(a) * 1.0))
    dome[0] = (DOME_R, zb)
    dome[-1] = (0.0, dome[-1][1])
    # tiny rim at the springing
    p.lathe([(DOME_R + 0.15, zb), (DOME_R + 0.15, zb + 0.35), (DOME_R, zb + 0.4)], segs, STONE)
    p.lathe(dome, segs, DOME)
    apex = zb + DOME_R
    if d < 2:  # raised ribs: a top strip and two side walls down to the lead, so they catch the light from the road
        for k in range(16):
            a = TAU * k / 16
            for i in range(0, rings):
                if i == rings - 1 and d == 1:
                    continue
                q, b = [], []
                for aa in ((math.pi / 2) * i / rings, (math.pi / 2) * (i + 1) / rings):
                    lift = 1.035 - 0.02 * (aa / (math.pi / 2))
                    rad, zz = DOME_R * lift * math.cos(aa), zb + DOME_R * lift * math.sin(aa)
                    q.append([(rad * math.cos(a + da), rad * math.sin(a + da), zz) for da in (-0.035, 0.035)])
                    rad0, z0b = DOME_R * 0.995 * math.cos(aa), zb + DOME_R * 0.995 * math.sin(aa)
                    b.append([(rad0 * math.cos(a + da), rad0 * math.sin(a + da), z0b) for da in (-0.035, 0.035)])
                n_out = (math.cos(a), math.sin(a), 0.4)
                p.poly([q[0][0], q[0][1], q[1][1], q[1][0]], STONE, n_out)
                for e in (0, 1):  # side walls
                    sgn = -1 if e == 0 else 1
                    side_n = (-math.sin(a) * sgn, math.cos(a) * sgn, 0.0)
                    p.poly([b[0][e], q[0][e], q[1][e], b[1][e]], STONE, side_n)
    # lantern, cap, spire
    p.lathe([(1.35, apex - 0.4), (1.35, apex + 0.3), (1.1, apex + 0.3), (1.1, apex + 1.7)], 16, STONE, smooth=False)
    p.lathe([(1.0, apex + 0.3), (1.0, apex + 1.7)], 16, GLASS, smooth=False)
    p.lathe([(1.45, apex + 1.7), (1.45, apex + 1.9), (1.2, apex + 2.0), (0.7, apex + 2.9), (0.0, apex + 3.4)], 16, DOME)
    p.lathe([(0.12, apex + 3.3), (0.12, apex + 5.2)], 6, IRON)
    p.lathe([(0.0, apex + 4.2), (0.3, apex + 4.35), (0.0, apex + 4.8)], 8, LAMP)
    return apex


def build_turrets(p, ztop):
    d = p.detail
    zt = PLINTH
    th = ztop - zt + 1.6
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * (H - 0.9), sy * (H - 0.9)
            ang0 = math.atan2(sy, sx)
            n = 8
            ap = 2.3 * math.cos(math.pi / n)
            wid = 2 * 2.3 * math.sin(math.pi / n)
            for k in range(n):
                ang = TAU * (k + 0.5) / n
                if math.cos(ang - ang0) < 0.3:
                    continue
                fr = Frame.polar(cx, cy, ang, ap, zt)
                if d == 0:
                    wins = [(0.0, 2.6, 0.8, 1.6, prof(0.3, 0)), (0.0, 7.0, 0.8, 2.2, prof(0.3, 0)),
                            (0.0, 11.4, 0.8, 1.4, prof(0.3, 0))]
                elif d == 1:
                    wins = [(0.0, 7.0, 0.8, 2.2, prof(0.3, 1))]
                else:
                    wins = [(0.0, 7.0, 0.8, 2.2, None)]
                p.facade(fr, -wid / 2, wid / 2, 0.0, th, wins, STONE, GLASS)
            zc = zt + th
            p.lathe([(2.35, zc), (2.9, zc + 0.01), (2.9, zc + 0.5), (3.15, zc + 0.5), (3.15, zc + 0.9), (2.6, zc + 0.9)],
                    8, STONE, cx, cy, smooth=False)
            zb = zc + 0.9
            rings = (7, 4, 3)[d]
            dome = [(2.5 * math.cos((math.pi / 2) * i / rings), zb + 2.7 * math.sin((math.pi / 2) * i / rings))
                    for i in range(rings + 1)]
            dome[-1] = (0.0, dome[-1][1])
            p.lathe(dome, (16, 12, 8)[d], DOME, cx, cy)
            p.lathe([(0.09, zb + 2.6), (0.09, zb + 4.1)], 5, IRON, cx, cy)
            p.lathe([(0.0, zb + 3.3), (0.22, zb + 3.45), (0.0, zb + 3.7)], 6, LAMP, cx, cy)


def build_minaret(p, mx, my):
    d = p.detail
    segs = (36, 20, 10)[d]
    fl = (12, 0.05) if d == 0 else None
    # pedestal: square, door niche, cornice, octagon
    ped = 2.6
    for k, (nx, ny) in enumerate(((0, -1), (1, 0), (0, 1), (-1, 0))):
        fr = Frame(mx + nx * ped, my + ny * ped, -ny, nx, nx, ny, 0.0)
        wins = [(0.0, 1.0, 1.2, 2.6, prof(0.4, d))] if d < 2 else [(0.0, 1.0, 1.2, 2.6, None)]
        p.facade(fr, -ped, ped, 0.0, 6.4, wins if k in (0, 1, 3) else [], STONE, GLASS)
        if d < 2:
            p.lbox(fr, -ped, ped, 0.0, 0.7, 0.0, 0.2, STONE)
            p.lbox(fr, -ped - 0.3, ped + 0.3, 6.4, 7.0, -0.3, 0.45, STONE)
    if d == 2:
        p.box(mx - 3.1, mx + 3.1, my - 3.1, my + 3.1, 6.4, 7.0, STONE, bottom=False)
    p.lathe([(2.3, 7.0), (2.3, 9.3), (1.8, 9.3)], 8, STONE, mx, my, a0=TAU / 16, smooth=False)
    R1, R2 = 1.6, 1.2
    z1, z2 = 30.0, 42.0
    shaft = [(R1 + 0.25, 9.3), (R1 + 0.25, 9.7), (R1, 9.8), (R1, 14.0), (R1 + 0.14, 14.1), (R1 + 0.14, 14.5), (R1, 14.6),
             (R1, 21.0), (R1 + 0.14, 21.1), (R1 + 0.14, 21.5), (R1, 21.6), (R1, z1)]
    if d >= 1:
        shaft = [(R1 + 0.25, 9.3), (R1, 9.8), (R1, z1)]
    p.lathe(shaft, segs, STONE, mx, my, flute=fl)
    if d < 2:  # lit rings under the balconies
        p.lathe([(R1 + 0.06, z1 - 1.6), (R1 + 0.06, z1 - 1.3)], segs, LAMP, mx, my)

    def balcony(zb, r_shaft, r_out):
        p.lathe([(r_shaft, zb), (r_shaft + 0.45, zb + 0.3), (r_shaft + 0.45, zb + 0.55), (r_out - 0.3, zb + 0.9),
                 (r_out - 0.3, zb + 1.2), (r_out, zb + 1.2), (r_out, zb + 1.5), (r_out - 0.15, zb + 1.5)], segs, STONE, mx, my)
        top = zb + 1.5
        if d == 0:
            baluster_ring(p, mx, my, r_out - 0.12, top, top + 1.0, 28, STONE, 0.07)
            p.lathe([(r_out + 0.05, top + 1.0), (r_out + 0.05, top + 1.18), (r_out - 0.3, top + 1.18)], 28, STONE, mx, my,
                    smooth=False)
        elif d == 1:  # open railing: 16 posts and a top rail (the sky shows through, the solid band read as a drum)
            baluster_ring(p, mx, my, r_out - 0.12, top, top + 1.0, 16, STONE, 0.09)
            p.lathe([(r_out + 0.05, top + 1.0), (r_out + 0.05, top + 1.18), (r_out - 0.3, top + 1.18)], segs, STONE, mx, my,
                    smooth=False)
        else:
            p.lathe([(r_out - 0.1, top), (r_out - 0.1, top + 1.0), (r_out - 0.3, top + 1.0)], segs, STONE, mx, my)
        return top

    t1 = balcony(z1, R1, 2.75)
    p.lathe([(R2 + 0.2, t1 - 1.0), (R2, t1 - 0.8), (R2, z2)], segs, STONE, mx, my, flute=fl)
    if d < 2:
        p.lathe([(R2 + 0.06, z2 - 1.4), (R2 + 0.06, z2 - 1.15)], segs, LAMP, mx, my)
    t2 = balcony(z2, R2, 2.1)
    # upper shaft and conical lead cap
    p.lathe([(R2, t2 - 1.0), (R2, t2 + 1.9), (R2 + 0.3, t2 + 1.9)], segs, STONE, mx, my, flute=fl)
    zc = t2 + 1.9
    cap = [(R2 + 0.4, zc), (R2 + 0.3, zc + 0.5), (R2 - 0.2, zc + 2.2), (0.55, zc + 3.5), (0.3, zc + 4.2), (0.0, zc + 4.9)]
    p.lathe(cap, segs, DOME, mx, my)
    top = zc + 4.9
    p.lathe([(0.1, top - 0.2), (0.1, top + 1.3)], 5, IRON, mx, my)
    p.lathe([(0.0, top + 0.3), (0.28, top + 0.45), (0.0, top + 0.8)], 8, LAMP, mx, my)
    return top + 1.3


def make_part(detail):
    p = Part(detail, 3.0)
    ztop = build_hall(p)
    build_turrets(p, CORNICE_Z + 1.2)
    build_drum_and_dome(p, ztop)
    build_minaret(p, -MIN_X, MIN_Y)
    build_minaret(p, MIN_X, MIN_Y)
    return p


def stone_tint(co):
    """Limestone variation: a block-by-block hash, a faint alternation of courses, darker weathered stone toward the
    plinth and a warm cast, from the vertex position."""
    c = hash01(int(math.floor(co.x / 1.8)), int(math.floor(co.y / 1.8)), int(math.floor(co.z / 0.9)))
    course = 0.04 if int(math.floor(co.z / 0.9)) % 2 else 0.0
    weather = 0.84 + 0.16 * min(1.0, max(0.0, co.z / 9.0))
    t = (0.82 + 0.18 * c - course) * weather
    return (t * 1.0, t * 0.96, t * 0.89)


def main():
    run("landmark_mosque_v2", make_part, MATS, MAT_NAMES, {0: 8.0, 1: None, 2: None}, (40000, 15000, 4000),
        ([STONE], stone_tint), {
            "design": "Ortakoy-style waterfront mosque, original: 24 m hall, 16-sided drum, hemispherical dome, 4 corner "
                      "turrets, 2 minarets with 2 balconies",
            "heights_m": {"drum_cornice": 22.8, "dome_apex": 30.5, "finial_tip": 36.0, "minaret_tip": 50.6},
            "night": "M_Glass = every window and portal pane, lantern glass; M_Lamp = minaret rings, finial balls",
            "notes": "window reveals 0.3-0.9 m deep; front (portal) faces Godot +Z"}, 3.0, "build_mosque_v2.py")


if __name__ == "__main__":
    main()
