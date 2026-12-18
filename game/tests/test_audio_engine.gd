extends "res://tests/test_case.gd"
## Layered engine wired into CarAudio: voice cap (4 for the player, 1 for an opponent), crossfade power sums,
## engine mapping per car spec, fallback to the old single loops, the upshift cut, the limiter bounce, and a
## 20 s simulated race trace (written to a CSV only when run with --audio-log=<path>) for the evidence log.

const SPEC_DIR := "res://vehicles/specs/"
const SPECS: Array[String] = ["atmaca_stock", "noctra_vela", "noctra_sable", "bosfor_yildirim"]
const EXPECT_ENGINE: Array[int] = [0, 1, 2, 3]  ## i4, v6, v8, hy (top speed 140, 232, 286, 352 km/h)
const DT: float = 1.0 / 60.0


func _rig(is_player: bool = true, layered: bool = true, spec_name: String = "noctra_sable") -> Array:
	var car := ArcadeCar.new()
	add(car)
	car.spec = load(SPEC_DIR + spec_name + ".tres") as CarSpec
	car.is_grounded = true
	car.speed_kmh = 120.0
	car.input.throttle = 0.0
	var ca := CarAudio.new()
	ca.is_player = is_player
	ca.layered_engine = layered
	car.add_child(ca)
	return [car, ca]


func test_close_releases_engine_voices() -> void:
	for player in [true, false]:
		var rig := _rig(player)
		var ca: CarAudio = rig[1]
		_sweep(rig[0], ca)
		check(ca.engine_voices_playing() > 0, "engine running before close")
		ca._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		ca.update_audio(DT)
		for voice in ca._all_players():
			check(not voice.playing and voice.stream == null, "voice retained on exit")
		await cleanup([rig[0]])


## Sweeps rpm up and down with a changing throttle; returns [max voices playing, max audible bands, max bands seen].
func _sweep(car: ArcadeCar, ca: CarAudio) -> Array:
	var max_voices: int = 0
	var max_bands: int = 0
	var adjacent: bool = true
	var i: int = 0
	var rpm: float = 0.0
	while i < 400:
		rpm = absf(fmod(i * 0.013, 2.0) - 1.0)  # 0 -> 1 -> 0 ...
		car.rpm_norm = rpm
		car.input.throttle = 0.5 + 0.5 * sin(i * 0.37)
		ca.update_audio(DT)
		max_voices = maxi(max_voices, ca.engine_voices_playing())
		var held: Array[int] = []
		for b: int in ca.slot_bands():
			if b >= 0:
				held.append(b)
		max_bands = maxi(max_bands, held.size())
		if held.size() == 2 and absi(held[0] - held[1]) != 1:
			adjacent = false
		i += 1
	return [max_voices, max_bands, adjacent]


func test_layered_path_is_on_with_loops() -> void:
	check(EngineLayers.loops_ready(), "not all 48 engine loops load")
	var rig := _rig()
	var ca: CarAudio = rig[1]
	check(ca.layered, "player did not take the layered path although the loops load")
	check(ca.low == null and ca.high == null, "layered path still builds the old player loops")
	await cleanup([rig[0]])


func test_voice_cap_player_and_rival() -> void:
	var prig := _rig(true)
	var pcar: ArcadeCar = prig[0]
	var pca: CarAudio = prig[1]
	var pres: Array = _sweep(pcar, pca)
	metric("player_max_engine_voices", pres[0])
	metric("player_max_bands_held", pres[1])
	check(pres[0] <= 4, "player plays %d engine voices, cap is 4" % pres[0])
	check(pres[1] == 2, "layered path never held two bands (max %d): crossfade not exercised" % pres[1])
	check(pres[2], "held bands are not adjacent")

	var rrig := _rig(false)
	var rcar: ArcadeCar = rrig[0]
	var rca: CarAudio = rrig[1]
	var rres: Array = _sweep(rcar, rca)
	metric("rival_max_engine_voices", rres[0])
	# 2026-12-04: a rival plays its family's band loops on two voices (even/odd band), never the player's four
	check(rres[0] <= 2, "rival plays %d engine voices, cap is 2" % rres[0])
	check(not rca.layered and rca.high == null and rca.rival_layered, "rival must use two band voices, not the player engine")
	await cleanup([pcar, rcar])


