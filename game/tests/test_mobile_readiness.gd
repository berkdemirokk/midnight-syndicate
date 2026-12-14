extends "res://tests/test_case.gd"
## Mobile readiness (iOS first): background lifecycle, touch hit sizes and multi-touch, safe-area containment of the
## touch pads, save survival after a kill mid-write, and the iOS export configuration that can be checked without a Mac.
## Nothing here measures a device. Run at --fixed-fps 60 so frames are physics ticks.

const SCENE_PATH: String = "res://race/race_scene.tscn"
const MISSING_PATH: String = "res://does_not_exist/none.tscn"
const TOUCH_PATH: String = "res://vehicles/touch/touch_controls.tscn"
const GS: GDScript = preload("res://core/game_state.gd")
const PHONE_VIEWPORTS: Array[Vector2] = [Vector2(2532.0, 1170.0), Vector2(2556.0, 1179.0), Vector2(2622.0, 1206.0)]
const MIN_TARGET_PX: float = 124.0  ## 44 pt at 0.36 pt per px (MSTheme.PHONE_BUTTON_H)
const BUNDLE_ID: String = "com.berkdemirok.midnightsyndicate"
const SAVE_PATH: String = "user://test_mobile_save.json"


func _race_scene() -> RaceScene:
	var c := RaceConfig.new()
	c.autopilot = false
	c.laps = 1
	c.opponent_count = 0
	c.track_scene = MISSING_PATH
	c.car_scene = MISSING_PATH
	var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = c
	add(scene)
	return scene


# --- lifecycle ---------------------------------------------------------------

func test_each_background_signal_pauses_the_race() -> void:
	for what: int in [
		Node.NOTIFICATION_APPLICATION_PAUSED,
		Node.NOTIFICATION_APPLICATION_FOCUS_OUT,
		Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT,
	]:
		var scene: RaceScene = _race_scene()
		await frames(3)
		check(not tree.paused, "signal %d: the race starts unpaused" % what)
		scene._notification(what)
		check(scene.pause_menu.is_paused_menu_open() and tree.paused, "signal %d did not pause the race" % what)
		scene.pause_menu.resume()
		await cleanup([scene])
		await frames(2)


func test_finished_race_is_not_paused_by_background() -> void:
	var scene: RaceScene = _race_scene()
	await frames(3)
	scene.race.state = RaceManager.State.FINISHED
	scene._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not scene.pause_menu.is_paused_menu_open() and not tree.paused, "a finished race must not open the pause menu on background")
	await cleanup([scene])


func test_pause_in_the_countdown_keeps_the_grid() -> void:
	var scene: RaceScene = _race_scene()
	await frames(2)
	var before: RaceManager.State = scene.race.state
	scene._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(20)
	check(scene.race.state == before, "the race state advanced while backgrounded (%d -> %d)" % [before, scene.race.state])
	scene.pause_menu.resume()
	await cleanup([scene])


# --- save survival -----------------------------------------------------------

func _wipe() -> void:
	for p: String in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp", SAVE_PATH + ".bak.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## iOS kills a backgrounded app without a callback. A half-written staging file must neither be read nor block the next save.
func test_stale_half_written_tmp_does_not_hurt_the_save() -> void:
	_wipe()
	var gs: Node = GS.new()
	gs.open_profile(SAVE_PATH)
	gs.profile["cash"] = 4321
	check(gs.save_profile(), "first save failed")
	var f: FileAccess = FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	f.store_string("{\"version\": 5, \"cash\": 99")  # killed mid-write: truncated JSON
	f.close()
	var reopened: Node = GS.new()
	reopened.open_profile(SAVE_PATH)
	check(int(reopened.profile["cash"]) == 4321, "the truncated .tmp changed what loads: cash %s" % str(reopened.profile["cash"]))
	reopened.profile["cash"] = 5000
	check(reopened.save_profile(), "save after a stale .tmp failed")
	check(not FileAccess.file_exists(SAVE_PATH + ".tmp"), "the stale .tmp survived the next save")
	var third: Node = GS.new()
	third.open_profile(SAVE_PATH)
	check(int(third.profile["cash"]) == 5000, "the save after a stale .tmp did not persist")
	for n: Node in [gs, reopened, third]:
		n.free()
	_wipe()


