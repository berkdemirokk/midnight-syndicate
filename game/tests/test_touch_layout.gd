extends "res://tests/test_case.gd"
## Touch layout at phone and tablet sizes. Contract (wave 6): the thumb zones sit in the two lower corners, outside the
## free band the chase-framed car needs; the minimap and the speed cluster sit above them; steer pads left of the car,
## nitro / drift / brake right of it, no two zones overlapping, camera button under pause, tilt steering draws no pads.
## Calls TouchControls._layout with a given viewport size, so no device is needed.

const SIZES: Array[Vector2] = [Vector2(2532, 1170), Vector2(2556, 1179), Vector2(1920, 1080), Vector2(2048, 1536), Vector2(1334, 750)]

var _nodes: Array[Node] = []


func _touch() -> TouchControls:
	var touch := TouchControls.new()
	touch.force_visible = true
	_nodes.append(add(touch))
	return touch


func test_zones_keep_beside_the_car_and_clear_of_the_gauges() -> void:
	for phone: bool in [true, false]:
		MSTheme.set_phone(phone)
		for vp: Vector2 in SIZES:
			var touch: TouchControls = _touch()
			touch._layout(vp)
			var tag: String = "%s %dx%d" % ["phone" if phone else "desktop", int(vp.x), int(vp.y)]
			var car_half: float = TouchControls.car_half(Rect2(Vector2.ZERO, vp))
			var car_left: float = vp.x * 0.5 - car_half
			var car_right: float = vp.x * 0.5 + car_half
			var left: Rect2 = touch.get_zone_rect(TouchControls.Zone.STEER_LEFT)
			var right: Rect2 = touch.get_zone_rect(TouchControls.Zone.STEER_RIGHT)
			var brake: Rect2 = touch.get_zone_rect(TouchControls.Zone.BRAKE)
			var nitro: Rect2 = touch.get_zone_rect(TouchControls.Zone.NITRO)
			var drift: Rect2 = touch.get_zone_rect(TouchControls.Zone.DRIFT)
			check(left.size.x > 0.0 and right.size.x > 0.0, tag + ": both steer pads have room")
			check(left.position.x < right.position.x, tag + ": left pad is left of the right pad")
			check(right.end.x <= car_left, tag + ": steer pads stay left of the car (%d <= %d)" % [int(right.end.x), int(car_left)])
			check(brake.position.x >= car_right and nitro.position.x >= car_right and drift.position.x >= car_right, tag + ": brake, nitro and drift stay right of the car")
			check(nitro.end.x <= vp.x and brake.end.x <= nitro.position.x, tag + ": brake pedal is left of the nitro stack")
			check(drift.end.y <= nitro.position.y, tag + ": drift sits above nitro")
			check(left.position.y > vp.y * 0.5 and brake.position.y > vp.y * 0.5, tag + ": zones stay in the lower half")
			var zones: Array[Rect2] = [left, right, brake, nitro, drift]
			for i: int in zones.size():
				for j: int in range(i + 1, zones.size()):
					if zones[i].size != Vector2.ZERO and zones[j].size != Vector2.ZERO:
						check(not zones[i].intersects(zones[j]), tag + ": zones %d and %d do not overlap" % [i, j])
			var boxes: Dictionary = RaceHUD.gauge_boxes(vp, true)
			for key: String in boxes:
				for z: Rect2 in zones:
					check(not z.intersects(boxes[key] as Rect2), tag + ": a thumb zone covers the %s gauge" % key)
			var pause: Rect2 = touch.get_pause_rect()
			var cam: Rect2 = touch.get_camera_rect()
			check(cam.position.y >= pause.end.y and cam.end.x <= vp.x, tag + ": camera button under pause, on screen")
			check(not cam.intersects(pause), tag + ": camera and pause buttons do not overlap")
			await cleanup(_nodes)
			_nodes.clear()
	MSTheme.set_phone(false)


## The thumb zones are the hit areas; the pads drawn at rest are smaller chips inside them. A phone zone is at least
## 44 pt (MSTheme.PHONE_BUTTON_H) on both sides, and the HUD's thumb_top is where the zones really begin.
func test_phone_zones_are_44pt_and_thumb_top_matches() -> void:
	MSTheme.set_phone(true)
	for vp: Vector2 in SIZES:
		var touch: TouchControls = _touch()
		touch._layout(vp)
		var top: float = INF
		for z: int in range(TouchControls.Zone.STEER_LEFT, TouchControls.Zone.DRIFT + 1):
			var r: Rect2 = touch.get_zone_rect(z)
			check(r.size.x >= MSTheme.button_h() and r.size.y >= MSTheme.button_h(), "%dx%d: zone %d is %dx%d, below 44 pt" % [int(vp.x), int(vp.y), z, int(r.size.x), int(r.size.y)])
			top = minf(top, r.position.y)
		check(absf(TouchControls.thumb_top(vp) - top) < 1.0, "%dx%d: thumb_top %d is not the top of the zones %d" % [int(vp.x), int(vp.y), int(TouchControls.thumb_top(vp)), int(top)])
		await cleanup(_nodes)
		_nodes.clear()
	MSTheme.set_phone(false)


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


