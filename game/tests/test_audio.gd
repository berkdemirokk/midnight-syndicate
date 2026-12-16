extends "res://tests/test_case.gd"
## Audio: every generated stream loads, loops are flagged and seamless, CarAudio reacts to car state.


func _rig(is_player: bool = true, layered: bool = false) -> Array:
	var car := ArcadeCar.new()
	add(car)
	car.is_grounded = true
	car.speed_kmh = 120.0
	var ca := CarAudio.new()
	ca.is_player = is_player
	ca.layered_engine = layered  ## these checks read the old low/mid/high loops; the layered path has its own tests in test_audio_engine.gd
	car.add_child(ca)
	return [car, ca]


func _settle(ca: CarAudio, n: int = 40) -> void:
	for i: int in n:
		ca.update_audio(0.05)


func test_all_streams_load() -> void:
	var n := 0
	for id: StringName in AudioLib.FILES:
		var s := AudioLib.get_stream(id)
		check(s != null, "stream does not load: %s" % id)
		if s != null:
			n += 1
			check(s.get_length() > 0.04, "stream too short: %s" % id)
	metric("streams_loaded", n)
	check(n == AudioLib.FILES.size(), "not all streams loaded")


func test_loops_flagged_and_seamless() -> void:
	var seams := {}
	for id: StringName in AudioLib.FILES:
		var ogg := AudioLib.get_stream(id) as AudioStreamOggVorbis
		if ogg != null:  # OGG: music tracks play once (MusicPlayer rotates them); the wind loop loops
			check(ogg.loop == AudioLib.is_loop(id), "OGG loop flag does not match the catalogue: %s" % id)
			continue
		var s := AudioLib.get_stream(id) as AudioStreamWAV
		check(s != null, "not an AudioStreamWAV: %s" % id)
		if s == null:
			continue
		if AudioLib.is_loop(id):
			check(s.loop_mode == AudioStreamWAV.LOOP_FORWARD, "loop not flagged: %s" % id)
			check(s.loop_end > 1000, "loop_end not set: %s" % id)
			# seam on the source PCM (44-byte header): last->first frame jump vs typical step
			var raw := FileAccess.get_file_as_bytes(AudioLib.DIR + (AudioLib.FILES[id] as Array)[0])
			var ch: int = raw.decode_u16(22)
			var frames: int = raw.decode_u32(40) / (2 * ch)
			var jump: float = 0.0
			for c: int in ch:
				var last: int = raw.decode_s16(44 + ((frames - 1) * ch + c) * 2)
				var first: int = raw.decode_s16(44 + c * 2)
				jump = maxf(jump, absf(float(last - first)))
			var mean_d: float = 0.0
			for i: int in 3000:
				mean_d += absf(float(raw.decode_s16(44 + (i + 1) * ch * 2) - raw.decode_s16(44 + i * ch * 2)))
			mean_d /= 3000.0
			seams[str(id)] = snappedf(jump / maxf(mean_d, 1.0), 0.1)
			check(jump <= maxf(mean_d * 5.0, 1800.0), "audible loop seam in %s: jump %.0f vs mean step %.0f" % [id, jump, mean_d])
		else:
			check(s.loop_mode == AudioStreamWAV.LOOP_DISABLED, "one-shot is looping: %s" % id)
	metric("seam_jump_over_mean_step", seams)


func test_files_have_smpl_loop_chunk() -> void:
	for id: StringName in AudioLib.FILES:
		var path: String = AudioLib.DIR + (AudioLib.FILES[id] as Array)[0]
		var bytes := FileAccess.get_file_as_bytes(path)
		check(bytes.size() > 100, "missing file " + path)
		if path.ends_with(".ogg"):  # OGG loops are set in code (AudioLib.get_stream), not by a WAV smpl chunk
			continue
		var has_smpl: bool = bytes.slice(bytes.size() - 68, bytes.size()).get_string_from_ascii().contains("smpl")
		check(has_smpl == AudioLib.is_loop(id), "smpl chunk mismatch for %s (has=%s)" % [id, has_smpl])


