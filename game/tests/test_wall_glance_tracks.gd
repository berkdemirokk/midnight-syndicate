extends "res://tests/test_case.gd"
## Glancing contact on the real tracks: Sable, throttle held, no steering, 15 degrees toward the kerb, from 8 spots x 2 sides
## x 2 speeds per track. A scrape must slide: few runs may fall under SLOW_KMH after the first contact, and none may sit pinned.
## Protocol of the player-eye audit (handling-fix lane). Desktop headless 60 Hz numbers.

const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const TRACKS: Dictionary = {
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"yildirim": "res://world/istanbul_yildirim/istanbul_yildirim.tscn",
	"city_01": "res://world/city_01/city_01.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
}
const GLANCE_DEG: float = 15.0
const SPEEDS_KMH: Array[float] = [120.0, 200.0]
const SPOTS: int = 8
const RUN_TICKS: int = 300  ## 5 s
const CORNER_EXIT_DEG: float = 30.0  ## heading off the road at the slowest moment above this: the car crossed a bend, not a glance
const SLOW_KMH: float = 40.0
const PIN_KMH: float = 8.0
const PIN_TICKS: int = 180  ## 3 s
const MAX_SLOW_RUNS: int = 2  ## per track, of 32
const GROUND_PROBE_UP: float = 1.0  ## from just above the line point: a deck or ceiling overhead must not count as the road
const GROUND_PROBE_DOWN: float = 3.0
## Env override for quick probing: WALLTRACK=bogaz runs one track only.


func _ground_y(track: Node3D, p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * GROUND_PROBE_UP, p - Vector3.UP * GROUND_PROBE_DOWN, 1)
	var hit: Dictionary = track.get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit["position"].y) if not hit.is_empty() else p.y


