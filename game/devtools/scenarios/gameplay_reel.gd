extends "res://devtools/capture_scenario.gd"
## Motion review reel: a real race sampled as a JPG frame sequence from GO on, so LOD pops and fades can be judged
## in motion (tools/reel_sheet.py turns the folder into a contact sheet and an MP4). Same race setup as race_city /
## race_bogaz / race_maslak, with traffic on (parked and AI cars are what the LOD switches are judged on).
## Run through the capture harness, under the GPU lock:
##   godot --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=gameplay_reel --track=bogaz --side --timeout=240
## Args (after --): --size=WxH (frame size; default 960x540 resized, give the window size, e.g. 1920x1080, for native frames), --skill=0.97 (player autopilot skill, capture only; the rivals are untouched),
## --skip=<s> (the race runs from GO as usual but frames are only saved from this second on: the grid slot never changes, the player is always last at GO),
## --phone (iPhone HUD layout), --mix (rivals drive a mix of catalogue cars, as in the career), --png (lossless frames, for store stills),
## --notraffic (no civilian traffic: the autopilot player is slowed by hitting it), --car=<id> (the player's car, e.g. kestrel_vanta: a faster car overtakes the field honestly; default noctra_sable like the rivals),
## --nitro=<s> (player burns nitro whenever charged from <s> after GO), --nolens (frees the RainOnLens layer: tells a lens-drop refraction from real geometry), --exact (one frame per rendered frame, time = n / fps; run the engine with --fixed-fps <fps> before --), --track=bogaz|city|maslak, --tod=night|day|sunset (default night), --fps=8, --seconds=20, --side (static camera 9 m beside the player's car
## at GO, so the field passes it; default is the chase camera).
## Output: evidence/screens/gameplay_reel/<track>_<side|chase>_<tod>/frame_NNNN.jpg + reel_meta.json, and one real PNG shot.

const RACE_SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACKS: Dictionary = {
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"city": "res://world/city_01/city_01.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"yildirim": "res://world/istanbul_yildirim/istanbul_yildirim.tscn",
	"dolapdere": "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
}
const OPPONENTS: int = 5
const GUARD_S: float = 150.0
const JPG_QUALITY: float = 0.85
const OUT_REL: String = "../evidence/screens/gameplay_reel/"

var _track_key: String = "bogaz"
var _fps: float = 8.0
var _seconds: float = 20.0
var _side: bool = false
var _tod: String = "night"
var _out_w: int = 960
var _out_h: int = 540
var _skill: float = 0.97
var _skip: float = 0.0
var _exact: bool = false
var _traffic: bool = true
var _tag: String = ""
var _car: String = ""
var _phone: bool = false
var _mix: bool = false
var _png: bool = false
var _nitro_at: float = -1.0  ## --nitro=<s>: from this second after GO the player burns nitro whenever charged (RaceScene.force_player_nitro)
var _two_spots: bool = false  ## --twospots: the old two-spot player headlight rig (A/B against the merged single spot)


