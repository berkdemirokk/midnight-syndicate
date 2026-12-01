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
const GUARD_S: float = 900.0
const MACHINE_NOTE: String = "Windows 11 dev PC, NVIDIA RTX 5060 Ti 8 GB, Godot 4.7.2. Not a phone."

var _out_path: String = ""
var _length_s: float = 30.0
var _t0: int = 0
var _armed: bool = false
var _seen: Dictionary = {}  ## material key -> frame index first seen
var _first: Array = []  ## [frame, t_ms, key, node_path]
var _frames: Array = []  ## [t_ms, dt_ms, spec_cum, surf_cum, draw_cum]
var _track: String = TRACK_SCENE
var _off: PackedStringArray = []  ## bisect switches applied at countdown start: fade, lights, shadows, fx, rivals
var _classify_on: bool = false  ## log first (material key, light/probe class) combos per mesh seen by the camera
var _combos: Dictionary = {}
var _combo_log: Array = []
var _scan: bool = false  ## per-frame material scan (CPU heavy, off by default)
var _events: Array = []  ## [t_ms, spec_delta, lod_signature, visible_lights] for frames where the counter moved
var _last_spec: int = 0
var _spec_at_cd: int = -1
var _spec_at_go: int = -1
var _perf_mode: String = ""  ## --perfmode=performance|quality: Settings perf mode (60 / stable 30 FPS cap)
var _dynres: bool = false  ## --dynres: dynamic resolution on (preset High, simulated device confirmation: desktop measurement only)
var _scale_log: Array = []  ## [t_ms, render scale] whenever the scale changed


