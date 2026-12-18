class_name PavementCrowd
extends Node3D
## People on the pavements along the whole lap: standing singles and chatting pairs and threes, the Taksim crowd's photo cards
## (taksim_crowd.gdshader and its atlas, as Nisantasi and Yildirim). For the districts whose pavements stayed empty
## (Dolapdere, Maslak by day, more of Yildirim). One MultiMesh per CELL_M of lap, so a frame draws two or three of them;
## Low thins the crowd and draws it nearer. Child of the track (CityBuilder): places on its first physics frame, after the
## track built its colliders.

const WORLD_MASK: int = 1  ## buildings, road and sidewalk colliders
const BODY_M: float = 0.3
const CELL_M: float = 120.0
# The atlas includes alternate coats on the same models. Space those faces and phone poses apart.
const SPECTATORS: Array[int] = [0, 1, 4, 9, 2, 5, 6, 8, 7, 3, 11, 12, 15, 14, 10, 13]
## Per hour: the card tone, the sky fill and a flat lift (the black coats). Dusk and night are lifted over the Nisantasi people (0.2 / 0.5): the first race's
## crowd stood as black cut-outs against the lit cafes (median 13 to 23 of 255, 2026-12-15 review).
const TOD_LOOK: Dictionary = {"day": [Vector3(0.95, 0.95, 0.95), 0.0, 0.0], "sunset": [Vector3(0.95, 0.9, 0.86), 0.6, 0.022], "night": [Vector3(1.0, 0.95, 0.9), 1.2, 0.034]}

@export var step_m: float = 5.0  ## one chance per side every step_m of lap
@export var density: float = 0.55  ## chance per side per step (Low: 0.6 of it)
@export var group_chance: float = 0.35  ## a spot takes two or three people who face each other
@export var from_kerb_m: Vector2 = Vector2(1.1, 3.2)  ## out from the real kerb
@export var start_clear_m: float = 30.0  ## no one this far along the lap past the start line (the grid)
@export var range_m: float = 110.0
@export var range_low_m: float = 60.0
@export var seed_value: int = 20261215

var people: Array[Dictionary] = []  ## {pos, face, scale, cell}
var _done: bool = false
var _rng := RandomNumberGenerator.new()


func _physics_process(_delta: float) -> void:
	if CityBuilder.build_pending(self):  # a spread build is still adding the colliders this reads
		return
	if _done:
		return
	_done = true
	set_physics_process(false)
	await _go()
	CityBuilder.helper_end(self)  # the grid waits for this (CityBuilder.helpers_idle)


func _go() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	await _place(track)  # a spread load gives frames back along the lap (helper_pause_physics); a plain one never suspends
	if track is CityBuilder and not track.parked_inverse.is_empty():
		_filter_parked(track.parked_inverse, track.parked_bounds)
	_build(track)


# Filter after placement to preserve the seeded layout along the rest of the route.
func _filter_parked(to_car: Array[Transform3D], bounds: AABB) -> void:
	# Half of a 0.875 m card at its largest scale (1.06), including turns.
	bounds = bounds.grow(0.47)
	for i in range(people.size() - 1, -1, -1):
		var knee: Vector3 = people[i].pos + Vector3.UP * 0.6
		for inv: Transform3D in to_car:
			if bounds.has_point(inv * knee):
				people.remove_at(i)
				break


func _place(track: Track) -> void:
	var low: bool = Settings.get_preset_id() == "low"
	var chance: float = density * (0.6 if low else 1.0)
	_rng.seed = seed_value
	var s: float = start_clear_m
	while s < track.length - 10.0:
		await CityBuilder.helper_pause_physics(self)
		for side: float in [1.0, -1.0]:
			if _rng.randf() > chance:
				continue
			_spot(track, fposmod(s + _rng.randf_range(-1.5, 1.5), track.length), side)
		s += step_m


func _spot(track: Track, s: float, side: float) -> void:
	var t: Vector3 = track.get_tangent_at(s)
	t.y = 0.0
	var right: Vector3 = t.normalized().cross(Vector3.UP) * side
	var along: Vector3 = Vector3.UP.cross(right)
	var span: Vector2 = track.get_kerb_span(s)
	var offset := _rng.randf_range(from_kerb_m.x, from_kerb_m.y)
	var out: float = (span.y if side > 0.0 else -span.x) + offset
	var centre: Vector3 = track.get_point_at(s) + right * out
	var n: int = _rng.randi_range(2, 3) if _rng.randf() < group_chance else 1
	for i: int in n:
		var p := _standing_point(track, centre + along * (float(i) - float(n - 1) * 0.5) * 0.75, s)
		if not p.is_finite():
			continue
		# a group faces its middle, a single looks at the street or along it
		var to_mid := Vector3(centre.x - p.x, 0.0, centre.z - p.z)
		var face: Vector3 = to_mid if n > 1 and to_mid.length() > 0.2 else (-right).rotated(Vector3.UP, _rng.randf_range(-1.2, 1.2))
		# Break the straight line of a pair or trio only after sampling its original pose.
		if i == 1:
			var shift := minf(0.5, (from_kerb_m.y - from_kerb_m.x) * 0.5)
			var across := shift if offset < (from_kerb_m.x + from_kerb_m.y) * 0.5 else -shift
			var stagger := _standing_point(track, Vector3(p.x, centre.y, p.z) + right * across, s)
			if stagger.is_finite():
				p = stagger
		people.append({"pos": p, "face": face.normalized(), "scale": _rng.randf_range(0.94, 1.06), "cell": int(s / CELL_M)})


