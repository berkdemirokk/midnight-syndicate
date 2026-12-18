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


func test_both_directions_aim_inside_the_approaching_kerb() -> void:
	var ts := TrafficSystem.new()
	var c := TrafficCar.new()
	ts.track = Track.new()
	ts.track.length = 80.0
	c.speed = 10.0
	ts._span_cache = {0: Vector2(-6, 6), 3: Vector2(-7, 3), 17: Vector2(-3, 7)}
	for direction: int in [1, -1]:
		c.dir = direction
		c.s = 0.0
		var target := ts._safe_lane(c, direction * 4.0)
		check(is_equal_approx(direction * target, 3.0 - TrafficSystem.NARROW_KERB_CLEAR_M), "anticipate either kerb across the lap seam")
		c.s = fposmod(c.look_offset(ts.track), ts.track.length)
		c.dir = -direction
		check(is_equal_approx(ts._safe_lane(c, direction * 4.0), target), "hold clearance while the current lane is still narrow")
	c.free()
	ts.track.free()
	ts.free()


func test_traffic_rounds_the_tight_yildirim_kerb_without_wedging() -> void:
	await _drive_bend("res://world/istanbul_yildirim/istanbul_yildirim.tscn", 10.56, [1310.0, 1379.46], 1410.0)


func test_traffic_clears_the_dolapdere_grade_before_the_pack_arrives() -> void:
	await _drive_bend("res://world/istanbul_dolapdere/istanbul_dolapdere.tscn", 13.99, [678.14, 709.91], 757.0)


func _drive_bend(path: String, cruise: float, starts: Array[float], finish: float) -> void:
	var city := (load(path) as PackedScene).instantiate() as CityBuilder
	add(city)
	var ts := TrafficSystem.new()
	ts.track = city
	var c := TrafficCar.new()
	add(c)
	c.lat = ts._lane_lat(false)
	c.cruise = cruise
	for start: float in starts:
		c.place(city, start)
		var contacts := 0
		for frame in 840:
			c.drive(city, 1.0 / 60.0, ts._corner_speed(c), ts._safe_lane(c, c.lat))
			await city.get_tree().physics_frame
			if c.get_contact_count() > 0:
				contacts += 1
			if c.s >= finish:
				break
		metric("kerb_contacts_from_%d" % start, contacts)
		check(contacts == 0 and c.s >= finish, "drive the bend without touching the kerb or needing a respawn")
	ts.free()
	await cleanup([c, city])
