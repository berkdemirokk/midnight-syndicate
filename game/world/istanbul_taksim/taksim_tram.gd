extends Node3D
## Taksim nostalgic tram on the Cumhuriyet / Istiklal straight (build_tram.py), like concept 03: one car standing on
## centre rails in the middle of the street, at mid-straight (s 470: 340 m after the start line, 330 m before the
## braking zone of the hairpin, the straight's curvature there is below 1/1500 m). The 10.5 m road leaves 4.05 m
## beside the body on each side; the traffic lanes (3.25 m out) clear it by 1.15 m. The rails run the whole straight.
## Rivals and the autopilot steer round it: OBSTACLE_POINTS marker nodes along its length join AIDriver's
## STATIC_OBSTACLE_GROUP (sensed like a standing traffic car). The body collides on the props layer (8), which race cars
## hit and the kerb guard's rays ignore. LOD0 (lit interior) to LOD0_END_M, LOD1 beyond; headlamp, markers,
## destination board and interior glow after dark. Built on the track's ready signal, before the drivers' setup.

const OBSTACLE: Script = preload("res://world/istanbul_taksim/taksim_obstacle.gd")
const LOD0: String = "res://assets/world/istanbul_taksim/tram/taksim_tram_lod0.glb"
const LOD1: String = "res://assets/world/istanbul_taksim/tram/taksim_tram_lod1.glb"
const TRAM_S: float = 650.0  ## track offset of the car centre (between the 20 m road-surface ray samples of test_istanbul_taksim); past the lap-1 pack (s 470 made the field brake at ~10 s)
const TRAM_LAT: float = 0.0  ## centre rails
const OBSTACLE_POINTS: Array = [-6.0, -3.0, 0.0, 3.0, 6.0]  ## m along the car: AIDriver senses points, the car is 13 m long
const SIDEWALK_LIFT_M: float = 0.0  ## the rails lie in the road
const RAIL_S0: float = 40.0  ## the rails run from here...
const RAIL_S1: float = 840.0  ## ...to here (the end of the straight)
const RAIL_GAUGE_HALF: float = 0.7175
const RAIL_W: float = 0.09
const GROOVE_W: float = 0.035  ## dark flangeway beside the inner edge of each rail
const RAIL_STEP_M: float = 4.0
const RAIL_LIFT_M: float = 0.012  ## above the road surface (no z-fight with the wet road)
const LOD0_END_M: Dictionary = {"high": 60.0, "medium": 60.0, "low": 45.0}
const LOD1_END_M: float = 700.0
const PROPS_LAYER: int = 8
## per material: albedo, roughness, metallic, emission colour, emission per time of day [day, sunset, night]
const LOOK: Dictionary = {
	"M_Tram_Red": [Color(0.5, 0.04, 0.035), 0.32, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Tram_Cream": [Color(0.86, 0.8, 0.66), 0.4, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Tram_Dark": [Color(0.09, 0.09, 0.1), 0.6, 0.2, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Iron_Black": [Color(0.06, 0.06, 0.07), 0.5, 0.6, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Brass": [Color(0.75, 0.56, 0.25), 0.3, 0.9, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Tram_Glass": [Color(0.05, 0.07, 0.08, 0.3), 0.05, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Tram_Lamp": [Color(1.0, 0.8, 0.55), 0.5, 0.0, Color(1.0, 0.72, 0.42), [0.4, 2.4, 4.0]],
	"M_Tram_Head": [Color(1.0, 0.96, 0.88), 0.2, 0.0, Color(1.0, 0.93, 0.8), [1.0, 5.0, 8.0]],
	"M_Tram_Tail": [Color(0.9, 0.08, 0.04), 0.3, 0.0, Color(1.0, 0.08, 0.03), [0.6, 2.0, 3.0]],
	"M_Tram_Wood": [Color(0.36, 0.24, 0.15), 0.55, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Tram_Interior": [Color(0.85, 0.77, 0.6), 0.7, 0.0, Color(1.0, 0.72, 0.42), [0.0, 0.8, 1.8]],  # 2700 K glow, concept 03
	"M_Tram_Seat": [Color(0.32, 0.1, 0.07), 0.6, 0.0, Color(1.0, 0.6, 0.4), [0.0, 0.15, 0.3]],
	"M_Tram_People": [Color(0.16, 0.14, 0.13), 0.8, 0.0, Color(1.0, 0.75, 0.55), [0.0, 0.05, 0.08]],
	"M_Rail": [Color(0.55, 0.55, 0.56), 0.3, 0.9, Color(0, 0, 0), [0.0, 0.0, 0.0]],
}

var tram_xf: Transform3D  ## for tests
var rail_length_m: float = 0.0
var lods: int = 0


func _ready() -> void:
	var p: Node = get_parent()
	if p != null and not p.is_node_ready():
		p.ready.connect(_build, CONNECT_ONE_SHOT)
	else:
		call_deferred("_build")


func _build() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	var preset: String = Settings.get_preset_id()
	var tod: String = String(track.get("time_of_day")) if track.get("time_of_day") != null else "night"
	var ti: int = {"day": 0, "sunset": 1}.get(tod, 2)
	_build_rails(track)
	var c: Vector3 = track.get_point_at(TRAM_S)
	var t: Vector3 = track.get_tangent_at(TRAM_S)
	t = Vector3(t.x, 0.0, t.z).normalized()
	var right := Vector3(-t.z, 0.0, t.x)
	tram_xf = Transform3D(Basis(t, Vector3.UP, right), c + right * TRAM_LAT + Vector3.UP * (SIDEWALK_LIFT_M + RAIL_LIFT_M))
	_add_lod(LOD0, "TramLOD0", 0.0, float(LOD0_END_M.get(preset, 65.0)), ti)
	_add_lod(LOD1, "TramLOD1", float(LOD0_END_M.get(preset, 65.0)), LOD1_END_M, ti)
	var body := StaticBody3D.new()
	body.name = "TramBody"
	body.collision_layer = PROPS_LAYER
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(13.0, 3.2, 2.4)
	cs.shape = box
	cs.position = Vector3(0.0, 1.9, 0.0)
	body.add_child(cs)
	body.transform = tram_xf
	add_child(body)
	for a: float in OBSTACLE_POINTS:
		var o: Node3D = OBSTACLE.new()
		o.name = "AIObstacle%d" % int(a)
		o.s = fposmod(TRAM_S + a, track.length)
		o.position = tram_xf.origin + tram_xf.basis.x * a
		o.add_to_group(AIDriver.STATIC_OBSTACLE_GROUP)
		add_child(o)
	print("[TAKSIM_TRAM] lods=%d rails_m=%.0f s=%.0f lat=%.1f preset=%s tod=%s" % [lods, rail_length_m, TRAM_S, TRAM_LAT, preset, tod])


func _add_lod(path: String, nm: String, begin: float, end: float, ti: int) -> void:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return
	var root: Node = scene.instantiate()
	var found: Array = root.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty():
		root.free()
		return
	var src: MeshInstance3D = found[0]
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = src.mesh
	mi.transform = tram_xf * src.transform
	for i: int in mi.mesh.get_surface_count():
		var sm: Material = mi.mesh.surface_get_material(i)
		mi.set_surface_override_material(i, _material(sm.resource_name if sm != null else "", ti))
	mi.visibility_range_begin = begin
	mi.visibility_range_end = end
	mi.visibility_range_begin_margin = 6.0 if begin > 0.0 else 0.0
	mi.visibility_range_end_margin = 6.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	# sun shadow only: at night every shadowed street omni re-drew LOD0 (+128k prims on the High spot frame)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if begin == 0.0 and ti == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	root.free()
	lods += 1


func _material(mat_name: String, ti: int) -> StandardMaterial3D:
	var look: Array = LOOK.get(mat_name, [Color(0.5, 0.5, 0.5), 0.6, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]])
	var m := StandardMaterial3D.new()
	m.resource_name = mat_name
	m.albedo_color = look[0]
	m.roughness = float(look[1])
	m.metallic = float(look[2])
	m.vertex_color_use_as_albedo = mat_name != "M_Tram_Glass"  # baked AO
	var e: float = float((look[4] as Array)[ti])
	if e > 0.0:
		m.emission_enabled = true
		m.emission = look[3]
		m.emission_energy_multiplier = e
	if mat_name == "M_Tram_Glass":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.metallic_specular = 0.8
	return m


## Two thin steel strips inset in the road along the straight, at the tram's gauge, one mesh (one draw).
func _build_rails(track: Track) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for g: float in [-RAIL_GAUGE_HALF, RAIL_GAUGE_HALF]:
		var s: float = RAIL_S0
		var prev: Array = []
		while s <= RAIL_S1 + 0.01:
			var c: Vector3 = track.get_point_at(s)
			var t: Vector3 = track.get_tangent_at(s)
			t = Vector3(t.x, 0.0, t.z).normalized()
			var right := Vector3(-t.z, 0.0, t.x)
			var mid: Vector3 = c + right * (TRAM_LAT + g) + Vector3.UP * (SIDEWALK_LIFT_M + RAIL_LIFT_M)
			var a: Vector3 = mid - right * RAIL_W * 0.5
			var b: Vector3 = mid + right * RAIL_W * 0.5
			var inner: float = -signf(g)  # toward the track centre
			var ga: Vector3 = mid + right * inner * RAIL_W * 0.5 - Vector3.UP * 0.004
			var gb: Vector3 = ga + right * inner * GROOVE_W
			if not prev.is_empty():
				st.set_color(Color.WHITE)
				_up_quad(st, prev[0], prev[1], b, a)
				st.set_color(Color.BLACK)  # groove: vertex colour picks the dark flangeway
				_up_quad(st, prev[2], prev[3], gb, ga)
			prev = [a, b, ga, gb]
			s += RAIL_STEP_M
		rail_length_m += RAIL_S1 - RAIL_S0
	var mi := MeshInstance3D.new()
	mi.name = "Rails"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true  # white rail head, black groove
	m.albedo_color = Color(0.78, 0.78, 0.8)
	m.metallic = 1.0
	m.roughness = 0.16  # polished head: catches the lamps as a thin specular line
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Two triangles of the quad p0 p1 p2 p3, each wound so its front face looks up (Godot fronts are clockwise seen from
## the viewer). With culling off a back-facing road strip gets its normal flipped down and reads dark.
func _up_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	for tri: Array in [[p0, p1, p2], [p0, p2, p3]]:
		var v0: Vector3 = tri[0]
		var v1: Vector3 = tri[1]
		var v2: Vector3 = tri[2]
		if (v1 - v0).cross(v2 - v0).y > 0.0:
			var tmp: Vector3 = v1
			v1 = v2
			v2 = tmp
		st.add_vertex(v0)
		st.add_vertex(v1)
		st.add_vertex(v2)
