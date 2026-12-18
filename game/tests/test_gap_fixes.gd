extends "res://tests/test_case.gd"
## Gap audit 2026-12-09 code fixes (docs/release/GAP_AUDIT_2026-12-09.md), one test group per audit row.
## Runs on the development circuit (missing track/car paths force the fallbacks). Run at --fixed-fps 60.

const SCENE_PATH: String = "res://race/race_scene.tscn"
const MISSING_PATH: String = "res://does_not_exist/none.tscn"
const SETTLE_FRAMES: int = 6


func _cfg(opponents: int = 1) -> RaceConfig:
	var c := RaceConfig.new()
	c.autopilot = true
	c.laps = 1
	c.opponent_count = opponents
	c.track_scene = MISSING_PATH
	c.car_scene = MISSING_PATH
	return c


func _make_scene(cfg: RaceConfig) -> RaceScene:
	var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	return scene


# --- Row 2: retry frees the old world before building the new race ---------------------------------------------------

func test_row2_retry_never_keeps_two_worlds() -> void:
	var scene: RaceScene = _make_scene(_cfg())
	await frames(SETTLE_FRAMES)
	var old_world: Node = scene._world
	var old_race: RaceManager = scene.race
	check(old_world != null and old_race != null, "first race was not built")
	scene.retry()
	scene.retry()  # a double tap while the old world is still being freed must not build twice
	var overlap: bool = false
	for i: int in SETTLE_FRAMES:
		await tree.process_frame
		if scene._world != null and is_instance_valid(old_world):
			overlap = true
		await tree.physics_frame
		if scene._world != null and is_instance_valid(old_world):
			overlap = true
	check(not overlap, "the new world was built while the old one still existed")
	check(not is_instance_valid(old_world), "old world was not freed")
	check(scene.race != null and scene.race != old_race, "retry did not build a new race")
	check(scene.race != null and scene.race.state == RaceManager.State.GRID, "retried race did not start at GRID")
	var worlds: int = 0
	for c: Node in scene.get_children():
		if c is Node3D and c.find_children("*", "Track", true, false).size() > 0:
			worlds += 1
	check(worlds == 1, "expected one world under the race scene, found %d" % worlds)
	await cleanup([scene])


func test_row2_pause_restart_still_works() -> void:
	var scene: RaceScene = _make_scene(_cfg())
	await frames(SETTLE_FRAMES)
	var old_race: RaceManager = scene.race
	scene.pause_menu.pause()
	check(tree.paused, "pause menu did not pause the tree")
	scene.pause_menu._on_restart()
	for i: int in SETTLE_FRAMES:
		await tree.process_frame
	check(not tree.paused, "restart left the tree paused")
	check(scene.race != null and scene.race != old_race, "pause restart did not build a new race")
	check(scene.race != null and scene.race.state == RaceManager.State.GRID, "pause restart did not start at GRID")
	await cleanup([scene])


func test_row2_unused_preloaded_track_is_released() -> void:
	# A preload for another track (or any preload when the race does not use it) must not stay pinned.
	var other: PackedScene = PackedScene.new()
	other.take_over_path("res://does_not_exist/other_track.tscn")
	RaceScene.preloaded_track = other
	var scene: RaceScene = _make_scene(_cfg())
	await frames(2)
	check(RaceScene.preloaded_track == null, "race kept an unused preloaded track")
	RaceScene.preloaded_track = other
	scene.retry()
	check(RaceScene.preloaded_track == null, "retry kept a preloaded track")
	await frames(SETTLE_FRAMES)
	RaceScene.preloaded_track = other
	await cleanup([scene])
	check(RaceScene.preloaded_track == null, "leaving the race kept a preloaded track")
	RaceScene.preloaded_track = null


# --- Row 3: the OS memory warning frees what rebuilds on demand ------------------------------------------------------

