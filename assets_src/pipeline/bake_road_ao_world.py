"""World-space (top-down) contact AO for a track road GLB (Blender 5.3, Cycles, headless). Replaces the UV2 atlas bake.

Why (BLOCKERS B35): bake_road_ao.py unwrapped every road object into one shared UV2 atlas with smart_project. The road
GLBs store almost unshared vertices (Taksim road_00: 2 884 vertices, 558 distinct positions, 976 triangles) and
thousands of separate marking and decal quads, so the unwrap made one island per triangle and the 0.003 island margins
ate the atlas: the islands covered 0.1-0.3 % of the image (4-11 m per texel, measured on all seven checked roads).
Each triangle sampled a few texels of its own, with margin bleed from its neighbours: the per-triangle checkerboard.

This bake does not touch the GLB. It projects the road from above onto one image over the road's XZ bounds:
  * every M_Asphalt face whose normal points up (z > UP_MIN in Blender) gets a planar UV from its world XY position;
    every other face (kerbs, markings, decals, walls) gets a zero-area UV and writes nothing, but still occludes;
  * Cycles bakes AO (distance 3 m) with the GLB's own geometry and one box per building of the layout JSON as occluders;
    the ground mesh is lowered GROUND_DROP_M for the bake only, so on terrain-following roads it cannot poke through the
    asphalt between differently triangulated vertices (a second per-triangle black pattern), while banks beside a
    sunken road still occlude;
  * writes <out>.png (greyscale, 1 = open sky) and <out>.json with the rect in Godot glTF space (metres):
    {"x0", "z0", "size_x", "size_z", "width", "height", ...}. Godot: u = (x - x0) / size_x, v = (z - z0) / size_z.
The wet asphalt shader samples it from the fragment's world position (ao_world_rect), so chunking, UV layers and mesh
splitting cannot break it. Valid for roads that do not pass over themselves (a 2 m grid check runs first and fails the
bake when road surfaces stack more than STACK_MAX_M apart in one cell).

Usage (after --): <in.glb> <out_base> [layout.json] [texel_m=0.4] [samples=48] [max_px=2048]
Prints one line "ROAD_AO_WORLD_JSON {...}".
"""
import json
import math
import os
import sys

import bpy
import bmesh

ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
IN_GLB, OUT_BASE = ARGV[0], ARGV[1]
LAYOUT_JSON = ARGV[2] if len(ARGV) > 2 and ARGV[2] not in ("", "-") else None
TEXEL_M = float(ARGV[3]) if len(ARGV) > 3 else 0.4
SAMPLES = int(ARGV[4]) if len(ARGV) > 4 else 48
MAX_PX = int(ARGV[5]) if len(ARGV) > 5 else 2048
SKIP_MATS = {"M_Ground", "M_Water"}
TARGET_MATS = {"M_Asphalt"}
RAY_INVISIBLE_MATS = {"M_Asphalt", "M_RoadPaint", "M_Grate", "M_Manhole"}
AO_DISTANCE_M = 3.0
UP_MIN = 0.35
PAD_M = 4.0
GROUND_DROP_M = 0.25
STACK_MAX_M = 1.5
BUILDING_KINDS = {"building", "building_lod2_only"}
UNIT_CUBE_VERTS = [(x, y, z) for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)]
UNIT_CUBE_FACES = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]


def write_png_l8(path, img):
    """Greyscale 8-bit PNG from the red channel of a Blender image (rows flipped: Blender stores bottom-up)."""
    import struct
    import zlib
    w, h = img.size
    px = img.pixels[:]
    rows = []
    for y in range(h - 1, -1, -1):
        base = y * w * 4
        rows.append(b"\x00" + bytes(min(255, max(0, int(px[base + 4 * x] * 255.0 + 0.5))) for x in range(w)))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    with open(path, "wb") as fh:
        fh.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 0, 0, 0, 0))
                 + chunk(b"IDAT", zlib.compress(b"".join(rows), 9)) + chunk(b"IEND", b""))


def pow2(n):
    v = 1
    while v < n:
        v *= 2
    return v


def log(*a):
    print("[bake_road_ao_world]", *a, flush=True)


