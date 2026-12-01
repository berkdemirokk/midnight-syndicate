extends "res://tests/test_case.gd"
## Montjuic climbs for real (terrain-following road pipeline and grade-aware AI profile from the Istanbul lane): an ESTIMATED
## 28 m hill, not survey data. Checks: height range and grade of the shipped centreline, the road collider under the
## centreline height, the grade profile on, and the reverse route flips the line and keeps a valid speed profile.

const SCENE: String = "res://world/barcelona_montjuic/barcelona_montjuic.tscn"
const CENTRE: String = "res://assets/world/barcelona_montjuic/barcelona_montjuic_centerline.json"


func test_centreline_climbs_within_the_grade_cap() -> void:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE))
	var s: Array = c["samples"]
	var step: float = float(c["sample_spacing_m"])
	var win: int = int(round(20.0 / step))
	var ymin: float = INF
	var ymax: float = -INF
	var worst: float = 0.0
	for i: int in s.size():
		var y0: float = float(((s[i] as Dictionary)["pos"] as Array)[1])
		var y1: float = float(((s[(i + 2 * win) % s.size()] as Dictionary)["pos"] as Array)[1])
		ymin = minf(ymin, y0)
		ymax = maxf(ymax, y0)
		worst = maxf(worst, absf(y1 - y0) / (2.0 * win * step))
	metric("height_range_m", snappedf(ymax - ymin, 0.1))
	metric("max_grade_40m", snappedf(worst, 0.001))
	check(ymax - ymin > 20.0, "Montjuic should climb more than 20 m, got %.1f m" % (ymax - ymin))
	check(worst <= 0.085, "grade %.3f over 40 m, cap 0.085" % worst)


func test_road_collider_follows_the_height_and_reverse_profile() -> void:
	var track: Track = (load(SCENE) as PackedScene).instantiate() as Track
	add(track)
	await frames(3)
	check(track.grade_profile, "Montjuic runs the grade-aware speed profile")
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE))
	var space: PhysicsDirectSpaceState3D = track.get_world_3d().direct_space_state
	var samples: Array = c["samples"]
	var worst: float = 0.0
	var misses: int = 0
	for k: int in range(0, samples.size(), 10):
		var pa: Array = (samples[k] as Dictionary)["pos"]
		var ta: Array = (samples[k] as Dictionary)["tangent"]
		var p := Vector3(float(pa[0]), float(pa[1]), float(pa[2])) + Vector3(float(ta[0]), float(ta[1]), float(ta[2])).normalized() * 0.37
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4.0, p + Vector3.DOWN * 4.0))
		if hit.is_empty():
			misses += 1
		else:
			worst = maxf(worst, absf((hit["position"] as Vector3).y - p.y))
	metric("surface_worst_dy_m", snappedf(worst, 0.001))
	check(misses == 0, "%d downward rays found no road collider" % misses)
	check(worst < 0.25, "the road collider is %.2f m off the centreline height" % worst)
	var fwd: float = track.get_target_speed(track.length * 0.3)
	track.set_reversed(true)
	var rev: float = track.get_target_speed(track.length * 0.7)
	check(fwd > 5.0 and rev > 5.0, "speed profile valid both ways (%.1f / %.1f m/s)" % [fwd, rev])
	track.set_reversed(false)
	await cleanup([track])