func test_crossfade_power_sums() -> void:
	var worst: float = 0.0
	var worst_loop: float = 0.0
	for th: float in [0.0, 0.25, 0.6, 1.0]:
		var rpm: float = 0.0
		while rpm <= 9000.0:
			var w: PackedFloat32Array = EngineLayers.band_weights(rpm, th)
			var s: float = 0.0
			for v: float in w:
				s += v * v
			worst = maxf(worst, absf(s - 1.0))
			rpm += 41.0
	check(worst < 1e-4, "crossfade power sum off by %f" % worst)
	for e: int in 4:
		for b: int in EngineLayers.BANDS:
			for l: int in 2:
				var rms: float = EngineLayers.LOOP_RMS[e * 12 + b * 2 + l]
				worst_loop = maxf(worst_loop, absf(rms * EngineLayers.loop_norm(e, b, l) - EngineLayers.TARGET_RMS))
	check(worst_loop < 1e-6, "loop normalisation does not reach TARGET_RMS: %f" % worst_loop)
	metric("crossfade_power_error", worst)


func test_engine_mapping_per_car() -> void:
	for i: int in SPECS.size():
		var spec: CarSpec = load(SPEC_DIR + SPECS[i] + ".tres") as CarSpec
		check(EngineLayers.engine_for_spec(spec) == EXPECT_ENGINE[i], "%s maps to engine %d, expected %d" % [SPECS[i], EngineLayers.engine_for_spec(spec), EXPECT_ENGINE[i]])
	check(EngineLayers.engine_for_spec(null) == 2, "null spec should map to the default v8")
	# 2026-12-14: every car without gear ratios names its engine and its redline (the sound and the rev counter only). Before,
	# all 30 turned to 7500 and an upgrade could change the engine family (top speed past 320 made a V8 a hypercar).
	var notes: Dictionary = {}
	for entry: Dictionary in CarCatalog.ALL_CARS:
		var id: String = entry["id"]
		var s: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
		check_range(s.redline_rpm, 5500.0, 9000.0, "%s redline" % id)
		var full: CarSpec = GarageStats.tuned_spec(s, {"engine": 5, "tires": 5, "nitro": 5, "weight": 5})
		check(EngineLayers.engine_for_spec(full) == EngineLayers.engine_for_spec(s), "%s changes its engine sound when tuned" % id)
		if s.gear_ratios.is_empty():
			check(s.has_meta(&"engine_type"), "%s does not name its engine" % id)
		notes["%d %d" % [EngineLayers.engine_for_spec(s), int(s.redline_rpm)]] = true
	metric("engine_notes", notes.size())
	check(notes.size() >= 12, "only %d different engine notes in the garage" % notes.size())
	# Mass decides where top speed alone would be wrong: a 268 km/h muscle car is a V8, a 1000 kg classic a four.
	check(EngineLayers.engine_for_spec(load(SPEC_DIR + "arden_bruiser.tres") as CarSpec) == 2, "the muscle coupe should get the V8")
	check(EngineLayers.engine_for_spec(load(SPEC_DIR + "bosfor_kartal.tres") as CarSpec) == 0, "the light classic should get the four")
	var ov: CarSpec = (load(SPEC_DIR + "atmaca_stock.tres") as CarSpec).duplicate() as CarSpec
	ov.set_meta(&"engine_type", "hy")
	check(EngineLayers.engine_for_spec(ov) == 3, "engine_type meta override ignored")
	ov.set_meta(&"engine_type", "bogus")
	check(EngineLayers.engine_for_spec(ov) == 0, "unknown engine_type meta must fall back to top speed")
	var rig := _rig(true, true, "noctra_vela")
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.5
	ca.update_audio(DT)
	check(ca.engine_index == 1, "Vela should use the v6 loops, got %d" % ca.engine_index)
	await cleanup([car])