# --- touch: hit sizes, multi-touch, containment ------------------------------

func _touch(vp: Vector2) -> TouchControls:
	MSTheme.set_phone(true)
	var t: TouchControls = add((load(TOUCH_PATH) as PackedScene).instantiate()) as TouchControls
	t.force_visible = true
	t.visible = true  # _ready ran inside add(), before force_visible was set; a headless run has no touchscreen
	t._layout(vp)
	return t


func test_every_phone_touch_target_is_at_least_44pt() -> void:
	for vp: Vector2 in PHONE_VIEWPORTS:
		var t: TouchControls = _touch(vp)
		var tag: String = "%dx%d" % [int(vp.x), int(vp.y)]
		for z: int in range(TouchControls.Zone.STEER_LEFT, TouchControls.Zone.DRIFT + 1):
			var r: Rect2 = t.get_zone_rect(z)
			check(r.size.x >= MIN_TARGET_PX and r.size.y >= MIN_TARGET_PX, "%s: zone %d is %dx%d px, below 44 pt" % [tag, z, int(r.size.x), int(r.size.y)])
		for r2: Rect2 in [t.get_pause_rect(), t.get_camera_rect()]:
			check(r2.size.x >= MIN_TARGET_PX and r2.size.y >= MIN_TARGET_PX, "%s: a top button is below 44 pt" % tag)
		await cleanup([t])
	MSTheme.set_phone(false)


func test_pads_stay_inside_the_safe_area_and_off_the_bottom_edge() -> void:
	for vp: Vector2 in PHONE_VIEWPORTS:
		var t: TouchControls = _touch(vp)
		var usable: Rect2 = t._usable_rect(vp)
		for z: int in range(TouchControls.Zone.STEER_LEFT, TouchControls.Zone.DRIFT + 1):
			var r: Rect2 = t.get_zone_rect(z)
			check(usable.encloses(r), "%dx%d: zone %d leaves the safe area" % [int(vp.x), int(vp.y), z])
			# The home-indicator swipe lives in the bottom strip of the safe area: keep pads a margin above it.
			check(r.end.y <= usable.end.y - t.margin_px + 0.5, "%dx%d: zone %d touches the bottom edge" % [int(vp.x), int(vp.y), z])
		check(usable.encloses(t.get_pause_rect()), "%dx%d: the pause button leaves the safe area" % [int(vp.x), int(vp.y)])
		await cleanup([t])
	MSTheme.set_phone(false)


