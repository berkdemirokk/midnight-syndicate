class_name TrackGuard
extends RefCounted
## Continuous smooth guard wall along both kerb lines of a Track, built at runtime from the track data (get_kerb_span).
## The per-chunk structure, sidewalk and building colliders have seams, step ends and box corners: the box body of a car
## caught on them and lost 80-95 % of its speed in a 15 degree scrape. This wall sits in front of all of that, is one
## unbroken mesh ribbon (Jolt removes the internal edges of a smooth mesh, so there is no ghost seam), and has no friction.
## Layer GUARD_LAYER only: the car body collides with it (ArcadeCar.BODY_MASK), wheel rays, the camera and traffic do not.

const GUARD_LAYER: int = 32  ## physics layer 6
const STEP_M: float = 4.0  ## m between wall vertices (the track's own sample spacing)
const OUTSET_M: float = -0.4  ## wall face distance outside the kerb line, negative = inside it: the edge barrier of bogaz starts at the kerb and the span data is only good to a few dm, so the wall stands clearly in front
const THICKNESS_M: float = 0.5
const BELOW_M: float = 0.6  ## wall bottom below the line height (covers a sloping sidewalk)
const ABOVE_M: float = 1.6  ## wall top above the line height (a jump over it is allowed, a scrape is not)
const WIDEN_WINDOW: int = 0  ## samples either side: the wall is never closer to the road than any of them
const SMOOTH_WINDOW: int = 1
const MAX_STEP_M: float = 1.5  ## largest change of the wall offset between two vertices (the track data steps at most 0.5 m per 4 m)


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
	for i: int in n:
		var s: float = float(i) * ds
		var t: Vector3 = track.get_tangent_at(s)
		centre[i] = track.get_point_at(s)
		right[i] = Vector3(-t.z, 0.0, t.x)
		var span: Vector2 = track.get_kerb_span(s)
		left_off[i] = -span.x + OUTSET_M
		right_off[i] = span.y + OUTSET_M
	_conservative(left_off)
	_conservative(right_off)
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


## Widen to the outermost neighbour, limit the change per vertex (only ever outward), then smooth. The wall may sit
## further out than the kerb, never further in.
static func _conservative(off: PackedFloat32Array) -> void:
	var n: int = off.size()
	var wide := PackedFloat32Array()
	wide.resize(n)
	for i: int in n:
		var m: float = off[i]
		for k: int in range(-WIDEN_WINDOW, WIDEN_WINDOW + 1):
			m = maxf(m, off[posmod(i + k, n)])
		wide[i] = m
	for _pass: int in 2:  # two laps so the wrap-around seam settles
		for i: int in n * 2:
			var a: int = i % n
			var b: int = (i + 1) % n
			wide[b] = maxf(wide[b], wide[a] - MAX_STEP_M)
		for i: int in n * 2:
			var a: int = (n - (i % n)) % n
			var b: int = posmod(a - 1, n)
			wide[b] = maxf(wide[b], wide[a] - MAX_STEP_M)
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var sum: float = 0.0
		for k: int in range(-SMOOTH_WINDOW, SMOOTH_WINDOW + 1):
			sum += wide[posmod(i + k, n)]
		out[i] = maxf(sum / float(SMOOTH_WINDOW * 2 + 1), off[i])  # smoothing may not pull the wall inside the kerb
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
			if side > 0.0:
				verts.append_array([p0, p2, p1, p0, p3, p2])
			else:
				verts.append_array([p0, p1, p2, p0, p2, p3])