func test_fallback_to_old_loops() -> void:
	var rig := _rig(true, false)
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	check(not ca.layered, "layered_engine=false still uses the layered path")
	check(ca.low != null and ca.mid != null and ca.high != null, "fallback lacks the old player loops")
	var res: Array = _sweep(car, ca)
	check(res[0] <= 3, "fallback plays %d engine voices, old set is 3" % res[0])
	await cleanup([car])


func test_upshift_cut_dips_throttle_and_ducks() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.6
	car.input.throttle = 1.0
	car.gear = 2
	for i: int in 60:
		ca.update_audio(DT)
	check(absf(ca.duck() - 1.0) < 0.01 and absf(ca.throttle_effective() - 1.0) < 0.01, "no cut before a shift")
	car.gear = 3
	ca.update_audio(0.01)
	check(absf(ca.throttle_effective() - CarAudio.SHIFT_CUT_THROTTLE) < 0.01, "throttle not dipped in the cut: %f" % ca.throttle_effective())
	for i: int in 3:
		ca.update_audio(0.01)
	check(ca.duck() < 0.5, "volume not ducked during the cut: %f" % ca.duck())
	for i: int in 12:
		ca.update_audio(0.01)
	check(absf(ca.throttle_effective() - 1.0) < 0.01, "throttle dip did not end after %.0f ms" % (CarAudio.SHIFT_CUT_TIME * 1000.0))
	check(ca.duck() > 0.95, "volume duck did not recover: %f" % ca.duck())
	await cleanup([car])


func test_lift_off_fires_blowoff_and_load_tilt_and_deep_idle() -> void:
	var rig := _rig(true, true, "noctra_vela")  # turbo family
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.8
	car.input.throttle = 1.0
	for i: int in 30:
		ca.update_audio(DT)
	var pre: int = 0
	for p: AudioStreamPlayer3D in ca._shots:
		pre += 1 if p.playing else 0
	car.input.throttle = 0.5  # eased lift over several frames still counts: the throttle peak is remembered
	ca.update_audio(DT)
	car.input.throttle = 0.0
	ca.update_audio(DT)
	var post: int = 0
	for p: AudioStreamPlayer3D in ca._shots:
		post += 1 if p.playing else 0
	check(post > pre, "no blow-off after a lift at high rpm")
	var w_on: float = ca.voice_gain(1)
	var w_off: float = ca.voice_gain(0)
	check(EngineLayers.band_pitch(900.0, 0) < 0.75, "idle is not deeper than the old clamp")
	check(CarAudio.LOAD_TILT_ON > CarAudio.LOAD_TILT_OFF * 1.3, "on/off load level difference too small to hear")
	metric("load_voice_gain_on_off", [snappedf(w_on, 0.001), snappedf(w_off, 0.001)])
	await cleanup([car])


func test_rival_nitro_surge_expires_and_rearms() -> void:
	var rig := _rig(false)
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	ca.update_audio(DT)
	for cycle: int in 2:
		car.nitro_active = true
		ca.update_audio(DT)
		check(ca._nitro_boost > CarAudio.NITRO_BURN_LEVEL, "rival ignition surge missing")
		for tick: int in ceili(CarAudio.NITRO_SURGE_S / DT):
			ca.update_audio(DT)
		check(is_equal_approx(ca._nitro_boost, CarAudio.NITRO_BURN_LEVEL), "rival surge persisted into burn")
		car.nitro_active = false
		ca.update_audio(DT)
		check(is_zero_approx(ca._nitro_boost), "rival boost persisted after release")
	await cleanup([car])


func test_rival_level_follows_rpm_and_keeps_a_floor() -> void:
	var rig := _rig(false)
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.input.throttle = 1.0
	car.rpm_norm = 0.3
	for i: int in 180:
		ca.update_audio(DT)
	var low_db: float = ca.rival_engine_db()
	car.rpm_norm = 0.99
	for i: int in 180:
		ca.update_audio(DT)
	var red_db: float = ca.rival_engine_db()
	metric("rival_mid_db_low_high", [snappedf(low_db, 0.1), snappedf(red_db, 0.1)])
	check(red_db > -25.0, "rival is silent at redline: %f dB" % red_db)
	# 2026-12-04: rivals play their own family's band loops (CarAudio._update_rival); a rival at redline is louder than at 30%
	check(ca.rival_layered, "rival is not on the layered band loops")
	check(red_db > low_db, "rival level does not rise with rpm: low %f red %f" % [low_db, red_db])
	await cleanup([car])