func _tap(t: TouchControls, index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	t._input(ev)


## Steer, brake, nitro and drift are separate fingers: all must register at once and release independently.
func test_multi_touch_steer_with_nitro_and_brake() -> void:
	var vp: Vector2 = PHONE_VIEWPORTS[0]
	var t: TouchControls = _touch(vp)
	var d := PlayerDriver.new()
	t.bind(d)
	var right: Vector2 = t.get_zone_rect(TouchControls.Zone.STEER_RIGHT).get_center()
	var nitro: Vector2 = t.get_zone_rect(TouchControls.Zone.NITRO).get_center()
	var brake: Vector2 = t.get_zone_rect(TouchControls.Zone.BRAKE).get_center()
	var drift: Vector2 = t.get_zone_rect(TouchControls.Zone.DRIFT).get_center()
	_tap(t, 0, right, true)
	_tap(t, 1, nitro, true)
	check(d.touch_steer > 0.5 and d.touch_nitro, "steer right plus nitro did not register together")
	_tap(t, 2, brake, true)
	_tap(t, 3, drift, true)
	check(d.touch_steer > 0.5 and d.touch_nitro and d.touch_brake and d.touch_handbrake, "four fingers did not register together")
	_tap(t, 1, nitro, false)
	check(d.touch_steer > 0.5 and not d.touch_nitro and d.touch_brake, "releasing nitro disturbed the other fingers")
	_tap(t, 0, right, false)
	_tap(t, 2, brake, false)
	_tap(t, 3, drift, false)
	check(is_zero_approx(d.touch_steer) and not d.touch_brake and not d.touch_handbrake, "released fingers stay held")
	d.free()
	await cleanup([t])
	MSTheme.set_phone(false)


## A phone has no pedal: with auto-accelerate off nothing moves, so the settings row must stay hidden on mobile
## and the touch driver must not be left without throttle by a stale desktop value.
func test_phone_has_no_throttle_zone_so_auto_accelerate_must_be_on() -> void:
	var t: TouchControls = _touch(PHONE_VIEWPORTS[0])
	check(TouchControls.Zone.size() == 6, "a throttle zone was added: update this test and the settings row")
	check(Settings.auto_accelerate, "auto_accelerate is off in the test profile; a phone could not drive")
	var src: String = FileAccess.get_file_as_string("res://ui/menus/settings_menu.gd")
	check(src.contains("_auto_accel.visible = not OS.has_feature(\"mobile\")"), "the auto-accelerate row is no longer hidden on mobile")
	await cleanup([t])
	MSTheme.set_phone(false)


# --- iOS export configuration -----------------------------------------------

func _ios_options() -> Dictionary:
	var cfg := ConfigFile.new()
	var err: int = cfg.load("res://export_presets.cfg")
	check(err == OK, "export_presets.cfg did not load (%d)" % err)
	var out: Dictionary = {}
	for section: String in cfg.get_sections():
		if cfg.has_section_key(section, "platform") and str(cfg.get_value(section, "platform")) == "iOS":
			out["preset"] = {}
			for k: String in cfg.get_section_keys(section):
				(out["preset"] as Dictionary)[k] = cfg.get_value(section, k)
			out["options"] = {}
			var osec: String = section + ".options"
			if cfg.has_section(osec):
				for k2: String in cfg.get_section_keys(osec):
					(out["options"] as Dictionary)[k2] = cfg.get_value(osec, k2)
	return out


func test_ios_preset_non_signing_fields() -> void:
	var ios: Dictionary = _ios_options()
	check(ios.has("preset"), "no iOS preset in export_presets.cfg")
	if not ios.has("preset"):
		return
	var p: Dictionary = ios["preset"]
	var o: Dictionary = ios["options"]
	check(str(o.get("application/bundle_identifier", "")) == BUNDLE_ID, "the iOS bundle id changed")
	check(bool(o.get("architectures/arm64", false)), "iOS arm64 is off")
	check(float(str(o.get("application/min_ios_version", "0"))) >= 15.0, "minimum iOS version below 15")
	check(int(o.get("application/targeted_device_family", -1)) == 0, "targeted device family is not iPhone only (the layouts are phone layouts)")
	check(not bool(o.get("user_data/accessible_from_files_app", true)) and not bool(o.get("user_data/accessible_from_itunes_sharing", true)), "the save folder is exposed to Files or iTunes sharing")
	check(str(o.get("privacy/camera_usage_description", "")) == "" and str(o.get("privacy/microphone_usage_description", "")) == "", "a camera or microphone string appeared: the game uses neither")
	check(ResourceLoader.exists(str(o.get("icons/icon_1024x1024", ""))), "the 1024 icon is missing")
	var excl: String = str(p.get("exclude_filter", ""))
	check(excl.contains("tests/*") and excl.contains("devtools/*"), "tests/devtools are not excluded from the iOS export")
	check(str(p.get("export_filter", "")) == "all_resources", "export filter changed: shipped scenes may be dropped")


func test_project_is_landscape_metal_mobile() -> void:
	check(int(ProjectSettings.get_setting("display/window/handheld/orientation", -1)) == 4, "orientation is not sensor landscape")
	check(str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "")) == "mobile", "renderer is not Mobile (Metal on iOS)")
	check(bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc", false)), "ETC2/ASTC import is off: iOS would get no compressed textures")


## Files the iOS export excludes must not be loaded by shipped scenes or by scripts the game can reach.
## The driver pipeline cache is off on Windows only. There Godot keeps the whole cache file in memory and the file grows
## with every session, even on the same content (0.4 GiB per session, measured 2026-12-14): seven Bosphorus loads peaked
## at 4.2 to 4.6 GiB of working set with it and at 2.8 to 2.9 GiB without it, with equal load times. Other platforms keep
## the engine default, and the Metal driver of iOS has no such cache at all.
func test_pipeline_cache_is_off_on_windows_only() -> void:
	var key: String = "rendering/rendering_device/pipeline_cache/enable"
	check(bool(ProjectSettings.get_setting(key, true)), "the base setting must stay on: only Windows turns the cache off")
	check(ProjectSettings.has_setting(key + ".windows") and not bool(ProjectSettings.get_setting(key + ".windows", true)), "the Windows override is missing or on")
	if OS.has_feature("windows"):
		check(not bool(ProjectSettings.get_setting_with_override(key)), "on Windows the engine must resolve the setting to off")


func test_shipped_scenes_do_not_reference_excluded_folders() -> void:
	var bad: PackedStringArray = []
	var stack: PackedStringArray = ["res://"]
	while not stack.is_empty():
		var dir: String = stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		for sub: String in DirAccess.get_directories_at(dir):
			if sub.begins_with(".") or (dir == "res://" and (sub == "tests" or sub == "devtools")):
				continue
			stack.append(dir + sub + "/")
		for f: String in DirAccess.get_files_at(dir):
			if not (f.ends_with(".tscn") or f.ends_with(".tres")):
				continue
			var text: String = FileAccess.get_file_as_string(dir + f)
			if text.contains("res://tests/") or text.contains("res://devtools/"):
				bad.append(dir + f)
	check(bad.is_empty(), "scenes/resources reference excluded folders: %s" % ", ".join(bad))


func test_impostor_atlases_are_vram_compressed_and_capped() -> void:
	# Every impostor atlas under kits/ (buildings, Istanbul, trees) is VRAM compressed with mipmaps; emissive ones also high quality.
	# The size limit may not exceed the source size or 1024 px: lossless 1024^2 atlases were the memory problem,
	# but a 512 px cap blurred the painted 1024 px facades (f1a2deda), so those keep full size.
	# kits/barcelona/textures is left out: its impostor_bld_bcn_* files are unused copies (MaterialLibrary._impostor
	# reads kits/buildings/textures only), and compressing them would only add about 3 MB to every package.
	var stack: PackedStringArray = ["res://assets/world/kits/"]
	var n: int = 0
	var n_painted: int = 0
	while not stack.is_empty():
		var dir: String = stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		for sub: String in DirAccess.get_directories_at(dir):
			if not sub.begins_with(".") and not (dir + sub).ends_with("kits/barcelona/textures"):
				stack.append(dir + sub + "/")
		for f: String in DirAccess.get_files_at(dir):
			if not (f.begins_with("impostor_") and f.ends_with(".png.import")):
				continue
			var txt: String = FileAccess.get_file_as_string(dir + f)
			var src: PackedByteArray = FileAccess.get_file_as_bytes(dir + f.trim_suffix(".import"))
			var src_px: int = 0  # longer edge (process/size_limit applies to it); 0 = unreadable source, which fails
			if src.size() >= 24:  # PNG IHDR width and height, big-endian at bytes 16 and 20
				src_px = maxi((src[16] << 24) | (src[17] << 16) | (src[18] << 8) | src[19], (src[20] << 24) | (src[21] << 16) | (src[22] << 8) | src[23])
			var limit: int = int(_import_param(txt, "process/size_limit"))
			var limit_ok: bool = src_px > 0 and ((limit == 0 and src_px <= 1024) or (limit > 0 and limit <= mini(src_px, 1024)))
			n += 1
			# Emissive (lit window) atlases: high-quality compression (BC7/ASTC), and mipmaps since 2026-12-08. A mip averages
			# each lit window with the dark wall around it; under the plain glow_threshold the far towers went dark (Maslak
			# night, gpu_verify 20261203_191912) or lit as stripes, so the impostor material reads minified texels as
			# coverage (window_atlas.gdshader far_coverage, test_impostor_material_reads_coverage). Without mips the far
			# facades sparkled (iPhone build 22).
			var emissive: bool = f.contains("_emissive.")
			var mips_ok: bool = _import_param(txt, "mipmaps/generate") == "true"
			var hq_ok: bool = not emissive or _import_param(txt, "compress/high_quality") == "true"
			check(_import_param(txt, "compress/mode") == "2" and mips_ok and hq_ok and limit_ok,
				"%s: VRAM compressed, mipmaps (none on emissive, high quality), size limit %d within source %d px (cap 1024)" % [dir + f, limit, src_px])
			# The upper bound alone would accept the 512 px cap again: a 1024 px source must import at 1024 px.
			if src_px >= 1024:
				n_painted += 1
				check(limit == 1024 or (limit == 0 and src_px == 1024), "%s: %d px source imports at 1024 px (size limit %d)" % [dir + f, src_px, limit])
	check(n > 100, "impostor atlases found: %d" % n)
	check(n_painted >= 86, "painted 1024 px atlases found: %d" % n_painted)


func test_limestone_backdrop_textures_are_vram_compressed_with_mipmaps() -> void:
	# The Garraf massif (af2cdab3) is sampled at hundreds of metres: without mipmaps it aliases and keeps lossless copies.
	var dir: String = "res://assets/textures/cc0/marble_cliff_01/"
	for f: String in ["basecolor.jpg.import", "normal.jpg.import", "roughness.jpg.import"]:
		var txt: String = FileAccess.get_file_as_string(dir + f)
		check(_import_param(txt, "compress/mode") == "2" and _import_param(txt, "mipmaps/generate") == "true", "%s: VRAM compressed with mipmaps" % f)
	check(_import_param(FileAccess.get_file_as_string(dir + "normal.jpg.import"), "compress/normal_map") == "1", "normal.jpg is compressed as a normal map")


## Value of one `key=value` line in a .import file, or "" when the key is absent.
func _import_param(txt: String, key: String) -> String:
	for line: String in txt.split("\n"):
		if line.begins_with(key + "="):
			return line.substr(key.length() + 1)
	return ""


func test_road_ao_maps_are_single_channel() -> void:
	for d: String in DirAccess.get_directories_at("res://assets/world/"):
		var p: String = "res://assets/world/%s/%s_road_ao_world.png" % [d, d]
		if not FileAccess.file_exists(p):
			continue
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(p))
		check(img != null and img.get_format() == Image.FORMAT_L8, "%s is L8 (RGB tripled it in memory)" % p)


