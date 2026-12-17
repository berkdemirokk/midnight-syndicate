class_name Roadblock
extends Node3D
## Barrier props across a race road, built by PursuitMode.try_roadblock at heat 3+. Each barrier is a StaticBody3D,
## so car physics stop on it. The layout always leaves one lane open. No barrier is built when a car is
## within CLEAR_M of it.

const BARRIER_WIDTH_M: float = 2.0  ## across the road: the 4 m event kit barrier scaled to half its length on X
const BARRIER_MODEL_M: float = 4.0  ## length of the event kit barrier as modelled
const KIT_BARRIER: String = "res://assets/world/kits/event/event_barrier_%d.glb"  ## 1 and 2 only: row 0 lies outside the board_sponsor band (renders as bare concrete)
const BOARD_SHADER: Shader = preload("res://shaders/board_sponsor.gdshader")
const BOARD_ATLAS: String = "res://assets/world/kits/event_photo/sponsor_boards_atlas.jpg"
const BARRIER_DEPTH_M: float = 0.6
const BARRIER_HEIGHT_M: float = 0.8
const BARRIER_SPACING_M: float = 2.0  ## barriers touch, as a jersey line does
const EDGE_MARGIN_M: float = 1.0  ## gap between the left kerb line and the first barrier
const OPEN_LANE_M: float = 3.0
const EASY_LANE_M: float = OPEN_LANE_M + BARRIER_WIDTH_M
const MIN_BARRIERS: int = 2
const MAX_BARRIERS: int = 6  ## 3 until 2026-12-15: on a 14 m road three boards left 8 m open, five leave a 4 m gap
const CAR_BEHIND_M: float = 3.5  ## parked cars stand this far behind the line, at its two ends
const CAR_YAW_RAD: float = 0.6  ## and turn this far in, a V across the road
const CAR_GAP_SHIFT_M: float = 1.3  ## inset the angled patrols from both ends of the barrier row
const AHEAD_M: PackedFloat32Array = [150.0, 175.0, 200.0]
const APPROACH_CLEARANCE_M: float = 50.0  ## room to line up and leave the open lane
const BRAKING_S: float = 2.5  ## allow a later arrival when braking into bends
const MIN_APPROACH_MS: float = 20.0  ## bound the prediction horizon for a slow or reversing player
const CLEAR_M: float = 12.0  ## no car this close to any barrier

var gap_lateral: float = 0.0  ## metres right of the racing line to the middle of the open lane
var gap_width: float = OPEN_LANE_M
var gap_on_left: bool = false  ## side of the road, independent of an off-centre racing line
var progress: float = 0.0  ## track progress of the barrier line
var car_spots: Array[Transform3D] = []  ## world transforms for the two parked police cars (car origin on the road, nose along the travel direction)


## Placement and steering must agree on how far an oncoming car can travel before the exit.
static func exit_margin(traffic_ms: float) -> float:
	return APPROACH_CLEARANCE_M + BRAKING_S * maxf(-traffic_ms, 0.0)


## Lateral centres of the barriers (m, positive = right). Empty when no layout leaves OPEN_LANE_M open on the right,
## or on the left when mirror is true (the same layout flipped).
static func layout(width: float, mirror: bool = false, easy: bool = false) -> PackedFloat32Array:
	for n: int in range(MAX_BARRIERS, MIN_BARRIERS - 1, -1):
		var offsets := PackedFloat32Array()
		for k: int in n:
			offsets.append(-width * 0.5 + EDGE_MARGIN_M + float(k) * BARRIER_SPACING_M)
		var right_edge: float = offsets[n - 1] + BARRIER_WIDTH_M * 0.5
		if width * 0.5 - right_edge >= (EASY_LANE_M if easy else OPEN_LANE_M):
			if mirror:
				for k: int in n:
					offsets[k] = -offsets[k]
			return offsets
	return PackedFloat32Array()


## Null when the road has no layout or a car is within CLEAR_M of a barrier. Positions are world space. mirror leaves
## the open lane on the left.
static func build(track: Track, s: float, car_positions: PackedVector3Array, mirror: bool = false, easy: bool = false) -> Roadblock:
	var span: Vector2 = track.get_road_span(s)  # kerb lines relative to the line, which need not be the road centre
	var offsets: PackedFloat32Array = layout(span.y - span.x, mirror, easy)
	if offsets.is_empty():
		return null
	var mid: float = (span.x + span.y) * 0.5
	var centre: Vector3 = track.get_point_at(s)
	var t: Vector3 = track.get_tangent_at(s)
	var right: Vector3 = Vector3(-t.z, 0.0, t.x)
	var orient: Basis = Basis(right, Vector3.UP, -t)  ## local X across the road, local +Z (road face) toward the traffic
	var spots: PackedVector3Array = PackedVector3Array()
	for lat: float in offsets:
		var p: Vector3 = centre + right * (mid + lat)
		for c: Vector3 in car_positions:
			if c.distance_to(p) < CLEAR_M:
				return null
		spots.append(p)
	var rb := Roadblock.new()
	rb.progress = s
	rb.gap_on_left = mirror
	var edge: float = mid + offsets[-1] + (-0.5 if mirror else 0.5) * BARRIER_WIDTH_M
	var kerb: float = span.x if mirror else span.y
	rb.gap_lateral = (edge + kerb) * 0.5
	rb.gap_width = absf(kerb - edge)
	for k: int in spots.size():
		rb.add_child(_barrier(orient, spots[k], k))
	rb.car_spots = _patrol_spots(spots, t)
	return rb


static func _patrol_spots(spots: PackedVector3Array, forward: Vector3) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var behind := forward * CAR_BEHIND_M
	if spots.size() == 2:
		result.append(Transform3D(Basis.looking_at(forward), spots[0].lerp(spots[1], 0.5) + behind))
		return result
	# A 4.8 x 1.9 m car at 0.6 rad occupies 4.3 m across the road. Keep short rows parallel.
	var angled := spots.size() >= 5
	for k: int in [0, spots.size() - 1]:
		var inward := (spots[spots.size() - 1 - k] - spots[k]).normalized()
		var heading := forward * cos(CAR_YAW_RAD) + inward * sin(CAR_YAW_RAD) if angled else forward
		var shift := CAR_GAP_SHIFT_M if angled else 0.18
		result.append(Transform3D(Basis.looking_at(heading), spots[k] + behind + inward * shift))
	return result


## Event kit barrier (concrete jersey with sponsor boards), scaled to BARRIER_WIDTH_M across the road. Its origin sits
## on the road; the box collider stands on it, so car physics stop on the barrier.
static func _barrier(orient: Basis, p: Vector3, k: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.transform = Transform3D(orient, p)
	var model: Node3D = (load(KIT_BARRIER % (1 + k % 2)) as PackedScene).instantiate() as Node3D
	model.scale = Vector3(BARRIER_WIDTH_M / BARRIER_MODEL_M, 1.0, 1.0)
	var board := ShaderMaterial.new()
	board.shader = BOARD_SHADER
	board.set_shader_parameter("boards", load(BOARD_ATLAS))
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = board
	body.add_child(model)
	var shape := BoxShape3D.new()
	shape.size = Vector3(BARRIER_WIDTH_M, BARRIER_HEIGHT_M, BARRIER_DEPTH_M)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0.0, BARRIER_HEIGHT_M * 0.5, 0.0)
	body.add_child(col)
	return body