func test_limiter_bounce_only_at_redline() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.input.throttle = 1.0
	car.rpm_norm = 0.5
	for i: int in 120:
		ca.update_audio(1.0 / 240.0)
	check(ca.bounce() > 0.999, "bounce active below the limiter: %f" % ca.bounce())
	car.rpm_norm = 1.0
	var lo: float = 1.0
	var hi: float = 0.0
	for i: int in 240:
		ca.update_audio(1.0 / 240.0)
		lo = minf(lo, ca.bounce())
		hi = maxf(hi, ca.bounce())
	metric("limiter_bounce_min_max", [snappedf(lo, 0.01), snappedf(hi, 0.01)])
	check(lo < 0.75 and hi > 0.95, "limiter does not bounce: min %f max %f" % [lo, hi])
	await cleanup([car])


func test_race_trace_20s() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	var rows := PackedStringArray()
	rows.append("t_s,gear,rpm_norm,rpm_abs,throttle_in,throttle_eff,duck,bounce,slot0_band,slot1_band,v0_gain,v1_gain,v2_gain,v3_gain,v0_pitch,v2_pitch,voices,update_us")
	var max_voices: int = 0
	var max_us: int = 0
	var sum_us: int = 0
	var shift_frames: int = 0
	var two_band_frames: int = 0
	var min_level: float = INF  ## quietest engine level outside the cut and the limiter dips (gap check)
	var frames: int = int(round(20.0 / DT))
	for f: int in frames:
		var t: float = f * DT
		var p: Array = _profile(t)
		car.rpm_norm = p[0]
		car.gear = p[1]
		car.input.throttle = p[2]
		if ca.slot_bands()[0] >= 0 and ca.slot_bands()[1] >= 0:
			two_band_frames += 1
		var t0: int = Time.get_ticks_usec()
		ca.update_audio(DT)
		var us: int = Time.get_ticks_usec() - t0
		max_us = maxi(max_us, us)
		sum_us += us
		var voices: int = ca.engine_voices_playing()
		max_voices = maxi(max_voices, voices)
		if ca.throttle_effective() < p[2] - 0.01:
			shift_frames += 1
		if t > 0.3 and ca.duck() > 0.9 and ca.bounce() > 0.9:
			var lv: float = 0.0
			for v: int in 4:
				lv += ca.voice_gain(v) * ca.voice_gain(v)
			min_level = minf(min_level, sqrt(lv))
		var sb: PackedInt32Array = ca.slot_bands()
		rows.append("%.4f,%d,%.3f,%.0f,%.2f,%.2f,%.3f,%.3f,%d,%d,%.4f,%.4f,%.4f,%.4f,%.3f,%.3f,%d,%d" % [
			t, car.gear, car.rpm_norm, ca.rpm_abs(), car.input.throttle, ca.throttle_effective(), ca.duck(), ca.bounce(),
			sb[0], sb[1], ca.voice_gain(0), ca.voice_gain(1), ca.voice_gain(2), ca.voice_gain(3),
			ca.voice_pitch(0), ca.voice_pitch(2), voices, us])
	var avg_us: float = float(sum_us) / frames
	metric("race20_max_engine_voices", max_voices)
	metric("race20_two_band_seconds", snappedf(two_band_frames * DT, 0.01))
	metric("race20_cut_seconds", snappedf(shift_frames * DT, 0.01))
	metric("race20_update_us_avg_max", [snappedf(avg_us, 0.1), max_us])
	metric("race20_min_engine_level", snappedf(min_level, 0.001))
	check(max_voices <= 4, "race trace plays %d voices" % max_voices)
	check(shift_frames >= 5 * 2, "upshift cuts not seen in the race trace: %d frames" % shift_frames)
	# Before slot stealing both slots held the fading old bands after each upshift: level fell to 0.001 for ~150 ms.
	check(min_level > 0.08, "engine drops out after an upshift: level %f" % min_level)
	var path: String = _log_path()
	if path != "":
		var fa := FileAccess.open(path, FileAccess.WRITE)
		check(fa != null, "cannot write audio log " + path)
		if fa != null:
			fa.store_string("\n".join(rows) + "\n")
			fa.close()
	await cleanup([car])


