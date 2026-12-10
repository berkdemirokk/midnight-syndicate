"""Firestorm Inferno (jojoclaim, CC BY 4.0) -> original Noctra mid-engine coupe.

The source is a quad SubD cage (Mirror Y, Bevel by weight, Subsurf, Auto Smooth node group), nose to -X,
modelled on the -Y half. Every redesign step edits the cage, so the final surfaces still come out of
Catmull-Clark and stay clean. Design language: docs/art/CAR_01_BRIEF.md (Noctra signature).

Run:
  blender -b --factory-startup --disable-autoexec <ConceptCarRender02.blend> -P redesign.py -- --out <file.blend>
"""
import os
import sys
import math
import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[ARGS.index("--out") + 1] if "--out" in ARGS else None

# ---------------------------------------------------------------- helpers

def ob(name):
    return bpy.data.objects[name]


def delete(names):
    for n in names:
        o = bpy.data.objects.get(n)
        if o:
            bpy.data.objects.remove(o, do_unlink=True)


MAT_COLS = {  # render preview colours only; the game maps these names to its own materials
    "fs_paint": ((0.30, 0.02, 0.03), 0.0, 0.25),
    "fs_trim_black": ((0.02, 0.02, 0.022), 0.0, 0.45),
    "fs_gasket": ((0.008, 0.008, 0.008), 0.0, 0.6),
    "fs_light_front": ((0.9, 0.92, 1.0), 0.0, 0.05),
    "fs_light_rear": ((0.8, 0.02, 0.02), 0.0, 0.1),
    "fs_chrome": ((0.8, 0.8, 0.82), 1.0, 0.08),
    "fs_carbon": ((0.03, 0.03, 0.035), 0.3, 0.35),
    "fs_interior": ((0.035, 0.035, 0.04), 0.0, 0.7),
}


def mat(name):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        col, metal, rough = MAT_COLS.get(name, ((0.5, 0.5, 0.5), 0.0, 0.5))
        m.diffuse_color = (*col, 1.0)
        m.metallic = metal
        m.roughness = rough
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        if b:
            b.inputs["Base Color"].default_value = (*col, 1.0)
            b.inputs["Metallic"].default_value = metal
            b.inputs["Roughness"].default_value = rough
            if name.startswith("fs_light"):
                b.inputs["Emission Color"].default_value = (*col, 1.0)
                b.inputs["Emission Strength"].default_value = 2.0
    return m


def set_mat(o, name):
    o.data.materials.clear()
    o.data.materials.append(mat(name))


def cage_bvh(objs):
    """BVH of the raw cages (world space, no modifiers) of the given objects."""
    verts, polys = [], []
    for o in objs:
        mw = o.matrix_world
        base = len(verts)
        verts += [mw @ v.co for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons]
    return BVHTree.FromPolygons(verts, polys)


def eval_bvh(objs):
    """BVH of the evaluated (modifier) meshes of the given objects, in world space."""
    dg = bpy.context.evaluated_depsgraph_get()
    verts, polys = [], []
    for o in objs:
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        mw = o.matrix_world
        base = len(verts)
        verts += [mw @ v.co for v in me.vertices]
        polys += [[base + i for i in p.vertices] for p in me.polygons]
        e.to_mesh_clear()
    return BVHTree.FromPolygons(verts, polys)


def border_loop(bm):
    """The (single) open border loop of a panel, as an ordered vertex list."""
    bnd = [e for e in bm.edges if e.is_boundary]
    start = bnd[0]
    loop, e, v = [], start, start.verts[0]
    seen = set()
    while True:
        seen.add(e.index)
        loop.append(v)
        v = e.other_vert(v)
        nxt = [x for x in v.link_edges if x.is_boundary and x.index not in seen]
        if not nxt:
            break
        e = nxt[0]
    return loop


def arc(loop, mw, p_from, p_to, keep):
    """Sub-path of a closed loop between the vertices nearest p_from and p_to whose points all pass keep(p)."""
    w = [mw @ v.co for v in loop]
    i0 = min(range(len(w)), key=lambda i: (w[i] - p_from).length)
    i1 = min(range(len(w)), key=lambda i: (w[i] - p_to).length)
    n = len(loop)
    fwd = [(i0 + k) % n for k in range((i1 - i0) % n + 1)]
    bwd = [(i0 - k) % n for k in range((i0 - i1) % n + 1)]
    for path in (fwd, bwd):
        if all(keep(w[i]) for i in path):
            return [loop[i] for i in path]
    raise RuntimeError("no arc passes the filter")


def polyline_params(pts):
    s = [0.0]
    for a, b in zip(pts, pts[1:]):
        s.append(s[-1] + (b - a).length)
    tot = s[-1] or 1.0
    return [x / tot for x in s]


def sample(pts, params, t):
    """Point and unit tangent on a polyline at normalised arc length t."""
    t = min(max(t, 0.0), 1.0)
    for i in range(len(pts) - 1):
        if params[i + 1] >= t:
            u = (t - params[i]) / max(params[i + 1] - params[i], 1e-9)
            tan = (pts[i + 1] - pts[i]).normalized()
            return pts[i].lerp(pts[i + 1], u), tan
    return pts[-1], (pts[-1] - pts[-2]).normalized()


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- seam lights (front blade, rear bar)

GAP = 0.004          # panel gap either side of a seam light
RECESS = 0.007       # lens sits this far inside the body surface


