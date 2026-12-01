extends "res://tests/test_case.gd"
## Touch layout at phone and tablet sizes: steer pads right of the minimap, brake, nitro and drift left of the
## tachometer, camera button beside pause, no two zones overlapping, tilt steering draws no pads.
## Calls TouchControls._layout with a given viewport size, so no device is needed.

const SIZES: Array[Vector2] = [Vector2(2532, 1170), Vector2(2556, 1179), Vector2(1920, 1080), Vector2(2048, 1536)]

var _nodes: Array[Node] = []


func _touch() -> TouchControls:
	var touch := TouchControls.new()
	touch.force_visible = true
	_nodes.append(add(touch))
	return touch


func test_zones_keep_clear_of_the_gauges_and_each_other() -> void:
	var k: float = RaceHUD.hud_scale()
	for vp: Vector2 in SIZES:
		var touch: TouchControls = _touch()
		touch._layout(vp)
		var tag: String = "%dx%d" % [int(vp.x), int(vp.y)]
		var m: float = touch.margin_px
		var mm_right: float = m + (RaceHUD.MM_PAD * 2.0 + RaceHUD.MM_R * 2.0) * k + m
		var tach_left: float = vp.x - (RaceHUD.TACH_OFF_X + RaceHUD.TACH_PLATE_R) * k
		var left: Rect2 = touch.get_zone_rect(TouchControls.Zone.STEER_LEFT)
		var right: Rect2 = touch.get_zone_rect(TouchControls.Zone.STEER_RIGHT)
		var brake: Rect2 = touch.get_zone_rect(TouchControls.Zone.BRAKE)
		var nitro: Rect2 = touch.get_zone_rect(TouchControls.Zone.NITRO)
		var drift: Rect2 = touch.get_zone_rect(TouchControls.Zone.DRIFT)
		check(left.size.x > 0.0 and right.size.x > 0.0, tag + ": both steer pads have room")
		check(left.position.x >= mm_right, tag + ": steer pads start right of the minimap")
		check(right.end.x <= nitro.position.x, tag + ": steer pads stop before the nitro stack")
		check(brake.end.x <= tach_left, tag + ": brake pedal sits left of the tachometer")
		check(nitro.end.x <= brake.position.x and drift.end.x <= brake.position.x, tag + ": nitro and drift left of the pedal")
		check(left.position.y > vp.y * 0.5 and brake.position.y > vp.y * 0.5, tag + ": zones stay in the lower half")
		var zones: Array[Rect2] = [left, right, brake, nitro, drift]
		for i: int in zones.size():
			for j: int in range(i + 1, zones.size()):
				if zones[i].size != Vector2.ZERO and zones[j].size != Vector2.ZERO:
					check(not zones[i].intersects(zones[j]), tag + ": zones %d and %d do not overlap" % [i, j])
		var pause: Rect2 = touch.get_pause_rect()
		var cam: Rect2 = touch.get_camera_rect()
		check(cam.position.x >= pause.end.x and cam.end.x <= vp.x, tag + ": camera button right of pause, on screen")
		check(not cam.intersects(pause), tag + ": camera and pause buttons do not overlap")
		await cleanup(_nodes)
		_nodes.clear()


func test_tilt_steering_draws_no_pads() -> void:
	var before: String = Settings.steering_mode
	Settings.steering_mode = "tilt"
	var touch: TouchControls = _touch()
	touch._layout(Vector2(2532, 1170))
	check(touch.get_zone_rect(TouchControls.Zone.STEER_LEFT).size == Vector2.ZERO, "tilt: no left steer pad")
	check(touch.get_zone_rect(TouchControls.Zone.STEER_RIGHT).size == Vector2.ZERO, "tilt: no right steer pad")
	check(touch.get_zone_rect(TouchControls.Zone.BRAKE).size.x > 0.0, "tilt: brake pedal stays")
	Settings.steering_mode = before
	await cleanup(_nodes)
	_nodes.clear()