func test_row3_memory_warning_frees_preload_and_caches_outside_a_race() -> void:
	var before: int = MemoryRelief.warnings_handled
	RaceScene.preloaded_track = PackedScene.new()
	CarWheelBatch._cache["gap_test"] = ArrayMesh.new()
	CarDrawMerge._cache["gap_test"] = {"mesh": ArrayMesh.new(), "pin": []}
	TrafficModels._cache["gap_test"] = {}
	var lamp := ArrayMesh.new()
	CarMaterials._reverse_split[lamp] = lamp
	CarMaterials._led_map()
	RimPreview._cache["gap_test:72"] = []
	var active := AudioStreamPlayer.new()
	active.stream = AudioLib.get_stream(&"eng_i4_b1_on")
	var stream: WeakRef = weakref(active.stream)
	tree.root.propagate_notification(Node.NOTIFICATION_OS_MEMORY_WARNING)  # what iOS delivers (SceneTree propagates it)
	check(not AudioLib._cache.has(&"eng_i4_b1_on"), "memory warning retained cached race audio")
	check(active.stream != null and active.stream == stream.get_ref(), "active player lost its stream")
	check(AudioLib.get_stream(&"eng_i4_b1_on") != null, "race audio must reload after memory relief")
	active.free()
	check(RimPreview._cache.is_empty(), "memory warning retained garage rim previews")
	check(CarMaterials._reverse_split.is_empty(), "memory warning retained reverse lamp meshes")
	check(CarMaterials._led_tex == null, "memory warning retained the LED texture")
	check(MemoryRelief.warnings_handled == before + 1, "Router did not hand the warning to MemoryRelief (handled %d, was %d)" % [MemoryRelief.warnings_handled, before])
	check(RaceScene.preloaded_track == null, "memory warning kept the preloaded track")
	check(not CarWheelBatch._cache.has("gap_test") and not CarDrawMerge._cache.has("gap_test") and not TrafficModels._cache.has("gap_test"), "memory warning kept the car/traffic mesh caches outside a race")
	check(not bool(MemoryRelief.last_report.get("in_race", true)), "no race is running, report says in_race")


func test_row3_memory_warning_in_a_race_keeps_shared_meshes() -> void:
	var scene: RaceScene = _make_scene(_cfg())
	await frames(SETTLE_FRAMES)
	AudioLib.get_stream(&"eng_i4_b1_on")
	CarWheelBatch._cache["gap_test"] = ArrayMesh.new()
	RaceScene.preloaded_track = PackedScene.new()
	tree.root.propagate_notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	check(AudioLib._cache.has(&"eng_i4_b1_on"), "in-race warning evicted warmed audio")
	check(bool(MemoryRelief.last_report.get("in_race", false)), "race running, report says not in a race")
	check(RaceScene.preloaded_track == null, "memory warning in a race kept the preloaded track")
	check(CarWheelBatch._cache.has("gap_test"), "memory warning in a race cleared meshes the live cars share")
	CarWheelBatch._cache.erase("gap_test")
	check(scene.race != null and scene.player != null, "memory warning broke the running race")
	await cleanup([scene])


func test_wheel_source_pins_survive_retry_and_release_on_race_exit() -> void:
	var scene: RaceScene = _make_scene(_cfg())
	await frames(SETTLE_FRAMES)
	# The development circuit uses fallback cars. Simulate the source pin kept alongside a rig.
	CarWheelBatch._cache["test_rig|pin"] = [ArrayMesh.new()]
	var source: WeakRef = weakref(CarWheelBatch._cache["test_rig|pin"][0])
	scene.retry()
	await frames(SETTLE_FRAMES)
	check(source.get_ref() != null, "retry discarded the wheel cache before leaving the race")
	await cleanup([scene])
	check(CarWheelBatch._cache.is_empty(), "race exit retained the wheel cache")
	check(source.get_ref() == null, "race exit retained a pinned source mesh")