func test_total_size_budget() -> void:
	var total := 0
	for id: StringName in AudioLib.FILES:
		total += FileAccess.get_file_as_bytes(AudioLib.DIR + (AudioLib.FILES[id] as Array)[0]).size()
	metric("total_mb", snappedf(total / 1048576.0, 0.1))
	check(total < 25 * 1048576, "audio over 25 MB: %d" % total)


func test_bus_layout() -> void:
	for b: StringName in [AudioLib.BUS_MUSIC, AudioLib.BUS_SFX, AudioLib.BUS_UI]:
		check(AudioServer.get_bus_index(b) != -1, "missing bus " + b)
	AudioLib.set_bus_linear(AudioLib.BUS_MUSIC, 0.5)
	check_range(AudioLib.get_bus_linear(AudioLib.BUS_MUSIC), 0.49, 0.51, "music bus linear after set 0.5")
	AudioLib.set_bus_linear(AudioLib.BUS_MUSIC, 1.0)


func test_layer_math() -> void:
	var prev_p := Vector3.ZERO
	for i: int in 11:
		var r: float = i / 10.0
		var g: Vector3 = CarAudio.layer_gains(r)
		check_range(g.length(), 0.99, 1.01, "layer gains energy at rpm %.1f" % r)
		var p: Vector3 = CarAudio.layer_pitches(r)
		if i > 0:
			check(p.x > prev_p.x and p.y > prev_p.y and p.z > prev_p.z, "pitch not rising at rpm %.1f" % r)
		prev_p = p
	check(CarAudio.layer_gains(0.0).x > 0.99, "idle is the low layer")
	check(CarAudio.layer_gains(1.0).z > 0.9, "redline is the high layer")


func test_sett_transition() -> void:
	var rig := _rig()
	var ca: CarAudio = rig[1]
	_settle(ca)
	var pitch: float = ca.roll.pitch_scale
	var db: float = ca.roll.volume_db
	ca.on_setts = true
	_settle(ca)
	check(ca.roll.pitch_scale < pitch and ca.roll.volume_db > db, "stone roll is lower and louder")
	ca.on_setts = false
	_settle(ca)
	check(is_equal_approx(ca.roll.pitch_scale, pitch) and is_equal_approx(ca.roll.volume_db, db), "asphalt sound restored")
	await cleanup([rig[0]])


func test_pitch_rises_with_rpm() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.2
	_settle(ca)
	var lo_p: float = ca.mid.pitch_scale
	var lo_low: float = ca.low.pitch_scale
	car.rpm_norm = 0.85
	_settle(ca)
	metric("mid_pitch_20pct", snappedf(lo_p, 0.01))
	metric("mid_pitch_85pct", snappedf(ca.mid.pitch_scale, 0.01))
	check(ca.mid.pitch_scale > lo_p + 0.3, "mid pitch did not rise with rpm")
	check(ca.high.pitch_scale > 1.2, "high layer pitch low at 85% rpm")
	check(ca.low.pitch_scale > lo_low, "low pitch did not rise")
	# crossfade: idle is low-dominant, redline high-dominant
	car.rpm_norm = 0.0
	_settle(ca)
	check(ca.low.volume_db > ca.high.volume_db + 20.0, "idle should be low-layer dominant")
	car.rpm_norm = 1.0
	_settle(ca)
	check(ca.high.volume_db > ca.low.volume_db + 20.0, "redline should be high-layer dominant")
	await cleanup([car])


func test_gear_shift_dip() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.rpm_norm = 0.9
	car.gear = 2
	_settle(ca)
	var before: float = ca.rpm_smooth
	car.gear = 3
	ca.update_audio(0.1)
	check(ca.shift_timer > 0.0, "shift timer not started on upshift")
	check(ca.rpm_smooth < before - 0.03, "no rpm dip on upshift")
	await cleanup([car])


