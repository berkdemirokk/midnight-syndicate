extends "res://tests/test_case.gd"
## Perpendicular hit on the real TrackGuard at high speed: the thin mesh wall must stop the car (no tunnelling).
## Sable, throttle held, 90 degrees toward the kerb from 6 spots x 2 sides x 2 speeds. The car centre must never pass the
## wall's inner face, and the car must drop under STOP_MAX_KMH.

const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const TRACKS: Dictionary = {
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"yildirim": "res://world/istanbul_yildirim/istanbul_yildirim.tscn",
	"city_01": "res://world/city_01/city_01.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
}
const SPEEDS_KMH: Array[float] = [200.0, 286.0]
const SPOTS: int = 6
const RUN_TICKS: int = 60  ## 1 s: the impact is within 10 ticks; later the car may slide along a curve to where the wall stands further out
const STOP_MAX_KMH: float = 60.0  ## the car must drop under this at some tick of the run
const PASS_MARGIN_M: float = 0.1  ## centre past the inner face by more than this = through the wall


func _ground_y(track: Node3D, p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p - Vector3.UP * 3.0, 1)
	var hit: Dictionary = track.get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit["position"].y) if not hit.is_empty() else p.y


func _run_track(key: String) -> void:
	var track: Track = (load(TRACKS[key]) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var space: PhysicsDirectSpaceState3D = track.get_world_3d().direct_space_state
	var through: int = 0
	var slow_fail: int = 0
	var tested: int = 0
	for spot: int in SPOTS:
		var s: float = track.length * (float(spot) + 0.5) / float(SPOTS)
		for side: int in 2:
			var sgn: float = 1.0 if side == 0 else -1.0
			var c: Vector3 = track.get_point_at(s)
			var t: Vector3 = track.get_tangent_at(s)
			var right := Vector3(-t.z, 0.0, t.x)
			var dir: Vector3 = right * sgn
			var gy: float = _ground_y(track, c)
			var from: Vector3 = Vector3(c.x, gy + 0.45, c.z)
			var g: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 20.0, TrackGuard.GUARD_LAYER))
			if g.is_empty():
				continue
			var wall_d: float = from.distance_to(g["position"])
			for kmh: float in SPEEDS_KMH:
				var car := ArcadeCar.new()
				car.spec = load(SPEC_PATH) as CarSpec
				add(car)
				car.reset_to(Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), Vector3(c.x, gy + 0.47, c.z)))
				car.linear_velocity = dir * kmh / 3.6
				car.input.throttle = 1.0
				var max_d: float = 0.0
				var min_v: float = 999.0
				for tick: int in RUN_TICKS:
					await frames(1)
					max_d = maxf(max_d, (car.global_position - c).dot(dir))
					min_v = minf(min_v, car.speed_kmh)
				tested += 1
				var passed: bool = max_d > wall_d + PASS_MARGIN_M
				through += 1 if passed else 0
				slow_fail += 1 if min_v > STOP_MAX_KMH else 0
				print("HEADON %s s=%.0f side=%d v=%.0f wall=%.2f maxD=%.2f minV=%.0f %s" % [key, s, side, kmh, wall_d, max_d, min_v, "THROUGH" if passed else ""])
				await cleanup([car])
	metric(key + "_headon_through", through)
	check(tested > 0, "%s: no head-on spot had a guard wall" % key)
	check(through == 0, "%s: %d of %d head-on hits passed the guard wall" % [key, through, tested])
	check(slow_fail == 0, "%s: %d of %d head-on hits never dropped under %.0f km/h" % [key, slow_fail, tested, STOP_MAX_KMH])
	await cleanup([track])


func test_head_on_bogaz() -> void:
	await _run_track("bogaz")


func test_head_on_galata() -> void:
	await _run_track("galata")


func test_head_on_yildirim() -> void:
	await _run_track("yildirim")


func test_head_on_city() -> void:
	await _run_track("city_01")


func test_head_on_maslak() -> void:
	await _run_track("maslak")
