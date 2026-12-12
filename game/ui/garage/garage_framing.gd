class_name GarageFraming
extends RefCounted
## Garage camera framing (2026-12-12): the car's real silhouette, projected through the real pinhole camera, is fitted to
## the HUD's free rect (GarageHud.car_rect() with the iPhone safe area taken out).
##   fit    camera distance (and a look shift that centres the box) is solved so the larger axis of the silhouette's screen
##          box fills FILL_TARGET (82.5 %, inside the owner's 80-85 %) of the rect: every car, every view, every screen
##   limit  in free orbit the box is checked every frame: nearer than FILL_NEAR (98 %, a hair under 100 % for centring
##          slack) pushes the camera out, farther than FILL_FAR (60 %) pulls it in
## The silhouette is the visible meshes' sampled vertices in the car's rest frame (turntable at rest), reduced to the
## outermost point per direction bin (a hull stand-in) so a projection pass stays around a thousand points.

const FILL_TARGET: float = 0.825
const FILL_NEAR: float = 0.98
const FILL_FAR: float = 0.60
const VOXEL_M: float = 0.06  ## sampling cell: thin parts (wing tips, mirrors) survive, which a vertex stride dropped
const SUPPORT_DIRS: int = 512
const SOLVE_STEPS: int = 20
const MIN_DIST_M: float = 2.0  ## the solver never puts the lens inside the car

static var _full_cache: Dictionary = {}  ## car id -> every voxel point
static var _hull_cache: Dictionary = {}  ## car id -> reduced points

var points: PackedVector3Array = PackedVector3Array()
var rect: Rect2 = Rect2()  ## the free rect in viewport px
var vs: Vector2 = Vector2(1920.0, 1080.0)
var fov_deg: float = 46.0
var target: Vector3 = Vector3(0.0, 0.7, 0.0)
var look_shift: float = 0.0


func configure(pts: PackedVector3Array, viewport_size: Vector2, fov: float, aim: Vector3, look: float, free_rect: Rect2) -> void:
	points = pts
	vs = viewport_size
	fov_deg = fov
	target = aim
	look_shift = look
	rect = free_rect


## Camera transform for an orbit pose plus an aim shift (per metre of distance, right and up).
static func pose_xform(aim: Vector3, look: float, yaw: float, pitch: float, dist: float, sh: Vector2) -> Transform3D:
	var p: float = deg_to_rad(pitch)
	var pos: Vector3 = aim + Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * dist
	var right: Vector3 = (aim - pos).normalized().cross(Vector3.UP).normalized()
	var at: Vector3 = aim + (right * (look + sh.x) + Vector3.UP * sh.y) * dist
	return Transform3D(Basis(), pos).looking_at(at, Vector3.UP)


## Aim shift (per metre of distance) that moves the image one pixel.
func shift_per_px() -> float:
	return 2.0 * tan(deg_to_rad(fov_deg) * 0.5) / maxf(vs.y, 1.0)


## Screen bounds (viewport px) of the silhouette seen from an orbit pose. yaw is relative to the car (the world yaw minus
## the stand's turn). Own pinhole, vertical fov, keep height.
func screen_rect(yaw: float, pitch: float, d: float, sh: Vector2) -> Rect2:
	var k: float = vs.y * 0.5 / tan(deg_to_rad(fov_deg) * 0.5)
	var inv: Transform3D = pose_xform(target, look_shift, yaw, pitch, d, sh).affine_inverse()
	var half: Vector2 = vs * 0.5
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for c: Vector3 in points:
		var q: Vector3 = inv * c
		var s: Vector2 = half + Vector2(q.x, -q.y) / maxf(-q.z, 0.05) * k
		lo = lo.min(s)
		hi = hi.max(s)
	return Rect2(lo, hi - lo)


## Share of the free rect the box fills: the larger axis.
func fill_of(r: Rect2) -> float:
	return maxf(r.size.x / maxf(rect.size.x, 1.0), r.size.y / maxf(rect.size.y, 1.0))