func run() -> void:
	_parse_args()
	if not TRACKS.has(_track_key):
		cap.fail("gameplay_reel: unknown --track=" + _track_key)
		return
	Headlights.diag_two_spots = _two_spots
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = OPPONENTS
	cfg.track_scene = TRACKS[_track_key]
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	if _car != "":
		cfg.car_scene = "res://vehicles/%s/%s.tscn" % [_car, _car]
		cfg.car_spec_path = "res://vehicles/specs/%s.tres" % _car
	cfg.traffic_enabled = _traffic
	cfg.rival_mix = _mix
	cfg.autopilot_skill = clampf(_skill, 0.8, 1.0)
	cfg.time_of_day = _tod
	MSTheme.set_phone(_phone)
	var scene: RaceScene = (load(RACE_SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	var out_dir: String = ProjectSettings.globalize_path("res://").path_join(OUT_REL + "%s_%s_%s%s" % [_track_key, "side" if _side else "chase", _tod, "_2spot" if _two_spots else ""]).simplify_path() + _tag
	DirAccess.make_dir_recursive_absolute(out_dir)
	var meta: Array = []
	var cam: Camera3D = null
	var go_ms: float = -1.0
	var next_ms: float = _skip * 1000.0
	var n_frames: int = 0  # --exact: rendered frames since GO
	var started: int = Time.get_ticks_msec()
	while true:
		await cap.wait_frames(1)
		if scene.player == null:
			continue
		if OS.get_cmdline_user_args().has("--touch") and scene.find_children("*", "TouchControls", true, false).is_empty():
			# the autopilot race has no touch layer: add an unbound one so UI review frames show the pads over the car
			var touch: TouchControls = (load("res://vehicles/touch/touch_controls.tscn") as PackedScene).instantiate() as TouchControls
			touch.force_visible = true
			scene.hud.add_child(touch)
		if OS.get_cmdline_user_args().has("--nolens") and scene.get_node_or_null("RainOnLens") != null:
			scene.get_node("RainOnLens").queue_free()
		for ua: String in OS.get_cmdline_user_args():
			if ua.begins_with("--lenstime=") and scene.get_node_or_null("RainOnLens") != null:  # pins the drop clock: T0 + frames since GO / fps
				scene.get_node("RainOnLens").set_debug_time(ua.trim_prefix("--lenstime=").to_float() + float(n_frames) / _fps)
		if go_ms < 0.0 and scene.race.state == RaceManager.State.RACING:
			go_ms = float(Time.get_ticks_msec())
			if _side:
				cam = Camera3D.new()
				cam.fov = 55.0
				tree.root.add_child(cam)
				var p: Vector3 = scene.player.global_position
				var side_dir: Vector3 = scene.player.global_transform.basis.x.normalized()
				cam.global_position = p + side_dir * 9.0 + Vector3.UP * 1.6
				cam.look_at(p + Vector3.UP * 0.8, Vector3.UP)
				cam.make_current()
		if go_ms >= 0.0:
			var now: float = float(Time.get_ticks_msec()) - go_ms
			if _exact:
				now = 1000.0 * float(n_frames) / _fps
				n_frames += 1
			if _nitro_at >= 0.0 and now >= _nitro_at * 1000.0:
				scene.force_player_nitro(true)
				_nitro_at = -1.0
			if now >= next_ms:
				await RenderingServer.frame_post_draw
				var img: Image = tree.root.get_texture().get_image()
				if img.get_width() != _out_w or img.get_height() != _out_h:
					img.resize(_out_w, _out_h, Image.INTERPOLATE_BILINEAR)
				if _png:
					img.save_png("%s/frame_%04d.png" % [out_dir, meta.size()])
				else:
					img.save_jpg("%s/frame_%04d.jpg" % [out_dir, meta.size()], JPG_QUALITY)
				meta.append([snappedf(now / 1000.0, 0.01), snappedf(scene.player.speed_kmh, 0.1), scene.race.get_position(scene.player), snappedf(scene.track.get_progress(scene.player.global_position), 0.1), int(scene.player.nitro_active), snappedf(_car_width_share(scene, cam), 0.001)])
				next_ms += 1000.0 / _fps
			if now >= (_skip + _seconds) * 1000.0:  # --seconds is the recorded length, after --skip
				break
		if go_ms < 0.0 and float(Time.get_ticks_msec() - started) > GUARD_S * 1000.0:  # the guard only covers the wait for GO, not a long recording
			cap.fail("gameplay_reel: guard timeout, race never reached RACING")
			return
	await cap.shot("reel_end_%s_%s%s" % [_track_key, "side" if _side else "chase", "_2spot" if _two_spots else ""])
	var data: Dictionary = {"machine": "Windows 11 dev PC, NVIDIA RTX 5060 Ti 8 GB, Godot 4.7.2. Not a phone.",
		"track": _track_key, "side_camera": _side, "fps": _fps, "frame_size": [_out_w, _out_h], "skill": _skill, "car": _car if _car != "" else "noctra_sable", "skip_s": _skip, "exact": _exact,
		"time_of_day": _tod, "frames": meta.size(), "fields": ["t_s", "player_speed_kmh", "player_place", "track_s_m", "player_nitro", "car_width_share"], "rows": meta}
	var f: FileAccess = FileAccess.open(out_dir + "/reel_meta.json", FileAccess.WRITE)
	if f == null:
		cap.fail("gameplay_reel: cannot write %s/reel_meta.json (error %d)" % [out_dir, FileAccess.get_open_error()])
		return
	f.store_string(JSON.stringify(data))
	f.close()
	print("gameplay_reel: %d frames to %s" % [meta.size(), out_dir])


## Share of the frame width the player's car spans (the projected vertices of its LOD0 meshes, wing and wheels included),
## from the camera that renders the frame. Projected by hand with the window aspect: Camera3D.unproject_position uses the
## stretch base size, which is off on a window wider than 16:9.
func _car_width_share(scene: RaceScene, side_cam: Camera3D) -> float:
	var c: Camera3D = side_cam if side_cam != null else scene.camera
	if c == null or not is_instance_valid(scene.player):
		return 0.0
	var win: Vector2i = DisplayServer.window_get_size()
	var tan_h: float = tan(deg_to_rad(c.fov) * 0.5) * float(win.x) / float(win.y)  ## KEEP_HEIGHT: fov is vertical
	var inv: Transform3D = c.global_transform.affine_inverse()
	var lo: float = INF
	var hi: float = -INF
	var stack: Array[Node] = [scene.player]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi == null or mi.mesh == null or not _under_lod0(mi, scene.player):
			continue
		var to_cam: Transform3D = inv * mi.global_transform
		for v: Vector3 in _mesh_points(mi.mesh):
			var p: Vector3 = to_cam * v
			if p.z > -0.05:
				continue
			var x: float = p.x / (-p.z) / tan_h
			lo = minf(lo, x)
			hi = maxf(hi, x)
	return (hi - lo) * 0.5 if hi > lo else 0.0


var _mesh_pts: Dictionary = {}


func _mesh_points(m: Mesh) -> PackedVector3Array:
	if _mesh_pts.has(m):
		return _mesh_pts[m]
	var pts: PackedVector3Array = PackedVector3Array()
	for s: int in m.get_surface_count():
		pts.append_array(m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
	_mesh_pts[m] = pts
	return pts


func _under_lod0(n: Node, root: Node) -> bool:
	var p: Node = n
	while p != null and p != root:
		if String(p.name) == "LOD0":
			return true
		p = p.get_parent()
	return false


func _parse_args() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--track="):
			_track_key = a.trim_prefix("--track=")
		elif a.begins_with("--fps="):
			_fps = a.trim_prefix("--fps=").to_float()
		elif a.begins_with("--seconds="):
			_seconds = a.trim_prefix("--seconds=").to_float()
		elif a.begins_with("--size="):
			_out_w = a.trim_prefix("--size=").get_slice("x", 0).to_int()
			_out_h = a.trim_prefix("--size=").get_slice("x", 1).to_int()
		elif a.begins_with("--skill="):
			_skill = a.trim_prefix("--skill=").to_float()
		elif a.begins_with("--skip="):
			_skip = a.trim_prefix("--skip=").to_float()
		elif a.begins_with("--tag="):
			_tag = "_" + a.trim_prefix("--tag=")  # appended to the output folder name
		elif a.begins_with("--car="):
			_car = a.trim_prefix("--car=")
		elif a == "--notraffic":
			_traffic = false
		elif a == "--phone":
			_phone = true
		elif a == "--mix":
			_mix = true
		elif a == "--png":
			_png = true
		elif a == "--exact":
			_exact = true
		elif a.begins_with("--nitro="):
			_nitro_at = a.trim_prefix("--nitro=").to_float()
		elif a == "--twospots":
			_two_spots = true
		elif a.begins_with("--tod="):
			_tod = a.trim_prefix("--tod=")
		elif a == "--side":
			_side = true

