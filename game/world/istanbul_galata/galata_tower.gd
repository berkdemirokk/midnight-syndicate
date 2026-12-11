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
			(mi as MeshInstance3D).mesh = spire_mesh((mi as MeshInstance3D).mesh)
			_style(mi as MeshInstance3D, i)
	add_child(_arcade_ring(0.0, float(LOD_RANGES[2][1])))
	_lights.append(_light("FrontFlood", Vector3(0.0, 7.0, -15.0), 34.0))
	_lights.append(_light("GalleryFlood", Vector3(0.0, 41.0, -13.0), 30.0))
	_floodlit_look()
	set_night(_night)


## The tower as the skyline of the street: only the far LOD, scaled up and set on the line of sight down the race-day
## street (the chase view 10 s after GO), so the tower reads over the roofs. The square, trees and lights stay with the
## real tower on its square. Visible from SKY_NEAR_M to SKY_RANGE_M; no lights (the shader's night floodlight is enough).
const SKY_RANGE_M: float = 2600.0
const SKY_NEAR_M: float = 400.0  ## the copy is hidden nearer than this (the road passes 118 m from it near s 108)
const SKY_SLENDER: float = 0.84  ## width over height scale of the skyline copy
## The kit's 9 m lead dome becomes the tall pointed cone of the concept: dome vertices are lifted onto a cone over the
## same rim by their distance from the axis (the dome normals are rebuilt by Landmarks.smooth_dome_mesh), and the
## lantern and finial ride up with the apex. Model metres of landmark_tower_v2.
const DOME_BASE_Y: float = 56.0
const DOME_RIM_M: float = 8.5
const CONE_H_M: float = 19.0
const DOME_TOP_Y: float = 65.0
## The lit arcade under the cone (concept: a ring of amber arches): a bare cylinder just proud of the arcade piers
## (r 7.0 - 7.7 between the gallery at 49 m and the cornice at 55 m), the arches drawn by galata_arcade.gdshader.
const ARCADE_R_M: float = 7.8
const ARCADE_Y0: float = 49.5
const ARCADE_Y1: float = 54.6
const ARCADE_SHADER: Shader = preload("res://world/istanbul_galata/galata_arcade.gdshader")
const CONE_SHADER: Shader = preload("res://world/istanbul_galata/galata_cone.gdshader")
var _arcade: ShaderMaterial = null


func setup_skyline(at: Vector3, yaw: float, tower_scale: float) -> void:
	flood_height_m = 22.0  # shader heights are model metres, so the scaled copy grades the same
	flood_floor = 0.25
	# narrower than tall: the uniform copy read as a stout lighthouse next to the concept's slender shaft
	global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(tower_scale * SKY_SLENDER, tower_scale, tower_scale * SKY_SLENDER)), at)
	var root: Node3D = (load(TOWER_DIR + TOWER_LODS[2]) as PackedScene).instantiate() as Node3D
	add_child(root)
	for mi: Node in root.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).mesh = spire_mesh((mi as MeshInstance3D).mesh)
		_style(mi as MeshInstance3D, 2)
		(mi as MeshInstance3D).visibility_range_begin = SKY_NEAR_M  # hidden when close: the far LOD at 2.2x is only for the distance
		(mi as MeshInstance3D).visibility_range_end = SKY_RANGE_M
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arcade_ring(SKY_NEAR_M, SKY_RANGE_M))
	_floodlit_look()
	set_night(_night)


## Concept 02_Galata: the tower is the warm focal point of the night street, floodlit to the cap (not the mosque's
## grazing fade), the arcade under the cap glowing amber and the lead cone a cool lit grey against the blue sky.
## Only this tower's own materials (Landmarks keeps one set per instance); by day the cone is dark lead, not mosque copper.
func _floodlit_look() -> void:
	for surface: String in _materials:
		var m: ShaderMaterial = _materials[surface]
		match surface:
			"M_Stone":  # floodlit lavender-white, brighter than the street (1.35 read as a dull silo); the salmon arcade stays the hot spot
				m.set_shader_parameter("flood", 1.85)
				m.set_shader_parameter("flood_floor", 0.5)
				m.set_shader_parameter("glow_color", Color(0.95, 0.8, 0.88))
				m.set_shader_parameter("night_tint", Vector3(0.86, 0.82, 0.92))
			"M_Glass":
				m.set_shader_parameter("glow", 4.2)
				m.set_shader_parameter("glow_color", Color(1.0, 0.42, 0.3))
			"M_Dome":  # ribbed slate lead with a warm rim at its foot (a flat grey cone before)
				m.shader = CONE_SHADER
				m.set_shader_parameter("base_y", DOME_BASE_Y)
				m.set_shader_parameter("cone_h", CONE_H_M)


## Copy of a tower mesh with the dome as a cone (CONE_H_M over the same rim) and the lantern and finial on its apex.
static func spire_mesh(src: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i: int in src.get_surface_count():
		var arrays: Array = src.surface_get_arrays(i)
		var mat: Material = src.surface_get_material(i)
		var surface: String = mat.resource_name if mat != null else ""
		if surface in [DOME_MATERIAL, "M_Lamp", "M_Iron", "M_Stone", "M_Glass"]:
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for k: int in v.size():
				var p: Vector3 = v[k]
				if surface == DOME_MATERIAL:
					p.y = DOME_BASE_Y + CONE_H_M * (1.0 - clampf(Vector2(p.x, p.z).length() / DOME_RIM_M, 0.0, 1.0))
				elif surface in ["M_Stone", "M_Glass"]:
					if p.y > DOME_BASE_Y + 1.0:  # LOD0's dormers on the dome: pulled inside the cone
						var r_max: float = maxf(DOME_RIM_M * (1.0 - (p.y - DOME_BASE_Y) / CONE_H_M) - 0.3, 0.0)
						var r: float = Vector2(p.x, p.z).length()
						if r > r_max:
							p.x *= r_max / r
							p.z *= r_max / r
				elif p.y > DOME_TOP_Y - 1.0:  # the apex lantern and finial (LOD0's gallery lamps stay)
					p.y += DOME_BASE_Y + CONE_H_M - DOME_TOP_Y
				v[k] = p
			arrays[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(src.surface_get_primitive_type(i), arrays)
		out.surface_set_material(i, mat)
	return out


## The arcade ring, visible from near_m to far_m (one draw, unshaded).
func _arcade_ring(near_m: float, far_m: float) -> MeshInstance3D:
	if _arcade == null:
		_arcade = ShaderMaterial.new()
		_arcade.shader = ARCADE_SHADER
		_arcade.set_shader_parameter("band_h", ARCADE_Y1 - ARCADE_Y0)
	var cyl := CylinderMesh.new()
	cyl.top_radius = ARCADE_R_M
	cyl.bottom_radius = ARCADE_R_M
	cyl.height = ARCADE_Y1 - ARCADE_Y0
	cyl.radial_segments = 48
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	var mi := MeshInstance3D.new()
	mi.name = "ArcadeRing"
	mi.mesh = cyl
	mi.material_override = _arcade
	mi.position = Vector3(0.0, (ARCADE_Y0 + ARCADE_Y1) * 0.5, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_begin = near_m
	mi.visibility_range_end = far_m
	return mi


func set_night(amount: float) -> void:
	super(amount)
	if _arcade != null:
		_arcade.set_shader_parameter("night", _night)


## World position of the gallery level (for cameras and tests).
func tower_centre() -> Vector3:
	return to_global(Vector3(0.0, GALLERY_Y, 0.0))
