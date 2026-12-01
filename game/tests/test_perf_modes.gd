extends "res://tests/test_case.gd"
## Mobile performance lane: perf modes (60 / stable 30), dynamic-resolution pressure, merged car lights.

const SETTINGS: GDScript = preload("res://core/settings.gd")
const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const FRAME_S: float = 1.0 / 60.0


func _new(tag: String) -> Node:
	var s: Node = SETTINGS.new()
	s.config_path = "user://test_perf_%s.cfg" % tag
	s.autosave = false
	return s


func test_modes_map_to_frame_caps() -> void:
	var s: Node = _new("modes")
	check(s.set_perf_mode("quality") and s.get_fps_cap() == 30 and s.get_perf_mode() == "quality", "quality is the 30 FPS cap")
	check(s.set_perf_mode("performance") and s.get_fps_cap() == 60 and s.get_perf_mode() == "performance", "performance is the 60 FPS cap")
	check(not s.set_perf_mode("ultra") and s.get_fps_cap() == 60, "unknown mode rejected, cap kept")
	s.free()


func test_pressure_reads_headroom_under_a_cap() -> void:
	# Capped 60 FPS frame, GPU busy 6 ms: the raw delta says 16.7 ms (no headroom), the measured work says 7.5 ms.
	var p: float = SETTINGS.pressure_ms(6.0, 3.0, 16.7, 60)
	check(is_equal_approx(p, 7.5), "headroom shows through the cap, got %f" % p)
	check(SETTINGS.pressure_ms(0.0, 0.0, 16.7, 60) == 16.7, "no GPU timing: raw delta")
	check(SETTINGS.pressure_ms(5.0, 2.0, 40.0, 60) == 40.0, "a missed frame always counts")
	check(SETTINGS.pressure_ms(14.0, 4.0, 16.7, 60) > 17.0, "GPU near the budget reads over the slow line")


func test_scale_climbs_back_under_a_cap_and_30fps_thresholds() -> void:
	var s: Node = _new("dyn30")
	s.set_preset("high")
	s.get_preset().scaling_confirmed_on_device = true  # simulated device measurement, as test_settings does
	s.set_preset("high")
	s.set_dynamic_resolution(true)
	var max_scale: float = s.get_preset().scaling_3d_scale
	for i: int in 600:  # 10 s of GPU-bound frames at the 60 FPS cap
		s.dynamic_resolution_tick(SETTINGS.pressure_ms(15.5, 5.0, 16.7, 60), FRAME_S)
	var low: float = s.get_render_scale()
	check(low < max_scale - 0.1, "GPU-bound frames step the scale down, got %f" % low)
	for i: int in 1200:  # 20 s with a 6 ms GPU under the same cap: the raw delta alone could never step it back up
		s.dynamic_resolution_tick(SETTINGS.pressure_ms(6.0, 3.0, 16.7, 60), FRAME_S)
	check(is_equal_approx(s.get_render_scale(), max_scale), "headroom brings the scale back to %f, got %f" % [max_scale, s.get_render_scale()])
	# 30 FPS: a 30 ms frame is on budget (no step), a 40 ms frame is slow.
	s.set_perf_mode("quality")
	var before: float = s.get_render_scale()
	for i: int in 300:
		s.dynamic_resolution_tick(30.0, FRAME_S)
	check(is_equal_approx(s.get_render_scale(), before), "30 ms frames at the 30 FPS cap do not step the scale")
	for i: int in 300:
		s.dynamic_resolution_tick(40.0, FRAME_S)
	check(s.get_render_scale() < before, "40 ms frames at the 30 FPS cap step the scale down")
	s.free()


func test_player_has_one_spot_and_rivals_no_nitro_light() -> void:
	var spec := load(SPEC_PATH) as CarSpec
	var cars: Array[Node] = []
	for i: int in 4:
		var car := ArcadeCar.new()
		car.spec = spec
		add(car)
		var fx := load("res://fx/car_fx.tscn").instantiate() as CarFx
		fx.lamp_pools = i > 0
		car.add_child(fx)
		cars.append(car)
	await frames(3)
	var spots: int = 0
	var nitro_lights: int = 0
	for i: int in cars.size():
		spots += cars[i].find_children("*", "SpotLight3D", true, false).size()
		for f: Node in cars[i].find_children("*", "NitroFlame", true, false):
			nitro_lights += f.find_children("*", "OmniLight3D", false, false).size() * (1 if i > 0 else 0)
	check(spots == 1, "%d SpotLight3D on 4 cars, expected 1 (the player's merged headlight)" % spots)
	check(nitro_lights == 0, "%d rival nitro lights, expected 0" % nitro_lights)
	var player_flame: Node = cars[0].find_children("*", "NitroFlame", true, false)[0]
	check(player_flame.find_children("*", "OmniLight3D", false, false).size() == 1, "the player keeps its nitro light")
	await cleanup(cars)


func test_merged_headlight_keeps_total_energy() -> void:
	var h := Headlights.new()
	add(h)
	await frames(1)
	var spots: Array[Node] = h.find_children("*", "SpotLight3D", false, false)
	check(spots.size() == 1, "one merged spot, got %d" % spots.size())
	if spots.size() == 1:
		check(is_equal_approx((spots[0] as SpotLight3D).light_energy, h.energy * 2.0), "merged spot carries both lamps' energy")
		check(absf((spots[0] as SpotLight3D).position.x) < 0.001, "merged spot sits on the car centre line")
	await cleanup([h])