## Distance and centring shift (x = d, y/z = aim shift right/up) at which the box fills `want` of the rect. 1 / fill is
## near-linear in d (pinhole), so after one ratio step the distance follows a secant: the plain ratio step d * f / want
## overshoots when the lens is close to a long car (front view) and rings instead of settling.
func solve(yaw: float, pitch: float, want: float, d0: float, sh0: Vector2 = Vector2.ZERO) -> Vector3:
	var d: float = d0
	var sh: Vector2 = sh0
	var per_px: float = shift_per_px()
	var prev_d: float = 0.0
	var prev_inv: float = 0.0
	for _i: int in SOLVE_STEPS:
		var r: Rect2 = screen_rect(yaw, pitch, d, sh)
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			break
		var f: float = fill_of(r)
		var off: Vector2 = r.get_center() - rect.get_center()
		if absf(f - want) < 0.001 and off.length() < 0.5:
			break
		var inv: float = 1.0 / f
		var nd: float = d * clampf(f / want, 0.5, 2.0)
		if prev_d > 0.0 and absf(d - prev_d) > 0.0001:
			var slope: float = (inv - prev_inv) / (d - prev_d)
			if slope > 0.0001:
				nd = d + (1.0 / want - inv) / slope
		prev_d = d
		prev_inv = inv
		d = maxf(clampf(nd, d * 0.5, d * 2.0), MIN_DIST_M)
		sh += Vector2(off.x, -off.y) * per_px
	return Vector3(d, sh.x, sh.y)


## One per-frame check of a camera pose: centres the box in the rect and keeps its fill between FILL_FAR and FILL_NEAR.
## Returns (d, shift.x, shift.y); d differs from the input only when the box left its limits.
func govern(yaw: float, pitch: float, d0: float, sh0: Vector2) -> Vector3:
	var d: float = d0
	var sh: Vector2 = sh0
	var per_px: float = shift_per_px()
	for _i: int in 6:
		var r: Rect2 = screen_rect(yaw, pitch, d, sh)
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			break
		var f: float = fill_of(r)
		var off: Vector2 = r.get_center() - rect.get_center()
		var nd: float = d
		if f > FILL_NEAR:
			nd = d * minf(f / FILL_NEAR, 2.0)
		elif f < FILL_FAR:
			nd = maxf(d * maxf(f / FILL_FAR, 0.5), MIN_DIST_M)
		sh += Vector2(off.x, -off.y) * per_px
		if nd == d and off.length() < 1.0:
			break
		d = nd
	return Vector3(d, sh.x, sh.y)


## Points of the shown car's visible meshes (no collision or mirror-only copies) in the rest frame: `base` places the car's
## own frame (stand at rest, car turned as spawned). One point per VOXEL_M cell.
static func collect(car: Node3D, base: Transform3D, mirror_bit: int) -> PackedVector3Array:
	var to_local: Transform3D = car.global_transform.affine_inverse()
	var cells: Dictionary = {}
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or String(mi.name).begins_with("col") or (mi.layers & mirror_bit) != 0:
			continue
		var xf: Transform3D = base * to_local * mi.global_transform
		for s: int in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var w: Vector3 = xf * v
				cells[Vector3i(w / VOXEL_M)] = w
	return PackedVector3Array(cells.values())


## Convex-hull stand-in: the farthest point along each of SUPPORT_DIRS evenly spread directions (a Fibonacci sphere). The
## screen box of a hull is the box of its vertices, and 512 directions land within 1 % of the full set (measured on five cars;
## radial bins missed up to 7 %).
static func reduce(pts: PackedVector3Array) -> PackedVector3Array:
	if pts.is_empty():
		return pts
	var n: int = SUPPORT_DIRS
	var dirs := PackedVector3Array()
	for i: int in n:
		var y: float = 1.0 - 2.0 * (float(i) + 0.5) / float(n)
		var r: float = sqrt(1.0 - y * y)
		var a: float = 2.399963 * float(i)
		dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	var best := PackedVector3Array()
	best.resize(n)
	var score := PackedFloat32Array()
	score.resize(n)
	score.fill(-1e9)
	for p: Vector3 in pts:
		for i: int in n:
			var d: float = p.dot(dirs[i])
			if d > score[i]:
				score[i] = d
				best[i] = p
	var seen: Dictionary = {}
	for p: Vector3 in best:
		seen[p] = true
	return PackedVector3Array(seen.keys())


## Cached by car id (geometry does not change with paint or rims).
static func cached(id: String, car: Node3D, base: Transform3D, mirror_bit: int, reduced: bool = true) -> PackedVector3Array:
	if not _full_cache.has(id):
		_full_cache[id] = collect(car, base, mirror_bit)
		_hull_cache[id] = reduce(_full_cache[id])
	return _hull_cache[id] if reduced else _full_cache[id]
