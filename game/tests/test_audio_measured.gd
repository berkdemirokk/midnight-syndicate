extends "res://tests/test_case.gd"
## Audio checks that came out of measuring the real mix (docs/design/AUDIO_MEASURED.md, tools/audio_levels.py):
## shipped files keep peak headroom and carry no DC, every engine loop's firing line sits where its rpm says, the
## Master bus ends in a hard limiter with true-peak room, the music ducks under the engine as well as under the
## effects, and the level choices that the measurement fixed stay where they were put.

const SHORT_S: float = 2.1  ## files up to this length are scanned sample by sample (loops, one-shots, UI)
const PEAK_MAX: float = 0.9  ## -0.9 dBFS: the synth normalises to -1.0
const DC_MAX: float = 0.01
const CYLINDERS: Array[int] = [4, 6, 8, 12]  ## EngineLayers.ENGINE_NAMES order: i4, v6, v8, hy
const GOERTZEL_N: int = 22050  ## half a second: 2 Hz bins
const ENGINE_REAL_DIR := "res://assets/audio/engine_real/"


func _pcm(id: StringName) -> PackedByteArray:
	var path: String = AudioLib.DIR + (AudioLib.FILES[id] as Array)[0]
	if not path.ends_with(".wav"):
		return PackedByteArray()
	var raw := FileAccess.get_file_as_bytes(path)
	return raw.slice(44, 44 + raw.decode_u32(40)) if raw.decode_u16(22) == 1 and raw.decode_u16(34) == 16 else PackedByteArray()


func test_short_files_keep_headroom_and_no_dc() -> void:
	var worst_peak: float = 0.0
	var n: int = 0
	for id: StringName in AudioLib.FILES:
		var pcm := _pcm(id)
		if pcm.is_empty() or pcm.size() > int(SHORT_S * 44100.0) * 2:
			continue
		var peak: int = 0
		var total: int = 0
		var squares: float = 0.0
		for i: int in range(0, pcm.size(), 2):
			var v: int = pcm.decode_s16(i)
			total += v
			squares += float(v) * float(v)
			peak = maxi(peak, absi(v))
		n += 1
		if str(id).begins_with("eng_"):  # every engine loop at one level: the game adds the same gain to each
			var rms: float = sqrt(squares / float(pcm.size() / 2)) / 32768.0
			check(absf(rms - EngineLayers.LOOP_RMS_ALL) < 0.008, "%s RMS %.3f is not %.2f" % [id, rms, EngineLayers.LOOP_RMS_ALL])
		worst_peak = maxf(worst_peak, float(peak) / 32768.0)
		check(float(peak) / 32768.0 <= PEAK_MAX, "%s peaks at %.3f of full scale" % [id, float(peak) / 32768.0])
		check(absf(float(total) / float(pcm.size() / 2) / 32768.0) <= DC_MAX, "%s carries DC" % id)
	metric("files_scanned", n)
	metric("worst_peak", snappedf(worst_peak, 0.001))
	check(n >= 60, "only %d files scanned" % n)


## Power of pcm at freq (Goertzel over the first GOERTZEL_N samples).
func _power(pcm: PackedByteArray, freq: float) -> float:
	var k: float = 2.0 * cos(TAU * freq / 44100.0)
	var s1: float = 0.0
	var s2: float = 0.0
	for i: int in mini(GOERTZEL_N, pcm.size() / 2):
		var s0: float = float(pcm.decode_s16(i * 2)) + k * s1 - s2
		s2 = s1
		s1 = s0
	return s1 * s1 + s2 * s2 - k * s1 * s2