func test_row3_garage_drops_offscreen_thumbnails_and_reloads_them() -> void:
	var g: Node = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate()
	add(g)
	await frames(4)
	var hud: GarageHud = g.get_hud() as GarageHud
	check(hud != null, "garage has no HUD")
	if hud == null:
		await cleanup([g])
		return
	hud.go_screen("collection", false)  # the strip shows on the collection screen; hidden, every thumbnail is off screen
	await frames(4)
	var total: int = 0
	for id: String in hud._strip_ids:
		if ((hud._cards[id] as Dictionary)["button"] as Button).get_node_or_null("Thumb") != null:
			total += 1
	g.propagate_notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	var empty: int = 0
	for id: String in hud._strip_ids:
		var tr: TextureRect = ((hud._cards[id] as Dictionary)["button"] as Button).get_node_or_null("Thumb") as TextureRect
		if tr != null and tr.texture == null:
			empty += 1
	metric("row3_thumbs_total", total)
	metric("row3_thumbs_dropped", empty)
	check(total == 0 or empty < total, "the warning dropped the thumbnails on screen too (%d of %d)" % [empty, total])
	if total > 4:
		check(empty > 0, "no off-screen thumbnail was dropped (%d cards with thumbnails)" % total)
	hud._reload_thumbs()
	var still_empty: int = 0
	for id: String in hud._strip_ids:
		var tr: TextureRect = ((hud._cards[id] as Dictionary)["button"] as Button).get_node_or_null("Thumb") as TextureRect
		if tr != null and tr.texture == null:
			still_empty += 1
	check(still_empty == 0, "%d thumbnails did not reload after scrolling" % still_empty)
	await cleanup([g])


# --- Row 10: haptics on drift start and wall scrape; impacts skip the 250 ms gap -------------------------------------

func _buzz_reset() -> void:
	Settings.set("_last_buzz_ms", -1000000)
	Settings.set("_last_impact_buzz_ms", -1000000)


func test_row10_impacts_skip_the_gap_and_never_swallow_the_next_pulse() -> void:
	var prev_haptics: bool = Settings.haptics
	Settings.haptics = true
	Settings.buzz_test_mode = true
	_buzz_reset()
	check(Settings.buzz(30), "first pulse did not fire")
	check(not Settings.buzz(30), "a second ordinary pulse inside 250 ms was not dropped")
	check(Settings.buzz(40, 0.5, true), "an impact inside the 250 ms gap was dropped")
	_buzz_reset()
	check(Settings.buzz(40, 0.5, true), "impact did not fire")
	check(Settings.buzz(30), "the nitro pulse right after a hit was swallowed by the hit")
	check(not Settings.buzz(40, 0.5, true), "two impacts inside IMPACT_GAP_MS both fired (grinding contact would buzz nonstop)")
	Settings.haptics = false
	_buzz_reset()
	check(not Settings.buzz(30) and not Settings.buzz(40, 0.5, true), "a pulse fired with haptics off")
	Settings.buzz_test_mode = false
	_buzz_reset()
	if not OS.has_feature("mobile"):
		Settings.haptics = true
		check(not Settings.buzz(30), "desktop build pulsed outside test mode")
	Settings.haptics = prev_haptics
	_buzz_reset()


func test_row10_drift_start_and_wall_scrape_buzz_in_a_race() -> void:
	var prev_haptics: bool = Settings.haptics
	Settings.haptics = true
	Settings.buzz_test_mode = true
	var scene: RaceScene = _make_scene(_cfg())
	for i: int in 60 * 12:
		await frames(1)
		if scene.race.state == RaceManager.State.RACING and scene.player.speed_kmh > 40.0:
			break
	check(scene.player.speed_kmh > 40.0, "player never got above 40 km/h")
	_buzz_reset()
	var n0: int = Settings.buzz_fired
	scene.player.drift_started.emit()
	check(Settings.buzz_fired == n0 + 1, "drift start did not buzz")
	_buzz_reset()
	var n1: int = Settings.buzz_fired
	for i: int in 4:
		scene.player._guard_contact_s = 0.5  # a wall guard contact, as the car records it
		await tree.process_frame
	check(Settings.buzz_fired >= n1 + 1, "wall scrape start did not buzz")
	Settings.haptics = false
	_buzz_reset()
	var n2: int = Settings.buzz_fired
	scene.player.drift_started.emit()
	check(Settings.buzz_fired == n2, "drift buzzed with haptics off")
	Settings.haptics = prev_haptics
	Settings.buzz_test_mode = false
	_buzz_reset()
	await cleanup([scene])