## Race profile: 3 s cycles, each an upshift to the next gear, rpm 0.45 to redline, 0.4 s held at the limiter,
## then 0.2 s lifted off (throttle 0), so the off-load voices carry weight in the trace too.
func _profile(t: float) -> Array:
	var cyc: float = 3.0
	var k: int = int(t / cyc)
	var ph: float = fmod(t, cyc)
	var gear: int = 1 + k % 6
	var rpm: float = 0.45
	var thr: float = 1.0
	if ph >= 2.8:
		rpm = 0.99
		thr = 0.0
	elif ph >= 2.4:
		rpm = 0.99
	elif ph >= 0.2:
		rpm = lerpf(0.45, 0.99, (ph - 0.2) / 2.2)
	return [rpm, gear, thr]


func _log_path() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--audio-log="):
			return a.trim_prefix("--audio-log=")
	return ""


func test_turbo_press_during_cooldown_does_not_fire_late() -> void:
	var rig := _rig(true, true, "noctra_vela")  # turbo family
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.5
	ca.update_audio(DT)
	car.input.throttle = 0.9
	ca.update_audio(DT)
	var first: int = ca._shot_next
	check(first == 1, "first throttle press did not play the spool")
	car.input.throttle = 0.3  # release without triggering the blow-off threshold
	ca.update_audio(DT)
	car.input.throttle = 0.9
	ca.update_audio(DT)  # second press occurs while the spool is cooling down
	for i: int in 120:
		ca.update_audio(DT)
	check(ca._shot_next == first, "held throttle fired a delayed spool after cooldown")
	car.input.throttle = 0.3
	ca.update_audio(DT)
	car.input.throttle = 0.9
	ca.update_audio(DT)
	check(ca._shot_next == (first + 1) % ca._shots.size(), "new press after cooldown did not play the spool")
	await cleanup([car])


func test_turbo_launch_waits_briefly_for_boost() -> void:
	var rig := _rig(true, true, "noctra_vela")  # turbo family
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.0
	ca.update_audio(DT)
	car.input.throttle = 0.9
	ca.update_audio(DT)
	check(ca._shot_next == 0, "spool played before boost RPM")
	for i: int in 20:
		ca.update_audio(DT)
	car.rpm_norm = 0.3
	ca.update_audio(DT)
	check(ca._shot_next == 1, "spool did not play as launch reached boost RPM")
	await cleanup([car])


func test_turbo_launch_window_expires() -> void:
	var rig := _rig(true, true, "noctra_vela")  # turbo family
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.0
	ca.update_audio(DT)
	car.input.throttle = 0.9
	for i: int in 70:
		ca.update_audio(DT)
	car.rpm_norm = 0.3
	ca.update_audio(DT)
	check(ca._shot_next == 0, "spool fired after launch window expired")
	await cleanup([car])


## 2026-12-14: Godot's 3D player cuts above 5 kHz by how far it plays under 0 dB, which took the hiss off the nitro and the hits.
func test_nitro_and_hits_keep_their_top_and_the_roar_stays_in_range() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	check(ca.nitro.attenuation_filter_db == 0.0, "the nitro roar is muffled")
	for p: AudioStreamPlayer3D in ca._shots:
		check(p.attenuation_filter_db == 0.0, "a one-shot is muffled")
	check(ca.roll.attenuation_filter_db < -1.0, "the road noise lost its filter: it would hiss")
	check_range(CarAudio.NITRO_GAIN, 0.45, 0.55, "nitro roar gain")
	Settings.buzz_test_mode = true
	var had: bool = Settings.haptics
	Settings.haptics = true
	Settings._last_buzz_ms = -1000000
	car.nitro_active = true
	var n0: int = Settings.buzz_fired
	for i: int in 24:  # 0.4 s: one pulse at 0.3 s
		ca.update_audio(DT)
	check(Settings.buzz_fired == n0 + 1, "the burning nitro gave %d pulses in 0.4 s, expected 1" % (Settings.buzz_fired - n0))
	car.nitro_active = false
	Settings._last_buzz_ms = -1000000
	for i: int in 24:
		ca.update_audio(DT)
	check(Settings.buzz_fired == n0 + 1, "the rumble goes on after the nitro")
	Settings.haptics = had
	Settings.buzz_test_mode = false
	await cleanup([car])