func _standing_point(track: Track, p: Vector3, s: float) -> Vector3:
	var gy := _ground(p, p.y)
	if is_nan(gy) or not _off_road(track, p, 0.7, s) or _in_tunnel(p):
		return Vector3.INF
	p.y = gy
	return p if _clear(p) else Vector3.INF


## True when pos stands more than margin outside the real kerb, measured to the nearest line sample. near_s (the spot's
## progress) keeps the search to a window: without it every person scanned the whole line (seconds of load on a phone).
func _off_road(track: Track, pos: Vector3, margin: float, near_s: float) -> bool:
	var s: float = track.get_progress(pos, near_s)
	var c: Vector3 = track.get_point_at(s)
	var t: Vector3 = track.get_tangent_at(s)
	t.y = 0.0
	var lat: float = Vector3(pos.x - c.x, 0.0, pos.z - c.z).dot(t.normalized().cross(Vector3.UP))
	var span: Vector2 = track.get_kerb_span(s)
	return lat > span.y + margin or lat < span.x - margin


## Ground height under pos on the street's grade with nothing over it (no balcony or arcade), else NAN.
func _ground(pos: Vector3, ref_y: float) -> float:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var at := Vector3(pos.x, ref_y, pos.z)
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 2.5, WORLD_MASK))
	if hit.is_empty():
		return NAN
	var y: float = (hit["position"] as Vector3).y
	return y if absf(y - ref_y) < 1.0 else NAN


## True under a tunnel or an underpass: a hard ceiling 3 to 14 m above the pavement.
func _in_tunnel(pos: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 3.0, pos + Vector3.UP * 14.0, WORLD_MASK)
	q.hit_back_faces = true
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## True when no facade, pole or bollard is within BODY_M of the figure at knee and chest height.
func _clear(pos: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var body := SphereShape3D.new()
	body.radius = BODY_M
	for h: float in [0.6, 1.4]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = body
		q.transform = Transform3D(Basis(), pos + Vector3.UP * h)
		q.collision_mask = WORLD_MASK
		if not space.intersect_shape(q, 1).is_empty():
			return false
	return true


func _build(track: Track) -> void:
	var look: Array = TOD_LOOK.get(String(track.get("time_of_day")), TOD_LOOK["night"])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/istanbul_taksim/taksim_crowd.gdshader")
	mat.set_shader_parameter("atlas", load("res://assets/world/istanbul_taksim/crowd/taksim_crowd_atlas.png"))
	mat.set_shader_parameter("tone", look[0])
	mat.set_shader_parameter("fill", float(look[1]))
	mat.set_shader_parameter("lift", float(look[2]))
	mat.set_shader_parameter("side_order", true)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var cells: Dictionary = {}  # cell -> [transforms, card data]
	var ordinal := 0
	var inv: Transform3D = global_transform.affine_inverse()
	for p: Dictionary in people:
		var cell: int = int(p["cell"])
		if not cells.has(cell):
			cells[cell] = [[], []]
		var b: Basis = Basis.looking_at(-(p["face"] as Vector3), Vector3.UP)  # the card's front is +Z
		(cells[cell][0] as Array).append(inv * Transform3D(b, p["pos"]))
		var person := SPECTATORS[ordinal % SPECTATORS.size()]
		ordinal += 1
		(cells[cell][1] as Array).append(Color(float(person) / 16.0, float(p["scale"]), _rng.randf(), 0.0))
	var end_m: float = range_low_m if Settings.get_preset_id() == "low" else range_m
	for cell: int in cells:
		var xfs: Array = cells[cell][0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = xfs.size()
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for i: int in xfs.size():
			var xf: Transform3D = xfs[i]
			mm.set_instance_transform(i, xf)
			mm.set_instance_custom_data(i, (cells[cell][1] as Array)[i])
			lo = lo.min(xf.origin)
			hi = hi.max(xf.origin)
		mm.custom_aabb = AABB(lo - Vector3(3.0, 1.0, 3.0), hi - lo + Vector3(6.0, 12.0, 6.0))  # a turned card is wider than the quad's own box
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "pavement_people_%d" % cell
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.visibility_range_end = end_m
		# The existing cutout follows the sun in the shadow pass. Keep the low preset and night free of extra draws.
		if not track.scene_file_path.ends_with("/istanbul_galata.tscn") or Settings.get_preset_id() == "low" or String(track.get("time_of_day")) == "night":
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	print("[PavementCrowd] %s people %d in %d cells" % [track.name, people.size(), cells.size()])