def seam_light(name, upper, upper_ends, upper_keep, lower, lower_ends, lower_keep, refs, offset_fn,
               light_mat, height, samples=90, into=None, recess=RECESS, mats=None,
               upper_edge="fold", down_from="upper", down_dir=None):
    """Open a light channel along the seam under `upper`'s border.

    The lower panel's border is slid along its own surface to sit offset_fn(p) below the upper border
    (closing whatever notch the old lamp used), the ring behind it follows, and a recessed lens strip
    fills the channel. Everything stays quads, so Catmull-Clark keeps the panels clean.
    """
    mw = lower.matrix_world
    inv = mw.inverted()
    ref = cage_bvh(refs)
    up_ref = cage_bvh([upper])

    # Panels end in an 8-30 mm inward flange: the border loop is the flange's inner end and the visible edge is
    # the fold ring next to it. Normals come from the outer faces beyond the fold, never from the flange.
    ub = bmesh.new(); ub.from_mesh(upper.data)
    ub.normal_update()
    hv = arc(border_loop(ub), upper.matrix_world, *upper_ends, upper_keep)
    umw = upper.matrix_world
    def fold_of(b):
        fs = [e.other_vert(b) for e in b.link_edges if not e.other_vert(b).is_boundary]
        return fs

    # upper_edge "border": the panel ends in a visible lip (the ducktail), so its border is the edge you see
    H = []
    for b in hv:
        fs = fold_of(b) if upper_edge == "fold" else []
        H.append(umw @ (sum((x.co for x in fs), Vector()) / len(fs) if fs else b.co))
    N = []
    for b in hv:
        folds = [e.other_vert(b) for e in b.link_edges if not e.other_vert(b).is_boundary]
        fs = [f for x in folds for f in x.link_faces if b not in f.verts]
        n = sum((f.normal for f in fs), Vector()) if fs else b.normal.copy()
        n = (umw.to_3x3() @ n).normalized()
        if n.dot(umw @ b.co - Vector((0.0, 0.0, 0.5))) < 0:
            n = -n
        N.append(n)
    ub.free()
    Hs = polyline_params(H)

    lb = bmesh.new(); lb.from_mesh(lower.data)
    lb.verts.ensure_lookup_table()
    chain = arc(border_loop(lb), mw, *lower_ends, lower_keep)
    folds = [[e.other_vert(v) for e in v.link_edges if not e.other_vert(v).is_boundary] for v in chain]
    vis = [mw @ (sum((x.co for x in f), Vector()) / len(f) if f else v.co) for v, f in zip(chain, folds)]
    Cs = polyline_params(vis)
    lb.normal_update()
    NL = []
    for v, f in zip(chain, folds):
        fs = [x for y in f for x in y.link_faces if v not in x.verts]
        n = (mw.to_3x3() @ (sum((x.normal for x in fs), Vector()) if fs else v.normal)).normalized()
        NL.append(-n if n.dot(mw @ v.co - Vector((0.0, 0.0, 0.5))) < 0 else n)

    def frame(t):
        p, tan = sample(H, Hs, t)
        # down_from "lower": the channel runs down the lower panel's face (a vertical tail under a flat deck)
        n = (sample(NL, Cs, t) if down_from == "lower" else sample(N, Hs, t))[0].normalized()
        down = n.cross(tan).normalized()
        if down_dir is not None:  # a fixed run direction, square to the seam
            down = (down_dir - tan * down_dir.dot(tan)).normalized()
        if (down.z > 0) if into is None else (down.dot(into) < 0):
            down = -down
        m = tan.cross(down).normalized()  # the channel's own outward normal: the lens recesses along -m
        if m.dot(p - Vector((0.0, 0.0, 0.5))) < 0:
            m = -m
        return p, down, m

    def snap(w):
        hit, _, _, dist = ref.find_nearest(w)
        return hit if hit is not None and dist < 0.012 else w

    # the visible edge (fold ring) goes to H + down*d; its flange end moves with it; the next ring follows 45 %
    moved, fold = {}, {}
    for v, f, w, t in zip(chain, folds, vis, Cs):
        p, down, _ = frame(t)
        d, zone = offset_fn(p)
        if zone < 1e-3 and d <= GAP + 1e-6 and offset_fn.keep_outside:
            continue
        dlt = snap(p + down * d) - w
        moved[v.index] = dlt
        v.co = inv @ (mw @ v.co + dlt)
        for x in f:
            if x.index not in fold:
                fold[x.index] = dlt
                x.co = inv @ (mw @ x.co + dlt)
    for vi, dlt in fold.items():
        if dlt.length < 0.015:
            continue
        for e in lb.verts[vi].link_edges:
            o = e.other_vert(lb.verts[vi])
            if o.is_boundary or o.index in moved or o.index in fold:
                continue
            o.co = inv @ (mw @ o.co + dlt * 0.45)
    lb.to_mesh(lower.data); lb.free()
    lower.data.update()

    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rows = []
    for k in range(samples + 1):
        p, down, n = frame(k / samples)
        d, zone = offset_fn(p)
        if d < GAP + 0.6 * height:
            rows.append(None)
            continue
        top = p + down * GAP
        bot = p + down * d
        rows.append([bm.verts.new(inv @ x) for x in (top, top - n * recess + down * 0.003,
                                                     bot - n * recess - down * 0.003, bot)])
    for a, b in zip(rows, rows[1:]):
        if a is None or b is None:
            continue
        for j in range(3):
            f = bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
            f.material_index = 1 if j == 1 else 0
    bm.normal_update()
    bm.to_mesh(me); bm.free()
    o = new_object(name, me, mw, mats or ["fs_gasket", light_mat])
    add_mirror(o)
    return o


def new_object(name, me, mw, mats):
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.matrix_world = mw.copy()
    for m in mats:
        me.materials.append(mat(m))
    for p in me.polygons:
        p.use_smooth = True
    return o


def add_mirror(o):
    m = o.modifiers.new("Mirror", "MIRROR")
    m.use_axis = (False, True, False)
    m.use_clip = True
    m.use_mirror_merge = False


# front: thin full-width blade under the bonnet edge, split by a centre notch (badge goes there)
BLADE_H = 0.042
NOTCH_Y = 0.055
SIDE_END_X = -1.80


