class_name TrackGuard
extends RefCounted
## Continuous smooth guard wall along both kerb lines of a Track, built at runtime from the track data (get_kerb_span).
## The per-chunk structure, sidewalk and building colliders have seams, step ends and box corners: the box body of a car
## caught on them and lost 80-95 % of its speed in a 15 degree scrape. This wall sits in front of all of that, is one
## unbroken mesh ribbon (Jolt removes the internal edges of a smooth mesh, so there is no ghost seam), and has no friction.
## Layer GUARD_LAYER only: the car body collides with it (ArcadeCar.BODY_MASK), wheel rays, the camera and traffic do not.

const GUARD_LAYER: int = 32  ## physics layer 6
const STEP_M: float = 4.0  ## m between wall vertices (the track's own sample spacing)
const KERB_SLACK_M: float = 0.15  ## wall face outside the kerb line when nothing stands in front of it
const RAY_HEIGHT_M: float = 0.45  ## above the line: hits the 0.55 m edge barrier
const RAY_REACH_M: float = 6.0
const WORLD_MASK: int = 1
const FRONT_GAP_M: float = 0.12  ## the wall stands this far in front of a world collider
const FRONT_GAP_NARROW_M: float = 0.2  ## same, on a road narrower than NARROW_ROAD_M (Yildirim, 9.5 m: its oblique edge barrier came within 0.1 m of the wall at 0.12)
const NARROW_ROAD_M: float = 11.0
const MIN_OFFSET_M: float = 1.5
const THICKNESS_M: float = 0.5
const BELOW_M: float = 0.6  ## wall bottom below the line height (covers a sloping sidewalk)
const ABOVE_M: float = 1.6  ## wall top above the line height (a jump over it is allowed, a scrape is not)
const SMOOTH_WINDOW: int = 1


const GUARD_DELAY_FRAMES: int = 2  ## physics frames build_soon waits after the one the colliders need, on a spread build only (a plain build and the tests that read the wall stay at one frame)


## Builds the wall a physics frame after the track is ready (the ray tests below need its colliders in the physics space), plus GUARD_DELAY_FRAMES.
static func build_soon(track: Track) -> void:
	if not track.is_inside_tree():
		return
	var delay: int = GUARD_DELAY_FRAMES if track is CityBuilder and (track as CityBuilder).spread_build else 0  # read before the wait: the track can be gone after it
	await track.get_tree().physics_frame
	for _i: int in delay:  # RoadsideNear plans on the first of these frames: the two scans (about 70 and 30 ms) get a frame each
		if not is_instance_valid(track) or not track.is_inside_tree():
			return
		await track.get_tree().physics_frame
	if is_instance_valid(track) and track.is_inside_tree():
		build(track)
		if track is CityBuilder:
			(track as CityBuilder).helper_count(-1)


## Builds the wall and adds it to track as "GuardRails". Returns it (null when the track has no line).
static func build(track: Track) -> StaticBody3D:
	if track.length <= 0.0:
		return null
	var n: int = maxi(8, roundi(track.length / STEP_M))
	var ds: float = track.length / float(n)
	var centre := PackedVector3Array()
	var right := PackedVector3Array()
	var left_off := PackedFloat32Array()  ## positive m outward on the left
	var right_off := PackedFloat32Array()  ## positive m outward on the right
	centre.resize(n)
	right.resize(n)
	left_off.resize(n)
	right_off.resize(n)
	var space: PhysicsDirectSpaceState3D = track.get_world_3d().direct_space_state
	var gap: float = FRONT_GAP_NARROW_M if track.width < NARROW_ROAD_M else FRONT_GAP_M
	for i: int in n:
		var s: float = float(i) * ds
		var t: Vector3 = track.get_tangent_at(s)
		centre[i] = track.get_point_at(s)
		right[i] = Vector3(-t.z, 0.0, t.x)
		var span: Vector2 = track.get_kerb_span(s)
		left_off[i] = _inset(space, centre[i], -right[i], -span.x + KERB_SLACK_M, gap)
		right_off[i] = _inset(space, centre[i], right[i], span.y + KERB_SLACK_M, gap)
	_smooth(left_off)
	_smooth(right_off)
	var verts := PackedVector3Array()
	_ribbon(verts, centre, right, left_off, -1.0)
	_ribbon(verts, centre, right, right_off, 1.0)
	var body := StaticBody3D.new()
	body.name = "GuardRails"
	body.collision_layer = GUARD_LAYER
	body.collision_mask = 0
	var mat := PhysicsMaterial.new()
	mat.friction = 0.0
	mat.bounce = 0.0
	body.physics_material_override = mat
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(verts)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	track.add_child(body)
	return body


## Wall distance from the line on one side: just outside the kerb line, but always in front of the first world collider a
## body-height ray meets (the edge barrier of some roads stands inside the kerb data).
static func _inset(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, kerb_m: float, gap_m: float) -> float:
	var o: float = kerb_m
	var down: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP, from - Vector3.UP * 3.0, WORLD_MASK))
	var base: Vector3 = (down["position"] as Vector3) if not down.is_empty() else from  # the line may float above the road
	var q := PhysicsRayQueryParameters3D.create(base + Vector3.UP * RAY_HEIGHT_M, base + Vector3.UP * RAY_HEIGHT_M + dir * (kerb_m + RAY_REACH_M), WORLD_MASK)
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		o = minf(o, (hit["position"] as Vector3).distance_to(q.from) - gap_m)
	return maxf(o, MIN_OFFSET_M)


## Average over the neighbours, never further out than the vertex's own value.
static func _smooth(off: PackedFloat32Array) -> void:
	var n: int = off.size()
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var sum: float = 0.0
		for k: int in range(-SMOOTH_WINDOW, SMOOTH_WINDOW + 1):
			sum += off[posmod(i + k, n)]
		out[i] = minf(sum / float(SMOOTH_WINDOW * 2 + 1), off[i])
	for i: int in n:
		off[i] = out[i]


## Closed prism strip: the face toward the road, the top and the face away from it.
static func _ribbon(verts: PackedVector3Array, centre: PackedVector3Array, right: PackedVector3Array, off: PackedFloat32Array, side: float) -> void:
	var n: int = centre.size()
	for i: int in n:
		var j: int = (i + 1) % n
		var a_in: Vector3 = centre[i] + right[i] * side * off[i]
		var b_in: Vector3 = centre[j] + right[j] * side * off[j]
		var a_out: Vector3 = centre[i] + right[i] * side * (off[i] + THICKNESS_M)
		var b_out: Vector3 = centre[j] + right[j] * side * (off[j] + THICKNESS_M)
		var lo := Vector3(0.0, -BELOW_M, 0.0)
		var hi := Vector3(0.0, ABOVE_M, 0.0)
		# inner face (normal toward the road), top, outer face; the winding follows `side` so the normals face the right way
		var q: Array = [
			[a_in + lo, b_in + lo, b_in + hi, a_in + hi],
			[a_in + hi, b_in + hi, b_out + hi, a_out + hi],
			[a_out + hi, b_out + hi, b_out + lo, a_out + lo]]
		for quad: Array in q:
			var p0: Vector3 = quad[0]
			var p1: Vector3 = quad[1]
			var p2: Vector3 = quad[2]
			var p3: Vector3 = quad[3]
			if side < 0.0:
				verts.append_array([p0, p2, p1, p0, p3, p2])
			else:
				verts.append_array([p0, p1, p2, p0, p2, p3])