func test_engine_loops_fire_at_their_rpm() -> void:
	# The firing line of a loop is rpm / 60 * cylinders / 2. It must be there, and stronger than the same loop's
	# content a third of an octave to either side: that is what makes a four, a six, an eight and a twelve differ.
	for e: int in EngineLayers.ENGINE_NAMES.size():
		for b: int in EngineLayers.BANDS:
			var pcm := _pcm(EngineLayers.loop_id(e, b, 1))
			check(not pcm.is_empty(), "%s band %d on-load loop is not 16-bit mono" % [EngineLayers.ENGINE_NAMES[e], b + 1])
			if pcm.is_empty():
				continue
			var f0: float = EngineLayers.REF_RPM[b] / 60.0 * float(CYLINDERS[e]) / 2.0
			var line: float = _power(pcm, f0)
			var beside: float = maxf(_power(pcm, f0 * 1.26), _power(pcm, f0 / 1.26))
			check(line > beside * 4.0, "%s band %d: firing line at %.0f Hz is not 6 dB above its neighbourhood" % [EngineLayers.ENGINE_NAMES[e], b + 1, f0])


func test_master_ends_in_a_hard_limiter() -> void:
	var found: bool = false
	for i: int in AudioServer.get_bus_effect_count(0):
		var fx: AudioEffect = AudioServer.get_bus_effect(0, i)
		check(not (fx is AudioEffectLimiter), "the soft limiter is back on Master (it let true peaks through at +1.6 dBTP)")
		if fx is AudioEffectHardLimiter:
			found = true
			check((fx as AudioEffectHardLimiter).ceiling_db <= -1.5, "limiter ceiling %.1f dB leaves no true-peak room" % (fx as AudioEffectHardLimiter).ceiling_db)
	check(found, "no hard limiter on the Master bus")


func test_engine_voice_gain_fits_under_the_player_cap() -> void:
	# AudioStreamPlayer3D caps a voice at max_db (+3 dB). Before the loops were levelled at the source the quiet ones
	# needed up to +11 dB and came out short; the loudest voice gain must now stay under the cap.
	var gain: float = EngineLayers.TARGET_RMS / EngineLayers.LOOP_RMS_ALL * CarAudio.LOAD_TILT_ON * CarAudio.LAYER_GAIN
	metric("engine_voice_gain_db", snappedf(linear_to_db(gain), 0.1))
	var probe := AudioStreamPlayer3D.new()
	check(linear_to_db(gain) <= probe.max_db, "full-weight engine voice needs %.1f dB, above max_db" % linear_to_db(gain))
	probe.free()
	for e: int in EngineLayers.ENGINE_NAMES.size():
		for b: int in EngineLayers.BANDS:
			check(is_equal_approx(EngineLayers.loop_norm(e, b, 0), EngineLayers.loop_norm(e, b, 1)), "on and off loops no longer share a level")


func test_mix_level_choices_from_the_measurement() -> void:
	# Each of these was a measured defect (AUDIO_MEASURED.md): the engine under the tyres and level with the music,
	# UI one-shots at full scale over the menu music, the race music as loud as the menu loop.
	check(EngineLayers.TARGET_RMS >= 0.15, "engine level back at %.2f: it sat 7 dB under the effects bed at 0.10" % EngineLayers.TARGET_RMS)
	check(TyreAudio.GAIN_SCALE <= 0.25, "tyre voices back at %.2f: 9 to 12 dB above the engine in every corner at 0.4" % TyreAudio.GAIN_SCALE)
	check_range(MusicPlayer.RACE_TRIM_DB, -6.0, -3.0, "race music trim: lower is gone on a phone speaker, higher fights the engine")
	check(UiSounds.TRIM_DB <= -3.0, "UI one-shots are back at full scale")
	var mp: MusicPlayer = MusicPlayer.get_instance()
	await frames(2)
	mp.play_menu(0.0)
	mp._process(0.016)
	var menu_db: float = mp.current_player().volume_db
	mp.play_race(0.0)
	mp._process(0.016)
	check(mp.current_player().volume_db <= menu_db + MusicPlayer.RACE_TRIM_DB + 0.01, "a race track plays at the menu loop's level")
	mp.stop(0.0)


