class_name CaptureHarness
extends Node
## Screenshot and perf harness. capture_boot.tscn puts one under the root (node "Capture"); not an autoload, because the
## iOS export leaves devtools/ out. Inert unless the user args contain --capture=<scenario>.
## Only screenshots written here count as evidence.
## Usage (from the repo root):
##   Godot_v4.7.2-stable_win64_console.exe --path "game" --resolution 1920x1080 --position 40,40 res://devtools/capture_boot.tscn -- --capture=<scenario> [--size=WxH] [--preset=low|medium|high]
## Every sidecar JSON has a "render" block (preset, 3D scale, AA, anisotropy, adapter, phone / showroom profile,
## lighting_valid): docs/quality/GOLDEN_FRAMES.md. A frame with lighting_valid false is not look evidence.

const OFFSCREEN_MARGIN_PX: int = 200  ## gap between the hidden capture window and the rightmost monitor
const SCENARIO_DIR: String = "res://devtools/scenarios/"
const EVIDENCE_REL: String = "../evidence/screens/"
const SHOT_PROBE_FRAMES: int = 60
const DEFAULT_PRESET: String = "high"
const ARG_CAPTURE: String = "--capture="
const ARG_SIZE: String = "--size="
const ARG_PRESET: String = "--preset="
const EXIT_OK: int = 0
const EXIT_FAIL: int = 1
const EXIT_TIMEOUT: int = 2
## Mesa's CPU rasteriser (lavapipe reports "llvmpipe (LLVM ...)" as the adapter). It miscompiles the Mobile scene shader
## unless GALLIVM_PERF holds "nopt": once one DirectionalLight3D casts shadows, every directional light loses its
## diffuse term (evidence/cloud_lavapipe/README.md).
const SOFTWARE_ADAPTER_TAG: String = "llvmpipe"
const GALLIVM_ENV: String = "GALLIVM_PERF"
const GALLIVM_SAFE_FLAG: String = "nopt"
const UNLIT_WARNING: String = "[CAPTURE] !!! UNLIT FRAMES, NOT EVIDENCE: llvmpipe without GALLIVM_PERF=nopt drops the direct diffuse light. Start Godot again with GALLIVM_PERF=nopt."
const SSAA_NAMES: PackedStringArray = ["off", "fxaa", "smaa"]  ## Viewport.ScreenSpaceAA order
const ADAPTER_TYPES: PackedStringArray = ["other", "integrated", "discrete", "virtual", "cpu"]  ## RenderingDevice.DeviceType order

@export_range(5.0, 600.0, 1.0) var timeout_s: float = 120.0
@export_range(0.0, 1.0, 0.01) var min_luma_range: float = 0.02
@export_range(4, 128, 1) var sample_grid: int = 32

var scenario_name: String = ""
var _size: Vector2i = Vector2i.ZERO
var _preset: String = DEFAULT_PRESET
var _lang: String = ""  ## --lang=en|tr: UI language for this run (not saved); shot names get a _<lang> suffix
var _shots: int = 0
var _errors: int = 0
var _done: bool = false
var _scene_node: Node = null
var _probe: PerfProbe = PerfProbe.new()
var _lighting_valid: bool = true  ## false: this run's frames are unlit (see UNLIT_WARNING), every sidecar says so
var _stray_inputs: int = 0


func _ready() -> void:
	_parse_args()
	if scenario_name.is_empty():
		return
	_hide_window()
	# Captures run in the background: silent unless --with-audio (the owner hears the speakers otherwise).
	if not OS.get_cmdline_user_args().has("--with-audio"):
		AudioServer.set_bus_mute(0, true)
	get_tree().create_timer(timeout_s).timeout.connect(_on_timeout)
	_run.call_deferred()