def front_offset(p):
    zone = smoothstep(-1.62, SIDE_END_X, p.x)
    notch = 1.0 - smoothstep(NOTCH_Y, NOTCH_Y + 0.04, abs(p.y))
    return GAP + BLADE_H * zone * (1.0 - notch), zone


front_offset.keep_outside = True


def front_blade():
    seam_light("fs_blade_front",
               ob("Plane.002"), (Vector((-1.358, -0.805, 0.837)), Vector((-2.156, 0.0, 0.546))),
               lambda p: p.x < -1.3 and p.z > 0.5,
               ob("Plane"), (Vector((-1.349, -0.8, 0.838)), Vector((-2.139, 0.0, 0.547))),
               lambda p: p.x < -1.3 and p.z > 0.5,
               [ob("Plane"), ob("Plane.017"), ob("Plane.003")], front_offset, "fs_light_front", BLADE_H)
    delete(["Plane.003", "Plane.017", "Plane.022", "Plane.018", "Plane.020",
            "Plane.023", "Plane.019", "Plane.021", "Plane.004"])


# rear: ducktail first, then a thin full-width bar under its edge and three claws per side
DUCK_UP = 0.034
BAR_H = 0.020


def ducktail():
    """Lift the tail of the deck into a ducktail: a smooth field over x, so the 1 cm tail lip moves as one piece."""
    deck = ob("Plane.006")
    mw = deck.matrix_world
    inv = mw.inverted()
    for v in deck.data.vertices:
        w = mw @ v.co
        k = smoothstep(1.70, 1.89, w.x) * (1.0 - 0.35 * min(abs(w.y) / 0.8, 1.0))
        if k > 0.0:
            v.co = inv @ (w + Vector((0.018, 0.0, DUCK_UP)) * k)
    deck.data.update()
    delete(["Plane.016", "Plane.015"])  # the tall wing and its stands go


def rear_offset(p):
    zone = smoothstep(1.56, 1.68, p.x)
    return GAP + BAR_H * zone, zone


rear_offset.keep_outside = True

CLAW_Y = (-0.745, -0.685, -0.625)   # claw centres, outer to inner (mirrored to +Y)
CLAW_W = 0.026
CLAW_L = 0.085
CLAW_SLANT = math.radians(14)


def rear_lights():
    bar = seam_light("fs_bar_rear",
                     ob("Plane.006"), (Vector((1.52, -0.866, 0.74)), Vector((1.909, 0.0, 0.89))),
                     lambda p: p.x > 1.45 and p.z < 0.92,
                     ob("Plane.010"), (Vector((1.48, -0.853, 0.735)), Vector((1.932, 0.0, 0.818))),
                     lambda p: p.z > 0.72 and not (abs(p.y) < 0.47 and p.z < 0.80),
                     [ob("Plane.010"), ob("Plane.029"), ob("Plane.030")], rear_offset, "fs_light_rear", BAR_H,
                     upper_edge="border", down_dir=Vector((0.2, 0.0, -1.0)))
    delete(["Plane.029", "Plane.030", "Plane.031", "Plane.032", "Plane.033", "Plane.034"])
    # claws: short slanted lamps hanging from the bar onto the tail face (evaluated surface, so they sit on it)
    bumper = ob("Plane.010")
    surf = eval_bvh([bumper])
    mw = bumper.matrix_world
    inv = mw.inverted()
    me = bpy.data.meshes.new("fs_claws_rear")
    bm = bmesh.new()
    barb = eval_bvh([bar])
    for cy in CLAW_Y:
        # start just under the bar: find the bar's lowest point at this y by marching down the tail face
        top = None
        for i in range(60):
            z = 0.86 - i * 0.004
            hit, n, _, _ = surf.ray_cast(Vector((2.4, cy, z)), Vector((-1, 0, 0)))
            if hit is None:
                continue
            bh, _, _, _ = barb.ray_cast(Vector((2.4, cy, z)), Vector((-1, 0, 0)))
            if bh is None or bh.x < hit.x - 0.002:
                top = hit - Vector((0, 0, 0.008))
                break
        if top is None:
            continue
        cols = []
        for a in (-0.5, 0.5):
            col = []
            for k in range(7):
                s = k / 6 * CLAW_L
                q = Vector((2.4, top.y + a * CLAW_W + math.sin(CLAW_SLANT) * s * (1 if cy < 0 else -1) * -1,
                            top.z - math.cos(CLAW_SLANT) * s))
                hit, n, _, _ = surf.ray_cast(q, Vector((-1, 0, 0)))
                if hit is None:
                    break
                col.append((hit, n))
            cols.append(col)
        if len(cols[0]) < 7 or len(cols[1]) < 7:
            continue
        # lens (proud 2 mm) with a 3 mm dark rim around it
        L = [[bm.verts.new(inv @ (h + n * 0.002)) for h, n in c] for c in cols]
        R = [[bm.verts.new(inv @ (h + n * 0.0005 + (h - cols[1 - i][j][0]).normalized() * 0.003))
              for j, (h, n) in enumerate(c)] for i, c in enumerate(cols)]
        for j in range(6):
            f = bm.faces.new((L[0][j], L[0][j + 1], L[1][j + 1], L[1][j])); f.material_index = 1
            for i in range(2):
                f = bm.faces.new((R[i][j], R[i][j + 1], L[i][j + 1], L[i][j])); f.material_index = 0
        for j in (0, 6):
            f = bm.faces.new((R[0][j], L[0][j], L[1][j], R[1][j])); f.material_index = 0
    bm.normal_update()
    bm.to_mesh(me); bm.free()
    o = new_object("fs_claws_rear", me, mw, ["fs_gasket", "fs_light_rear"])
    add_mirror(o)


