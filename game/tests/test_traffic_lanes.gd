extends "res://tests/test_case.gd"
## Traffic lanes follow the local road edges (galata_sprint: the fixed +-5 m lane put civilians on the rail in the narrow
## bend at s ~1392, -4.0/+5.8 m, where they stalled and pinned the racers). Galata's real span must clamp the lane.

const GALATA: String = "res://world/istanbul_galata/istanbul_galata.tscn"


func test_galata_narrow_bend_clamps_the_lane() -> void:
	var city: CityBuilder = (load(GALATA) as PackedScene).instantiate() as CityBuilder
	add(city)
	var ts := TrafficSystem.new()
	ts.track = city
	var span: Vector2 = ts._span_at(1392.0)
	metric("galata_span_s1392", [snappedf(span.x, 0.01), snappedf(span.y, 0.01)])
	check(span.x < 0.0 and span.y > 0.0, "the racing line lies between the kerbs")
	var lo: float = span.x + TrafficSystem.NARROW_KERB_CLEAR_M
	var hi: float = span.y - TrafficSystem.NARROW_KERB_CLEAR_M
	check(hi > lo, "the bend leaves room for a lane (%.2f .. %.2f)" % [lo, hi])
	var oncoming: float = clampf(-TrafficSystem.LANE_LAT_M, lo, hi)
	check(oncoming >= span.x + TrafficSystem.NARROW_KERB_CLEAR_M - 0.001, "a -5 m lane is pulled %.2f m inside the left edge" % (oncoming - span.x))
	# cached: the same bucket is not scanned again
	var before: int = ts._span_cache.size()
	ts._span_at(1393.0)
	check(ts._span_cache.size() == before, "same 4 m bucket reuses the cached span")
	ts.free()
	await cleanup([city])