func test_downshift_blip() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.speed_kmh = 90.0
	car.rpm_norm = 0.5
	car.gear = 4
	_settle(ca)
	var before: float = ca.rpm_smooth
	car.gear = 3
	ca.update_audio(0.03)
	check(ca.blip_timer > 0.0, "blip not started on a downshift at speed")
	check(ca.shift_timer == 0.0, "a downshift must not run the upshift dip")
	check(ca.rpm_smooth > before + 0.02, "no rpm kick on the downshift blip: %.3f -> %.3f" % [before, ca.rpm_smooth])
	for i: int in 10:
		ca.update_audio(0.03)
	check(ca.blip_timer == 0.0, "the blip ends after %.2f s" % CarAudio.DOWNSHIFT_BLIP_TIME)
	car.speed_kmh = 10.0
	car.gear = 2
	ca.update_audio(0.03)
	check(ca.blip_timer == 0.0, "no blip at walking pace (parking, reverse shuffles)")
	await cleanup([car])


func test_squeal_rises_with_slip() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.wheel_slip = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	_settle(ca)
	var quiet: float = ca.squeal.volume_db
	car.wheel_slip = PackedFloat32Array([0.5, 0.5, 0.5, 0.5])
	_settle(ca)
	var mid_db: float = ca.squeal.volume_db
	car.wheel_slip = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	_settle(ca)
	var loud: float = ca.squeal.volume_db
	metric("squeal_db", [snappedf(quiet, 0.1), snappedf(mid_db, 0.1), snappedf(loud, 0.1)])
	check(quiet <= -60.0, "squeal audible without slip: %.1f dB" % quiet)
	check(mid_db > quiet and loud > mid_db, "squeal volume must rise with slip")
	check(loud > -8.0, "full slip squeal too quiet: %.1f dB" % loud)
	await cleanup([car])


func test_nitro_loop_only_with_nitro() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.nitro_active = false
	_settle(ca)
	check(not ca.nitro.playing, "nitro loop playing without nitro")
	check(ca.nitro.volume_db <= -60.0, "nitro audible without nitro")
	car.nitro_active = true
	_settle(ca)
	check(ca.nitro.playing, "nitro loop not playing with nitro")
	# nitro mix gain is 0.3 (about -10.5 dB) so the loop sits under the engine; -12 still catches a silent loop
	check(ca.nitro.volume_db > -12.0, "nitro too quiet: %.1f" % ca.nitro.volume_db)
	car.nitro_active = false
	_settle(ca, 60)
	check(not ca.nitro.playing, "nitro loop did not stop after nitro ended")
	await cleanup([car])


func test_wet_hiss_needs_rain_and_speed() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.speed_kmh = 160.0
	ca.wetness = 0.0
	_settle(ca)
	check(ca.hiss.volume_db <= -60.0, "hiss on dry road")
	ca.wetness = 1.0
	_settle(ca)
	check(ca.hiss.volume_db > -15.0, "no hiss on wet road at speed")
	car.speed_kmh = 5.0
	_settle(ca)
	check(ca.hiss.volume_db <= -60.0, "hiss while crawling")
	await cleanup([car])


func test_wind_rises_with_speed() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	# 2026-12-15: speed is heard from city speeds (the wind began at 90 km/h before), so the silent speed is a crawl
	car.speed_kmh = 20.0
	_settle(ca)
	check(ca.wind.volume_db <= -60.0, "wind audible at 20 km/h: %.1f" % ca.wind.volume_db)
	car.speed_kmh = 60.0
	_settle(ca)
	check(ca.wind.playing and ca.wind.volume_db > -30.0, "wind not heard at 60 km/h: %.1f" % ca.wind.volume_db)
	car.speed_kmh = 240.0
	_settle(ca)
	check(ca.wind.playing and ca.wind.volume_db > -20.0, "wind too quiet at 240 km/h: %.1f" % ca.wind.volume_db)
	await cleanup([car])


func test_ui_sound_hooks_are_in_place() -> void:
	var g := FileAccess.get_file_as_string("res://ui/garage/garage.gd")
	check(g.contains("UiSounds.confirm()") and g.contains("UiSounds.cash()"), "garage purchase/upgrade is silent")
	var s := FileAccess.get_file_as_string("res://ui/menus/settings_menu.gd")
	var t := FileAccess.get_file_as_string("res://ui/theme/ms_theme.gd")  # the shared header's back button plays it
	check(s.contains("UiSounds.back()") or (s.contains("MSTheme.screen_header(") and t.contains("UiSounds.back()")), "settings Back is silent")
	var p := FileAccess.get_file_as_string("res://race/pursuit/pursuit_mode.gd")
	check(p.contains("play_pursuit()"), "pursuit track is never started")
	check(p.contains("race_finish_sting"), "BUSTED/ESCAPED has no sting")