## The real-recording engine loops (assets/audio/engine_real, made by tools/audio_synth/engine_real.py and preferred
## by AudioLib.REAL_OVERRIDES): exactly one 2 s game loop each, at the RMS the gain table expects, with headroom, no
## DC and a clean seam. The old tool resampled the window in time, so a 2.6x band came out 0.64 s long; a band loop
## must be the same length as every other loop or the crossfade and the pitch (rpm / REF) no longer line up.
func test_real_engine_loops_are_game_length_and_clean() -> void:
	var names := PackedStringArray()
	var da := DirAccess.open(ENGINE_REAL_DIR)
	if da == null:
		return  # the real loops are optional: AudioLib falls back to the synthesised ones
	for f: String in da.get_files():
		if f.ends_with(".wav"):
			names.append(f)
	check(names.size() >= 12, "only %d real engine loops present" % names.size())
	var worst_peak: float = 0.0
	var worst_rms_err: float = 0.0
	var worst_seam: float = 0.0
	for f: String in names:
		var raw := FileAccess.get_file_as_bytes(ENGINE_REAL_DIR + f)
		check(raw.size() > 100, "missing file " + f)
		if raw.size() <= 100:
			continue
		check(raw.decode_u16(22) == 1 and raw.decode_u16(34) == 16, f + " is not 16-bit mono")
		check(raw.decode_u32(24) == 44100, f + " is not 44.1 kHz")
		var frames: int = raw.decode_u32(40) / 2
		check(frames == 88200, "%s is %.3f s, not the 2.0 s game loop" % [f, frames / 44100.0])
		var peak: int = 0
		var total: int = 0
		var squares: float = 0.0
		for i: int in frames:
			var v: int = raw.decode_s16(44 + i * 2)
			total += v
			squares += float(v) * float(v)
			peak = maxi(peak, absi(v))
		var rms: float = sqrt(squares / float(frames)) / 32768.0
		var is_on: bool = f.contains("_on")
		var want: float = EngineLayers.LOOP_RMS_ALL if is_on else EngineLayers.LOOP_RMS_ALL * 0.92
		worst_rms_err = maxf(worst_rms_err, absf(rms - want))
		check(absf(rms - want) < 0.008, "%s RMS %.3f is not %.3f" % [f, rms, want])
		worst_peak = maxf(worst_peak, float(peak) / 32768.0)
		check(float(peak) / 32768.0 <= PEAK_MAX, "%s peaks at %.3f of full scale" % [f, float(peak) / 32768.0])
		check(absf(float(total) / float(frames) / 32768.0) <= DC_MAX, f + " carries DC")
		var jump: float = absf(float(raw.decode_s16(44) - raw.decode_s16(44 + (frames - 1) * 2)))
		var mean_d: float = 0.0
		for i: int in 3000:
			mean_d += absf(float(raw.decode_s16(44 + (i + 1) * 2) - raw.decode_s16(44 + i * 2)))
		mean_d /= 3000.0
		worst_seam = maxf(worst_seam, jump / maxf(mean_d, 1.0))
		check(jump <= maxf(mean_d * 5.0, 1800.0), "audible loop seam in %s: jump %.0f vs mean step %.0f" % [f, jump, mean_d])
	metric("real_loops", names.size())
	metric("real_worst_peak", snappedf(worst_peak, 0.001))
	metric("real_worst_rms_error", snappedf(worst_rms_err, 0.001))
	metric("real_worst_seam", snappedf(worst_seam, 0.1))


func test_real_engine_overrides_are_wired() -> void:
	# A present real loop is what the game plays; the synthesised loop in FILES stays the fallback.
	for id: StringName in [&"eng_v8_b1_on", &"eng_v8_b6_off", &"eng_i4_b3_on", &"eng_v6_b2_on", &"eng_v6_b6_off"]:
		var rel: String = (AudioLib.REAL_OVERRIDES[id] as Array)[0]
		if not ResourceLoader.exists(AudioLib.DIR + rel):
			continue
		check(AudioLib.get_stream(id) == load(AudioLib.DIR + rel), "%s does not play its real loop" % id)
		check(AudioLib.FILES.has(id), "%s lost its synthesised fallback" % id)
