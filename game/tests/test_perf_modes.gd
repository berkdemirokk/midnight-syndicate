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
	check(SETTINGS.pressure_ms(0.0, 4.0, 16.7, 60) == 16.7 and SETTINGS.pressure_ms(0.0, 4.0, 33.3, 60) == 33.3, "a light CPU says nothing about an unmeasured GPU (iPhone)")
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


## secs of a 60 Hz phone without GPU timing: full_ms is the GPU time at full_scale, 70 % of it follows the pixel count.
## buffered: an overrun eats a frame of slack first (17.5 ms misses about 3 frames a second); else every overrun is a miss.
func _drive(s: Node, full_ms: float, full_scale: float, secs: float, buffered: bool) -> Dictionary:
	var t: float = 0.0
	var late: float = 0.0
	var out: Dictionary = {"changes": 0, "tail_missed": 0, "tail_frames": 0}
	while t < secs:
		var r: float = s.get_render_scale() / full_scale
		var over: float = full_ms * (0.3 + 0.7 * r * r) - FRAME_S * 1000.0
		late = maxf(late + over, 0.0) if buffered else 0.0
		var missed: bool = late > FRAME_S * 1000.0 if buffered else over > 0.0
		if missed:
			late = maxf(late - FRAME_S * 1000.0, 0.0)
		var d: float = FRAME_S * (2.0 if missed else 1.0)
		var was: float = s.get_render_scale()
		s.blind_resolution_tick(SETTINGS.pressure_ms(0.0, 4.0, d * 1000.0, 60), d)
		out["changes"] += int(not is_equal_approx(was, s.get_render_scale()))
		t += d
		if t > secs - 60.0:
			out["tail_frames"] += 1
			out["tail_missed"] += int(missed)
	return out


func test_phone_without_gpu_timing_settles_and_recovers() -> void:
	GraphicsPreset.set_phone_profile_for_test(1)
	for buffered: bool in [true, false]:
		var s: Node = _new("blind")
		s.set_preset("medium")
		check(s.get_dynamic_resolution(), "phone Balanced runs dynamic resolution")
		var full: float = s.get_render_scale()
		var heavy: Dictionary = _drive(s, 17.5, full, 120.0, buffered)
		var share: float = float(heavy["tail_missed"]) / float(heavy["tail_frames"])
		metric("blind_heavy_%s" % buffered, [heavy["changes"], snappedf(share, 0.0001), s.get_render_scale()])
		check(share < 0.01, "a 17.5 ms GPU settles at 60 fps, %.2f %% missed in the last minute" % (share * 100.0))
		check(int(heavy["changes"]) >= 1 and int(heavy["changes"]) <= 9, "no pumping: %d scale changes in two minutes" % heavy["changes"])
		check(s.get_render_scale() >= full - 0.101, "no softer than the load needs, got %.2f" % s.get_render_scale())
		var worst: Dictionary = _drive(s, 40.0, full, 20.0, buffered)
		check(is_equal_approx(s.get_render_scale(), 0.7) and s.dynamic_at_floor(), "an overload stops at the 0.7 floor, got %.2f after %d steps" % [s.get_render_scale(), worst["changes"]])
		var light: Dictionary = _drive(s, 12.0, full, 100.0, buffered)
		metric("blind_light_%s" % buffered, [light["changes"], s.get_render_scale()])
		check(is_equal_approx(s.get_render_scale(), full) and int(light["changes"]) == 3, "the scale is back at %.2f in 3 steps once the load falls, got %.2f in %d" % [full, s.get_render_scale(), light["changes"]])
		for ms: float in [33.3, 60.0, 900.0, 33.3]:  # a short stutter and a load: not a reason to soften the picture
			s.blind_resolution_tick(ms, ms / 1000.0)
			for i: int in 120:
				s.blind_resolution_tick(16.7, FRAME_S)
		check(is_equal_approx(s.get_render_scale(), full), "single hitches do not step the scale")
		var hops: int = 0
		for i: int in 8:  # two minutes of heavy and light streets, 15 s each
			hops += int(_drive(s, 17.5 if i % 2 == 0 else 12.0, full, 15.0, buffered)["changes"])
		metric("blind_mixed_%s" % buffered, hops)
		check(hops >= 1 and hops <= 10, "mixed streets: %d scale changes in two minutes" % hops)
		s.free()
	GraphicsPreset.set_phone_profile_for_test(-1)


func test_old_settings_file_cannot_switch_dynamic_resolution_off() -> void:
	GraphicsPreset.set_phone_profile_for_test(1)
	var s: Node = _new("oldfile")
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "rev", 2)
	cfg.set_value("graphics", "preset", "medium")
	cfg.set_value("graphics", "dynamic_resolution", false)
	cfg.save(s.config_path)
	check(s.load_settings() and s.get_preset_id() == "medium", "the stored preset is read")
	check(s.get_dynamic_resolution(), "a stored dynamic_resolution=false no longer switches the phone's safety net off")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.config_path))
	s.free()
	GraphicsPreset.set_phone_profile_for_test(-1)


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