def exhaust_and_diffuser():
    delete(["Cylinder", "Cylinder.001", "Plane.013"])
    mw = ob("Plane.012").matrix_world
    inv = mw.inverted()
    me = bpy.data.meshes.new("fs_exhaust")
    bm = bmesh.new()
    seg = 28
    for cy in (-0.088,):
        rings = []
        for x, r in ((1.72, 0.043), (1.955, 0.043), (1.955, 0.037), (1.80, 0.037)):
            rings.append([bm.verts.new(inv @ Vector((x, cy + r * math.cos(2 * math.pi * k / seg),
                                                     0.290 + r * math.sin(2 * math.pi * k / seg))))
                          for k in range(seg)])
        for a, b in zip(rings, rings[1:]):
            for k in range(seg):
                bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
        bm.faces.new(list(reversed(rings[-1]))).material_index = 1  # dark end cap deep inside
    bm.normal_update()
    bm.to_mesh(me); bm.free()
    o = new_object("fs_exhaust", me, mw, ["fs_chrome", "fs_gasket"])
    add_mirror(o)
    # four strakes in the diffuser
    me = bpy.data.meshes.new("fs_strakes")
    bm = bmesh.new()
    for cy in (-0.21, -0.40):
        pts = [(1.68, 0.166), (1.955, 0.166), (1.955, 0.30), (1.80, 0.335)]
        vs = [[bm.verts.new(inv @ Vector((x, cy + s, z))) for x, z in pts] for s in (-0.003, 0.003)]
        bm.faces.new(vs[0][::-1]); bm.faces.new(vs[1])
        for k in range(4):
            bm.faces.new((vs[0][k], vs[0][(k + 1) % 4], vs[1][(k + 1) % 4], vs[1][k]))
    bm.normal_update()
    bm.to_mesh(me); bm.free()
    o = new_object("fs_strakes", me, mw, ["fs_carbon"])
    for p in me.polygons:
        p.use_smooth = False
    add_mirror(o)



# ---------------------------------------------------------------- surface-laid parts (vents, intakes, slats, badges)

def conform_patch(bm, surf, inv, origin_fn, ray, nu, nv, proud, mat_index, rim=0.0, rim_proud=None, rim_mat=None):
    """Quad grid laid on a surface. origin_fn(u, v) gives world ray starts; rays along `ray` hit `surf`.

    The grid sits `proud` off the surface. With rim_proud set, its border gets a second ring `rim` outward and
    `rim_proud` off the surface (a bevelled frame when rim > 0, a vertical skirt when rim == 0).
    """
    grid = []
    for i in range(nu + 1):
        row = []
        for j in range(nv + 1):
            hit, n, _, _ = surf.ray_cast(origin_fn(i / nu, j / nv), ray)
            if hit is None:
                return None
            row.append((hit, -n if n.dot(ray) > 0 else n))
        grid.append(row)
    V = [[bm.verts.new(inv @ (h + n * proud)) for h, n in row] for row in grid]
    faces = []
    for i in range(nu):
        for j in range(nv):
            f = bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]))
            f.material_index = mat_index
            faces.append(f)
    if rim_proud is not None:
        ring = ([(i, 0) for i in range(nu)] + [(nu, j) for j in range(nv)] +
                [(i, nv) for i in range(nu, 0, -1)] + [(0, j) for j in range(nv, 0, -1)])
        c = sum((grid[i][j][0] for i, j in ring), Vector()) / len(ring)
        R = []
        for i, j in ring:
            h, n = grid[i][j]
            out = h - c
            out = (out - n * out.dot(n)).normalized()
            R.append(bm.verts.new(inv @ (h + n * rim_proud + out * rim)))
        for k in range(len(ring)):
            a, b = ring[k], ring[(k + 1) % len(ring)]
            f = bm.faces.new((V[a[0]][a[1]], R[k], R[(k + 1) % len(ring)], V[b[0]][b[1]]))
            f.material_index = mat_index if rim_mat is None else rim_mat
            faces.append(f)
    bm.normal_update()
    for f in faces:  # face away from the ray (outward)
        if f.normal.dot(ray) > 0:
            f.normal_flip()
    return V


def part_object(name, host, mats, build, mirror=True):
    """New object sharing host's transform; build(bm, surf, inv) adds the geometry."""
    surf = eval_bvh([host] if not isinstance(host, (list, tuple)) else host)
    h0 = host if not isinstance(host, (list, tuple)) else host[0]
    mw = h0.matrix_world
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    build(bm, surf, mw.inverted())
    bm.to_mesh(me); bm.free()
    o = new_object(name, me, mw, mats)
    if mirror:
        add_mirror(o)
    return o


# side: a deep diagonal intake behind the door (the door/rear-side seam opens into a 35 mm deep slot)
def side_offset(p):
    zone = smoothstep(0.27, 0.36, p.z) * (1.0 - smoothstep(0.53, 0.605, p.z))
    width = 0.045 + 0.06 * min(max((p.z - 0.27) / 0.30, 0.0), 1.0)
    return GAP + width * zone, zone


side_offset.keep_outside = True


def side_intake():
    seam_light("fs_side_intake",
               ob("Plane.007"), (Vector((0.204, -0.927, 0.254)), Vector((0.533, -0.902, 0.617))),
               lambda p: p.x > 0.19 and p.z < 0.63 and p.y < -0.88,
               ob("Plane.009"), (Vector((0.204, -0.928, 0.254)), Vector((0.533, -0.901, 0.621))),
               lambda p: p.x > 0.19 and p.z > 0.24 and p.z < 0.63,
               [ob("Plane.009")], side_offset, None, 0.04, samples=40,
               into=Vector((0.75, 0.0, -0.66)), recess=0.035, mats=["fs_trim_black", "fs_gasket"])


def panels():
    set_mat(ob("Plane.038"), "fs_paint")       # quarter window becomes body: the glass ends at the door window
    # the panel behind the front wheel sat ~1 cm inside the fender and door around it: painted it read as a dented
    # step (scorecard 2026-12-07c gap 9), all dark it read as a gap before the door (scorecard 2026-12-08 gap 3).
    # It is pulled flush with its neighbours and painted; fender_vent lays a designed outlet on it.
    outlet_flush()
    set_mat(ob("Plane.001"), "fs_paint")
    set_mat(ob("Plane.014"), "fs_carbon")      # lowest front strip reads as a splitter
    front_lip()
    set_mat(ob("Plane.026"), "fs_paint")       # rear glass becomes a slatted engine cover


