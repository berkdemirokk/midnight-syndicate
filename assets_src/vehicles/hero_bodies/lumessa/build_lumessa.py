"""Lumessa (kestrel_vanta): the full source car, built from parameters (lumessa.json), nothing taken from another model.
Body = SubD quad cage (platform_body.py), parts by ray casts (lumessa_parts.py), wheels = wheels.py (five twisted spokes).
blender -b --factory-startup --python build_lumessa.py -- <lumessa.json> <out.glb> [render_dir]
Writes the source GLB that assets_src/pipeline/prepare_vehicle.py turns into the game LODs."""
import json
import math
import os
import sys

import bmesh
import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lumessa_parts as LP  # noqa: E402
import platform_body as PB  # noqa: E402
import platform_parts as PP  # noqa: E402
import wheels as W  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:]
cfg_path, out_glb = argv[0], argv[1]
render_dir = argv[2] if len(argv) > 2 else None
bpy.ops.wm.read_factory_settings(use_empty=True)
cfg = json.load(open(cfg_path))
P = PB.Platform(cfg)
mats = PP.materials()

body = PB.build_cage(P)
PB.subdivide(body, cfg["subd_levels"])
PB.warp_ends(body, P)
wheel_pos = [tuple(w) for w in cfg["wheels"]]
lip, liner = PB.arches_with_lip(body, wheel_pos, cfg["arch"]["radius_pad"], cfg["arch"]["width"], lip=cfg["arch"].get("lip"))
surf = PP.Surface(body)  # the uncut body: every part is placed against it
ilip, tray = LP.cut_openings(body, LP.opening_specs(P), mats, turn_n=cfg.get("lip_turn_n", 24))
bpy.ops.object.select_all(action="DESELECT")
for o in (body, lip, ilip):
    o.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = "Body"
body.data.materials.clear()
body.data.materials.append(mats["M_Paint"])
liner.name = "Arch_Liner"
liner.data.materials.append(mats["Arch"])

# the flat underside is never seen and was a fifth of the body triangles: drop it, a coarse floor plate closes the car
ubm = bmesh.new()
ubm.from_mesh(body.data)
ubm.normal_update()
zb = cfg["curves"]["z_bottom"][3][1]
# only where the floor plate reaches (build_floor: L - 0.7 long about y 0): the nose bottom is as low as the floor now
under = [f for f in ubm.faces if f.normal.z < -0.97 and f.calc_center_median().z < zb + 0.02 and abs(f.calc_center_median().y) < 0.5 * (P.L - 0.7)]
print("UNDERSIDE faces dropped", len(under))
bmesh.ops.delete(ubm, geom=under, context="FACES")
ubm.to_mesh(body.data)
ubm.free()
floor = PP.build_floor(P, mats, cfg["curves"]["z_bottom"][3][1] + 0.002)

glass = PP.split_glazing(body, cfg["glazing"], mats)
inner_glass = LP.double_glass(glass, mats)
bpy.ops.object.select_all(action="DESELECT")
for o in (glass, inner_glass):
    o.select_set(True)
bpy.context.view_layer.objects.active = glass
bpy.ops.object.join()
glass.name = "Glass"
roof = LP.split_region(body, cfg["roof"], "Roof", mats["RoofGloss"])
parts = LP.build_front(surf, P, mats) + LP.build_rear(surf, P, mats)
parts.append(floor)
parts.append(LP.build_mirrors(surf, P, mats))
parts.append(LP.build_gaps(surf, P, mats, cfg["door_loop"], cfg.get("top_loops", ()), cfg.get("gap_lift", 0.0015)))
parts.append(LP.build_interior(P, mats))
if cfg.get("intake_fins", True):  # slats across the side scoop (off: the scoop reads as one deep dark duct)
    parts.append(LP.build_intake_fins(surf, P, mats))

fx, fw, fh = cfg["wheel_parts"]["front"]
rx, rw, rh = cfg["wheel_parts"]["rear"]
(_, fy, fr), (_, ry, rr) = cfg["wheels"][0], cfg["wheels"][2]
W.WHEELS.clear()
W.WHEELS.update({
    "wheel_FL": (fx, fy, fr, fw, fh, False), "wheel_FR": (-fx, fy, fr, fw, fh, False),
    "wheel_RL": (rx, ry, rr, rw, rh, True), "wheel_RR": (-rx, ry, rr, rw, rh, True),
})
wheels, brakes = W.build_all(mats)
discs = [W.build_disc(n, mats["M_WheelDisc"]) for n in W.WHEELS]
for o in wheels + brakes + discs:
    o.name = o.name[0].upper() + o.name[1:]  # Wheel_FL, Brake_FL: the names prepare_vehicle reads
    for p in o.data.polygons:
        p.use_smooth = True
    # smooth only across gentle edges: the kestrel_gtr builder smoothed everything, so a flat brake disc (its quads span the
    # whole plate) met its rim band in averaged normals and read as a dome in the game
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > math.radians(35.0):
            e.smooth = False
    bm.to_mesh(o.data)
    bm.free()

objs = [o for o in bpy.data.objects if o.type == "MESH"]
for m in list(mats.values()):  # source names must not collide with the engine names prepare_vehicle creates
    m.name = "S_" + m.name
for o in objs:
    o.data.name = "src_" + o.name
tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
print("TRIS", json.dumps(tris), "total", sum(tris.values()))
os.makedirs(os.path.dirname(os.path.abspath(out_glb)), exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=out_glb, export_format="GLB", use_selection=True, export_apply=True,
                          export_normals=True, export_materials="EXPORT")
print("SOURCE", out_glb, os.path.getsize(out_glb))
print("LUMESSA_SOURCE_DONE")