def add_building_occluders(layout_path):
    """One box per building instance behind its facade, Godot Y-up metres to Blender Z-up (x, -z, y), yaw about Z."""
    with open(layout_path, encoding="utf-8") as fh:
        instances = json.load(fh)["instances"]
    mesh = bpy.data.meshes.new("AO_PROXY_MESH")
    mesh.from_pydata(UNIT_CUBE_VERTS, [], UNIT_CUBE_FACES)
    mesh.update()
    count = 0
    for it in instances:
        if it.get("kind") not in BUILDING_KINDS:
            continue
        px, py, pz = it["position"]
        w, d, h = it["width_m"], it["depth_m"], it["height_m"]
        o = bpy.data.objects.new("AO_PROXY", mesh)
        # Kit buildings have their origin on the street facade and extend depth_m behind it (local -Z in Godot, +Y in
        # Blender): bld_ns_a4 spans z -13.66..1.1. The old bake centred the box on the origin, so half of every building
        # stood in the street and blacked out the carriageway.
        yaw = it["yaw"]
        back = 0.5 * d
        o.location = (px - math.sin(yaw) * back, -pz + math.cos(yaw) * back, py + 0.5 * h)
        o.rotation_euler = (0.0, 0.0, yaw)
        o.scale = (w, d, h)
        bpy.context.scene.collection.objects.link(o)
        count += 1
    return count


def asphalt_under_boxes(faces):
    """Asphalt faces whose centre lies inside an occluder box footprint (should be about 0: a box on the road blacks it)."""
    boxes = [(o.location.x, o.location.y, math.cos(o.rotation_euler.z), math.sin(o.rotation_euler.z),
              0.5 * o.scale.x, 0.5 * o.scale.y) for o in bpy.data.objects if o.name.startswith("AO_PROXY")]
    n = 0
    for _o, _i, pts in faces:
        cx = sum(v.x for v in pts) / len(pts)
        cy = sum(v.y for v in pts) / len(pts)
        for bx, by, c, s, hx, hy in boxes:
            dx, dy = cx - bx, cy - by
            if abs(dx * c + dy * s) < hx and abs(-dx * s + dy * c) < hy:
                n += 1
                break
    return n


def up_faces(road):
    """[(object, polygon index, [world (x, y, z) of each loop])] for every up-facing asphalt face (the bake targets:
    only M_Asphalt samples the map; markings and decals sit on or just under it and would bake black)."""
    out = []
    for o in road:
        mw = o.matrix_world
        nm = mw.to_3x3().inverted().transposed()
        me = o.data
        slots = [s.material.name if s.material is not None else "" for s in o.material_slots]
        for p in me.polygons:
            if p.material_index >= len(slots) or slots[p.material_index] not in TARGET_MATS:
                continue
            n = (nm @ p.normal).normalized()
            if n.z > UP_MIN:
                out.append((o, p.index, [mw @ me.vertices[me.loops[li].vertex_index].co for li in p.loop_indices]))
    return out