func test_wave4_non_turbo_car_has_no_boost_sounds() -> void:
	var rig := _rig()  # the V8 hero: naturally aspirated here, so no spool, whistle or blow-off
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.8
	car.input.throttle = 1.0
	for i: int in 60:
		ca.update_audio(DT)
	car.input.throttle = 0.0
	for i: int in 5:
		ca.update_audio(DT)
	check(not ca.has_turbo(), "the V8 should not have a turbo")
	check(ca.boost == 0.0 and not ca.whistle.playing, "V8 shows boost or whistle")
	var streams: Array[AudioStream] = []
	for p: AudioStreamPlayer3D in ca._shots:
		if p.playing:
			streams.append(p.stream)
	check(not streams.has(AudioLib.get_stream(&"blowoff")) and not streams.has(AudioLib.get_stream(&"turbo_whoosh")), "V8 played a turbo one-shot")
	await cleanup([car])


func test_wave4_boost_lags_the_throttle_and_whistle_follows() -> void:
	var rig := _rig(true, true, "noctra_vela")
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	check(ca.has_turbo(), "the V6 should have a turbo")
	car.rpm_norm = 0.8
	car.input.throttle = 1.0
	for i: int in 12:  # 0.2 s
		ca.update_audio(DT)
	var early: float = ca.boost
	for i: int in 120:
		ca.update_audio(DT)
	var full: float = ca.boost
	var pitch_full: float = ca.whistle.pitch_scale
	var vol_full: float = ca.whistle.volume_db
	car.input.throttle = 0.0
	for i: int in 30:  # 0.5 s of lift
		ca.update_audio(DT)
	metric("boost_0p2s_2s_after_lift", [snappedf(early, 0.01), snappedf(full, 0.01), snappedf(ca.boost, 0.01)])
	check(early < 0.5 and full > 0.9, "boost does not lag then fill: %f then %f" % [early, full])
	check(pitch_full > 1.7 and ca.whistle.playing and vol_full > -15.0, "whistle not audible at full boost: pitch %f vol %f" % [pitch_full, vol_full])
	check(ca.boost < full * 0.4 and ca.whistle.pitch_scale < pitch_full - 0.4, "boost and whistle pitch did not fall after a lift")
	await cleanup([car])


func test_wave4_upshift_plays_a_clunk_and_overrun_pops_follow_a_lift() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.9
	car.input.throttle = 1.0
	car.gear = 2
	ca.update_audio(DT)
	car.gear = 3
	var clunk: bool = false
	for i: int in 12:
		ca.update_audio(DT)
		for p: AudioStreamPlayer3D in ca._shots:
			if p.playing and p.stream == AudioLib.get_stream(&"shift_clunk"):
				clunk = true
	check(clunk, "no gear clunk after an upshift")
	var pops: int = 0
	car.rpm_norm = 0.8
	car.input.throttle = 0.0
	for i: int in 240:  # 4 s: after the lift the pipe pops at random, then it stops
		var n: int = ca._pops.size()
		ca.update_audio(DT)
		pops += maxi(0, ca._pops.size() - n)
	metric("overrun_pops_in_4s_after_lift", pops)
	check(pops >= 2, "V8 overrun did not pop after a lift (%d)" % pops)
	var late: int = 0
	for i: int in 120:
		var n: int = ca._pops.size()
		ca.update_audio(DT)
		late += maxi(0, ca._pops.size() - n)
	check(late == 0, "overrun pops continued after the window (%d)" % late)
	await cleanup([car])


