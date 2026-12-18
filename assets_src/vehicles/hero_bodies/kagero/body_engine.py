"""STREET EMPIRE modular car platforms: SubD body engine (Blender 5.3).

The body is one closed Catmull-Clark surface lofted from a quad cage of station sections. Nothing is cut or grooved into
the paint shell (the old grid-shell engine of kestrel_gtr cut pockets and grooves into the body and measured
face-dihedral p99 20.9 deg, paint noise 21.3). Details (glass, lamps, grille, trim) are separate parts offset off the
surface; wheel arches are a boolean cut whose normals are transferred back from the uncut smooth surface.

Each cage vertex carries its (station, ring) parameter as a UV, so after subdivision every point knows where it sits on
the body: glass and lamp regions are picked in that parameter space, never by hand.

Conventions as kestrel_gtr: metres, Z up, front of the car at -Y, wheel centres at WHEELS (x, y, R).
Run: blender -b --factory-startup --python build_platform.py -- <platform.json> <out_dir>
"""
import math

import bmesh
import bpy
from mathutils import Vector



def smoothstep(e0, e1, x):
    t = min(max((x - e0) / (e1 - e0), 0.0), 1.0) if e1 != e0 else (1.0 if x >= e1 else 0.0)
    return t * t * (3.0 - 2.0 * t)


def pchip(keys):
    """Monotone cubic through (x, y) keys; flat outside. Smooth, no overshoot (a body line never ripples)."""
    xs = [k[0] for k in keys]
    ys = [k[1] for k in keys]
    n = len(xs)
    if n == 1:
        return lambda x: ys[0]
    h = [xs[i + 1] - xs[i] for i in range(n - 1)]
    d = [(ys[i + 1] - ys[i]) / h[i] for i in range(n - 1)]
    m = [0.0] * n
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, n - 1):
        if d[i - 1] * d[i] <= 0:
            m[i] = 0.0
        else:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def f(x):
        if x <= xs[0]:
            return ys[0]
        if x >= xs[-1]:
            return ys[-1]
        i = max(j for j in range(n - 1) if xs[j] <= x)
        t = (x - xs[i]) / h[i]
        t2, t3 = t * t, t * t * t
        return (ys[i] * (2 * t3 - 3 * t2 + 1) + h[i] * m[i] * (t3 - 2 * t2 + t) +
                ys[i + 1] * (-2 * t3 + 3 * t2) + h[i] * m[i + 1] * (t3 - t2))
    return f


class Platform:
    """Kagero body sections: curves of s = 0 (nose) .. 1 (tail). Half section = 12 points, bottom centre to roof centre:
    0 floor centre, 1 floor edge, 2 rocker corner, 3 sill top, 4 max flank, 5 upper flank, 6 under-crease, 7 shoulder
    crease (hard: the three loops 6, 7, 8 sit 4 cm apart), 8..11 deck/hood or cabin top (glass base, rail, roof)."""
    HALF = 12

    def __init__(self, p):
        self.p = p
        self.L = p["length"]
        self.f = {k: pchip(v) for k, v in p["curves"].items()}
        self.cab = p["cabin"]
        self.rake = p.get("rake", 0.0)
        self.y0 = p.get("y0", 0.0)  # shift of the whole body along Y (the axles stay at the wheel positions)

    def tail_dy(self, s, x, z=0.0):
        """Forward shift of a tail point: the centre of the tail face is set in, the outer corners (haunches) stay, so
        the haunches stand out past the face. tail_recess = [depth, y where it starts (m from the nose), inner share]."""
        r = self.p.get("tail_recess")
        if not r:
            return 0.0
        depth, y0, k = r
        ramp = smoothstep(y0 / self.L, 1.0, s)
        w = self.f["w"](s)
        lean = self.p.get("tail_lean", 0.0) * min(max((z - 0.33) / 0.55, 0.0), 1.0)  # the upper face leans forward
        return -depth * ramp * (1.0 - smoothstep(k * w, 0.97 * w, abs(x))) - lean * ramp

    def cabin(self, s):
        a, b, c, d = self.cab
        return smoothstep(a, b, s) * (1.0 - smoothstep(c, d, s))

    def half(self, s):
        f = self.f
        w, wl, zb, zm = f["w"](s), f["w_low"](s), f["zb"](s), f["z_mid"](s)
        zbe, tuck, crown = f["z_belt"](s), f["tuck"](s), f["crown"](s)
        k = self.cabin(s)
        wsh = w - tuck
        wg, wr = f["w_gl"](s), f["w_roof"](s)
        deck3 = zbe + crown
        zr = deck3 + (f["z_top"](s) - deck3) / max(k, 0.25)  # z_top is the roof height wanted where the cabin is up
        sk = self.p.get("sill_k", 0.55)  # height of the sill top between the floor and the max-flank line
        lo = [(0.0, zb), (wl * 0.72, zb), (wl, zb + 0.035), (w - 0.010 - f["cove"](s), zb + (zm - zb) * sk), (w, zm),
              (w - tuck * 0.40, zm + (zbe - zm) * 0.58), (wsh + 0.012, zbe - 0.040), (wsh, zbe)]
        deck = [(wsh - 0.045, zbe + 0.014), (0.66 * wsh, zbe + crown * 0.55), (0.33 * wsh, zbe + crown * 0.90),
                (0.0, zbe + crown)]
        cab = [(wg, zbe + 0.045), (wr, zr - 0.040), (wr * 0.62, zr - 0.010), (0.0, zr)]
        top = [(deck[i][0] + (cab[i][0] - deck[i][0]) * k, deck[i][1] + (cab[i][1] - deck[i][1]) * k) for i in range(4)]
        return lo + top

    def ring(self, s):
        h = self.half(s)
        left = [(-x, z) for (x, z) in reversed(h[1:-1])]
        return h + left

    def shear(self, s, z, zbe):
        """Rear shift of a cabin point (A-pillar rake): the ring leans back above the belt, only ahead of the roof."""
        return self.rake * max(0.0, z - zbe) * (1.0 - smoothstep(self.cab[1], self.cab[2], s))


