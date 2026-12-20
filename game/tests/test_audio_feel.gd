extends "res://tests/test_case.gd"
## Round 9 sound lane: engine level by rpm, nitro answer, wind by speed, rpm response, the shift clunk on a phone speaker,
## the top-speed flutter on cars without gear ratios, tyre voices and per-car engine trim.
## Step CarAudio.update_audio with stubs and with the same tuned models as a race.

const SPEC_DIR := "res://vehicles/specs/"
const DT: float = 1.0 / 60.0


func _rig(spec_name: String = "noctra_sable") -> Array:
	var car := ArcadeCar.new()
	add(car)
	car.spec = load(SPEC_DIR + spec_name + ".tres") as CarSpec
	car.is_grounded = true
	car.speed_kmh = 120.0
	car.input.throttle = 1.0
	var ca := CarAudio.new()
	car.add_child(ca)
	return [car, ca]


func _gain_sum(ca: CarAudio) -> float:
	var s: float = 0.0
	for v: int in 4:
		s += ca.voice_gain(v)
	return s


func _settle_rpm(car: ArcadeCar, ca: CarAudio, rpm: float) -> float:
	car.rpm_norm = rpm
	for i: int in 180:
		ca.update_audio(DT)
	return _gain_sum(ca)


func test_engine_is_quieter_at_idle_than_at_the_top() -> void:
	var rig := _rig()
	var lo: float = _settle_rpm(rig[0], rig[1], 0.1)
	var hi: float = _settle_rpm(rig[0], rig[1], 0.9)
	metric("engine_gain_sum_low_high", [snappedf(lo, 0.001), snappedf(hi, 0.001), snappedf(lo / hi, 0.001)])
	check_range(lo / hi, 0.55, 0.75, "engine gain at rpm 0.1 over rpm 0.9")
	check(is_equal_approx(CarAudio.engine_level(0.9), 1.0), "the level at the top is not 1.0")
	check(CarAudio.engine_level(1.0) == 1.0 and CarAudio.engine_level(0.0) == CarAudio.ENGINE_LEVEL_IDLE, "level curve ends are off")
	await cleanup([rig[0]])


func test_nitro_answers_inside_100_ms_and_lifts_the_engine() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	var twin := _rig()
	var car2: ArcadeCar = twin[0]
	var ca2: CarAudio = twin[1]
	car.rpm_norm = 0.6
	car2.rpm_norm = 0.6
	for i: int in 30:
		ca.update_audio(DT)
		ca2.update_audio(DT)
	var base_rpm: float = ca2.rpm_abs()
	car.nitro_active = true
	var t_ok: float = -1.0
	var whoosh: bool = false
	var ignite: bool = false
	for i: int in 12:  # 0.2 s
		ca.update_audio(DT)
		ca2.update_audio(DT)
		if t_ok < 0.0 and ca.nitro.volume_db > -20.0:
			t_ok = (i + 1) * DT
		for p: AudioStreamPlayer3D in ca._shots:
			if p.playing and p.stream == AudioLib.get_stream(&"turbo_whoosh"):
				whoosh = true
			if p.playing and p.stream == AudioLib.get_stream(&"nitro_ignite"):
				ignite = true
	metric("nitro_above_minus20_db_at_s", t_ok)
	check(t_ok > 0.0 and t_ok <= 0.10, "the nitro roar is above -20 dB only after %.3f s" % t_ok)
	check(ignite, "no ignition sound")
	check(not ca.has_turbo() and whoosh, "a car without a turbo gets no ignition whoosh")
	var lift: float = ca.rpm_abs() - ca2.rpm_abs()
	metric("nitro_rpm_lift_0_2s", [snappedf(base_rpm, 1.0), snappedf(lift, 1.0)])
	check(lift >= 150.0, "the engine does not surge under the nitro: %.0f rpm" % lift)
	await cleanup([car, car2])


func test_wind_is_heard_from_city_speeds_and_keeps_its_top() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	var prev: float = -100.0
	var by: Dictionary = {}
	var spd: float = 20.0
	while spd <= 280.0:
		car.speed_kmh = spd
		ca.update_audio(DT)
		check(ca.wind.volume_db >= prev - 0.001, "wind falls at %.0f km/h" % spd)
		prev = ca.wind.volume_db
		by[int(spd)] = [ca.wind.volume_db, ca.air.volume_db]
		spd += 10.0
	metric("wind_db_air_db_60_100_120_200", [by[60], by[100], by[120], by[200]])
	check(by[100][0] >= -16.0, "wind at 100 km/h is %.1f dB" % by[100][0])
	check(db_to_linear(by[120][0]) >= 0.25, "wind at 120 km/h is %.2f linear" % db_to_linear(by[120][0]))
	check(by[120][0] > by[60][0] + 6.0, "120 km/h is not clearly above 60 km/h")
	check(by[60][1] > -40.0 and by[30][1] <= -60.0, "the air layer is not heard at 60 km/h or is heard at 30")
	var today_200: float = linear_to_db(smoothstep(75.0, 250.0, 200.0) * 0.95)  # the curve before 2026-12-15
	check(absf(by[200][0] - today_200) <= 1.0, "wind at 200 km/h moved %.2f dB from today" % (by[200][0] - today_200))
	check(ca.air.attenuation_filter_db == 0.0, "the air layer is muffled")
	await cleanup([car])


