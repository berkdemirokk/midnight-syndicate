extends Node
## Pipeline-compile attribution probe (rendered, devtools only, not a test). Same race as hitch_probe_run.gd (bogaz,
## noctra_sable, 8 cars, night). Per frame it reads the cumulative pipeline compile counters and logs, for every
## material key (class + shader or resource name) the first time it is visible in the camera frustum, the frame index.
## Attribution: a compile counted in frame i+1 is matched with the keys first seen in frame i (see the analysis note).
##
## Usage (rendered, silent):
##   godot --audio-driver Dummy --resolution 1920x1080 --position 20000,0 --path game -s res://devtools/scenarios/compile_attrib.gd -- --out=<abs json> [--length=30]
## Bypasses the loading screen, so PipelineWarmup.run is NOT called here (the race loads straight into the scene).

const RACE_SCENE: String = "res://race/race_scene.tscn"
const TRACK_SCENE: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const GUARD_S: float = 200.0
const MACHINE_NOTE: String = "Windows 11 dev PC, NVIDIA RTX 5060 Ti 8 GB, Godot 4.7.2. Not a phone."

var _out_path: String = ""
var _length_s: float = 30.0
var _t0: int = 0
var _armed: bool = false
var _seen: Dictionary = {}  ## material key -> frame index first seen
var _first: Array = []  ## [frame, t_ms, key, node_path]
var _frames: Array = []  ## [t_ms, dt_ms, spec_cum, surf_cum, draw_cum]


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out_path = a.trim_prefix("--out=")
		elif a.begins_with("--length="):
			_length_s = a.trim_prefix("--length=").to_float()
	get_node("/root/GameState").call("open_profile", "user://compile_attrib_save.json")
	_run()


func _now_ms() -> float:
	return float(Time.get_ticks_usec() - _t0) / 1000.0


func _mat_key(m: Material) -> String:
	if m == null:
		return "null"
	var s: String = m.get_class()
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		s += ":" + (m as ShaderMaterial).shader.resource_path
	elif m.resource_name != "":
		s += ":" + m.resource_name
	return s


func _scan_visible(cam: Camera3D, frame: int, t: float) -> void:
	for n: Node in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		if cam != null and not cam.is_position_in_frustum(mi.global_position):
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(s)
			if m == null:
				m = mi.mesh.surface_get_material(s)
			var key: String = _mat_key(m)
			if not _seen.has(key):
				_seen[key] = frame
				_first.append([frame, snappedf(t, 0.1), key, str(mi.get_path()).right(120)])


func _run() -> void:
	var cfg: RaceConfig = RaceConfig.new()
	cfg.event_id = "compile_attrib"
	cfg.track_scene = TRACK_SCENE
	cfg.car_scene = CarCatalog.scene_path("noctra_sable")
	cfg.car_spec_path = CarCatalog.spec_path("noctra_sable")
	cfg.laps = 2
	cfg.opponent_count = 7
	cfg.rival_mix = false
	cfg.traffic_enabled = false
	cfg.autopilot = true
	cfg.autopilot_skill = 0.97
	cfg.use_garage_paint = false
	cfg.time_of_day = "night"
	var scene: RaceScene = (load(RACE_SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add_child(scene)
	_t0 = Time.get_ticks_usec()
	var go_ms: float = -1.0
	var cd_ms: float = -1.0
	var last: int = Time.get_ticks_usec()
	var frame: int = 0
	while true:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		var dt_ms: float = float(now - last) / 1000.0
		last = now
		var state: int = int(scene.race.state) if scene.race != null else -1
		if not _armed and state == RaceManager.State.COUNTDOWN:
			_armed = true
			cd_ms = _now_ms()
		if go_ms < 0.0 and state == RaceManager.State.RACING:
			go_ms = _now_ms()
		var spec: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION))
		var surf: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE))
		var draw: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW))
		_frames.append([snappedf(_now_ms(), 0.1), snappedf(dt_ms, 0.01), spec, surf, draw])
		if _armed:
			var cam: Camera3D = get_viewport().get_camera_3d()
			_scan_visible(cam, frame, _now_ms())
		frame += 1
		if go_ms >= 0.0 and _now_ms() - go_ms >= _length_s * 1000.0:
			break
		if _now_ms() > GUARD_S * 1000.0:
			break
	_write(cd_ms, go_ms)
	get_tree().quit(0)


func _write(cd_ms: float, go_ms: float) -> void:
	var data: Dictionary = {"machine": MACHINE_NOTE, "mode": "compile_attrib", "length_s": _length_s,
		"adapter": RenderingServer.get_video_adapter_name(), "countdown_ms": snappedf(cd_ms, 0.1),
		"go_ms": snappedf(go_ms, 0.1), "frame_fields": ["t_ms", "dt_ms", "spec_cum", "surf_cum", "draw_cum"],
		"frames": _frames, "first_seen": _first}
	if _out_path.is_empty():
		push_error("compile_attrib: --out=<absolute path> is required")
		return
	DirAccess.make_dir_recursive_absolute(_out_path.get_base_dir())
	var f: FileAccess = FileAccess.open(_out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	print("compile_attrib: wrote %s" % _out_path)