def build_cage(P):
    """Quad cage: rings at the platform stations plus pole-like end caps. UV = (s, ring param)."""
    stations = P.p["stations"]
    n_ring = 2 * Platform.HALF - 2
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("param")
    rings = []
    for s in stations:
        y = -P.L * 0.5 + P.y0 + s * P.L
        zbe = P.f["z_belt"](s)
        rings.append([bm.verts.new((x, y + (P.shear(s, z, zbe) if i >= 8 else 0.0), z)) for i, (x, z) in enumerate(P.ring(s)[:Platform.HALF])]
                     + [bm.verts.new((x, y + (P.shear(s, z, zbe) if (n_ring - j) >= 8 else 0.0), z)) for j, (x, z) in enumerate(P.ring(s)[Platform.HALF:], start=Platform.HALF)])
    for s_, ring_ in zip(stations, rings):  # the tail face sits back between the haunches (plan-view recess)
        for v_ in ring_:
            v_.co.y += P.tail_dy(s_, v_.co.x, v_.co.z)
    # end closure, capsule style: three rings beyond each end narrow in x (z eases toward the centroid) and step forward
    # less each time, so the end turns over several rings and the closing face is about 0.2 m wide. Two cap designs
    # (100 mm inset + n-gon, domed quad grid) left the p99 noise faces on the end centres (11.8 deg).
    # end closure, rounded-box style: the end section is offset inward in its own plane along a quarter circle of
    # radius END_R (3 rings), and the last ring closes with a flat face. A flat face has no normal spread, so the end
    # carries no noise; the capsule closure (8 variants, rings shrinking to a 0.25 m pole) stayed at 12-13 deg p99.
    END_R = P.p.get("end_radius", 0.04)
    END = [math.radians(a) for a in (30.0, 60.0, 90.0)]

    def offset(ring, sign, th):
        n = len(ring)
        cx = sum(v.co.x for v in ring) / n
        cz = sum(v.co.z for v in ring) / n
        d, dy = END_R * (1.0 - math.cos(th)), END_R * math.sin(th) * sign
        out = []
        for i, v in enumerate(ring):
            pv, nv = ring[i - 1].co, ring[(i + 1) % n].co
            tx, tz = nv.x - pv.x, nv.z - pv.z
            nx, nz = tz, -tx
            ln = math.hypot(nx, nz) or 1.0
            nx, nz = nx / ln, nz / ln
            if nx * (cx - v.co.x) + nz * (cz - v.co.z) < 0.0:
                nx, nz = -nx, -nz
            out.append(bm.verts.new((v.co.x + nx * d, v.co.y + dy, v.co.z + nz * d)))
        return out
    front, back = rings[0], rings[-1]
    rings = [offset(front, -1.0, th) for th in reversed(END)] + rings + [offset(back, 1.0, th) for th in END]
    stations = [stations[0]] * len(END) + list(stations) + [stations[-1]] * len(END)
    # end faces: concentric shrunken rings (scale about the end ring's centre, a slight bulge outward) so the nose and tail
    # faces are made of small quads that can be cut and shaped, not of a few huge fan faces; the last ring gets the cap
    CAPS = P.p.get("cap_scales", [])
    bul = P.p.get("cap_bulge", [0.0, 0.0])

    def inner(ring, sign, bulge):
        n = len(ring)
        cx = sum(v.co.x for v in ring) / n
        cz = sum(v.co.z for v in ring) / n
        out = []
        for sc in CAPS:
            row = []
            for v in ring:
                nx, nz = cx + (v.co.x - cx) * sc, cz + (v.co.z - cz) * sc
                y = v.co.y + sign * bulge * (1.0 - sc * sc)
                if sign > 0:  # keep the plan recess / lean of the tail face continuous over the shrunken ring
                    y += P.tail_dy(1.0, nx, nz) - P.tail_dy(1.0, v.co.x, v.co.z)
                row.append(bm.verts.new((nx, y, nz)))
            out.append(row)
        return out
    fi, bi = inner(rings[0], -1.0, bul[0]), inner(rings[-1], 1.0, bul[1])
    rings = list(reversed(fi)) + rings + bi
    stations = [stations[0]] * len(CAPS) + stations + [stations[-1]] * len(CAPS)
    OFF = len(END) + len(CAPS)
    faces = []
    for a in range(len(rings) - 1):
        for i in range(n_ring):
            j = (i + 1) % n_ring
            f = bm.faces.new((rings[a][i], rings[a][j], rings[a + 1][j], rings[a + 1][i]))
            faces.append((f, a, i))
    for f, a, i in faces:
        sa, sb = stations[a], stations[a + 1]
        for lp in f.loops:
            v = lp.vert
            ai = a if v in rings[a] else a + 1
            ri = rings[ai].index(v)
            lp[uv].uv = (stations[ai], ri / n_ring if not (i == n_ring - 1 and ri == 0) else 1.0)
    # edge creases along the length (shoulder, rocker corner): a real hard edge, no soft fillet; the normals are split there
    crease = bm.edges.layers.float.new("crease_edge")
    for idx, wgt in P.p.get("crease", {}).items():
        for i in (int(idx), (n_ring - int(idx)) % n_ring):
            for a in range(len(CAPS), len(rings) - 1 - len(CAPS)):
                e = bm.edges.get((rings[a][i], rings[a + 1][i]))
                if e is not None:
                    e[crease] = float(wgt)
    # creases that exist only where the cabin is up (roof rail / A-pillar edge): weight scales with the cabin factor
    for idx, wgt in P.p.get("crease_cabin", {}).items():
        for i in (int(idx), (n_ring - int(idx)) % n_ring):
            for a in range(len(CAPS), len(rings) - 1 - len(CAPS)):
                e = bm.edges.get((rings[a][i], rings[a + 1][i]))
                if e is not None:
                    k = P.cabin(stations[a])
                    if k > 0.02:
                        e[crease] = float(wgt) * min(1.0, k * 1.5)
    # hoop creases: a hard line across the body (bumper top edge, hood leading edge, deck lip), top half only
    for idx, wgt in P.p.get("crease_hoops", []):
        a = int(idx) + OFF
        lo, hi = P.p.get("hoop_span", [6, 16])
        for i in range(lo, hi):
            e = bm.edges.get((rings[a][i], rings[a][(i + 1) % n_ring]))
            if e is not None:
                e[crease] = float(wgt)
    # cap: one flat n-gon on the last offset ring
    for ring, s in ((rings[0], stations[0]), (rings[-1], stations[-1])):
        f = bm.faces.new(ring)
        for lp in f.loops:
            lp[uv].uv = (s, 0.5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("body_cage")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("body", me)
    bpy.context.collection.objects.link(ob)
    return ob


def subdivide(ob, levels):
    m = ob.modifiers.new("subd", "SUBSURF")
    m.levels = levels
    m.render_levels = levels
    m.uv_smooth = "PRESERVE_CORNERS"
    m.use_creases = True
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
        bpy.ops.object.modifier_apply(modifier=m.name)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.dissolve_degenerate(bm, dist=0.002, edges=bm.edges)  # zero-area faces at the end closures gave zero normals
    bm.to_mesh(ob.data)
    bm.free()
    for p in ob.data.polygons:
        p.use_smooth = True


STEER_ROOM = 0.10  # the front wells reach this much further inboard: at full lock (32 deg) a tyre stands 4 cm past the opening


def arches_with_lip(ob, wheels, radius_pad, width, z_floor=0.27, steps=64):
    """Wheel openings without a boolean: delete the body faces inside each opening, then sweep a rolled lip over the
    ragged edge. The boolean left long sliver triangles along the cut whose corner normals made a third of the p99 noise
    faces; the lip is its own clean surface (12-point roll, about 7.5 deg a segment) and covers the face-grid steps.
    Returns (lip object with M_Paint later, liner object)."""
    from mathutils.bvhtree import BVHTree
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bvh = BVHTree.FromBMesh(bm)
    gone = []
    for f in bm.faces:
        c = f.calc_center_median()
        for (x, y, R) in wheels:
            zc, ra = R + 0.005, R + radius_pad
            if math.hypot(c.y - y, c.z - zc) < ra and abs(c.x - x) < width * 0.5 and c.x * x > 0:
                gone.append(f)
                break
    bmesh.ops.delete(bm, geom=gone, context="FACES")

    def surf(x_side, y, z):
        return bvh.ray_cast(Vector((3.0 * x_side, y, z)), Vector((-x_side, 0.0, 0.0)), 4.0)[:2]

    def surf_x(x_side, y, z):
        loc, _n = surf(x_side, y, z)
        return loc.x if loc is not None else None

    # The deleted faces leave a stair-step edge (faces are 6-9 cm at subd level 2) that reached past the lip. Snap
    # the side-skin boundary vertices onto a circle under the lip, keeping each on the original surface (x by ray).
    bm.normal_update()
    for v in bm.verts:
        if not v.is_boundary or abs(v.normal.x) < 0.5:
            continue
        for (x, y, R) in wheels:
            zc, ra = R + 0.005, R + radius_pad
            dy, dz = v.co.y - y, v.co.z - zc
            r = math.hypot(dy, dz)
            if v.co.x * x > 0 and r < ra + 0.10 and r > 1e-6:
                k = (ra + 0.012) / r
                ny, nz = y + dy * k, zc + dz * k
                xs = surf_x(1.0 if x > 0 else -1.0, ny, nz)
                if xs is not None:
                    v.co = Vector((xs, ny, nz))
                break
    bm.to_mesh(ob.data)
    bm.free()

    # roll profile: (radial offset from the opening radius, offset along x from the local surface, outward +)
    roll = [(0.040, 0.0015), (0.026, 0.0035), (0.014, 0.0045)]
    for k in range(24):  # quarter turn, radius 12 mm, centre at (r 0.002 - 0.012, x -0.008)
        a = (k + 1) / 24.0 * math.pi * 0.5
        roll.append((0.002 - 0.012 * math.sin(a), 0.0045 - 0.012 * (1.0 - math.cos(a))))
    roll.append((-0.010, -0.050))
    lip_bm, lin_bm = bmesh.new(), bmesh.new()
    for (x, y, R) in wheels:
        side = 1.0 if x > 0 else -1.0
        zc, ra = R + 0.005, R + radius_pad
        pa = math.asin(max(-1.0, min(1.0, (z_floor - zc) / ra)))
        rows, inner = [], []
        for i in range(steps + 1):
            phi = pa + (math.pi - 2.0 * pa) * i / steps
            ry, rz = math.cos(phi), math.sin(phi)
            row = []
            x_edge = surf_x(side, y + ry * ra, zc + rz * ra)
            # over the front wheel the fender's shoulder lies below the outer rows and their rays pass above it: the roll
            # narrows there to what the flank can carry (it stood up to 3 cm in the air as splinters of paint)
            reach = roll[0][0]
            while reach > 0.018:
                loc, n = surf(side, y + ry * (ra + reach), zc + rz * (ra + reach))
                if loc is not None and n.z < 0.85:
                    break
                reach -= 0.002
            for (dr, dx) in roll:
                if dr > roll[2][0]:
                    dr = roll[2][0] + (dr - roll[2][0]) * (reach - roll[2][0]) / (roll[0][0] - roll[2][0])
                r = ra + dr
                py, pz = y + ry * r, zc + rz * r
                xs = surf_x(side, py, pz) if dr > 0.0 else x_edge
                if xs is None:
                    xs = x_edge if x_edge is not None else x
                row.append(lip_bm.verts.new((xs + side * dx, py, pz)))
            if reach < roll[0][0]:  # the outer edge tucks in under the shoulder, so no crack opens along it
                top = bvh.ray_cast(Vector((row[0].co.x - side * 0.025, row[0].co.y, 3.0)), Vector((0.0, 0.0, -1.0)), 4.0)[0]
                row[0].co = top - Vector((0.0, 0.0, 0.003))
            rows.append(row)
            inner.append((row[-1].co.copy(), ry, rz))
        for i in range(steps):
            for k in range(len(roll) - 1):
                vs = [rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]]
                lip_bm.faces.new(vs if side > 0 else list(reversed(vs)))
        # liner (not paint): a closed well. From the lip's inner edge to the inboard end, both ends run on down the circle
        # to the body floor, and a flat wall closes the inboard side: the open tube showed the other wheel through the car.
        x_in = x - side * (width * 0.5 + (STEER_ROOM if y < 0.0 else 0.0))
        rl = ra + roll[-1][0]
        edge = list(inner)
        for e in (1.0, -1.0):  # rear end, front end
            floor = bvh.ray_cast(Vector((x_in, y + e * 0.30, -1.0)), Vector((0.0, 0.0, 1.0)), 2.0)[0]
            pb = math.asin((floor.z - zc) / rl)
            for k in range(5):  # no lip down here: the liner flares out to just behind the skin and covers its cut edge
                a = pa + (pb - pa) * k / 4.0
                py, pz = y + e * math.cos(a) * (ra + 0.03), zc + math.sin(a) * (ra + 0.03)
                skin = surf_x(side, py, pz)
                px = x_in if skin is None else skin - side * 0.004
                edge.insert(0 if e > 0.0 else len(edge), (Vector((px, py, pz)), e * math.cos(a), math.sin(a)))
        wall = [Vector((x_in, y + ry * rl, zc + rz * rl)) for (_p, ry, rz) in edge]
        lv = [(lin_bm.verts.new(p), lin_bm.verts.new(q)) for (p, _ry, _rz), q in zip(edge, wall)]
        for a, b in zip(lv, lv[1:]):
            vs = [a[0], b[0], b[1], a[1]]
            lin_bm.faces.new(vs if side > 0 else list(reversed(vs)))
        wall = [lin_bm.verts.new(q) for q in wall]
        lin_bm.faces.new(wall if side > 0 else list(reversed(wall)))
    out = []
    for name, b in (("arch_lip", lip_bm), ("arch_liner", lin_bm)):
        me = bpy.data.meshes.new(name)
        b.to_mesh(me)
        b.free()
        for p in me.polygons:
            p.use_smooth = True
        o = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(o)
        out.append(o)
    return out


