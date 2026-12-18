"""Far Bosphorus bridge tower, original design (Blender 5.3, procedural, deterministic): one H-frame tower at the
dimensions of the far bridge in game/world/landmarks/far_scenery.gd, which merges two copies into
its tower mesh.

Run:  "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --factory-startup --python build_bridge_tower_far.py

A real H-frame: one tapering box leg under each cable plane, leaning in toward the top, each with a recessed vertical
channel on every face and a projecting collar every 24 m, so the legs read as built-up steel with shadow lines rather
than flat boxes. Three chamfered portal beams with a lower lip and haunches (under the deck, mid height, top), a saddle
housing with a hipped cap and a beacon mast on each leg, a concrete pier at the water.

Frame (Blender, Z up; glTF turns it into Godot Y up and Blender -Y into Godot +Z): origin at the tower axis on the sea
(Z = 0), bridge axis along X, legs at Y = +-15.6 at the foot and +-11 at the top (the cable planes are at +-10).
Numbers mirror far_scenery.gd: DECK_Y 75, TOWER_H 130 (leg -6 to 205).

Materials: M_Steel (far_scenery recolours it per height: floodlight level at night), M_Concrete pier.
"""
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

    def lathe(self, prof, segs, mat, cx=0.0, cy=0.0, a0=0.0, flute=None, smooth=True, uv_ref=None, skip=None):
        """Surface of revolution of prof = [(r, z), ...] listed bottom to top along the OUTSIDE (outward is on the right of
        the walking direction). flute = (count, amp) modulates the radius. Rings are shared between neighbouring profile
        segments only where the turn is gentle (<32 deg), so steps stay crisp and curves stay smooth. skip(k, z_mid) -> True
        leaves a face out (a window zone built separately)."""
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
                if skip is not None and skip(k, (prof[i][1] + prof[i + 1][1]) * 0.5):
                    continue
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


STEEL, CONCRETE = range(2)
MAT_NAMES = ["M_Steel", "M_Concrete"]
MATS = [("M_Steel", (0.58, 0.60, 0.63, 1.0), 0.5, 0.55), ("M_Concrete", (0.55, 0.54, 0.51, 1.0), 0.9, 0.0)]

DECK_Y = 75.0
TOWER_H = 130.0
LEG_Y0, LEG_Y1 = 15.6, 11.0   # leg centre from the tower axis at the foot and at the top: the legs lean in to the cables
HALF_X0, HALF_X1 = 3.4, 2.4   # leg half size along the bridge, foot and top
HALF_Y0, HALF_Y1 = 2.6, 2.0   # leg half size across the bridge
Z0, Z1 = -6.0, 205.0          # leg foot and top (far_scenery: DECK_Y + TOWER_H)
PORTAL_ZS = [(62.0, 3.0), (138.0, 2.8), (196.0, 3.6)]  # (centre height, half depth): under the deck, mid, top
COLLAR_STEP = 24.0
BUDGET = 4000


def _t(z):
    return (z - Z0) / (Z1 - Z0)


def leg_y(z):
    return LEG_Y0 + (LEG_Y1 - LEG_Y0) * _t(z)


def half_x(z):
    return HALF_X0 + (HALF_X1 - HALF_X0) * _t(z)


def half_y(z):
    return HALF_Y0 + (HALF_Y1 - HALF_Y0) * _t(z)


def leg_ring(sy, z):
    """Box section with a recessed channel in the middle of every face (20 points)."""
    a, b = half_x(z), half_y(z)
    na, nb, dep = 0.32 * a, 0.32 * b, 0.45
    pts = [(-a, -b), (-na, -b), (-na, -b + dep), (na, -b + dep), (na, -b),
           (a, -b), (a, -nb), (a - dep, -nb), (a - dep, nb), (a, nb),
           (a, b), (na, b), (na, b - dep), (-na, b - dep), (-na, b),
           (-a, b), (-a, nb), (-a + dep, nb), (-a + dep, -nb), (-a, -nb)]
    return [Vector((x, sy * leg_y(z) + y, z)) for x, y in pts]


