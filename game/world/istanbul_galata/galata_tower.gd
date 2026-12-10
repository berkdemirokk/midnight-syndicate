class_name GalataTower
extends Landmarks
## Kule Meydani: the round stone watchtower of the Karakoy - Galata track on its paved square, inside the right-hand
## bend of the cobbled street (the layout leaves that side unbuilt). Built by
## assets_src/world/tracks/istanbul_galata/build_tower.py with the mosque kit's surfaces, so Landmarks styles it
## (materials, LOD ranges, mirror copy, night floodlight). Scenery only: the road's own walls keep cars off the square.

## v2 kit (assets_src/world/kit_landmarks/build_tower_v2.py, 2026-12-07): stone courses as rings, set-in windows, an open
## gallery with a parapet, 67 m. Same surface names as the mosque kit.
const TOWER_DIR: String = "res://assets/world/kits/landmarks/"
const TOWER_LODS: PackedStringArray = ["landmark_tower_v2_lod0.glb", "landmark_tower_v2_lod1.glb", "landmark_tower_v2_lod2.glb"]
const TOWER_S_M: float = 1080.0  ## metres along the racing line: the middle of the no-build stretch in the layout config
const TOWER_LAT_M: float = 38.0  ## tower axis right of the road; the square (26 m radius) ends at the pavement
const GALLERY_Y: float = 39.0  ## the arcade behind the gallery: tower_centre() for cameras and tests


func setup(track: Track) -> void:
	placed_s = TOWER_S_M
	# warm-white grazing floods like the mosque (2026-12-08): bright at the base, the shaft fading toward the gallery,
	# whose own flood lights the arcade; 22 m fall-off for a 67 m tower
	flood_height_m = 22.0
	flood_floor = 0.25
	var c: Vector3 = track.get_point_at(placed_s)
	var t: Vector3 = track.get_tangent_at(placed_s)
	t.y = 0.0
	t = t.normalized()
	var r: Vector3 = t.cross(Vector3.UP)
	global_transform = Transform3D(Basis(t, Vector3.UP, r), c + r * TOWER_LAT_M)  # the door (local -Z) faces the road
	for i: int in TOWER_LODS.size():
		var root: Node3D = (load(TOWER_DIR + TOWER_LODS[i]) as PackedScene).instantiate() as Node3D
		add_child(root)
		for mi: Node in root.find_children("*", "MeshInstance3D", true, false):
			_style(mi as MeshInstance3D, i)
	_lights.append(_light("FrontFlood", Vector3(0.0, 7.0, -15.0), 34.0))
	_lights.append(_light("GalleryFlood", Vector3(0.0, 41.0, -13.0), 30.0))
	set_night(_night)


## The tower as the skyline of the street: only the far LOD, scaled up and set on the line of sight down the race-day
## street (the chase view 10 s after GO), so the tower reads over the roofs. The square, trees and lights stay with the
## real tower on its square. Visible from SKY_NEAR_M to SKY_RANGE_M; no lights (the shader's night floodlight is enough).
const SKY_RANGE_M: float = 2600.0
const SKY_NEAR_M: float = 400.0  ## the copy is hidden nearer than this (the road passes 118 m from it near s 108)


func setup_skyline(at: Vector3, yaw: float, tower_scale: float) -> void:
	flood_height_m = 22.0  # shader heights are model metres, so the scaled copy grades the same
	flood_floor = 0.25
	global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * tower_scale), at)
	var root: Node3D = (load(TOWER_DIR + TOWER_LODS[2]) as PackedScene).instantiate() as Node3D
	add_child(root)
	for mi: Node in root.find_children("*", "MeshInstance3D", true, false):
		_style(mi as MeshInstance3D, 2)
		(mi as MeshInstance3D).visibility_range_begin = SKY_NEAR_M  # hidden when close: the far LOD at 2.2x is only for the distance
		(mi as MeshInstance3D).visibility_range_end = SKY_RANGE_M
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_night(_night)


## World position of the gallery level (for cameras and tests).
func tower_centre() -> Vector3:
	return to_global(Vector3(0.0, GALLERY_Y, 0.0))