def cut_arches(ob, wheels, radius_pad, width):
    """Boolean the wheel openings, then give the cut body the smooth normals of the uncut surface."""
    ref = ob.copy()
    ref.data = ob.data.copy()
    ref.name = "body_ref"
    bpy.context.collection.objects.link(ref)
    cutters = []
    for (x, y, R) in wheels:
        bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=R + radius_pad, depth=width,
                                            location=(x, y, R + 0.005), rotation=(0.0, math.pi / 2, 0.0))
        cutters.append(bpy.context.active_object)
    for c in cutters:
        m = ob.modifiers.new("arch", "BOOLEAN")
        m.operation = "DIFFERENCE"
        m.solver = "EXACT"
        m.object = c
        with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
            bpy.ops.object.modifier_apply(modifier=m.name)
    for c in cutters:
        bpy.data.objects.remove(c, do_unlink=True)
    # faces made by the cutter (arch liner) are split off later by their normal; the paint faces read the smooth normals
    dt = ob.modifiers.new("normals", "DATA_TRANSFER")
    dt.object = ref
    dt.use_loop_data = True
    dt.data_types_loops = {"CUSTOM_NORMAL"}
    dt.loop_mapping = "POLYINTERP_NEAREST"
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
        bpy.ops.object.modifier_apply(modifier=dt.name)
    return ref