func test_settings_save_is_atomic() -> void:
	var path: String = "user://test_settings_atomic.cfg"
	var saved: String = Settings.config_path
	Settings.config_path = path
	check(Settings.save_settings(), "settings saved")
	check(FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".tmp"), "written through a temp file, no temp left behind")
	var cfg := ConfigFile.new()
	check(cfg.load(path) == OK, "the saved file parses")
	for p: String in [path, path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	Settings.config_path = saved



## The impostor emissive atlases carry mipmaps; the impostor material must read minified texels as coverage, or the
## far facades light as stripes / go dark under the glow threshold (see test_impostor_atlases_are_vram_compressed_and_capped).
func test_impostor_material_reads_coverage() -> void:
	var m: ShaderMaterial = MaterialLibrary.get_material("M_ImpostorAtlas", "bld_apt_a1") as ShaderMaterial
	check(m != null, "impostor material builds")
	if m != null:
		check(float(m.get_shader_parameter("far_coverage")) == 1.0, "impostor far_coverage on")
	var w: ShaderMaterial = MaterialLibrary.get_material("M_WindowAtlas") as ShaderMaterial
	if w != null:
		var fc: Variant = w.get_shader_parameter("far_coverage")
		check(fc == null or float(fc) == 0.0, "near window atlas keeps the threshold look")