func test_opponent_has_fewer_layers_and_is_quieter() -> void:
	var p := _rig(true)
	var o := _rig(false)
	var pc: ArcadeCar = p[0]
	var oc: ArcadeCar = o[0]
	var pa: CarAudio = p[1]
	var oa: CarAudio = o[1]
	pc.rpm_norm = 0.6
	oc.rpm_norm = 0.6
	_settle(pa)
	_settle(oa)
	check(oa.low == null and oa.nitro == null and oa.hiss == null, "opponent has player-only layers")
	check(pa.low != null and pa.nitro != null, "player missing layers")
	check(oa.rival_engine_db() < pa.mid.volume_db - 6.0, "opponent engine not quieter")
	check(oa.mid.attenuation_model == AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE, "opponent not positional")
	await cleanup([pc, oc])


func test_music_player_crossfade_and_duck() -> void:
	var m := MusicPlayer.get_instance()
	check(m != null, "no music player")
	await frames(3)
	m.play_menu(0.5)
	check(m.current_track() == MusicPlayer.TRACK_MENU, "menu track not selected")
	check(not MusicPlayer.RACE_TRACKS.has(MusicPlayer.TRACK_MENU), "the menu track also plays in the race")
	await frames(10)
	m.current_player().emit_signal("finished")  # the menu track is not a looped file
	check(m.current_track() == MusicPlayer.TRACK_MENU and m.current_player().playing, "the menu music did not start again")
	m.play_race(0.5)
	check(MusicPlayer.RACE_TRACKS.has(m.current_track()), "race track not selected")
	var pl: AudioStreamPlayer = m.current_player()
	check(pl.stream != null and pl.stream is AudioStreamOggVorbis, "race track is not an OGG stream")
	await frames(45)
	var base: float = pl.volume_db
	m.duck(-10.0, 0.1)
	await frames(15)
	check(pl.volume_db < base - 8.0, "duck did not lower music (%.1f -> %.1f)" % [base, pl.volume_db])
	m.unduck(0.1)
	await frames(15)
	check_range(pl.volume_db, base - 0.5, base + 0.5, "unduck restores level")
	m.stop(0.1)


func test_music_steps_back_for_a_moment_only() -> void:
	var m := MusicPlayer.get_instance()
	await frames(3)
	m.play_race(0.0)
	await frames(30)
	check(absf(m._bed_db) < 0.01, "the race music carries a standing duck of %.1f dB" % m._bed_db)
	MusicPlayer.dip(-4.0, 0.15)
	await frames(6)
	check(m._bed_db < -3.5, "the music did not step back for a hit: %.1f dB" % m._bed_db)
	await frames(45)
	check(absf(m._bed_db) < 0.01, "the music is still down %.1f dB after the hit" % m._bed_db)
	m.stop(0.0)


func test_race_rotates_and_pursuit_restarts() -> void:
	var m := MusicPlayer.get_instance()
	await frames(3)
	m.play_race(0.0)
	var first: StringName = m.current_track()
	check(MusicPlayer.RACE_TRACKS.has(first), "no race track after play_race")
	m.current_player().emit_signal("finished")  # the track ran to its end
	var second: StringName = m.current_track()
	check(MusicPlayer.RACE_TRACKS.has(second) and second != first, "race did not move on from %s (now %s)" % [first, second])
	check(m.current_player().playing, "next race track is not playing")
	m.play_pursuit(0.0)
	check(m.current_track() == MusicPlayer.PURSUIT_TRACK, "pursuit track not selected")
	m.current_player().emit_signal("finished")
	check(m.current_track() == MusicPlayer.PURSUIT_TRACK and m.current_player().playing, "pursuit track did not restart")
	m.stop(0.0)
	m.current_player().emit_signal("finished")  # stopped music must not start again
	check(m.current_track() == &"", "a track started after stop()")
	m.play_race(0.0)
	check(MusicPlayer.RACE_TRACKS.has(m.current_track()), "race not playable after stop")
	m.stop(0.0)


