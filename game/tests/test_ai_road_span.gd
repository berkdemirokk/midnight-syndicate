extends "res://tests/test_case.gd"
## AIDriver lane limits follow the real road edges (Track.get_road_span), not the flat track.width, and a narrowing
## inside one 4 m cache bucket is not missed (owner 2026-12-11: Bosphorus wall rub, 14.9 s edge ride).


class NarrowTrack extends Track:
	## 14 m nominal; the road is (-5.4, +4.6) from s = 100 m, and pinches to (-3.0, +3.0) only at s = 202..203 m.
	func get_road_span(offset: float) -> Vector2:
		if offset >= 202.0 and offset <= 203.0:
			return Vector2(-3.0, 3.0)
		if offset >= 100.0:
			return Vector2(-5.4, 4.6)
		return Vector2(-width * 0.5, width * 0.5)


func test_lane_limits_follow_road_span_and_catch_a_pinch() -> void:
	var track := NarrowTrack.new()
	track.width = 14.0
	var ai := AIDriver.new()
	ai._track = track
	ai._lane_limit = maxf(0.0, track.width * 0.5 - ai.edge_margin)
	var wide: Vector2 = ai._lane_limits(10.0)
	check(is_equal_approx(wide.x, -ai._lane_limit) and is_equal_approx(wide.y, ai._lane_limit), "a road as wide as the track keeps the flat limit")
	var narrow: Vector2 = ai._lane_limits(150.0)
	check(narrow.x >= -5.4 + ai.edge_margin - 0.001 and narrow.y <= 4.6 - ai.edge_margin + 0.001, "limits sit edge_margin inside the real edges (%s)" % narrow)
	var pinch: Vector2 = ai._lane_limits(201.0)  # bucket 200..204 m: its middle (202) and end (204) sample; the pinch is at 202..203
	check(pinch.y <= 3.0 - ai.edge_margin + 0.001, "a narrowing inside the bucket tightens the limit (%s)" % pinch)
	ai.free()
	track.free()