func test_rpm_follows_a_step_within_100_ms() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.3
	var shown: float = 0.3  # the car's own smoothing, as ArcadeCar applies it to its displayed rpm
	for i: int in 30:
		ca.update_audio(DT)
	var start: float = ca.rpm_smooth
	var reached: float = 0.0
	for i: int in 6:  # 100 ms
		shown = lerpf(shown, 0.8, clampf(ArcadeCar.RPM_DISP_RATE * DT, 0.0, 1.0))
		car.rpm_norm = shown
		ca.update_audio(DT)
		reached = (ca.rpm_smooth - start) / (0.8 - start)
	metric("rpm_step_reached_100ms", snappedf(reached, 0.001))
	check(reached >= 0.9, "the pitch reaches %.2f of a step in 100 ms" % reached)
	await cleanup([car])


## 16-bit mono samples of a source WAV (the imported stream is QOA-compressed, so its data is not PCM). [samples, rate]
func _read_wav(path: String) -> Array:
	var b: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var rate: int = b.decode_u32(24)
	var pos: int = 12
	while pos + 8 <= b.size():
		var size: int = b.decode_u32(pos + 4)
		if b.slice(pos, pos + 4).get_string_from_ascii() == "data":
			var n: int = size / 2
			var x := PackedFloat32Array()
			x.resize(n)
			for i: int in n:
				x[i] = float(b.decode_s16(pos + 8 + i * 2)) / 32768.0
			return [x, rate]
		pos += 8 + size + (size & 1)
	return [PackedFloat32Array(), rate]


func _band_share(path: String, lo_hz: float) -> Array:
	var wav: Array = _read_wav(path)
	var x: PackedFloat32Array = wav[0]
	var rate: int = wav[1]
	var n: int = x.size()
	var peak: float = 0.0
	for i: int in n:
		peak = maxf(peak, absf(x[i]))
	var above: float = 0.0
	var total: float = 0.0
	var f: float = 50.0
	while f <= 8000.0:
		var wn: float = TAU * f / float(rate)
		var c: float = 2.0 * cos(wn)
		var s1: float = 0.0
		var s2: float = 0.0
		for i: int in n:
			var s0: float = x[i] + c * s1 - s2
			s2 = s1
			s1 = s0
		var p: float = s1 * s1 + s2 * s2 - c * s1 * s2
		total += p
		if f >= lo_hz:
			above += p
		f += 50.0
	return [above / maxf(total, 1e-12), peak, float(n) / float(rate)]


func test_shift_clunk_is_heard_on_a_phone_speaker() -> void:
	var r: Array = _band_share("res://assets/audio/sfx/shift_clunk.wav", 250.0)
	metric("shift_clunk_share_above_250hz_peak_s", [snappedf(r[0], 0.001), snappedf(r[1], 0.001), snappedf(r[2], 0.001)])
	check(r[0] >= 0.5, "only %.2f of the clunk energy is above 250 Hz" % r[0])
	check(r[1] < 0.9, "clunk peak %.3f" % r[1])
	check(r[2] <= 0.22, "clunk lasts %.3f s" % r[2])


func test_top_speed_flutter_on_a_car_without_gear_ratios() -> void:
	var rig := _rig("atmaca_stock")
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.spec = car.spec.duplicate() as CarSpec
	car.spec.gear_ratios = PackedFloat32Array()
	check(car.spec.gear_ratios.is_empty(), "the test car has gear ratios")
	car.input.throttle = 1.0
	car.rpm_norm = 0.963
	car.speed_kmh = car.spec.top_speed_kmh * 0.95
	car.gear = car.spec.gear_count
	var lo: float = 1.0
	var hi: float = 0.0
	for i: int in 30:  # 0.5 s
		ca.update_audio(DT)
		lo = minf(lo, ca.bounce())
		hi = maxf(hi, ca.bounce())
	metric("top_gear_flutter_min_max", [snappedf(lo, 0.01), snappedf(hi, 0.01)])
	check(lo < 0.85 and hi > 0.95, "no flutter in the last gear at top speed: %f %f" % [lo, hi])
	check(lo > 0.7, "the flutter is deeper than the gentle depth: %f" % lo)
	car.gear = 3
	var lo3: float = 1.0
	for i: int in 30:
		ca.update_audio(DT)
		lo3 = minf(lo3, ca.bounce())
	check(lo3 > 0.95, "flutter in a lower gear: %f" % lo3)
	car.gear = car.spec.gear_count
	car.speed_kmh = car.spec.top_speed_kmh * 0.5
	var lo5: float = 1.0
	for i: int in 30:
		ca.update_audio(DT)
		lo5 = minf(lo5, ca.bounce())
	check(lo5 > 0.95, "flutter far below top speed: %f" % lo5)
	await cleanup([car])