func test_wave4_road_noise_by_speed_and_scrub_by_slip() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.speed_kmh = 5.0
	for i: int in 30:
		ca.update_audio(DT)
	check(ca.roll.volume_db <= -60.0, "road noise at walking pace")
	car.speed_kmh = 150.0
	for i: int in 30:
		ca.update_audio(DT)
	var rolling: float = ca.roll.volume_db
	check(ca.roll.playing and rolling > -25.0, "no road noise at 150 km/h: %f" % rolling)
	check(not ca.scrub.playing, "scrub plays without slip")
	for w: int in 4:
		car.wheel_slip[w] = 0.95
	for i: int in 60:
		ca.update_audio(DT)
	check(ca.scrub.playing and ca.scrub.volume_db > -30.0, "no tyre scrub at full slip: %f" % ca.scrub.volume_db)
	check(ca.roll.volume_db < rolling - 2.0, "road noise did not duck while sliding")
	await cleanup([car])


func test_wave4_environment_reverb_is_on_sfx_and_engine_buses() -> void:
	AudioLib.set_environment(&"street")
	for bus_name: StringName in [AudioLib.BUS_SFX, &"Engine"]:
		var bus: int = AudioServer.get_bus_index(bus_name)
		check(bus >= 0, "%s bus missing" % bus_name)
		var found: bool = false
		for e: int in AudioServer.get_bus_effect_count(bus):
			var rv := AudioServer.get_bus_effect(bus, e) as AudioEffectReverb
			if rv != null and AudioServer.is_bus_effect_enabled(bus, e):
				found = rv.wet > 0.05 and rv.wet < 0.3
		check(found, "%s has no street reverb" % bus_name)
	AudioLib.set_environment(&"street")
	check(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(AudioLib.BUS_SFX)) == 1, "set_environment stacked a second reverb")


## The fallback path (layered_engine=false or a missing loop) still knows the car's engine family: a V6 there
## keeps its turbo and pops at the V6 rate. It used to keep the default V8 index, so the turbo layers vanished.
func test_fallback_path_keeps_the_engine_family() -> void:
	var rig := _rig(true, false, "noctra_vela")  # turbo family
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	check(not ca.layered, "the fallback rig went layered")
	car.rpm_norm = 0.5
	ca.update_audio(DT)
	check(ca.engine_index == 1, "V6 on the fallback path reads engine %d, expected 1 (v6)" % ca.engine_index)
	check(ca.has_turbo(), "a V6 on the fallback path lost its turbo")
	await cleanup([car])


## A downshift rev-match blip spins the engine up, so the turbo should not fall away during it: the boost target
## follows the blipped throttle, not only the pedal.
func test_downshift_blip_keeps_the_turbo_spinning() -> void:
	var rig := _rig(true, true, "noctra_vela")
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.8
	car.input.throttle = 1.0
	for i: int in 180:
		ca.update_audio(DT)
	var built: float = ca.boost
	check(built > 0.9, "boost did not build: %f" % built)
	car.input.throttle = 0.0
	car.gear = 4
	ca.update_audio(DT)
	var at_shift: float = ca.boost
	car.gear = 3  # downshift above walking pace: blip
	ca.update_audio(DT)
	check(ca.blip_timer > 0.0, "no blip on the downshift")
	for i: int in 6:
		ca.update_audio(DT)
	metric("boost_blip_fall", snappedf(ca.boost / maxf(at_shift, 1e-6), 0.01))
	check(ca.boost > at_shift * 0.85, "boost fell to %f of %f during the rev-match blip" % [ca.boost, at_shift])
	await cleanup([car])


func _shot_playing(ca: CarAudio, id: StringName) -> bool:
	for p: AudioStreamPlayer3D in ca._shots:
		if p.playing and p.stream == AudioLib.get_stream(id):
			return true
	return false


## 2026-12-14: the exhaust cracks on a hard upshift at high revs and stays quiet on a lazy one.
func test_hard_upshift_cracks_and_a_lazy_one_does_not() -> void:
	for hard: bool in [true, false]:
		var rig := _rig()
		var car: ArcadeCar = rig[0]
		var ca: CarAudio = rig[1]
		car.rpm_norm = 0.95 if hard else 0.5
		car.input.throttle = 1.0 if hard else 0.6
		car.gear = 2
		for i: int in 30:
			ca.update_audio(DT)
		car.gear = 3
		car.rpm_norm *= 0.6
		var crack: bool = false
		for i: int in 10:
			ca.update_audio(DT)
			crack = crack or _shot_playing(ca, &"shift_crack")
		check(crack == hard, "shift crack %s on a %s upshift" % [crack, "hard" if hard else "lazy"])
		await cleanup([car])