def front_lip():
    """The carbon strip under the nose was a flat band on the bumper (scorecard 2026-12-08 gap 3: "flat front lip").
    Its bottom rows (z < 0.196) slide 55 mm forward and the outer one 6 mm down, so the band ends in a blade that
    stands out of the bumper; the push fades to 30 % at the corners (|y| 0.45 -> 0.68) to stay clear of the arches."""
    o = ob("Plane.014")
    mw = o.matrix_world
    inv = mw.inverted()
    xs = [(mw @ v.co).x for v in o.data.vertices]
    front = min(xs)
    for v in o.data.vertices:
        w = mw @ v.co
        if w.z < 0.196:
            k = 1.0 - 0.7 * smoothstep(0.45, 0.68, abs(w.y))
            w.x -= 0.055 * k
            if w.x < front + 0.03 - 0.055 * k:   # the outer (front) bottom row: a sharper, lower leading edge
                w.z -= 0.006
            v.co = inv @ w
    o.data.update()


def engine_cover():
    def build(bm, surf, inv):
        for x0 in (1.10, 1.20, 1.30, 1.40, 1.50):
            w = 0.42 + (0.27 - 0.42) * (x0 - 1.0) / 0.6 - 0.035
            conform_patch(bm, surf, inv, lambda u, v: Vector((x0 + 0.034 * u, -w + 2 * w * v, 3.0)),
                          Vector((0, 0, -1)), 1, 12, 0.004, 0, rim=0.0, rim_proud=0.0005)
    part_object("fs_cover_slats", ob("Plane.026"), ["fs_trim_black"], build, mirror=False)


def hood_vents():
    def build(bm, surf, inv):
        for sy in (-1, 1):
            def vent(u, v):
                x = -1.60 + 0.24 * u
                y = sy * (0.13 + 0.05 * u + 0.15 * v)
                return Vector((x, y, 3.0))
            conform_patch(bm, surf, inv, vent, Vector((0, 0, -1)), 6, 4, 0.0015, 0,
                          rim=0.004, rim_proud=0.0004, rim_mat=1)
            for k in (0.22, 0.5, 0.78):  # body-colour louvre fins across the vent
                def fin(u, v, k=k):
                    x = -1.60 + 0.24 * (k + (u - 0.5) * 0.06)
                    uu = k
                    y = sy * (0.13 + 0.05 * uu + 0.15 * (0.04 + 0.92 * v))
                    return Vector((x, y, 3.0))
                conform_patch(bm, surf, inv, fin, Vector((0, 0, -1)), 1, 6, 0.006, 2, rim=0.0, rim_proud=0.0015)
    part_object("fs_hood_vents", ob("Plane.002"), ["fs_trim_black", "fs_gasket", "fs_paint"], build, mirror=False)


def front_intakes():
    def build(bm, surf, inv):
        ray = Vector((1, 0, 0))
        openings = [lambda u, v: Vector((-3.0, -0.20 + 0.40 * u, 0.398 + (0.485 - 0.398) * v))]
        for sy in (-1, 1):
            openings.append(lambda u, v, sy=sy: Vector((
                -3.0, sy * (0.26 + 0.30 * u),
                (0.392 - 0.020 * u) + ((0.487 + 0.012 * u) - (0.392 - 0.020 * u)) * v)))
        # an opening, not a flat black box: near-black throat under a raised trim bezel (the lip throws a shadow line),
        # crossed by four louvre blades that stand 9 mm proud and catch the light on their top faces
        for fn in openings:
            conform_patch(bm, surf, inv, fn, ray, 24, 6, 0.0015, 1, rim=0.007, rim_proud=0.0045, rim_mat=0)
            for k in range(4):
                v0 = 0.14 + 0.21 * k
                conform_patch(bm, surf, inv, lambda u, v, fn=fn, v0=v0: fn(0.02 + 0.96 * u, v0 + 0.05 * v),
                              ray, 24, 1, 0.009, 2, rim=0.0, rim_proud=0.0012)
    part_object("fs_front_intakes", ob("Plane"), ["fs_trim_black", "fs_gasket", "fs_carbon"], build, mirror=False)