## Bisect switches (measurement only): turn one system off so its share of the compiles shows in the counters.
func _apply_off() -> void:
	for n: Node in get_tree().root.find_children("*", "", true, false):
		if _off.has("fade") and n is GeometryInstance3D:
			(n as GeometryInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if _off.has("probes") and n is ReflectionProbe:
			(n as ReflectionProbe).visible = false
		if n is Light3D and n is not DirectionalLight3D:
			var on_car: bool = _on_car(n)
			if (_off.has("lamps") and not on_car) or (_off.has("carlights") and on_car):
				(n as Light3D).visible = false
		if n is Light3D:
			if _off.has("lights") and n is not DirectionalLight3D:
				(n as Light3D).visible = false
			if _off.has("shadows"):
				(n as Light3D).shadow_enabled = false
		if _off.has("fx") and (n is GPUParticles3D or n is CPUParticles3D):
			(n as Node3D).visible = false


func _census() -> void:
	var c: Dictionary = {}
	for n: Node in get_tree().root.find_children("*", "Light3D", true, false):
		var l: Light3D = n as Light3D
		var k: String = "%s %s %s shadow=%s" % [l.get_class(), "car" if _on_car(l) else "world", "vis" if l.visible else "hidden", l.shadow_enabled]
		c[k] = int(c.get(k, 0)) + 1
	print("CENSUS lights: ", c)
	print("CENSUS probes: ", get_tree().root.find_children("*", "ReflectionProbe", true, false).size())


func _on_car(n: Node) -> bool:
	var p: Node = n.get_parent()
	while p != null:
		if p is ArcadeCar:
			return true
		p = p.get_parent()
	return false


func _signature(scene: RaceScene) -> String:
	var s: String = ""
	for c: ArcadeCar in scene.cars:
		var lod: CarLod = scene._car_lod(c)
		s += str(lod.get_active_lod()) if lod != null else "x"
	return s


func _count_lights() -> int:
	var n: int = 0
	for l: Node in get_tree().root.find_children("*", "Light3D", true, false):
		if (l as Light3D).is_visible_in_tree():
			n += 1
	return n


func _ready() -> void:
	get_tree().auto_accept_quit = false  # a stray window close request ended earlier rendered runs silently
	get_tree().root.close_requested.connect(func() -> void: print("compile_attrib: close request ignored"))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out_path = a.trim_prefix("--out=")
		elif a.begins_with("--track="):
			_track = a.trim_prefix("--track=")
		elif a.begins_with("--off="):
			_off = a.trim_prefix("--off=").split(",")
		elif a == "--classify":
			_classify_on = true
		elif a == "--nocars":
			RaceWarmup.diag_no_cars = true
		elif a.begins_with("--states="):
			RaceWarmup.diag_states = a.trim_prefix("--states=").to_int()
		elif a.begins_with("--guard="):
			RaceWarmup.guard_s = a.trim_prefix("--guard=").to_float()
		elif a == "--keepvsync":
			RaceWarmup.diag_keep_vsync = true
		elif a.begins_with("--stepm="):
			RaceWarmup.diag_step_m = a.trim_prefix("--stepm=").to_float()
		elif a == "--oldlights":  ## A/B: the pre-merge light rig (two spots, rival nitro lights)
			Headlights.diag_two_spots = true
			NitroFlame.diag_rival_light = true
		elif a.begins_with("--perfmode="):
			_perf_mode = a.trim_prefix("--perfmode=")
		elif a == "--dynres":
			_dynres = true
		elif a == "--extra":  ## A/B: the warm-up with the lane / class survey views (off by default)
			RaceWarmup.extra_enabled = true
		elif a == "--noahead":  ## A/B: no second ghost set ahead of the rig (round 3)
			RaceWarmup.ahead_set = false
		elif a.begins_with("--far="):  ## A/B (round 4): extra ghost sets this many m ahead, e.g. --far=30,70
			RaceWarmup.far_sets = PackedFloat32Array(Array(a.trim_prefix("--far=").split(",")).map(func(x: String) -> float: return x.to_float()))
		elif a == "--mirror":
			RaceWarmup.mirror_ghosts = true
		elif a == "--noextra":
			RaceWarmup.extra_enabled = false
		elif a == "--nowarm":
			RaceScene.warmup_enabled = false
		elif a == "--scan":
			_scan = true
		elif a.begins_with("--length="):
			_length_s = a.trim_prefix("--length=").to_float()
	get_node("/root/GameState").call("open_profile", "user://compile_attrib_save.json")
	_apply_perf()
	_run()


## Perf mode and dynamic resolution as the player would set them. Dynamic resolution needs a confirmed preset: simulated here (desktop only).
func _apply_perf() -> void:
	var st: Node = get_node("/root/Settings")
	st.set("autosave", false)
	if _dynres:
		st.call("set_preset", "high")
		(st.call("get_preset") as GraphicsPreset).scaling_confirmed_on_device = true
		st.call("set_preset", "high")
		st.call("set_dynamic_resolution", true)
	if not _perf_mode.is_empty():
		st.call("set_perf_mode", _perf_mode)
	st.call("attach_viewport", get_tree().root)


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


func _classify(cam: Camera3D, frame: int, phase: String) -> void:
	if cam == null:
		return
	var omnis: Array = []
	var spots: Array = []
	var probes: Array = []
	for n: Node in get_tree().root.find_children("*", "Light3D", true, false):
		var l: Light3D = n as Light3D
		if l is DirectionalLight3D or not l.is_visible_in_tree() or l.light_energy <= 0.0 and false:
			continue
		if l is OmniLight3D:
			omnis.append(l)
		elif l is SpotLight3D:
			spots.append(l)
	for n: Node in get_tree().root.find_children("*", "ReflectionProbe", true, false):
		if (n as ReflectionProbe).is_visible_in_tree():
			probes.append(n)
	for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n as GeometryInstance3D
		if gi is not MeshInstance3D or not gi.is_visible_in_tree():
			continue
		var mi: MeshInstance3D = gi as MeshInstance3D
		if mi.mesh == null:
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		var c: Vector3 = bb.get_center()
		if cam.global_position.distance_to(c) > cam.far or not cam.is_position_in_frustum(c) and bb.size.length() < 30.0:
			continue
		var o: int = 0
		var sp: int = 0
		var pr: int = 0
		var rad: float = bb.size.length() * 0.5
		for l: Light3D in omnis:
			if (l.light_cull_mask & mi.layers) != 0 and l.global_position.distance_to(c) < (l as OmniLight3D).omni_range + rad:
				o += 1
		for l: Light3D in spots:
			var sl: SpotLight3D = l as SpotLight3D
			if (l.light_cull_mask & mi.layers) == 0:
				continue
			var d: Vector3 = c - l.global_position
			if d.length() > sl.spot_range + rad:
				continue
			var fwd: Vector3 = -l.global_transform.basis.z
			if d.length() < rad or rad_to_deg(fwd.angle_to(d)) < sl.spot_angle + rad_to_deg(asin(clampf(rad / maxf(d.length(), 0.01), 0.0, 1.0))):
				sp += 1
		for pb: Node in probes:
			var rp: ReflectionProbe = pb as ReflectionProbe
			if (rp.cull_mask & mi.layers) != 0 and AABB(rp.global_position - rp.size * 0.5, rp.size).intersects(bb):
				pr += 1
		var mats: String = ""
		for si: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(si)
			mats += _mat_key(m) + ";"
		var key: String = "%s|%s|%s|%d,%d,%d" % [mi.mesh.get_class(), str(mi.mesh.get_rid().get_id()), mats, mini(o, 2), mini(sp, 2), mini(pr, 2)]
		if not _combos.has(key):
			_combos[key] = frame
			_combo_log.append([phase, frame, str(mi.mesh.resource_path.get_file() if mi.mesh.resource_path != "" else mi.name), mats.left(80), mini(o, 2), mini(sp, 2), mini(pr, 2), str(mi.get_path()).right(70)])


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
	cfg.track_scene = _track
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
			_census()
			if not _off.is_empty():
				_apply_off()
		if go_ms < 0.0 and state == RaceManager.State.RACING:
			go_ms = _now_ms()
		var spec: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION))
		if _armed and _spec_at_cd < 0:
			_spec_at_cd = spec
		if go_ms >= 0.0 and _spec_at_go < 0:
			_spec_at_go = spec
		var surf: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE))
		var draw: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW))
		if spec != _last_spec and go_ms >= 0.0:
			_events.append([snappedf(_now_ms() - go_ms, 0.1), spec - _last_spec, _signature(scene), _count_lights(), snappedf(scene.track.get_progress(scene.player.global_position), 1.0)])
		_last_spec = spec
		var sc: float = float(get_node("/root/Settings").call("get_render_scale"))
		if _scale_log.is_empty() or absf(float(_scale_log[-1][1]) - sc) > 0.001:
			_scale_log.append([snappedf(_now_ms(), 0.1), snappedf(sc, 0.001)])
		_frames.append([snappedf(_now_ms(), 0.1), snappedf(dt_ms, 0.01), spec, surf, draw])
		if _classify_on:
			_classify(get_viewport().get_camera_3d(), frame, "pre" if go_ms < 0.0 else "race")
		if _armed and _scan:
			var cam: Camera3D = get_viewport().get_camera_3d()
			_scan_visible(cam, frame, _now_ms())
		frame += 1
		if go_ms >= 0.0 and _now_ms() - go_ms >= _length_s * 1000.0:
			break
		if _now_ms() > GUARD_S * 1000.0:
			break
	_write(cd_ms, go_ms)
	get_tree().quit(0)
	OS.kill(OS.get_process_id())  # quit hangs after a rendered race (known); the JSON is already written