func test_tyres_answer_fast_and_keep_their_top() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.speed_kmh = 120.0
	car.wheel_slip = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	ca.update_audio(DT)
	car.wheel_slip = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	var g4: float = 0.0
	for i: int in 4:
		ca.update_audio(DT)
		g4 = ca.tyre.gain(3)
	metric("tyre_gain_after_4_frames", snappedf(g4, 0.001))
	check(g4 >= 0.5, "the tyre gain is %.2f after 4 frames" % g4)
	for p: AudioStreamPlayer3D in ca.tyre.players:
		check(p.attenuation_filter_db == 0.0, "a tyre voice is muffled")
	check(ca.scrub.attenuation_filter_db == 0.0, "the scrub voice is muffled")
	check(ca.roll.attenuation_filter_db < -1.0, "the road noise lost its filter")
	await cleanup([car])


func test_squeal_loop_joins_without_a_tick() -> void:
	var x: PackedFloat32Array = _read_wav("res://assets/audio/sfx/tyre_squeal_loop.wav")[0]
	var n: int = x.size()
	var diffs: Array[float] = []
	for i: int in range(n - 2000, n + 2000):  # the 4000 steps around the join
		diffs.append(absf(x[(i + 1) % n] - x[i % n]))
	var join: float = absf(x[0] - x[n - 1])
	var sorted: Array[float] = diffs.duplicate()
	sorted.sort()
	var med: float = sorted[sorted.size() / 2]
	var rms_a: float = 0.0
	var rms_b: float = 0.0
	for i: int in 1500:
		rms_a += x[n - 1500 + i] * x[n - 1500 + i]
		rms_b += x[i] * x[i]
	var jump_db: float = absf(10.0 * log(rms_b / rms_a) / log(10.0))
	metric("squeal_join_over_median_level_jump_db", [snappedf(join / med, 0.01), snappedf(jump_db, 0.01)])
	check(join <= 1.5 * med, "the squeal join step is %.2f times the local median" % (join / med))
	check(jump_db <= 0.5, "the squeal level jumps %.2f dB at the join" % jump_db)


func test_tuned_models_keep_their_note_as_player_and_rival() -> void:
	var notes := {}
	var heard := {}
	for id: String in CarCatalog.available_ids():
		var base := load(CarCatalog.spec_path(id)) as CarSpec
		var spec := GarageStats.tuned_spec(base, {"engine": 1, "weight": 1})
		var car := CarFactory.create(CarCatalog.scene_path(id), spec, Color.WHITE)
		car.freeze = true
		add(car)
		car.set_physics_process(false)
		car.speed_kmh = 132.0
		car.gear = 3
		car.input.throttle = 1.0
		car.rpm_norm = (5000.0 - spec.idle_rpm) / (spec.redline_rpm - spec.idle_rpm)
		var ca := CarAudio.new()
		var rival := CarAudio.new()
		rival.is_player = false
		car.add_child(ca)
		car.add_child(rival)
		for i: int in 24:
			ca.update_audio(DT)
			rival.update_audio(DT)
		var v := 1 if ca.voice_gain(1) > ca.voice_gain(3) else 3
		var band := ca.slot_bands()[v >> 1]
		check(band >= 0 and ca.voice_gain(v) > 0.01, id + " has no loaded engine band")
		if band >= 0:
			var other := rival.mid if band % 2 == 0 else rival.mid2
			var trim := ca.voice_pitch(v) * EngineLayers.REF_RPM[band] / 5000.0
			var cents := 1200.0 * log(trim) / log(2.0)
			var cutoff := ca._lv[v].attenuation_filter_cutoff_hz
			check_range(cents, -60.0, 60.0, id + " tone relative to rpm")
			check(trim * spec.redline_rpm <= 9000.0, id + " clips the highest pitch at redline")
			check(other.stream == ca._lv[v].stream and is_equal_approx(other.pitch_scale, ca.voice_pitch(v)), id + " rival note differs")
			check(other.attenuation_filter_cutoff_hz == cutoff, id + " rival tone differs")
			check(ca.engine_voices_playing() <= 4 and rival.engine_voices_playing() <= 2, id + " engine voice budget")
			var family := EngineLayers.engine_for_spec(spec)
			if not notes.has(family):
				notes[family] = []
			for note: Array in notes[family]:
				check(absf(note[0] - cents) >= 18.0 and cutoff != note[1], "%s too similar to %s" % [id, note[2]])
			notes[family].append([cents, cutoff, id])
			heard[id] = [snappedf(cents, 0.1), cutoff]
		# Shift at constant road speed, with the race gearbox's actual third-to-fourth step.
		check(spec.gear_ratios.size() >= 4, id + " has no fourth gear")
		if spec.gear_ratios.size() >= 4:
			var fourth := 5000.0 * spec.gear_ratios[3] / spec.gear_ratios[2]
			car.gear = 4
			car.rpm_norm = (fourth - spec.idle_rpm) / (spec.redline_rpm - spec.idle_rpm)
			ca.update_audio(DT)
			check(ca.shift_timer > 0.0 and ca.rpm_abs() < 5000.0, id + " gear change lost its rpm drop")
			for i: int in 24:
				ca.update_audio(DT)
			check(absf(ca.rpm_abs() - fourth) < 1.0 and _gain_sum(ca) > 0.1, id + " engine failed to settle in fourth")
		await cleanup([car])
	metric("tuned_model_cents_and_cutoff_hz", heard)
	check(heard.size() >= 10, "fewer than ten distinct production engines")


