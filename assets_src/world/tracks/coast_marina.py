"""Marina for a coast track (Blender 5.3 headless): timber pontoons off the sea wall with moored sail and motor boats.
Barcelona Sitges identity pass ("Port" stretch). Scenery only, no collider, all of it on the water beyond the sea-side
building line. Boats are original procedural hulls (lofted V sections, cabin, mast and boom on the sail boats), white
gelcoat with a coloured boot stripe in vertex colour; pontoon decks use the CC0 dark_wooden_planks texture.

Usage (after --): <track> <out.glb> <s0> <s1> [pitch_m=24] [seed=3]
Prints "COAST_MARINA_JSON {...}".
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

ARGV = sys.argv[sys.argv.index("--") + 1:]
TRACK, OUT = ARGV[0], ARGV[1]
S0, S1 = float(ARGV[2]), float(ARGV[3])
PITCH = float(ARGV[4]) if len(ARGV) > 4 else 24.0
SEED = int(ARGV[5]) if len(ARGV) > 5 else 3
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
WATER_Y = -1.2  # Sitges road GLB water_00 level
DECK_UP = 0.45
PONTOON_LEN, PONTOON_W, GAP_M = 26.0, 2.2, 2.0
STRIPES = [(0.05, 0.10, 0.28), (0.55, 0.06, 0.06), (0.05, 0.30, 0.35), (0.10, 0.10, 0.10), (0.75, 0.55, 0.15)]
WOOD = os.path.join(ROOT, "game/assets/textures/cc0/dark_wooden_planks")


def g2b(p):
    return Vector((p[0], -p[2], p[1]))


def add_box(bm, col_l, uv_l, c, ex, ey, ez, fwd, side, col, uv_scale=0.0):
    """Axis box in the local frame (fwd, side, up) centred at c with half extents."""
    up = Vector((0, 0, 1))
    vs = []
    for sz in (-1, 1):
        for sy in (-1, 1):
            for sx in (-1, 1):
                vs.append(bm.verts.new(c + fwd * (sx * ex) + side * (sy * ey) + up * (sz * ez)))
    faces = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
    for fi in faces:
        f = bm.faces.new([vs[i] for i in fi])
        for lp in f.loops:
            lp[col_l] = (*col, 1.0)
            if uv_scale:
                p = lp.vert.co
                lp[uv_l].uv = (p.dot(fwd) * uv_scale, p.dot(side) * uv_scale + p.z * uv_scale)


def add_hull(bm, col_l, base, fwd, side, length, beam, stripe, motor, rng):
    """Lofted V hull: sections from transom to bow; deck at the gunwale; returns the deck height."""
    up = Vector((0, 0, 1))
    free = 0.55 + 0.1 * rng.random()  # freeboard
    draft = 0.35
    n = 8
    rings = []
    for k in range(n + 1):
        t = k / n
        w = beam * 0.5 * (math.sin(math.pi * min(1.0, 0.25 + t * 0.85)) ** 0.6 if t > 0.0 else 0.85)
        w = max(w, 0.02)
        x = (t - 0.5) * length
        sheer = free + 0.25 * t * t  # the bow rises
        ring = [(-w, sheer), (-w * 0.95, 0.12), (-w * 0.45, -draft * (1.0 - 0.6 * t)), (0.0, -draft * (1.1 - 0.5 * t)),
                (w * 0.45, -draft * (1.0 - 0.6 * t)), (w * 0.95, 0.12), (w, sheer)]
        rings.append([bm.verts.new(base + fwd * x + side * y + up * z) for y, z in ring])
    m = len(rings[0])
    for k in range(n):
        for j in range(m - 1):
            f = bm.faces.new([rings[k][j], rings[k][j + 1], rings[k + 1][j + 1], rings[k + 1][j]])
            zc = sum(v.co.z for v in f.verts) / 4.0 - base.z
            col = stripe if 0.05 < zc < 0.22 else ((0.92, 0.92, 0.9) if zc >= 0.22 else (0.12, 0.13, 0.15))
            for lp in f.loops:
                lp[col_l] = (*col, 1.0)
    for k in range(n):  # deck
        f = bm.faces.new([rings[k][m - 1], rings[k + 1][m - 1], rings[k + 1][0], rings[k][0]])
        for lp in f.loops:
            lp[col_l] = (0.78, 0.72, 0.6, 1.0)
    f = bm.faces.new(list(reversed(rings[0])))  # transom
    for lp in f.loops:
        lp[col_l] = (0.9, 0.9, 0.88, 1.0)
    return free


def add_boat(bm, col_l, uv_l, edge, fwd, side, rng):
    """edge: the berth point at the pontoon side; the stern sits 0.6 m off it and the bow points along fwd."""
    motor = rng.random() < 0.45
    length = rng.uniform(8.0, 13.0) if not motor else rng.uniform(9.0, 15.0)
    base = edge + fwd * (0.6 + 0.5 * length)
    beam = length * rng.uniform(0.3, 0.34)
    stripe = STRIPES[rng.randrange(len(STRIPES))]
    free = add_hull(bm, col_l, base, fwd, side, length, beam, stripe, motor, rng)
    deck = base + Vector((0, 0, free))
    if motor:  # two-step superstructure with a dark window band
        add_box(bm, col_l, uv_l, deck + fwd * (-0.06 * length) + Vector((0, 0, 0.42)), 0.17 * length, beam * 0.3, 0.42, fwd, side, (0.93, 0.93, 0.92))
        add_box(bm, col_l, uv_l, deck + fwd * (-0.04 * length) + Vector((0, 0, 0.55)), 0.165 * length, beam * 0.305, 0.14, fwd, side, (0.06, 0.08, 0.1))
        add_box(bm, col_l, uv_l, deck + fwd * (-0.12 * length) + Vector((0, 0, 1.0)), 0.09 * length, beam * 0.24, 0.16, fwd, side, (0.93, 0.93, 0.92))
        add_box(bm, col_l, uv_l, deck + fwd * (-0.12 * length) + Vector((0, 0, 1.45)), 0.03, 0.03, 0.3, fwd, side, (0.75, 0.76, 0.78))  # radar mast
    else:  # low coachroof, mast and boom
        add_box(bm, col_l, uv_l, deck + fwd * (0.02 * length) + Vector((0, 0, 0.22)), 0.14 * length, beam * 0.26, 0.22, fwd, side, (0.9, 0.9, 0.88))
        add_box(bm, col_l, uv_l, deck + fwd * (0.02 * length) + Vector((0, 0, 0.3)), 0.135 * length, beam * 0.265, 0.05, fwd, side, (0.06, 0.08, 0.1))
        h = length * 1.35
        add_box(bm, col_l, uv_l, deck + fwd * (0.08 * length) + Vector((0, 0, h * 0.5)), 0.07, 0.07, h * 0.5, fwd, side, (0.75, 0.76, 0.78))
        add_box(bm, col_l, uv_l, deck + fwd * (-0.12 * length) + Vector((0, 0, 1.05)), 0.2 * length, 0.06, 0.06, fwd, side, (0.75, 0.76, 0.78))
        add_box(bm, col_l, uv_l, deck + fwd * (-0.12 * length) + Vector((0, 0, 1.2)), 0.19 * length, 0.14, 0.1, fwd, side, stripe)  # sail cover
    return motor


def main():
    rng = random.Random(SEED)
    centre = json.load(open(os.path.join(ROOT, "game/assets/world", TRACK, TRACK + "_centerline.json"), encoding="utf-8"))
    samples, edges = centre["samples"], centre["edges"]
    bm_boat, bm_deck = bmesh.new(), bmesh.new()
    cb, ub = bm_boat.loops.layers.color.new("Color"), bm_boat.loops.layers.uv.new("UVMap")
    cd, ud = bm_deck.loops.layers.color.new("Color"), bm_deck.loops.layers.uv.new("UVMap")
    s = S0
    pontoons = boats = motors = 0
    while s <= S1:
        i = min(range(len(samples)), key=lambda k: abs(float(samples[k]["offset_m"]) - s))
        e = edges[i]
        if e.get("open_water_side") != "left":
            s += PITCH
            continue
        q = samples[i]
        right = g2b(q["right"]).normalized()
        sea = -right  # the water is on the left of the race direction
        along = g2b(q["tangent"]).normalized()
        wall = g2b(e["left_building"])
        root = Vector((wall.x, wall.y, WATER_Y + DECK_UP)) + sea * GAP_M
        mid = root + sea * (PONTOON_LEN * 0.5)
        add_box(bm_deck, cd, ud, mid, PONTOON_LEN * 0.5, PONTOON_W * 0.5, 0.12, sea, along, (1, 1, 1), uv_scale=0.5)
        for k in range(0, int(PONTOON_LEN), 6):  # mooring posts
            for sgn in (-1, 1):
                add_box(bm_deck, cd, ud, root + sea * (k + 1.0) + along * (sgn * (PONTOON_W * 0.5 + 0.1)) + Vector((0, 0, 0.1)),
                        0.1, 0.1, 0.55, sea, along, (0.6, 0.6, 0.6), uv_scale=0.5)
        pontoons += 1
        for sgn in (-1, 1):  # boats moored both sides, stern to the pontoon, bows along the pontoon's normal
            for k in range(3):
                if rng.random() < 0.18:
                    continue  # an empty berth now and then
                c = root + sea * (4.5 + k * 7.5) + along * (sgn * PONTOON_W * 0.5) + Vector((0, 0, -DECK_UP))
                motors += 1 if add_boat(bm_boat, cb, ub, c, along * sgn, sea, rng) else 0
                boats += 1
        s += PITCH
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = []
    for name, bm, mat in (("marina_boats", bm_boat, "M_Boat_Gelcoat"), ("marina_pontoons", bm_deck, "M_Pontoon_Wood")):
        bm.normal_update()
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        if me.color_attributes:
            me.color_attributes.active_color = me.color_attributes[0]
            me.color_attributes.render_color_index = 0
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        m = bpy.data.materials.new(mat)
        m.use_nodes = True
        nt = m.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Color"
        if mat == "M_Pontoon_Wood":
            t = nt.nodes.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(os.path.join(WOOD, "basecolor.jpg"))
            nt.links.new(t.outputs[0], bsdf.inputs["Base Color"])
            bsdf.inputs["Roughness"].default_value = 0.8
        else:
            nt.links.new(vc.outputs[0], bsdf.inputs["Base Color"])
            bsdf.inputs["Roughness"].default_value = 0.3
        me.materials.append(m)
        objs.append((name, len(me.polygons)))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_materials="EXPORT",
                              export_image_format="JPEG", export_vertex_color="ACTIVE", export_cameras=False,
                              export_lights=False)
    print("COAST_MARINA_JSON " + json.dumps(dict(track=TRACK, out=os.path.basename(OUT), pontoons=pontoons, boats=boats,
                                                 motor_boats=motors, faces=dict(objs))), flush=True)


main()