## A capture is a script, never a player. The off-screen window still gets key and gamepad events from the owner's
## desk (a pad's Y / START toggled the hood camera and opened the pause menu mid-shot). Real-device events are
## swallowed here, before any _unhandled_input (camera toggle, pause) sees them. --allow-input keeps them.
static func is_stray_device_event(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion 		or event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag


func _input(event: InputEvent) -> void:
	if scenario_name.is_empty() or not is_stray_device_event(event) or OS.get_cmdline_user_args().has("--allow-input"):
		return
	_stray_inputs += 1
	if _stray_inputs <= 5 and not (event is InputEventMouseMotion):
		print("[CAPTURE] ignored real input: ", event.as_text())
	get_viewport().set_input_as_handled()


## Captures must not pop up on the owner's desktop or steal focus while they work: the window never
## takes focus, stays out of the taskbar and lives to the right of every monitor. The GPU still
## renders it, so the screenshots are unchanged. --show-window keeps it visible for debugging.
func _hide_window() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--show-window"):
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)
	var right: int = 0
	for i: int in DisplayServer.get_screen_count():
		var r: Rect2i = DisplayServer.screen_get_usable_rect(i)
		right = maxi(right, r.position.x + r.size.x)
	DisplayServer.window_set_position(Vector2i(right + OFFSCREEN_MARGIN_PX, 0))


func _parse_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(ARG_CAPTURE):
			scenario_name = arg.trim_prefix(ARG_CAPTURE)
		elif arg.begins_with(ARG_SIZE):
			var parts: PackedStringArray = arg.trim_prefix(ARG_SIZE).split("x")
			if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
				_size = Vector2i(int(parts[0]), int(parts[1]))
			else:
				push_warning("Capture: bad --size, expected WxH")
		elif arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
		elif arg.begins_with(ARG_PRESET):
			_preset = arg.trim_prefix(ARG_PRESET)
		elif arg.begins_with("--timeout="):
			# Long scenarios (a full 2-lap race) need more than the default; still capped by the export range.
			var t: String = arg.trim_prefix("--timeout=")
			if t.is_valid_float():
				timeout_s = clampf(float(t), 5.0, 600.0)
	if not scenario_name.is_empty() and not scenario_name.is_valid_identifier():
		push_error("Capture: scenario name must be an identifier")
		scenario_name = ""


func _run() -> void:
	var script_path: String = SCENARIO_DIR + scenario_name + ".gd"
	if not ResourceLoader.exists(script_path):
		fail("no scenario script " + script_path)
		_finish(EXIT_FAIL)
		return
	var scenario: CaptureScenario = load(script_path).new()
	scenario.cap = self
	scenario.tree = get_tree()
	if _size != Vector2i.ZERO:
		set_size(_size.x, _size.y)
	Settings.autosave = false
	# A capture renders under --fixed-fps (30 for the movie writer): the guard reads those 30 fps as heat and steps the
	# tier down mid-recording ("Device is hot" on the results screen). Evidence is of the chosen preset, so it stays off.
	Settings.thermal_guard = false
	if _lang != "":
		Settings.set_language(_lang)
	if not Settings.set_preset(_preset):
		fail("unknown preset " + _preset)
	Settings.attach_viewport(get_tree().root)
	var facts: Dictionary = _render_meta()
	_lighting_valid = bool(facts["lighting_valid"])
	# One line a tool can read back from any capture log: car_launch takes no shot, so it has no sidecar.
	print("[CAPTURE] run preset=%s profile=%s adapter_type=%s lighting_valid=%s adapter=%s" % [
		facts["preset"], "phone" if facts["phone_profile"] else "desktop", facts["adapter_type"], str(_lighting_valid).to_lower(), facts["adapter"]])
	if not _lighting_valid:
		print(UNLIT_WARNING)
	await scenario.run()
	_finish(EXIT_FAIL if _errors > 0 or _shots == 0 else EXIT_OK)


## Scenario API ---------------------------------------------------------------

## Frees the previous scene from load_scene, instantiates path under the root and returns it.
func load_scene(path: String) -> Node:
	if is_instance_valid(_scene_node):
		_scene_node.queue_free()
		await get_tree().process_frame
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		fail("cannot load scene " + path)
		return null
	var node: Node = packed.instantiate()
	get_tree().root.add_child(node)
	_scene_node = node
	await get_tree().process_frame
	return node


func wait_frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func wait_seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func set_size(width: int, height: int) -> void:
	get_window().size = Vector2i(width, height)