func test_explicit_turbo_flag_overrides_the_engine_family() -> void:
	var rig := _rig("kestrel_gtr")
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	check(ca.has_turbo(), "stock turbo is missing")
	car.spec = car.spec.duplicate() as CarSpec
	car.spec.set_meta(&"turbo", false)
	_settle_rpm(car, ca, 0.8)
	check(not ca.has_turbo() and ca.boost == 0.0 and ca.whistle.volume_db <= -79.0, "disabled turbo is audible")
	await cleanup([car])


func test_each_car_has_its_own_engine_pitch_inside_the_family() -> void:
	var fam: Dictionary = {}
	for entry: Dictionary in CarCatalog.ALL_CARS:
		var id: String = entry["id"]
		var s: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
		var e: int = EngineLayers.engine_for_spec(s)
		var t: float = EngineLayers.trim_for_spec(s)
		check(t >= 0.9 and t <= 1.1, "%s trim %.3f" % [id, t])
		if not fam.has(e):
			fam[e] = []
		fam[e].append([s.mass_kg, t, id])
	var worst: float = 0.0
	var widest: float = 0.0
	for e: int in fam:
		var list: Array = fam[e]
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i: int in list.size() - 1:
			check(list[i][1] >= list[i + 1][1], "family %d: heavier %s is not lower than %s" % [e, list[i + 1][2], list[i][2]])
		var spread: float = list[0][1] / list[list.size() - 1][1] - 1.0
		worst = maxf(worst, spread)
		if list.size() >= 2:
			widest = maxf(widest, spread)
		check(spread <= 0.12, "family %d spread %.3f" % [e, spread])
	metric("trim_spread_widest_family", snappedf(worst, 0.001))
	check(widest >= 0.04, "no family has a spread of 4 percent: %.3f" % widest)
	var titan: float = EngineLayers.trim_for_spec(load(SPEC_DIR + "noctra_titan.tres") as CarSpec)
	var sable: float = EngineLayers.trim_for_spec(load(SPEC_DIR + "noctra_sable.tres") as CarSpec)
	var atm: float = EngineLayers.trim_for_spec(load(SPEC_DIR + "atmaca_stock.tres") as CarSpec)
	check(titan < sable and sable < atm, "trims not ordered by mass: %f %f %f" % [titan, sable, atm])
	check(EngineLayers.engine_for_spec(load(SPEC_DIR + "noctra_sable.tres") as CarSpec) == 2, "the starter left the v8 family")
	for id: String in ["noctra_sable", "police_interceptor", "police_patrol", "police_suv"]:
		check((load(SPEC_DIR + id + ".tres") as CarSpec).has_meta(&"engine_type"), "%s does not name its engine" % id)
	# the pitch of a trimmed car stays inside the band: the trim moves the rpm the bands are chosen by, so band_pitch never clamps
	var rig := _rig("noctra_titan")
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	for r: float in [0.05, 0.3, 0.6, 0.95, 1.0]:
		car.rpm_norm = r
		for i: int in 120:
			ca.update_audio(DT)
		for v: int in 4:
			check(ca.voice_pitch(v) <= EngineLayers.BAND_PITCH_MAX + 0.0001, "pitch %f above the band maximum" % ca.voice_pitch(v))
	await cleanup([car])
