"""Diagnose camera framing: project the imported car bbox into the camera of a view.

Usage: blender.exe --background --factory-startup --python diag_camera.py -- <in.glb> <view>
"""
import sys

import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

sys.path.insert(0, r"C:\Users\berk\car race\.claude\worktrees\w7-vehicle\assets_src\vehicles\noctra_sable\repair")
import render_studio as RS  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:]
src, view = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
cam = RS.setup_camera(view)
bpy.context.view_layer.update()
print("CAM", tuple(round(v, 3) for v in cam.location), "rot", tuple(round(v, 3) for v in cam.rotation_euler))
pts = []
for obj in bpy.context.scene.objects:
    if obj.type == "MESH":
        for c in obj.bound_box:
            pts.append(obj.matrix_world @ Vector(c))
scene = bpy.context.scene
xs = [world_to_camera_view(scene, cam, p) for p in pts]
print("NDC x range", round(min(p.x for p in xs), 3), round(max(p.x for p in xs), 3),
      " y range", round(min(p.y for p in xs), 3), round(max(p.y for p in xs), 3),
      " z range", round(min(p.z for p in xs), 3), round(max(p.z for p in xs), 3))
print("BBOX world", [round(min(p[i] for p in pts), 2) for i in range(3)], [round(max(p[i] for p in pts), 2) for i in range(3)])