## Saves the viewport after the frame is drawn to evidence/screens/<scenario>/<name>.png,
## plus <name>.json with a 60-frame perf probe. Fails if the frame is uniform (blank or grey).
func shot(shot_name: String) -> void:
	if _lang != "":
		shot_name += "_" + _lang
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		fail("no image for shot " + shot_name)
		return
	var render: Dictionary = _render_meta()  # read with the frame: the probe below runs 70 more frames
	var dir: String = _output_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var png_path: String = dir.path_join(shot_name + ".png")
	if img.save_png(png_path) != OK:
		fail("cannot save " + png_path)
		return
	var luma: Vector2 = _luma_range(img)
	if luma.y - luma.x < min_luma_range:
		luma = _luma_range_full(img)  # the grid steps ~60 px and misses a small subject (a car at 100 m)
	var perf: Dictionary = await _probe.measure(get_tree(), SHOT_PROBE_FRAMES)
	_write_json(dir.path_join(shot_name + ".json"), shot_sidecar(scenario_name, shot_name, png_path, img.get_size(), luma, render, perf))
	if luma.y - luma.x < min_luma_range:
		fail("frame looks uniform (blank or grey): " + shot_name)
	_shots += 1


## Writes a longer perf run to evidence/screens/<scenario>/<name>.json.
func measure(measure_name: String, frames: int) -> void:
	var perf: Dictionary = await _probe.measure(get_tree(), frames)
	_write_json(_output_dir().path_join(measure_name + ".json"), {
		"scenario": scenario_name,
		"name": measure_name,
		"preset": Settings.get_preset_id(),
		"render": _render_meta(),
		"perf": perf,
	})


func fail(msg: String) -> void:
	_errors += 1
	push_error(msg)
	print("[CAPTURE] FAIL: " + msg)


## Render metadata ------------------------------------------------------------

## The JSON written next to a shot. "render" says how the frame was drawn (render_meta); a reviewer reads it before the
## picture counts as evidence. "preset" stays at the top level for the tools that read older sidecars.
static func shot_sidecar(scenario: String, shot_name: String, png_path: String, image_size: Vector2i, luma: Vector2, render: Dictionary, perf: Dictionary) -> Dictionary:
	return {
		"scenario": scenario,
		"name": shot_name,
		"png": png_path,
		"preset": String(render.get("preset", "")),
		"image_size": [image_size.x, image_size.y],
		"luma_min": snappedf(luma.x, 0.001),
		"luma_max": snappedf(luma.y, 0.001),
		"render": render,
		"perf": perf,
	}


## The "render" block of a sidecar: how the frame was drawn and whether its lighting can be trusted. Pure (plain values
## in, plain values out), so a headless test builds it without a window. src is what render_inputs() returns.
static func render_meta(src: Dictionary) -> Dictionary:
	var adapter: String = String(src.get("adapter", ""))
	var gallivm: String = String(src.get("gallivm_perf", ""))
	var software: bool = adapter.to_lower().contains(SOFTWARE_ADAPTER_TAG)
	var msaa: int = int(src.get("msaa_3d", 0))
	var aniso: int = int(src.get("anisotropic_filtering_level", 0))
	var size: Vector2i = src.get("viewport_size", Vector2i.ZERO)
	return {
		"preset": String(src.get("preset", "")),
		"scaling_3d_scale": snappedf(float(src.get("scaling_3d_scale", 1.0)), 0.001),
		"msaa_3d": 0 if msaa <= 0 else 1 << msaa,  # samples; the enum counts 2x, 4x, 8x as 1, 2, 3
		"screen_space_aa": _enum_name(SSAA_NAMES, int(src.get("screen_space_aa", 0))),
		"anisotropic_filtering": 0 if aniso <= 0 else 1 << aniso,  # taps; the enum counts 2x .. 16x as 1 .. 4
		"viewport_size": [size.x, size.y],
		"rendering_method": String(src.get("rendering_method", "")),
		"adapter": adapter,
		"adapter_type": _enum_name(ADAPTER_TYPES, int(src.get("adapter_type", 0))),
		"software_renderer": software,
		"gallivm_perf": gallivm,
		"phone_profile": bool(src.get("phone_profile", false)),
		"showroom": bool(src.get("showroom", false)),
		"lighting_valid": not software or gallivm.contains(GALLIVM_SAFE_FLAG),
	}