def mirrors():
    """The source mirror pod sat on an 8-vertex stalk that Subsurf shrank to a pea, so the pod floated over the door
    (reviewer, white_front34 2026-12-07). The stalk cage grows into a real arm that roots in the door top, and the pod
    gets its glass."""
    stalk = ob("Plane.039")
    cx = sum((v.co.x for v in stalk.data.vertices), 0.0) / len(stalk.data.vertices)
    cy = sum((v.co.y for v in stalk.data.vertices), 0.0) / len(stalk.data.vertices)
    mw = stalk.matrix_world
    inv = mw.inverted()
    for v in stalk.data.vertices:
        w = mw @ v.co
        c = mw @ Vector((cx, cy, v.co.z))
        w.x = c.x + (w.x - c.x) * 1.5
        w.y = c.y + (w.y - c.y) * 1.8 - 0.012
        if w.z < 0.875:
            w.z = 0.830   # root sinks into the door top
        v.co = inv @ w
    stalk.data.update()

    # pod: Subsurf 1 over weighted bevels left a flat slab with cut ends (scorecard gap 9 "boxy mirror"); no bevel
    # weights, two Subsurf levels and 20 % more height round it into a teardrop. It was still a small blob next to
    # the door (scorecard 2026-12-08 gap 3: "small boxy mirror"): 40 % further out from its root on the arm and
    # 15 % longer front to back, a real wing mirror of about 20 x 19 x 14 cm.
    pod = ob("Plane.040")
    bw = pod.data.attributes.get("bevel_weight_edge")
    if bw:
        for d in bw.data:
            d.value = 0.0
    pmw = pod.matrix_world
    pinv = pmw.inverted()
    W = [pmw @ v.co for v in pod.data.vertices]
    zc = sum(w.z for w in W) / len(W)
    xc = sum(w.x for w in W) / len(W)
    root_y = max(w.y for w in W)   # the inboard end (the -Y half: the arm side is the larger y)
    for v, w in zip(pod.data.vertices, W):
        w = Vector((xc + (w.x - xc) * 1.15, root_y + (w.y - root_y) * 1.4, zc + (w.z - zc) * 1.2))
        v.co = pinv @ w
    pod.data.update()
    for m in pod.modifiers:
        if m.type == "SUBSURF":
            m.levels = m.render_levels = 2
    W = [pmw @ v.co for v in pod.data.vertices]
    y0, y1 = min(w.y for w in W), max(w.y for w in W)
    z0, z1 = min(w.z for w in W), max(w.z for w in W)

    def glass(bm, surf, inv):  # the same share of the rear face as before (26-72 % across, 36-74 % up)
        if conform_patch(bm, surf, inv, lambda u, v: Vector((1.0, y0 + (y1 - y0) * (0.26 + 0.46 * u),
                                                             z0 + (z1 - z0) * (0.36 + 0.38 * v))),
                         Vector((-1, 0, 0)), 6, 3, 0.0012, 0) is None:
            raise RuntimeError("mirror glass missed the pod")
    part_object("fs_mirror_glass", ob("Plane.040"), ["fs_chrome"], glass)


def outlet_flush():
    """Plane.001 (the panel between the front wheel arch and the door) moves out so its face meets the fender and door
    cages around it: each vertex shifts by the y offset to the nearest neighbour-cage point (flange rows follow)."""
    o = ob("Plane.001")
    mw = o.matrix_world
    inv = mw.inverted()
    near = cage_bvh([ob("Plane"), ob("Plane.007")])
    face = [v for v in o.data.vertices if (mw @ v.co).y < -0.950]   # the visible face; the flange row sits at -0.943
    flange = [v for v in o.data.vertices if v not in face]
    shift = {}
    for v in face:
        w = mw @ v.co
        hit, _, _, dist = near.find_nearest(w)
        dy = (hit.y - w.y) if hit is not None and dist < 0.12 else 0.0
        shift[v.index] = dy
    mean = sum(shift.values()) / max(len(shift), 1)
    for v in face:
        w = mw @ v.co
        w.y += mean if abs(shift[v.index] - mean) > 0.01 else shift[v.index]  # outliers (a far hit) take the mean
        v.co = inv @ w
    for v in flange:
        w = mw @ v.co
        w.y += mean
        v.co = inv @ w
    o.data.update()
    print("[redesign] outlet flush: mean shift %.4f m" % mean)


def fender_vent():
    """The wheel-arch outlet on the flush Plane.001: a near-black throat under a raised dark bezel, crossed by three
    carbon louvre blades (the front intakes' build), so it reads as an opening, not a step or a gap."""
    def build(bm, surf, inv):
        ray = Vector((0, 1, 0))
        # the throat follows the panel's raked front edge (x -1.02 at the bottom, -0.985 at the top)
        if conform_patch(bm, surf, inv, lambda u, v: Vector((-1.02 + 0.035 * v + (0.22 - 0.035 * v) * u, -3.0,
                                                             0.618 + 0.105 * v)),
                         ray, 16, 4, 0.0015, 1, rim=0.006, rim_proud=0.0045, rim_mat=2) is None:
            raise RuntimeError("fender vent throat missed the outlet panel")
        def xl(z):  # a blade runs from 12 mm inside the throat's raked front edge to 12 mm inside its rear edge
            return -1.02 + 0.035 * (z - 0.618) / 0.105 + 0.012
        for k in range(3):
            z0 = 0.625 + 0.040 * k   # the outlet is hit by side rays over x -1.04..-0.78, z 0.61..0.73 (probe 2026-12-07)
            if conform_patch(bm, surf, inv, lambda u, v, z0=z0: Vector((xl(z0) + (-0.812 - xl(z0)) * u, -3.0,
                                                                        z0 + 0.014 * v)),
                             ray, 16, 1, 0.007, 0, rim=0.0, rim_proud=0.001) is None:
                raise RuntimeError("fender vent blade %d missed the outlet" % k)
    part_object("fs_fender_vent", ob("Plane.001"), ["fs_carbon", "fs_gasket", "fs_trim_black"], build)


def chevron(bm, surf, inv, centre_fn, ray, w=0.08, h=0.030, stroke=0.010):
    """Maker mark: a flat V of two strokes. centre_fn(dy, dz) -> ray origin."""
    for sy in (-1, 1):
        def stroke_fn(u, v, sy=sy):
            # stroke from the outer top corner down to the centre bottom, `stroke` thick
            y = sy * (w / 2) * (1 - u)
            z = h / 2 - h * u + (v - 0.5) * stroke * 1.4
            return centre_fn(y, z)
        conform_patch(bm, surf, inv, stroke_fn, ray, 4, 1, 0.003, 0, rim=0.0, rim_proud=0.0005)


