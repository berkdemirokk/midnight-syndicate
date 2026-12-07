"""Land-side hill and cliff backdrop for a coast track (Blender 5.3 headless). Barcelona Garraf / Sitges identity pass.

The Barcelona road pipeline is flat (BLOCKERS B25), so "Costa del Garraf" read as a road between a flat sea and a flat
ground plane. This builds scenery only (no collider, nothing on or near the road): a hillside behind the land-side
building line wherever the centreline marks open water on the other side, so the coast reads as a corniche under the
Garraf massif. Ruled surface: one profile row per centreline sample, rising from SETBACK_M behind the building line
through a steep limestone cliff band into rolling massif; heights are cut wherever the profile comes near any other part
of the track (loop interiors). UV: u along the road, v along the profile, in metres / TILE_M. Vertex colour: scrub tint
on gentle slopes, bare rock on steep ones (multiplied into the CC0 marble_cliff_01 limestone).

Usage (after --): <track> <out.glb> <texture_dir> [height_m=55] [setback_m=18] [depth_m=170] [seed=7]
Prints "COAST_HILLS_JSON {...}".
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

ARGV = sys.argv[sys.argv.index("--") + 1:]
TRACK, OUT, TEX = ARGV[0], ARGV[1], ARGV[2]
HEIGHT_M = float(ARGV[3]) if len(ARGV) > 3 else 55.0
SETBACK_M = float(ARGV[4]) if len(ARGV) > 4 else 18.0
DEPTH_M = float(ARGV[5]) if len(ARGV) > 5 else 170.0
SEED = int(ARGV[6]) if len(ARGV) > 6 else 7
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
ROWS = [0.0, 3.0, 9.0, 18.0, 32.0, 55.0, 90.0, 130.0, 1.0]  # profile distances (last is replaced by DEPTH_M)
STEP = 2  # every second centreline sample (about 4 m)
GRID_M = 6.0  # interior heightfield spacing
CLEAR_M = 26.0  # no hill within this distance of any road sample other than its own
TILE_M = 14.0
RAMP = 6  # samples over which a hill strip rises from / falls to zero at its ends


def g2b(p):
    return Vector((p[0], -p[2], p[1]))


def noise1(x, seed):
    """Smooth 1D value noise from a few sines (deterministic, no dependencies)."""
    return (math.sin(x * 1.7 + seed) * 0.5 + math.sin(x * 3.1 + seed * 2.3) * 0.3 + math.sin(x * 7.3 + seed * 0.7) * 0.2)


def profile_height(d, s):
    """Height at profile distance d (0 = foot of the hill) along the road at arc length s."""
    n = noise1(s / 70.0, SEED)
    n2 = noise1(s / 23.0, SEED + 5)
    cliff = min(d / 9.0, 1.0) ** 0.7 * (0.32 + 0.10 * n2)  # steep limestone band at the foot
    massif = max(0.0, (d - 9.0) / max(DEPTH_M - 9.0, 1.0)) ** 0.85 * (0.62 + 0.22 * n)
    return HEIGHT_M * (cliff + massif) * (0.8 + 0.2 * n)


def main():
    """Interior massif: the sea lies outside both coast loops (measured: every open-water edge faces outward), so the
    land side is the loop interior. A heightfield fills it, rising with the distance to the nearest road sample from
    zero at SETBACK_M (behind the building rows) to about HEIGHT_M in the middle."""
    from mathutils.kdtree import KDTree
    centre = json.load(open(os.path.join(ROOT, "game/assets/world", TRACK, TRACK + "_centerline.json"), encoding="utf-8"))
    samples = centre["samples"]
    poly = [g2b(q["pos"]).to_2d() for q in samples]
    y0 = sum(g2b(q["pos"]).z for q in samples) / len(samples)
    kd = KDTree(len(poly))
    for i, p in enumerate(poly):
        kd.insert((p.x, p.y, 0.0), i)
    kd.balance()

    def inside(x, y):
        ins = False
        for i in range(len(poly)):
            a, b = poly[i], poly[(i + 1) % len(poly)]
            if (a.y > y) != (b.y > y) and x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x:
                ins = not ins
        return ins

    xs, ys = [p.x for p in poly], [p.y for p in poly]
    step = GRID_M
    nx, ny = int((max(xs) - min(xs)) / step) + 2, int((max(ys) - min(ys)) / step) + 2
    x0, yb = min(xs), min(ys)
    dmax = 1.0
    field = {}
    for gx in range(nx):
        for gy in range(ny):
            x, y = x0 + gx * step, yb + gy * step
            if inside(x, y):
                d = kd.find((x, y, 0.0))[2]
                field[(gx, gy)] = d
                dmax = max(dmax, d)
    bm = bmesh.new()
    uv_l = bm.loops.layers.uv.new("UVMap")
    col_l = bm.loops.layers.color.new("Color")
    vmap = {}

    def height(x, y, d):
        t = max(0.0, (d - SETBACK_M) / max(dmax - SETBACK_M, 1.0))
        n = noise1(x / 60.0, SEED) * 0.5 + noise1(y / 47.0, SEED + 3) * 0.5
        ridge = abs(noise1((x + y) / 31.0, SEED + 9))
        return HEIGHT_M * (t ** 0.55) * (0.75 + 0.2 * n + 0.15 * ridge)

    def vert(gx, gy):
        if (gx, gy) not in vmap:
            x, y = x0 + gx * step, yb + gy * step
            vmap[(gx, gy)] = bm.verts.new((x, y, y0 - 0.6 + height(x, y, field[(gx, gy)])))
        return vmap[(gx, gy)]

    cells = 0
    for (gx, gy), d in field.items():
        q = [(gx, gy), (gx + 1, gy), (gx + 1, gy + 1), (gx, gy + 1)]
        if not all(k in field for k in q):
            continue
        if max(field[k] for k in q) < SETBACK_M - step:  # flat ground under the buildings: no hill there
            continue
        f = bm.faces.new([vert(*k) for k in q])
        for lp in f.loops:
            lp[uv_l].uv = (lp.vert.co.x / TILE_M, (lp.vert.co.y + lp.vert.co.z) / TILE_M)
        cells += 1
    bm.normal_update()
    flip = [f for f in bm.faces if f.normal.z < 0.0]
    if flip:
        bmesh.ops.reverse_faces(bm, faces=flip, flip_multires=False)
    bm.normal_update()
    for f in bm.faces:  # scrub and pine green on gentle slopes, bare limestone on steep ones
        g = max(0.0, min(1.0, (f.normal.z - 0.55) / 0.30))
        for lp in f.loops:
            lp[col_l] = (1.0 - 0.50 * g, 1.0 - 0.28 * g, 1.0 - 0.60 * g, 1.0)
    strips, kept = 1, cells
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new(TRACK + "_hills")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(TRACK + "_hills", me)
    bpy.context.scene.collection.objects.link(ob)
    mat = bpy.data.materials.new("M_Coast_Limestone")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    def tex(fn, cs):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(os.path.join(TEX, fn))
        t.image.colorspace_settings.name = cs
        return t
    col = tex("basecolor.jpg", "sRGB")
    vc = nt.nodes.new("ShaderNodeVertexColor")
    mul = nt.nodes.new("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    nt.links.new(col.outputs[0], mul.inputs[6])
    nt.links.new(vc.outputs[0], mul.inputs[7])
    nt.links.new(mul.outputs[2], bsdf.inputs["Base Color"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tex("normal.jpg", "Non-Color").outputs[0], nm.inputs["Color"])
    nt.links.new(nm.outputs[0], bsdf.inputs["Normal"])
    nt.links.new(tex("roughness.jpg", "Non-Color").outputs[0], bsdf.inputs["Roughness"])
    me.materials.append(mat)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_materials="EXPORT",
                              export_image_format="JPEG", export_vertex_color="ACTIVE", export_cameras=False,
                              export_lights=False, export_tangents=True)
    print("COAST_HILLS_JSON " + json.dumps(dict(track=TRACK, out=os.path.basename(OUT), cells=kept,
                                                tris=len(me.polygons) * 2, height_m=HEIGHT_M, setback_m=SETBACK_M,
                                                depth_m=DEPTH_M)), flush=True)


main()