## The live values render_meta() needs: the viewport's 3D state as Settings left it, the adapter, the profile switches.
static func render_inputs(vp: Viewport) -> Dictionary:
	var size: Vector2i = Vector2i.ZERO
	if vp is Window:
		size = (vp as Window).size
	elif vp is SubViewport:
		size = (vp as SubViewport).size
	return {
		"preset": Settings.get_preset_id(),
		"scaling_3d_scale": vp.scaling_3d_scale,
		"msaa_3d": vp.msaa_3d,
		"screen_space_aa": vp.screen_space_aa,
		"anisotropic_filtering_level": vp.anisotropic_filtering_level,
		"viewport_size": size,
		"rendering_method": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"adapter_type": RenderingServer.get_video_adapter_type(),
		"gallivm_perf": OS.get_environment(GALLIVM_ENV),
		"phone_profile": GraphicsPreset.is_phone_profile(),
		# has_method: the harness also runs on older checkouts (bisecting a look), where Settings has no showroom mode.
		"showroom": Settings.has_method(&"is_showroom") and bool(Settings.call(&"is_showroom")),
	}


static func _enum_name(names: PackedStringArray, value: int) -> String:
	return names[value] if value >= 0 and value < names.size() else str(value)


func _render_meta() -> Dictionary:
	return render_meta(render_inputs(get_viewport()))


## Internals ------------------------------------------------------------------

func _output_dir() -> String:
	return ProjectSettings.globalize_path("res://").path_join(EVIDENCE_REL + scenario_name).simplify_path()


func _luma_range(img: Image) -> Vector2:
	var lo: float = 1.0
	var hi: float = 0.0
	var w: int = img.get_width()
	var h: int = img.get_height()
	for gy: int in sample_grid:
		for gx: int in sample_grid:
			var px: int = int((gx + 0.5) * w / sample_grid)
			var py: int = int((gy + 0.5) * h / sample_grid)
			var l: float = img.get_pixel(px, py).get_luminance()
			lo = minf(lo, l)
			hi = maxf(hi, l)
	return Vector2(lo, hi)


## Every pixel, grey as the (r+g+b)/3 that Image.convert(FORMAT_L8) writes. Only used when the grid looks flat.
func _luma_range_full(img: Image) -> Vector2:
	var grey: Image = img.duplicate()
	grey.convert(Image.FORMAT_L8)
	var data: Array = Array(grey.get_data())
	return Vector2(data.min() / 255.0, data.max() / 255.0)


func _write_json(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		fail("cannot write " + path)
		return
	f.store_string(JSON.stringify(data, "  "))
	f.close()


func _on_timeout() -> void:
	fail("timeout after %.0f s" % timeout_s)
	_finish(EXIT_TIMEOUT)


func _finish(code: int) -> void:
	if _done:
		return
	_done = true
	print("[CAPTURE] scenario=%s shots=%d errors=%d exit=%d" % [scenario_name, _shots, _errors, code])
	if not _lighting_valid:
		print(UNLIT_WARNING)  # again at the end: people read the tail of a capture log
	if code != EXIT_TIMEOUT:
		# End race loops before the audio drain. Otherwise the engine and city
		# bed can start new voices while the movie writer flushes its final frames.
		if "--with-audio" in OS.get_cmdline_user_args():
			for race in get_tree().root.find_children("*", "RaceScene", true, false):
				race.process_mode = Node.PROCESS_MODE_DISABLED
				for voice in race.find_children("*", "AudioStreamPlayer3D", true, false):
					(voice as AudioStreamPlayer3D).stop()
				for voice in race.find_children("*", "AudioStreamPlayer", true, false):
					(voice as AudioStreamPlayer).stop()
		await MusicPlayer.release_if_active()
	get_tree().quit(code)