# --- Row 16: difficulty asked at first run; Hard about 1.08x rival skill ---------------------------------------------

func test_row16_onboarding_difficulty_row_sets_settings() -> void:
	var saved_auto: bool = Settings.autosave
	var saved_diff: String = Settings.difficulty
	Settings.autosave = false
	Settings.set_difficulty("normal")
	var screen := OnboardingScreen.new()
	screen.nav = func(_p: String, _q: Dictionary = {}) -> void: pass
	add(screen)
	await frames(2)
	check(not screen._diff_row.visible, "difficulty row shows on the language step")
	screen.set_step(OnboardingScreen.STEP_CONTROLS)
	check(screen._diff_row.visible, "difficulty row hidden on the controls step")
	check(screen._diff_btns.size() == Settings.DIFFICULTY_IDS.size(), "difficulty row has %d buttons" % screen._diff_btns.size())
	(screen._diff_btns["hard"] as Button).pressed.emit()
	check(Settings.difficulty == "hard", "HARD button did not set the difficulty")
	check(is_equal_approx(Settings.difficulty_mult(), 1.08), "hard is %.3f, expected 1.08" % Settings.difficulty_mult())
	check((screen._diff_btns["hard"] as Button).text == I18n.t("settings.diff_hard"), "HARD button text not localised")
	(screen._diff_btns["easy"] as Button).pressed.emit()
	check(Settings.difficulty == "easy", "EASY button did not set the difficulty")
	Settings.set_difficulty(saved_diff)
	Settings.autosave = saved_auto
	await cleanup([screen])


func test_row16_hard_scales_rival_skill_and_stays_capped() -> void:
	var saved_diff: String = Settings.difficulty
	Settings.set_difficulty("hard")
	var d := AIDriver.new()
	RaceScene.configure_rival(d, 0.8 * Settings.difficulty_mult())
	check(is_equal_approx(d.skill, 0.8 * 1.08 * RaceScene.RIVAL_DEFAULT_SKILL), "hard rival skill %.3f" % d.skill)  # no event row: the default field's share (2026-12-15)
	RaceScene.configure_rival(d, 0.97 * Settings.difficulty_mult())
	check(d.skill <= RaceScene.SKILL_CAP + 0.0001, "hard pushed the skill past SKILL_CAP (%.3f)" % d.skill)
	d.free()
	Settings.set_difficulty(saved_diff)


# --- Row 17: night tail lamps rest at a deep red: about 0.75 (2.8 until 2026-12-14, 4.0 before) --------------------------------------------------------------

func test_row17_tail_lamp_rest_level() -> void:
	check_range(CarMaterials.REAR_REST, 0.55, 0.95, "rear lamp rest multiplier")
	check(CarMaterials.REAR_REST < 1.0, "rest level where the tonemap turns the running lights orange")
	# the glow of a running light is the lamp halo now, not the bloom of the lens: it must be there at rest
	var code: String = (load("res://vehicles/lamp_glow.gdshader") as Shader).code
	check(code.contains("uniform float rear_halo = 0.32;"), "the tail lamp halo changed: running lights would not glow at all")
	check(CarMaterials.REAR_BRAKE > CarMaterials.REAR_REST * 2.0, "braking no longer stands out from the running light")