## 2026-12-14: a light contact makes the engine step back for a moment, then the engine is back at full level.
func test_engine_steps_back_under_a_hit() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.7
	car.input.throttle = 1.0
	for i: int in 60:
		ca.update_audio(DT)
	var level := func() -> float: return sqrt(ca.voice_gain(0) ** 2 + ca.voice_gain(1) ** 2 + ca.voice_gain(2) ** 2 + ca.voice_gain(3) ** 2)
	var before: float = level.call()
	car.hit.emit(4000.0, Vector3.ZERO)  # 2026-12-15: 1500 N*s is a touch now (about 1 m/s), no duck
	for i: int in 6:
		ca.update_audio(DT)
	check(level.call() < before * 0.75, "engine does not step back under a hit: %f of %f" % [level.call(), before])
	check(_shot_playing(ca, &"impact_light"), "no light impact")
	for i: int in 40:
		ca.update_audio(DT)
	check(level.call() > before * 0.97, "engine did not return after a hit: %f of %f" % [level.call(), before])
	await cleanup([car])


## A scrape along a wall is a row of hits: only the first one steps the engine back, or it would be half silent all the way.
func test_engine_is_not_held_down_by_a_scrape() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.7
	car.input.throttle = 1.0
	for i: int in 60:
		ca.update_audio(DT)
	var level := func() -> float: return sqrt(ca.voice_gain(0) ** 2 + ca.voice_gain(1) ** 2 + ca.voice_gain(2) ** 2 + ca.voice_gain(3) ** 2)
	var before: float = level.call()
	for i: int in 120:
		if i % 6 == 0:
			car.hit.emit(4000.0 if i % 12 == 0 else 5200.0, Vector3.ZERO)
		ca.update_audio(DT)
	check(level.call() > before * 0.95, "engine held down during a scrape: %f of %f" % [level.call(), before])
	await cleanup([car])


## 2026-12-14: feathering the throttle gives at most one short burst of overrun pops per cooldown.
func test_overrun_pops_are_rate_limited() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.8
	var pops: int = 0
	for i: int in int(CarAudio.OVERRUN_COOLDOWN / DT) - 30:
		car.input.throttle = 1.0 if i % 40 < 20 else 0.0
		var n: int = ca._pops.size()
		ca.update_audio(DT)
		pops += maxi(0, ca._pops.size() - n)
	metric("overrun_pops_feathering", pops)
	check(pops <= CarAudio.OVERRUN_MAX_POPS, "%d pops while feathering the throttle" % pops)
	await cleanup([car])


## 2026-12-14: nitro opens with a hiss, punches, then settles; it goes out softly.
func test_nitro_punches_then_settles() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	ca.update_audio(DT)
	car.nitro_active = true
	ca.update_audio(DT)  # 2026-12-15: the hiss gate is 30 ms (120 ms before), so one frame; the punch is already playing
	check(_shot_playing(ca, &"nitro_ignite"), "no ignition")
	check(not ca.nitro.playing, "the roar starts before the hiss is over")
	for i: int in 2:
		ca.update_audio(DT)
	for i: int in 15:
		ca.update_audio(DT)
	var punch: float = ca.nitro.volume_db
	for i: int in 120:
		ca.update_audio(DT)
	var steady: float = ca.nitro.volume_db
	metric("nitro_punch_steady_db", [snappedf(punch, 0.1), snappedf(steady, 0.1)])
	check(punch > steady + 1.0, "nitro has no punch: %f then %f" % [punch, steady])
	car.nitro_active = false
	for i: int in 12:
		ca.update_audio(DT)
	check(ca.nitro.playing and ca.nitro.volume_db < steady - 2.0, "nitro does not fade out softly")
	await cleanup([car])