def badges():
    def front(bm, surf, inv):
        chevron(bm, surf, inv, lambda y, z: Vector((-3.0, y, 0.515 + z)), Vector((1, 0, 0)))
    part_object("fs_badge_front", ob("Plane"), ["fs_chrome"], front, mirror=False)

    def rear(bm, surf, inv):
        chevron(bm, surf, inv, lambda y, z: Vector((3.0, y, 0.755 + z)), Vector((-1, 0, 0)), w=0.07, h=0.026)
    part_object("fs_badge_rear", ob("Plane.011"), ["fs_chrome"], rear, mirror=False)
    # wordmark under the rear badge
    cu = bpy.data.curves.new("fs_wordmark", "FONT")
    cu.body = "A E R O V A N E"   # this slot is sold as Aerovane Raze (game/vehicles/car_brands.gd)
    cu.size = 0.022
    cu.extrude = 0.0012
    cu.align_x = "CENTER"
    tmp = bpy.data.objects.new("fs_wordmark_tmp", cu)
    bpy.context.scene.collection.objects.link(tmp)
    surf = eval_bvh([ob("Plane.011")])
    hit, n, _, _ = surf.ray_cast(Vector((3.0, 0.0, 0.715)), Vector((-1, 0, 0)))
    tmp.rotation_euler = (math.radians(90), 0.0, math.radians(90))   # text faces +X, reads left to right from behind
    tmp.location = hit + Vector((0.0016, 0.0, -0.009))
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    o = bpy.data.objects.new("fs_wordmark", me)
    bpy.context.scene.collection.objects.link(o)
    o.matrix_world = tmp.matrix_world.copy()
    me.materials.clear()
    me.materials.append(mat("fs_chrome"))
    bpy.data.objects.remove(tmp, do_unlink=True)


def interior():
    """A simple dark cabin (the source has none; the canopy shows straight through): tub, tunnel, dash, seats,
    bulkhead, door cards, steering wheel. Built on the -Y half and mirrored."""
    def box(bm, centre, size, pitch=0.0):
        m = (Matrix.Translation(Vector(centre)) @ Matrix.Rotation(math.radians(pitch), 4, "Y")
             @ Matrix.Diagonal((*size, 1.0)))
        bmesh.ops.create_cube(bm, size=1.0, matrix=m)

    me = bpy.data.meshes.new("fs_interior")
    bm = bmesh.new()
    box(bm, (-0.25, -0.38, 0.27), (1.30, 0.76, 0.04))      # floor
    box(bm, (-0.20, -0.06, 0.38), (1.20, 0.12, 0.22))      # centre tunnel
    box(bm, (-0.82, -0.38, 0.72), (0.30, 0.76, 0.16), -15)  # dashboard
    box(bm, (0.02, -0.38, 0.38), (0.48, 0.46, 0.12))       # seat base
    box(bm, (0.24, -0.38, 0.68), (0.12, 0.46, 0.58), 18)   # seat back
    box(bm, (0.42, -0.42, 0.62), (0.04, 0.84, 0.70))       # bulkhead
    box(bm, (-0.25, -0.80, 0.55), (1.10, 0.04, 0.50))      # door card
    # steering wheel: a square-section ring facing the driver, tilted 20 deg
    c = Vector((-0.55, -0.38, 0.80))
    tilt = Matrix.Rotation(math.radians(-20), 3, "Y")
    seg, rings = 18, []
    for dr, dx in ((0.17, -0.012), (0.17, 0.012), (0.15, 0.012), (0.15, -0.012)):
        rings.append([bm.verts.new(c + tilt @ Vector((dx, dr * math.cos(2 * math.pi * k / seg),
                                                       dr * math.sin(2 * math.pi * k / seg)))) for k in range(seg)])
    for a, b in zip(rings, rings[1:] + rings[:1]):
        for k in range(seg):
            bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    bm.normal_update()
    bm.to_mesh(me); bm.free()
    o = new_object("fs_interior", me, Matrix(), ["fs_interior"])
    for poly in me.polygons:
        poly.use_smooth = False
    add_mirror(o)


PAINT_MATS = ("CarBody", "fs_paint")
GAP_WIDE = 0.008  # a fold farther than this from the next panel's paint skin is a visible edge (hem), not a gap


def skin_bvh(objs):
    """BVH of the painted outer skin of the given objects' evaluated meshes (flange and trim faces left out)."""
    dg = bpy.context.evaluated_depsgraph_get()
    verts, polys = [], []
    for o in objs:
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        paint = {i for i, m in enumerate(me.materials) if m and m.name in PAINT_MATS}
        base = len(verts)
        verts += [o.matrix_world @ v.co for v in me.vertices]
        polys += [[base + i for i in p.vertices] for p in me.polygons if p.material_index in paint]
        e.to_mesh_clear()
    return BVHTree.FromPolygons(verts, polys) if polys else None