# --- Row 13: phone Low races at a confirmed 0.8 scale with a sane dynamic floor ---------------------------------------

func test_row13_phone_low_scale_confirmed_desktop_low_unchanged() -> void:
	var phone: GraphicsPreset = GraphicsPreset.build("low", 1)
	var desk: GraphicsPreset = GraphicsPreset.build("low", 0)
	check(phone.scaling_confirmed_on_device, "phone Low scale not confirmed: it would draw at native scale")
	check(is_equal_approx(phone.scale_on(false), 0.8), "phone Low scale %.2f, expected 0.8" % phone.scale_on(false))
	check(phone.dynamic_resolution, "phone Low lost its dynamic resolution request")
	check(phone.min_scaling_3d_scale >= 0.7 - 0.001 and phone.min_scaling_3d_scale < phone.scaling_3d_scale, "phone Low dynamic floor %.2f not in [0.7, scale)" % phone.min_scaling_3d_scale)
	check(phone.scale_on(false) < GraphicsPreset.build("medium", 1).scale_on(false), "phone Low draws more pixels than phone Balanced")
	check(is_equal_approx(desk.scaling_3d_scale, 0.67) and not desk.scaling_confirmed_on_device, "desktop Low changed (golden frames are desktop)")
	# Settings on the phone profile: dynamic resolution runs and stays inside [floor, 0.8].
	GraphicsPreset.set_phone_profile_for_test(1)
	var s: Node = (load("res://core/settings.gd") as GDScript).new()
	s.config_path = "user://test_gap_row13_settings.cfg"
	s.set_preset("low")
	check(s.get_dynamic_resolution(), "phone Low did not turn dynamic resolution on")
	var lo: float = 1.0
	var hi: float = 0.0
	for i: int in 600:
		lo = minf(lo, s.dynamic_resolution_tick(40.0, 1.0 / 60.0))
	for i: int in 600:
		hi = maxf(hi, s.dynamic_resolution_tick(4.0, 1.0 / 60.0))
	metric("row13_dyn_range", [snappedf(lo, 0.01), snappedf(hi, 0.01)])
	check(lo >= GraphicsPreset.PHONE_LOW_DYN_FLOOR - 0.001, "dynamic resolution went below the phone Low floor (%.2f)" % lo)
	check(lo < GraphicsPreset.PHONE_LOW_SCALE - 0.001, "slow frames never stepped the scale down")
	check(is_equal_approx(hi, GraphicsPreset.PHONE_LOW_SCALE), "fast frames climbed to %.2f, expected the 0.8 cap" % hi)
	s.free()
	GraphicsPreset.set_phone_profile_for_test(-1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_gap_row13_settings.cfg"))


# --- Row 15: near-miss cue when a rival passes within about 3 m at speed ---------------------------------------------

func test_row15_close_pass_at_speed_punches_and_buzzes_with_cooldown() -> void:
	var prev_haptics: bool = Settings.haptics
	Settings.haptics = true
	Settings.buzz_test_mode = true
	var scene: RaceScene = _make_scene(_cfg(1))
	for i: int in 60 * 12:
		await frames(1)
		if scene.race.state == RaceManager.State.RACING and scene.player.speed_kmh > 85.0:
			break
	var nm: NearMiss = scene.find_child("NearMiss", true, false) as NearMiss
	check(nm != null, "race scene has no NearMiss node")
	if nm == null:
		await cleanup([scene])
		return
	check(nm.rivals.size() == 1, "NearMiss not wired to the rivals")
	var fast: bool = scene.player.speed_kmh >= NearMiss.MIN_KMH
	check(fast, "player never reached %.0f km/h (%.0f)" % [NearMiss.MIN_KMH, scene.player.speed_kmh])
	var rival: Node3D = nm.rivals[0]
	Settings.set("_last_buzz_ms", -1000000)
	var buzz0: int = Settings.buzz_fired
	nm._since_s = NearMiss.COOLDOWN_S
	check(not nm.check_pass(rival, 4.5), "a pass 4.5 m to the side fired")
	if fast:
		check(nm.check_pass(rival, 2.0), "a 2 m pass at speed did not fire")
		check(Settings.buzz_fired == buzz0 + 1, "no buzz on the near miss")
		check(not nm.check_pass(rival, 2.0), "a second pass inside the 2 s cooldown fired")
		nm._since_s = NearMiss.COOLDOWN_S
		# Real crossing detection: put the rival 2 m to the side, just behind, then just ahead.
		var xf: Transform3D = scene.player.global_transform
		var fired_before: int = nm.fired
		nm._prev_long[rival.get_instance_id()] = -1.0
		rival.global_position = xf.origin + xf.basis.x.normalized() * 2.0 + (-xf.basis.z.normalized()) * 1.0
		nm._physics_process(1.0 / 60.0)
		check(nm.fired == fired_before + 1, "a rival crossing 2 m to the side was not detected as a pass")
	Settings.haptics = prev_haptics
	Settings.buzz_test_mode = false
	Settings.set("_last_buzz_ms", -1000000)
	await cleanup([scene])


# --- Row 14: shared car textures VRAM compressed; every compressed texture has mipmaps --------------------------------

static func _import_txt(path: String) -> String:
	return FileAccess.get_file_as_string(path + ".import")


func test_row14_shared_car_textures_are_vram_compressed() -> void:
	var dir: String = "res://assets/vehicles/shared"
	var hq: PackedStringArray = ["tail_atlas_day.jpg", "tail_atlas_lit.jpg", "car_tyre_face.jpg", "car_tyre_face_normal.png"]
	var n: int = 0
	for f: String in DirAccess.get_files_at(dir):
		if not f.ends_with(".import"):
			continue
		var txt: String = FileAccess.get_file_as_string(dir + "/" + f)
		var src: String = f.trim_suffix(".import")
		n += 1
		check(txt.contains("compress/mode=2"), "%s is not VRAM compressed" % src)
		check(txt.contains("mipmaps/generate=true"), "%s has no mipmaps" % src)
		if src in hq:
			check(txt.contains("compress/high_quality=true"), "%s near the camera: expected high-quality compression (ASTC 4x4 / BC7)" % src)
		if src.ends_with("_normal.png"):
			check(txt.contains("compress/normal_map=1"), "%s: normal map not flagged (RG compression)" % src)
	check(n >= 9, "only %d imports under %s" % [n, dir])


func test_row14_no_vram_compressed_3d_texture_without_mipmaps() -> void:
	var missing: PackedStringArray = []
	for root: String in ["res://assets/vehicles", "res://assets/world"]:
		_collect_no_mips(root, missing)
	check(missing.is_empty(), "%d compressed texture(s) without mipmaps: %s" % [missing.size(), ", ".join(missing.slice(0, 6))])


static func _collect_no_mips(dir: String, out: PackedStringArray) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		_collect_no_mips(dir + "/" + sub, out)
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".import"):
			var txt: String = FileAccess.get_file_as_string(dir + "/" + f)
			if txt.contains("importer=\"texture\"") and txt.contains("compress/mode=2") and txt.contains("mipmaps/generate=false"):
				out.append(dir + "/" + f.trim_suffix(".import"))