func _run_track(key: String) -> void:
	var track: Track = (load(TRACKS[key]) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var slow: int = 0
	var pinned: int = 0
	var worst_yaw: float = 0.0
	for spot: int in SPOTS:
		var s: float = track.length * (float(spot) + 0.5) / float(SPOTS)
		for side: int in 2:
			for kmh: float in SPEEDS_KMH:
				var sgn: float = 1.0 if side == 0 else -1.0
				var c: Vector3 = track.get_point_at(s)
				var t: Vector3 = track.get_tangent_at(s)
				var right := Vector3(-t.z, 0.0, t.x)
				var dir: Vector3 = (t * cos(deg_to_rad(GLANCE_DEG)) + right * sgn * sin(deg_to_rad(GLANCE_DEG))).normalized()
				var yaw: float = atan2(-dir.x, -dir.z)
				var car := ArcadeCar.new()
				car.spec = load(SPEC_PATH) as CarSpec
				add(car)
				var pos := Vector3(c.x, _ground_y(track, c) + 0.47, c.z)
				car.reset_to(Transform3D(Basis(Vector3.UP, yaw), pos))
				car.linear_velocity = dir * kmh / 3.6
				car.input.throttle = 1.0
				var contact: bool = false
				var min_v: float = 999.0
				var pin_run: int = 0
				var pin_max: int = 0
				var yaw_pk: float = 0.0
				var who: String = ""
				var head_at_min: float = 0.0
				var trace: PackedStringArray = PackedStringArray()
				for tick: int in RUN_TICKS:
					await frames(1)
					if not contact and car.get_colliding_bodies().size() > 0:
						contact = true
					if contact:
						if trace.size() < 90:
							var sp0: float = track.get_progress(car.global_position)
							var hd: float = rad_to_deg((-car.global_transform.basis.z).signed_angle_to(track.get_tangent_at(sp0), Vector3.UP))
							var nm: PackedStringArray = PackedStringArray()
							for b2: Node3D in car.get_colliding_bodies():
								nm.append(str(b2.get_parent().name) + "/" + str(b2.name))
							trace.append("   t%d v=%.0f yaw=%.1f head=%.0f lat=%.2f %s" % [tick, car.speed_kmh, car.angular_velocity.y, hd, track.get_lateral_offset(car.global_position), ",".join(nm)])
						if car.speed_kmh < min_v:
							var spm: float = track.get_progress(car.global_position)
							head_at_min = absf(rad_to_deg((-car.global_transform.basis.z).signed_angle_to(track.get_tangent_at(spm), Vector3.UP)))
							var names: PackedStringArray = PackedStringArray()
							for b: Node3D in car.get_colliding_bodies():
								names.append(str(b.get_parent().name) + "/" + str(b.name))
							who = ",".join(names)
						min_v = minf(min_v, car.speed_kmh)
						pin_run = pin_run + 1 if car.speed_kmh < PIN_KMH else 0
						pin_max = maxi(pin_max, pin_run)
						yaw_pk = maxf(yaw_pk, absf(car.angular_velocity.y))
				# A car that leaves the line across a bend (no steering here) and meets the far side nose-first is a crash, not a
				# glance: since the three-lane Yildirim (2026-12-08) two runs reached the 90 degree Millet corner and the Balkan S
				# that way (heading 60 degrees off the road at the stop). Those are logged as corner exits, not counted.
				var corner_exit: bool = contact and min_v < SLOW_KMH and head_at_min > CORNER_EXIT_DEG
				var is_slow: bool = contact and min_v < SLOW_KMH and not corner_exit
				slow += 1 if is_slow else 0
				pinned += 1 if pin_max >= PIN_TICKS else 0
				worst_yaw = maxf(worst_yaw, yaw_pk)
				print("WALLTRACK %s s=%.0f side=%d v=%.0f contact=%s minV=%.0f endV=%.0f pin=%.1fs yawPk=%.1f hit=%s%s" % [key, s, side, kmh, contact, min_v, car.speed_kmh, float(pin_max) / 60.0, yaw_pk, who if is_slow else "", " corner_exit head=%.0f" % head_at_min if corner_exit else ""])
				if is_slow and OS.get_environment("WGTRACE") != "":
					print("
".join(trace))
				await cleanup([car])
	metric(key + "_slow_runs", slow)
	metric(key + "_pinned_runs", pinned)
	metric(key + "_worst_yaw_rad_s", snappedf(worst_yaw, 0.1))
	print("WALLTRACK SUMMARY %s slow=%d pinned=%d worstYaw=%.1f" % [key, slow, pinned, worst_yaw])
	check(slow <= MAX_SLOW_RUNS, "%s: %d of %d glancing runs fell under %.0f km/h (max %d)" % [key, slow, SPOTS * 4, SLOW_KMH, MAX_SLOW_RUNS])
	check(pinned == 0, "%s: %d runs sat pinned under %.0f km/h for 3 s" % [key, pinned, PIN_KMH])
	await cleanup([track])


func test_glance_bogaz() -> void:
	await _run_track("bogaz")


func test_glance_galata() -> void:
	await _run_track("galata")


func test_glance_yildirim() -> void:
	await _run_track("yildirim")


func test_glance_city() -> void:
	await _run_track("city_01")


func test_glance_maslak() -> void:
	await _run_track("maslak")


## The wall must stand in front of every collider the car body can reach: a ray from the line at body height, sideways,
## meets the guard (layer 32) before any world collider (layer 1).
func _guard_in_front(key: String) -> void:
	var track: Track = (load(TRACKS[key]) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var space: PhysicsDirectSpaceState3D = track.get_world_3d().direct_space_state
	var bad: int = 0
	var total: int = 0
	var worst: float = 0.0
	var s: float = 3.0
	while s < track.length:
		var c: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		var right := Vector3(-t.z, 0.0, t.x)
		var from: Vector3 = Vector3(c.x, _ground_y(track, c) + 0.45, c.z)
		for side: float in [1.0, -1.0]:
			var to: Vector3 = from + right * side * 20.0
			var g: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, TrackGuard.GUARD_LAYER))
			var w: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
			total += 1
			if g.is_empty():
				bad += 1
				continue
			if not w.is_empty():
				var margin: float = from.distance_to(w["position"]) - from.distance_to(g["position"])
				if margin < 0.1:
					if bad < 6:
						print("GUARDBAD %s s=%.0f side=%.0f world=%.2f guard=%.2f" % [key, s, side, from.distance_to(w["position"]), from.distance_to(g["position"])])
					bad += 1
					worst = maxf(worst, 0.1 - margin)
		s += 6.0
	print("WALLTRACK GUARD %s behind=%d of %d worst=%.2f" % [key, bad, total, worst])
	metric(key + "_guard_behind_samples", bad)
	check(bad == 0, "%s: the guard wall is behind a world collider at %d of %d samples (worst %.2f m)" % [key, bad, total, worst])
	await cleanup([track])


func test_guard_in_front_bogaz() -> void:
	await _guard_in_front("bogaz")


func test_guard_in_front_galata() -> void:
	await _guard_in_front("galata")


func test_guard_in_front_yildirim() -> void:
	await _guard_in_front("yildirim")


func test_guard_in_front_city() -> void:
	await _guard_in_front("city_01")


func test_guard_in_front_maslak() -> void:
	await _guard_in_front("maslak")