## Frame-time statistics of the frames from GO to the end of the window.
func _frame_stats(go_ms: float) -> Dictionary:
	var dts: Array = []
	for f: Array in _frames:
		if float(f[0]) >= go_ms:
			dts.append(float(f[1]))
	if dts.is_empty():
		return {}
	var sorted: Array = dts.duplicate()
	sorted.sort()
	var n: int = sorted.size()
	var sum: float = 0.0
	var o33: int = 0
	var o50: int = 0
	for d: float in dts:
		sum += d
		o33 += int(d > 33.0)
		o50 += int(d > 50.0)
	return {"frames": n, "avg_ms": snappedf(sum / n, 0.01), "p95_ms": sorted[int(0.95 * (n - 1))], "p99_ms": sorted[int(0.99 * (n - 1))],
		"max_ms": sorted[n - 1], "over_33ms": o33, "over_50ms": o50}


func _write(cd_ms: float, go_ms: float) -> void:
	var data: Dictionary = {"machine": MACHINE_NOTE, "mode": "compile_attrib", "length_s": _length_s,
		"adapter": RenderingServer.get_video_adapter_name(), "countdown_ms": snappedf(cd_ms, 0.1),
		"go_ms": snappedf(go_ms, 0.1), "frame_fields": ["t_ms", "dt_ms", "spec_cum", "surf_cum", "draw_cum"],
		"frames": _frames, "first_seen": _first, "events": _events, "off": _off, "track": _track,
		"perf_mode": _perf_mode, "dynres": _dynres, "scale_log": _scale_log, "spec_at_countdown": _spec_at_cd, "spec_at_go": _spec_at_go, "combos": _combo_log,
		"compiles_after_go": _last_spec - _spec_at_go, "frame_stats": _frame_stats(go_ms), "warmup": RaceWarmup.last_stats}
	if _out_path.is_empty():
		push_error("compile_attrib: --out=<absolute path> is required")
		return
	DirAccess.make_dir_recursive_absolute(_out_path.get_base_dir())
	var f: FileAccess = FileAccess.open(_out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	print("compile_attrib: wrote %s" % _out_path)