# --- Row 12: City night lamp pools on Low and Medium (baked additive quads, no new lights) ---------------------------

func test_row12_city_night_lamp_pools_visible_on_low_and_medium_only() -> void:
	var default_city := CityBuilder.new()
	var base_strength: float = default_city.lamp_pool_strength
	default_city.free()
	var old_preset: String = Settings.get_preset_id()
	var old_autosave: bool = Settings.autosave
	Settings.autosave = false
	var lamps: Array = [
		{"source": "lamp_head", "position": [4.0, 5.0, 0.0], "color": "#BFD9FF"},
		{"source": "lamp_head", "position": [4.0, 5.0, 40.0], "color": "#FFB26B"},
	]
	for preset: String in ["low", "medium", "high"]:
		var track: CityBuilder = (load("res://world/city_01/city_01.tscn") as PackedScene).instantiate() as CityBuilder
		check(track.lamp_pool_strength >= 0.28 and track.lamp_pool_strength > base_strength, "City pool strength %.2f: as faint as the default %.2f" % [track.lamp_pool_strength, base_strength])
		check(track.lamp_pool_radius_m >= 12.0, "City pool radius %.1f m" % track.lamp_pool_radius_m)
		Settings.set_preset(preset)
		track.time_of_day = "night"
		track._geo = track.get_node("Geometry") as Node3D
		track._c_pos = PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 20.0), Vector2(0.0, 40.0)])
		track._c_y = PackedFloat32Array([0.0, 0.0, 0.0])
		track._build_lamp_pools(lamps)
		var pools: Array[Node] = track._geo.find_children("LampPools_*", "MultiMeshInstance3D", true, false)
		var lights: Array[Node] = track._geo.find_children("*", "Light3D", true, false)
		check(lights.is_empty(), "%s: lamp pools added %d real lights" % [preset, lights.size()])
		if preset == "high":
			check(pools.is_empty(), "High built baked pools on top of its mirror")
		else:
			check(pools.size() == 2, "%s: expected 2 pool draws (warm, cool), got %d" % [preset, pools.size()])
			for n: Node in pools:
				var sm: ShaderMaterial = (n as MultiMeshInstance3D).material_override as ShaderMaterial
				var want: float = track.lamp_pool_strength * (track.lamp_pool_cool_gain if n.name.ends_with("cool") else 1.0)
				check(sm != null and is_equal_approx(float(sm.get_shader_parameter("strength")), want), "%s %s: pool strength not applied" % [preset, n.name])
				if n.name.ends_with("cool"):
					check(want >= 0.5, "%s: cool LED pools at %.2f stay near black (tint is dim in linear light)" % [preset, want])
		track.free()
	Settings.set_preset(old_preset)
	Settings.autosave = old_autosave


