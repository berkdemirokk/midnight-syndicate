extends "res://tests/test_case.gd"
## Event select route preview: the stylised loop is deterministic per event id, closed, star-shaped (never
## self-crossing) and inside the panel box, and different events get different shapes.

const SCRIPT_PATH: String = "res://ui/menus/event_select.gd"
const POINTS: int = 64


func test_route_points_deterministic_per_event() -> void:
	var es: Script = load(SCRIPT_PATH)
	var a: PackedVector2Array = es.route_points("wharf_sprint", POINTS)
	var b: PackedVector2Array = es.route_points("wharf_sprint", POINTS)
	check(a.size() == POINTS, "route has %d points, expected %d" % [a.size(), POINTS])
	check(a == b, "same event id gives the same route")
	var other: PackedVector2Array = es.route_points("neon_strip_circuit", POINTS)
	check(a[1] != other[1] or a[5] != other[5], "different events get different routes")


## Worst case radius is 1 + the three amplitude maxima in event_select.gd route_points (0.22, 0.12, 0.06).
const MAX_R: float = 1.0 + 0.22 + 0.12 + 0.06
const Y_SQUASH: float = 0.62


func test_route_points_star_shaped_and_bounded() -> void:
	var es: Script = load(SCRIPT_PATH)
	for n: int in 200:
		var id: String = "event_%d" % n
		var pts: PackedVector2Array = es.route_points(id, POINTS)
		var min_r: float = INF
		var max_x: float = 0.0
		var max_y: float = 0.0
		for p: Vector2 in pts:
			min_r = minf(min_r, p.length())
			max_x = maxf(max_x, absf(p.x))
			max_y = maxf(max_y, absf(p.y))
		check(min_r > 0.3, "%s: route comes within %.3f of the centre, expected a clear loop" % [id, min_r])
		check(max_x <= MAX_R + 0.001 and max_y <= MAX_R * Y_SQUASH + 0.001,
			"%s: route box %.3f x %.3f exceeds the worst-case frame" % [id, max_x, max_y])