## The finishing pass smears the screen edges while nitro burns: the pads must be drawn after it, and under the HUD.
func test_pads_are_drawn_above_the_nitro_blur() -> void:
	var touch: CanvasLayer = add((load("res://vehicles/touch/touch_controls.tscn") as PackedScene).instantiate()) as CanvasLayer
	_nodes.append(touch)
	var hud: CanvasLayer = add((load("res://ui/hud/race_hud.tscn") as PackedScene).instantiate()) as CanvasLayer
	_nodes.append(hud)
	check(touch.layer > PostFx.LAYER and touch.layer < hud.layer, "pads on layer %d, post fx %d, HUD %d" % [touch.layer, PostFx.LAYER, hud.layer])
	await cleanup(_nodes)
	_nodes.clear()


## 2026-12-14: the steer hit areas cover the lower left of the screen, the plates are one margin apart, and a finger that
## comes down beside the pads and slides in steers.
func test_a_thumb_anywhere_low_on_the_left_steers() -> void:
	for vp: Vector2 in SIZES:
		var touch: TouchControls = _touch()
		touch._layout(vp)
		var tag: String = "%dx%d" % [int(vp.x), int(vp.y)]
		check(touch._zone_at(Vector2(vp.x * 0.02, vp.y * 0.6)) == TouchControls.Zone.STEER_LEFT, tag + ": left edge steers left")
		check(touch._zone_at(Vector2(vp.x * 0.1, vp.y * 0.5)) == TouchControls.Zone.STEER_LEFT, tag + ": 10 % of the width steers left")
		check(touch._zone_at(Vector2(vp.x * 0.35, vp.y * 0.5)) == TouchControls.Zone.STEER_RIGHT, tag + ": 35 % of the width steers right")
		check(touch._zone_at(Vector2(vp.x * 0.45, vp.y * 0.6)) == TouchControls.Zone.NONE, tag + ": the middle stays free")
		check(touch._zone_at(Vector2(vp.x * 0.1, vp.y * 0.35)) == TouchControls.Zone.NONE, tag + ": the upper part stays free")
		for z: int in [TouchControls.Zone.STEER_LEFT, TouchControls.Zone.STEER_RIGHT]:
			for other: int in [TouchControls.Zone.BRAKE, TouchControls.Zone.NITRO, TouchControls.Zone.DRIFT]:
				check(not touch._hit_rects[z].intersects(touch._hit_rects[other]), "%s: steer area %d reaches button %d" % [tag, z, other])
			check(not touch._hit_rects[z].intersects(touch.get_pause_rect()) and not touch._hit_rects[z].intersects(touch.get_camera_rect()), tag + ": steer area clear of pause and camera")
		var l: Rect2 = touch._chip_rect(touch.get_zone_rect(TouchControls.Zone.STEER_LEFT), 1.0)
		var r: Rect2 = touch._chip_rect(touch.get_zone_rect(TouchControls.Zone.STEER_RIGHT), 0.0)
		check(absf(r.position.x - l.end.x - touch.margin_px) < 0.5, tag + ": the plates are one margin apart")
		await cleanup(_nodes)
		_nodes.clear()
	var t: TouchControls = _touch()
	var pd := PlayerDriver.new()
	t._driver = pd
	t._layout(SIZES[0])
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = SIZES[0] * Vector2(0.45, 0.2)
	t._input(drag)
	check(t._touches.is_empty(), "a finger beside the pads does nothing")
	drag.position = SIZES[0] * Vector2(0.3, 0.8)
	t._input(drag)
	check(t._touches.get(3, 0) == TouchControls.Zone.STEER_RIGHT, "sliding in steers right")
	drag.position = SIZES[0] * Vector2(0.05, 0.8)
	t._input(drag)
	check(t._touches.get(3, 0) == TouchControls.Zone.STEER_LEFT, "sliding over steers left")
	t._driver = null
	pd.free()
	await cleanup(_nodes)
	_nodes.clear()