# --- Row 11: Taksim crowd clothes take 2-3 tints per model from the card colour, same draw count ----------------------

func test_row11_crowd_grade_uses_card_tints_not_the_dark_palette() -> void:
	var src: String = FileAccess.get_file_as_string("res://world/istanbul_taksim/taksim_crowd_grade.gdshaderinc")
	check(src.contains("CLOTH_WARM") and src.contains("CLOTH_COOL") and src.contains("CLOTH_DARK"), "three clothing tints missing")
	check(src.contains("int look = int(r.w * 3.0"), "per-person tint pick (3 looks) missing")
	var body: String = src.substr(src.find("vec3 crowd_grade("))
	check(not body.contains("COAT[") and not body.contains("PANTS["), "clothes still come from the near-black palette")
	for sh: String in ["res://world/istanbul_taksim/taksim_crowd.gdshader", "res://world/istanbul_taksim/taksim_figure.gdshader"]:
		var s: Shader = load(sh) as Shader
		check(s != null and s.get_code().contains("crowd_grade"), "%s does not use the shared grade" % sh)
	# The palette tint must lift a saturated card colour well above the old coats (max 0.09 linear), and stay muted.
	var card := Vector3(0.249, 0.116, 0.119)  # atlas person 2 torso, linear
	var lum: float = card.dot(Vector3(0.299, 0.587, 0.114))
	var muted: Vector3 = Vector3(lum, lum, lum).lerp(card, 0.45)
	var warm: Vector3 = muted * Vector3(0.50, 0.44, 0.38)
	check(warm.x > 0.09 and warm.x < 0.32, "warm tint of a red card %.3f: still black, or too bright" % warm.x)