def panel_edges():
    """Paint ends at a crisp fold. The source rolls every panel edge through 90 degrees into an inward flange (a 3 cm
    weighted bevel under Subsurf), so the clearcoat met a ring of one-sided, fast-turning normals at every gap: all of
    the worst 1% paint noise sat on those rings (p99 15.3, interior only 2.8). The flange strip (the cage faces on a
    panel's open border, the mirror seam excepted) takes the gasket material, the dark gap seen between panels, and
    the fold edge trades its bevel for a full crease.

    A flange is only a gap where the next panel's paint comes within GAP_WIDE of the fold. The source hid wide and
    stepped joins (the door standing proud of the front fender, the fender's lower rear edge) behind its white rolled
    flanges; there a black flange read as a torn wedge (reviewer, white_front34 2026-12-07), so it stays paint: the
    panel's visible edge thickness, a hem."""
    shells = [o for o in bpy.data.objects if o.type == "MESH" and any(m.type == "SUBSURF" for m in o.modifiers)]
    plan = {}
    for o in shells:  # pass 1: every flange to gasket, every fold creased, so the skins below end where they will
        slots = {i for i, m in enumerate(o.data.materials) if m and m.name in PAINT_MATS}
        if not slots:
            continue
        mirror_axes = [a for m in o.modifiers if m.type == "MIRROR" for a in range(3) if m.use_axis[a]]
        if o.data.materials.find("fs_gasket") < 0:
            o.data.materials.append(mat("fs_gasket"))
        g = o.data.materials.find("fs_gasket")
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bw = bm.edges.layers.float.get("bevel_weight_edge")
        cr = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
        on_mirror = lambda e: any(all(abs(v.co[a]) < 1e-4 for v in e.verts) for a in mirror_axes)
        border = [e for e in bm.edges if e.is_boundary and not on_mirror(e)]
        border_verts = {v for e in border for v in e.verts}
        edge_faces = {f for e in border for f in e.link_faces if f.material_index in slots}
        # fold: an edge off the border between an edge face and a face further in. A strip panel with no face further
        # in (a sill, a trim band) has no fold and stays paint.
        fold_edges = [e for e in bm.edges
                      if len(e.link_faces) == 2 and sum(f in edge_faces for f in e.link_faces) == 1
                      and all(f.material_index in slots for f in e.link_faces)
                      and not any(v in border_verts for v in e.verts)]
        flange = {f for e in fold_edges for f in e.link_faces if f in edge_faces}
        plan[o.name] = ([(e.verts[0].index, e.verts[1].index) for e in fold_edges],
                        {f.index: f.material_index for f in flange}, g)
        for f in flange:
            f.material_index = g
        for e in fold_edges:
            if bw:
                e[bw] = 0.0
            e[cr] = 1.0
        bm.to_mesh(o.data)
        bm.free()
        o.data.update()
    for o in shells:  # pass 2: wide joins get their paint back, then the support loops go in
        if o.name not in plan:
            continue
        folds, paint_of, g = plan[o.name]
        skin = skin_bvh([x for x in shells if x is not o])
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.verts.ensure_lookup_table()
        bm.faces.ensure_lookup_table()
        fold_edges = [bm.edges.get((bm.verts[a], bm.verts[b])) for a, b in folds]
        flange = {bm.faces[i] for i in paint_of}
        mw = o.matrix_world
        # The panels' folds touch at the cage vertices, but each crease is a B-spline of its own cage polyline, so
        # between vertices (and round cut corners) the two skins part. Measure where the skin really ends: along this
        # panel's evaluated paint/gasket boundary, each point charged to its nearest cage fold.
        dg = bpy.context.evaluated_depsgraph_get()
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        pm = {i for i, m in enumerate(me.materials) if m and m.name in PAINT_MATS}
        face_paint = [p.material_index in pm for p in me.polygons]
        edge_faces = {}
        for p in me.polygons:
            for k in p.edge_keys:
                edge_faces.setdefault(k, []).append(face_paint[p.index])
        rim = {i for k, fl in edge_faces.items() if len(fl) == 2 and fl[0] != fl[1] for i in k}
        pts = [mw @ me.vertices[i].co for i in rim]
        ev.to_mesh_clear()
        segs = [(e, mw @ e.verts[0].co, mw @ e.verts[1].co) for e in fold_edges]
        worst = {e: 0.0 for e in fold_edges}
        for p in pts:
            best, bd = None, 0.03
            for e, a0, a1 in segs:
                d = a1 - a0
                t = min(max((p - a0).dot(d) / max(d.length_squared, 1e-12), 0.0), 1.0)
                dd = (a0 + d * t - p).length
                if dd < bd:
                    best, bd = e, dd
            if best is None or skin is None:
                continue
            dist = skin.find_nearest(p)[3]
            worst[best] = max(worst[best], dist if dist is not None else 1.0)
        wide = {e for e in fold_edges if skin is None or worst[e] > GAP_WIDE}
        # a flange face is a hem only when every fold it hangs from is wide: a gap line runs on to its end
        hem = {f for f in flange if all(e in wide for e in f.edges if e in fold_edges)}
        for f in hem:
            f.material_index = paint_of[f.index]
        split, ngons = support_folds(bm, fold_edges, flange)
        bm.to_mesh(o.data)
        bm.free()
        print("[panel_edges] %s: %d flange faces (%d hem), %d folds, %d radial edges split, %d n-gons"
              % (o.name, len(flange), len(hem), len(fold_edges), split, ngons))


SUPPORT_T = 0.3  # the support loop sits this far along each radial edge from the fold


def support_folds(bm, fold_edges, flange):
    """One edge loop parallel to every fold, on the panel side. The cage has a single coarse face between the fold and
    the panel, so after one Subsurf level the last ring before the crease turned about 25 degrees and its one-sided
    normals stayed the worst paint noise (p99 12.9). With the loop on the straight cage edge the surface runs flat into
    the crease and the bend moves inside the panel, where it is smooth both ways. Returns (edges split, n-gons left)."""
    fold_verts = {v for e in fold_edges for v in e.verts}
    radial = [e for e in bm.edges
              if sum(v in fold_verts for v in e.verts) == 1 and e.link_faces
              and not any(x in flange for x in e.link_faces)]
    new_verts = set()
    for e in radial:
        f = e.verts[0] if e.verts[0] in fold_verts else e.verts[1]
        _e, v = bmesh.utils.edge_split(e, f, SUPPORT_T)
        new_verts.add(v)
    ngons = 0
    for face in list({x for v in new_verts for x in v.link_faces}):
        vs = [v for v in face.verts if v in new_verts]
        if len(vs) == 2:
            bmesh.ops.connect_verts(bm, verts=vs)
        else:
            ngons += 1
    return len(radial), ngons


def wheels():
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    try:
        import wheels as w
    except ImportError:
        print("[redesign] wheels.py not there yet; source wheels kept")
        return
    w.build_wheels()


def underbody():
    set_mat(ob("Plane.035"), "fs_trim_black")


STEPS = [front_blade, ducktail, rear_lights, exhaust_and_diffuser, underbody,
         side_intake, panels, engine_cover, hood_vents, front_intakes, fender_vent, mirrors, badges, panel_edges, interior, wheels]

for step in STEPS:
    step()
    print("[redesign] done:", step.__name__)

if OUT:
    bpy.ops.wm.save_as_mainfile(filepath=OUT, compress=True)
    print("[redesign] saved", OUT)