func test_prepared_race_track_is_loaded_before_go_and_played_at_go() -> void:
	var m := MusicPlayer.get_instance()
	await frames(3)
	m.stop(0.0)
	for id: StringName in MusicPlayer.RACE_TRACKS:
		AudioLib._cache.erase(id)
	var id: StringName = m.prepare_race()
	check(MusicPlayer.RACE_TRACKS.has(id), "prepare_race picked no race track")
	check(AudioLib._cache.has(id), "prepared track is not loaded before GO")
	m.play_race(0.0)
	check(m.current_track() == id, "play_race did not play the prepared track (%s, now %s)" % [id, m.current_track()])
	var cached := AudioLib._cache.size()
	check(m.prepare_race() == id, "retry prepared a different song while the current race song continues")
	check(AudioLib._cache.size() == cached, "retry loaded an unused race song")
	m.play_race(0.0)
	check(m.current_track() == id, "retry interrupted the race song")
	m.stop(0.0)
	check(FileAccess.get_file_as_string("res://race/race_scene.gd").contains("_preload_audio()"), "race build does not preload the GO music")


func test_every_car_one_shot_is_preloaded() -> void:
	var src: String = FileAccess.get_file_as_string("res://audio/car_audio.gd")
	var rx := RegEx.create_from_string("_one_shot[(]&\"([a-z_]+)\"")
	for m: RegExMatch in rx.search_all(src):
		check(CarAudio.ONE_SHOTS.has(StringName(m.get_string(1))), "one-shot %s is not in CarAudio.ONE_SHOTS" % m.get_string(1))
	# The exhaust variant is selected at runtime and cannot match the literal call above.
	for i: int in range(1, 4):
		check(CarAudio.ONE_SHOTS.has(StringName("backfire_%d" % i)), "cold backfire variant %d" % i)
	for id: StringName in CarAudio.ONE_SHOTS:
		check(AudioLib.get_stream(id) != null, "one-shot %s does not load" % id)
	check(FileAccess.get_file_as_string("res://race/race_scene.gd").contains("CarAudio.ONE_SHOTS"), "race build does not preload the one-shots")


func test_music_release_drops_streams_before_quit() -> void:
	var m := MusicPlayer.get_instance()
	await frames(3)
	m.play_menu(0.0)
	check(m.current_player().playing, "menu music not playing")
	await m.release()
	check(m.current_track() == &"", "track still selected after release")
	check(not m.current_player().playing and m.current_player().stream == null, "player still holds a stream")
	m.play_menu(0.0)  # usable again afterwards
	check(m.current_player().stream != null, "cannot play after release")
	m.stop(0.0)


func test_interruption_mutes_master_until_resume() -> void:
	var m := MusicPlayer.get_instance()
	var was: bool = m.mute_on_interrupt
	m.mute_on_interrupt = true  # the mobile path; desktop builds leave it off
	m._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(AudioServer.is_bus_mute(0), "Master not muted when the app is paused (phone call)")
	m._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(not AudioServer.is_bus_mute(0), "Master still muted after resume")
	m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(AudioServer.is_bus_mute(0), "Master not muted on focus out (Control Centre, call banner)")
	m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not AudioServer.is_bus_mute(0), "Master still muted after focus in")
	m.mute_on_interrupt = false
	m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not AudioServer.is_bus_mute(0), "desktop focus loss must not mute")
	m.mute_on_interrupt = was
	AudioServer.set_bus_mute(0, false)


func test_ui_sounds_do_not_error() -> void:
	var u := UiSounds.get_instance()
	check(u != null, "no ui sounds node")
	await frames(3)
	UiSounds.click()
	UiSounds.confirm()
	UiSounds.back()
	UiSounds.countdown(3)
	UiSounds.countdown(0)
	UiSounds.finish()
	UiSounds.cash()
	await frames(2)
	check(true, "")