def build(p):
    """H-frame: one leaning, tapering box leg under each cable plane, three portal beams between them, a saddle
    housing on each leg top, one concrete pier under both legs."""
    # leg rings stand clear of the collars and the saddle (a ring inside one bakes the whole panel dark)
    zs = [Z0, 0.0] + [COLLAR_STEP * k for k in range(1, int(Z1 // COLLAR_STEP) + 1)] + [Z1 - 2.5, Z1]
    for sy in (-1, 1):
        p.loft([leg_ring(sy, z) for z in zs], STEEL, cap_top=True)
        for z in [COLLAR_STEP * (k + 0.5) for k in range(int(Z1 // COLLAR_STEP))]:  # collars: a projecting band per panel
            a, b, cy = half_x(z) + 0.35, half_y(z) + 0.35, sy * leg_y(z)
            p.box(-a, a, cy - b, cy + b, z - 0.5, z + 0.5, STEEL)
        # saddle housing with a hipped cap and a beacon mast
        a, b, cy = HALF_X1 + 0.8, HALF_Y1 + 0.6, sy * LEG_Y1
        zt = Z1 + 3.4
        p.box(-a, a, cy - b, cy + b, Z1, zt, STEEL, bottom=False)
        p.poly([(-a, cy - b, zt), (a, cy - b, zt), (a - 1.4, cy, zt + 1.8), (-a + 1.4, cy, zt + 1.8)], STEEL, (0, -1, 1))
        p.poly([(a, cy + b, zt), (-a, cy + b, zt), (-a + 1.4, cy, zt + 1.8), (a - 1.4, cy, zt + 1.8)], STEEL, (0, 1, 1))
        p.poly([(a, cy - b, zt), (a, cy + b, zt), (a - 1.4, cy, zt + 1.8)], STEEL, (1, 0, 1))
        p.poly([(-a, cy + b, zt), (-a, cy - b, zt), (-a + 1.4, cy, zt + 1.8)], STEEL, (-1, 0, 1))
        p.box(-0.35, 0.35, cy - 0.35, cy + 0.35, zt + 1.0, zt + 7.0, STEEL, bottom=False)
    # portal beams: chamfered box between the legs, set back from the leg faces, a lower lip and two haunches under each
    for zc, hb in PORTAL_ZS:
        bx = half_x(zc) * 0.72
        ch = 0.7
        sec = [(-bx + ch, -hb), (bx - ch, -hb), (bx, -hb + ch), (bx, hb - ch), (bx - ch, hb), (-bx + ch, hb), (-bx, hb - ch),
               (-bx, -hb + ch)]
        yin = leg_y(zc) - half_y(zc)  # the legs' inner faces: the beam ends there, so its end rings take the contact shade
        p.loft([[Vector((x, y, zc + z)) for x, z in sec] for y in (-yin, -yin + 5.0, yin - 5.0, yin)], STEEL)
        p.box(-bx * 0.8, bx * 0.8, -yin, yin, zc - hb - 0.6, zc - hb, STEEL)
        for sy in (-1, 1):  # haunch: a wedge from the leg's inner face down under the beam
            y0, y1 = sy * yin, sy * (yin - 4.5)
            p.poly([(-bx * 0.8, y0, zc - hb - 0.6), (-bx * 0.8, y1, zc - hb - 0.6), (-bx * 0.8, y0, zc - hb - 5.0)], STEEL, (-1, 0, 0))
            p.poly([(bx * 0.8, y0, zc - hb - 0.6), (bx * 0.8, y1, zc - hb - 0.6), (bx * 0.8, y0, zc - hb - 5.0)], STEEL, (1, 0, 0))
            p.poly([(-bx * 0.8, y1, zc - hb - 0.6), (bx * 0.8, y1, zc - hb - 0.6), (bx * 0.8, y0, zc - hb - 5.0),
                    (-bx * 0.8, y0, zc - hb - 5.0)], STEEL, (0, -sy, -1))
    # pier at the water
    p.box(-HALF_X0 - 5.0, HALF_X0 + 5.0, -LEG_Y0 - 7.0, LEG_Y0 + 7.0, -3.0, 4.0, CONCRETE, bottom=False)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bl = [make_mat(*m) for m in MATS]
    p = Part(0, 4.0)
    build(p)
    mesh, tris, per = p.finish("bridge_tower_far")
    for m in bl:
        mesh.materials.append(m)
    obj = bpy.data.objects.new("bridge_tower_far", mesh)
    bpy.context.scene.collection.objects.link(obj)
    stats = ao.bake_ao([obj], cell_m=None, distance_m=8.0, floor=0.3)
    path = os.path.join(OUT_DIR, "bridge_tower_far.glb")
    ao.export_glb_ao(path, [obj])
    report = {"generator": "assets_src/world/kit_landmarks/build_bridge_tower_far.py", "name": "bridge_tower_far",
              "frame": "origin tower axis on the sea, glTF Y up, metres", "tris": tris, "budget": BUDGET,
              "within_budget": tris <= BUDGET, "ao": stats,
              "tris_per_material": {MAT_NAMES[i]: c for i, c in sorted(per.items())},
              "file": os.path.relpath(path, REPO).replace("\\", "/")}
    with open(os.path.join(OUT_DIR, "bridge_tower_far_report.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)
    print("[bridge_tower_far] tris=%d budget=%d %s" % (tris, BUDGET, "OK" if tris <= BUDGET else "OVER BUDGET"))


if __name__ == "__main__":
    main()
