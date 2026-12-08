extends "res://tests/test_case.gd"
## Lane A speed feel (2026-12-08): nitro tank colour tiers, speed vignette (no blur), capped speed lines, and the nitro
## camera: a held push-back while nitro burns, FOV kick and push-back released over nitro_release_s.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")

var _nodes: Array[Node] = []


func test_nitro_tiers_read_cool_to_hot() -> void:
	check(NitroBar.tier_for(0.0) == 0 and NitroBar.tier_for(0.2) == 0, "under a third is tier 0")
	check(NitroBar.tier_for(0.5) == 1, "half a tank is tier 1")
	check(NitroBar.tier_for(0.8) == 2 and NitroBar.tier_for(1.0) == 2, "above two thirds and full are tier 2")
	check(NitroBar.tier_color(0.1) != NitroBar.tier_color(0.5) and NitroBar.tier_color(0.5) != NitroBar.tier_color(0.9),
		"each tier has its own colour")
	var bar := NitroBar.new()
	bar.set_state(0.5, false, 0.0, true)
	check(bar.charging, "a drift below full shows the charge blink")
	bar.set_state(1.0, false, 0.0, true)
	check(not bar.charging, "a full tank shows no charge blink")
	bar.set_state(0.5, true, 0.0, true)
	check(not bar.charging, "no charge blink while nitro fires")


func test_speed_vignette_and_line_cap() -> void:
	check_range(PostFx.speed_vignette_for(100.0, false), 0.0, 0.0, "no speed vignette below 120 km/h")
	check_range(PostFx.speed_vignette_for(260.0, false), 0.139, 0.141, "full speed vignette at 260 km/h")
	check(PostFx.speed_vignette_for(200.0, true) > PostFx.speed_vignette_for(200.0, false), "nitro deepens the vignette")
	check(PostFx.speed_vignette_for(400.0, true) <= 0.2 + 0.001, "speed vignette stays light (<= 0.2 on top of the grade)")
	var sl: SpeedLines = (load("res://fx/speed_lines.tscn") as PackedScene).instantiate() as SpeedLines
	add(sl)
	metric("speed_lines_max", sl.intensity_for(400.0, true))
	check(sl.intensity_for(400.0, true) <= 0.7 + 0.001, "speed lines capped at 0.7")
	await cleanup([sl])


func test_nitro_camera_holds_then_releases_over_0_6_s() -> void:
	_nodes.append(add(FlatWorld.make_ground()))
	var car := ArcadeCar.new()
	car.position = Vector3(0.0, 0.8, 0.0)
	_nodes.append(add(car))
	var cam := ChaseCamera.new()
	cam.target = car
	_nodes.append(add(cam))
	await frames(5)
	cam.set_process(false)
	cam.set_physics_process(false)
	cam.nitro_kick = 1.0  # as after a burn; the car's nitro is off, so the lens releases
	cam._kick_clock = 10.0  # the ignition push is long gone
	cam._update_feel(0.0)
	metric("hold_back_m", cam.kick_back_m)
	check_range(cam.kick_back_m, 0.59, 0.61, "camera held back 0.6 m while the nitro state is full")
	for i: int in 18:  # 0.3 s
		cam._update_lens(1.0 / 60.0)
	metric("nitro_kick_at_0_3_s", cam.nitro_kick)
	check_range(cam.nitro_kick, 0.15, 0.35, "half way through the release the kick is still easing (not snapped)")
	for i: int in 18:  # 0.6 s total
		cam._update_lens(1.0 / 60.0)
	metric("nitro_kick_at_0_6_s", cam.nitro_kick)
	check(cam.nitro_kick < 0.06, "the kick is released (95 %) after 0.6 s")
	cam._update_feel(0.0)
	check(cam.kick_back_m < 0.04, "the held push-back is released with it")
	await cleanup(_nodes)
	_nodes.clear()