def split_arch_liner(ob, wheels, radius_pad, width):
    """Moves the faces lying on the cutter cylinders into their own object (wheel-well liner, not paint)."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    liner = []
    for f in bm.faces:
        c = f.calc_center_median()
        for (x, y, R) in wheels:
            r = math.hypot(c.y - y, c.z - (R + 0.005))
            on_wall = abs(r - (R + radius_pad)) < 0.012 and abs(c.x - x) < width * 0.5 + 0.01
            on_disk = r < R + radius_pad + 0.005 and abs(abs(c.x - x) - width * 0.5) < 0.004 and abs(f.normal.x) > 0.95
            if on_wall or on_disk:
                liner.append(f)
                break
    me2 = bpy.data.meshes.new("arch_liner")
    bm2 = bmesh.new()
    vmap = {}
    for f in liner:
        vs = []
        for v in f.verts:
            if v not in vmap:
                vmap[v] = bm2.verts.new(v.co)
            vs.append(vmap[v])
        try:
            bm2.faces.new(vs)
        except ValueError:
            pass
    bmesh.ops.delete(bm, geom=liner, context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    bm2.to_mesh(me2)
    bm2.free()
    lo = bpy.data.objects.new("arch_liner", me2)
    bpy.context.collection.objects.link(lo)
    return lo, len(liner)
