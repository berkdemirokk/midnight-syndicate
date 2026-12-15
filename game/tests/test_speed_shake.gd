extends "res://tests/test_case.gd"
## Speed shake and road rumble of the chase camera (speed-feel lane 2026-12-09): the curve starts at 120 km/h and reaches 1 at
## the car's top speed, it is separate from the nitro and hit trauma, and reduced motion, camera_shake and the Steady style scale it.

const TOP_KMH: float = 286.0  ## ChaseCamera.fallback_top_speed_kmh: the test car has no spec


func test_shake_curve_shape() -> void:
	check(ChaseCamera.speed_shake_level(0.0, TOP_KMH) == 0.0, "no shake at rest")
	check(ChaseCamera.speed_shake_level(119.0, TOP_KMH) == 0.0, "no shake below 120 km/h")
	check(ChaseCamera.speed_shake_level(120.0, TOP_KMH) == 0.0, "the curve starts at 0 at 120 km/h")
	check(ChaseCamera.speed_shake_level(TOP_KMH, TOP_KMH) == 1.0, "full shake at top speed")
	check(ChaseCamera.speed_shake_level(400.0, TOP_KMH) == 1.0, "clamped above top speed")
	var prev: float = 0.0
	for kmh: int in range(120, int(TOP_KMH) + 1, 5):
		var v: float = ChaseCamera.speed_shake_level(float(kmh), TOP_KMH)
		check(v >= prev, "the curve rises monotonically (%d km/h)" % kmh)
		prev = v
	var mid: float = ChaseCamera.speed_shake_level((120.0 + TOP_KMH) * 0.5, TOP_KMH)
	metric("speed_shake_level_mid", mid)
	metric("speed_shake_level_200", ChaseCamera.speed_shake_level(200.0, TOP_KMH))
	check(mid > 0.15 and mid < 0.5, "faint start, most of the shake in the top third (mid %.3f)" % mid)
	for i: int in 400:
		check(absf(ChaseCamera.road_rumble_wave(float(i) * 0.0071)) <= 1.0, "road rumble wave stays within 1")


## [speed shake offset peak, rumble offset peak, pitch tremor peak] of a camera on a car at kmh.
func _probe(kmh: float, trauma: float = 0.0) -> Array:
	var cam := ChaseCamera.new()
	add(cam)
	var car := ArcadeCar.new()
	car.speed_kmh = kmh
	cam.target = car
	cam.trauma = trauma
	var a: float = 0.0
	var b: float = 0.0
	var p: float = 0.0
	for i: int in 60:
		cam._shake_clock += 0.0137
		a = maxf(a, cam._speed_shake_offset(Basis.IDENTITY).length())
		b = maxf(b, cam._rumble_offset(Basis.IDENTITY).length())
		p = maxf(p, absf(cam.road_rumble_pitch_rad()))
	cam.target = null
	car.free()
	await cleanup([cam])
	return [a, b, p]


func test_shake_settings_and_trauma_independence() -> void:
	var prev_motion: String = Settings.reduced_motion
	var prev_shake: float = Settings.camera_shake
	var prev_style: String = Settings.camera_style
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_camera_shake(1.0)
	Settings.set_reduced_motion("high")
	Settings.set_camera_style("dynamic")
	var slow: Array = await _probe(110.0)
	check(slow[0] == 0.0 and slow[1] == 0.0 and slow[2] == 0.0, "nothing below 120 km/h")
	var nitro_only: Array = await _probe(0.0, 1.0)
	check(nitro_only[0] == 0.0 and nitro_only[1] == 0.0, "trauma (nitro, hits) does not feed the speed shake")
	var fast: Array = await _probe(260.0)
	var top: Array = await _probe(TOP_KMH)
	metric("speed_shake_peak_260_m", fast[0])
	metric("road_rumble_peak_260_m", fast[1])
	metric("road_pitch_peak_260_deg", rad_to_deg(fast[2]))
	check(fast[0] == 0.0, "no speed shake while driving (owner, 2026-12-15)")
	check(fast[1] > 0.0 and fast[2] > 0.0, "a faint road rumble and pitch tremor stay at 260 km/h")
	check(top[1] >= fast[1] * 0.5, "the rumble does not vanish at top speed")
	check(top[0] <= 0.025 and top[1] <= 0.045, "the shake stays subtle (%.4f m, %.4f m)" % [top[0], top[1]])
	Settings.set_camera_style("steady")
	var steady: Array = await _probe(260.0)
	check(steady[1] < fast[1] * 0.6 and steady[1] > 0.0, "Steady style keeps a smaller road rumble")
	check(steady[2] < fast[2] * 0.6, "Steady style keeps a smaller pitch tremor")
	Settings.set_camera_style("dynamic")
	Settings.set_reduced_motion("low")
	var low: Array = await _probe(260.0)
	check(low[1] < fast[1] and low[1] > 0.0, "reduced motion low halves the road rumble")
	Settings.set_reduced_motion("off")
	var off: Array = await _probe(260.0)
	check(off[0] == 0.0 and off[1] == 0.0 and off[2] == 0.0, "reduced motion off removes the speed shake and rumble")
	Settings.set_reduced_motion("high")
	Settings.set_camera_shake(0.0)
	var zero: Array = await _probe(260.0)
	check(zero[0] == 0.0 and zero[1] == 0.0, "camera_shake 0 removes the speed shake")
	Settings.set_reduced_motion(prev_motion)
	Settings.set_camera_shake(prev_shake)
	Settings.set_camera_style(prev_style)
	Settings.autosave = prev_autosave