def stack_check(faces):
    """Largest height spread of up-facing road vertices inside one 2 m cell (a road over a road stacks)."""
    cells = {}
    for _o, _i, pts in faces:
        for v in pts:
            k = (math.floor(v.x / 2.0), math.floor(v.y / 2.0))
            lo, hi = cells.get(k, (v.z, v.z))
            cells[k] = (min(lo, v.z), max(hi, v.z))
    return max((hi - lo for lo, hi in cells.values()), default=0.0)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=IN_GLB)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]

    def mats(o):
        return {s.material.name for s in o.material_slots if s.material is not None}

    # Collision-only meshes ("-colonly") are invisible in Godot: they must not darken the road.
    for o in [o for o in meshes if "colonly" in o.name]:
        bpy.data.objects.remove(o, do_unlink=True)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    # Asphalt in objects of its own (the road chunks also hold kerbs): the asphalt and the flat paint and decals lying on
    # it are made invisible to the AO rays. A flat surface does not occlude itself, but 5 mm paint quads and overlapping
    # chunk ends did: arrows, box outlines and seam zigzags printed black into the map.
    bpy.ops.object.select_all(action="DESELECT")
    split = [o for o in meshes if "M_Asphalt" in mats(o) and len(mats(o)) > 1]
    for o in split:
        o.select_set(True)
    if split:
        bpy.context.view_layer.objects.active = split[0]
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.separate(type="MATERIAL")
        bpy.ops.object.mode_set(mode="OBJECT")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        if mats(o) and mats(o) <= RAY_INVISIBLE_MATS:
            o.visible_diffuse = False
            o.visible_glossy = False
            o.visible_shadow = False
            o.visible_transmission = False
            o.visible_volume_scatter = False
    road = [o for o in meshes if o.data.polygons and not (mats(o) & SKIP_MATS)]
    ground = [o for o in meshes if mats(o) & {"M_Ground"}]
    for g in ground:
        g.location.z -= GROUND_DROP_M
    bpy.context.view_layer.update()
    faces = up_faces(road)
    stack = stack_check(faces)
    log("road objects", len(road), "up faces", len(faces), "max stack in 2 m cell %.2f m" % stack)
    if stack > STACK_MAX_M:
        raise SystemExit("road passes over itself (%.2f m stack): a top-down AO map cannot hold it" % stack)

    xs = [v.x for _o, _i, pts in faces for v in pts]
    ys = [v.y for _o, _i, pts in faces for v in pts]
    xmin, xmax = min(xs) - PAD_M, max(xs) + PAD_M
    ymin, ymax = min(ys) - PAD_M, max(ys) + PAD_M
    sx, sy = xmax - xmin, ymax - ymin
    texel = max(TEXEL_M, max(sx, sy) / MAX_PX)
    w = int(math.ceil(sx / texel / 4.0)) * 4
    h = int(math.ceil(sy / texel / 4.0)) * 4
    w, h = pow2(w), pow2(h)  # tools/asset_factory.py validate wants power-of-two sides: the rect grows to +x/+y
    sx, sy = w * texel, h * texel  # the rect matches whole texels
    log("rect blender x %.1f..%.1f y %.1f..%.1f, %d x %d px, %.3f m/texel" % (xmin, xmin + sx, ymin, ymin + sy, w, h, texel))

    # Planar UV on up faces, zero-area UV on the rest, in a new layer that is active and active for render.
    by_obj = {}
    for o, i, pts in faces:
        by_obj.setdefault(o, {})[i] = pts
    for o in road:
        me = o.data
        layer = me.uv_layers.new(name="AO_WORLD")
        me.uv_layers.active = layer
        layer.active_render = True
        up = by_obj.get(o, {})
        data = layer.data
        for p in me.polygons:
            pts = up.get(p.index)
            for k, li in enumerate(p.loop_indices):
                if pts is None:
                    data[li].uv = (0.0, 0.0)
                else:
                    data[li].uv = ((pts[k].x - xmin) / sx, (pts[k].y - ymin) / sy)

    img = bpy.data.images.new("road_ao_world", w, h, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    seen = set()
    for o in road:
        for slot in o.material_slots:
            m = slot.material
            if m is None or m.name in seen:
                continue
            seen.add(m.name)
            m.use_nodes = True
            node = m.node_tree.nodes.new("ShaderNodeTexImage")
            node.name = "AO_BAKE"
            node.image = img
            m.node_tree.nodes.active = node

    occluders = add_building_occluders(LAYOUT_JSON) if LAYOUT_JSON else 0
    buried = asphalt_under_boxes(faces)
    log("occluder boxes", occluders, "asphalt faces inside a box footprint", buried)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = False
    if scene.world is None:
        scene.world = bpy.data.worlds.new("AO_WORLD")
    scene.world.light_settings.distance = AO_DISTANCE_M
    bpy.ops.object.select_all(action="DESELECT")
    for o in road:
        o.select_set(True)
    bpy.context.view_layer.objects.active = road[0]
    bpy.ops.object.bake(type="AO", target="IMAGE_TEXTURES", use_clear=True, margin=6, margin_type="EXTEND")

    png = OUT_BASE + ".png"
    # Single-channel 8-bit PNG (L8): an RGB save tripled the map in memory (2048^2: ~21 MB on the GPU instead of ~5.6 MB,
    # mobile lane 2026-12-03); the shader reads .r only. The bake buffer is written directly (save_render does not carry it).
    write_png_l8(png, img)
    px = list(img.pixels)[0::4]
    # Godot glTF space: x_g = x_b, z_g = -y_b. Blender v grows with y_b; Godot v (image top row = 0) grows with z_g:
    # v_g = 1 - (y_b - ymin) / sy = (z_g - z0) / sy with z0 = -(ymin + sy).
    meta = dict(glb=os.path.basename(IN_GLB), png=os.path.basename(png), x0=round(xmin, 4), z0=round(-(ymin + sy), 4),
                size_x=round(sx, 4), size_z=round(sy, 4), width=w, height=h, texel_m=round(texel, 4), samples=SAMPLES,
                ao_distance_m=AO_DISTANCE_M, up_min=UP_MIN, ground_drop_m=GROUND_DROP_M, occluders=occluders, asphalt_under_boxes=buried,
                road_objects=len(road), up_faces=len(faces), max_stack_m=round(stack, 3),
                ao_min=round(min(px), 3), ao_mean=round(sum(px) / len(px), 3), ao_max=round(max(px), 3))
    with open(OUT_BASE + ".json", "w", encoding="utf-8") as fh:
        json.dump(meta, fh, indent=1)
        fh.write("\n")
    print("ROAD_AO_WORLD_JSON " + json.dumps(meta), flush=True)


main()
