extends "res://devtools/capture_scenario.gd"
## Ship-city before/after frames: the real race scene (so lighting, sky, time of day and every track builder run as in the
## game), HUD hidden, a free camera on the track centre line at an arc length s. No race is run, the cars stay on the grid.
## --shots=name:track:tod:s:lat:h:yaw:pitch:fov[,name2:...]  track city|maslak|bogaz|galata, tod day|sunset|night,
##   s = arc length m, lat = metres right of the centre line, h = camera height above the road, yaw = degrees from the
##   direction of travel (positive turns left), pitch = degrees (positive looks up), fov = degrees.
## Each shot prints COUNTS name draws=N prims=N (visible, this frame). Output evidence/screens/ship_city/<name>.png.

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACKS: Dictionary = {
	"city": ["res://world/city_01/city_01.tscn", "res://assets/world/city_01/city_01_centerline.json"],
	"maslak": ["res://world/istanbul_maslak/istanbul_maslak.tscn", "res://assets/world/istanbul_maslak/istanbul_maslak_centerline.json"],
	"bogaz": ["res://world/istanbul_bogaz/istanbul_bogaz.tscn", "res://assets/world/istanbul_bogaz/istanbul_bogaz_centerline.json"],
	"galata": ["res://world/istanbul_galata/istanbul_galata.tscn", "res://assets/world/istanbul_galata/istanbul_galata_centerline.json"],
}
const SETTLE_FRAMES: int = 240  ## the first frames after a load are black (fade-in)

var _scene: RaceScene
var _loaded: String = ""
var _samples: Array = []


func run() -> void:
	var arg: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			arg = a.trim_prefix("--shots=")
	if arg == "":
		cap.fail("ship_city: --shots= missing")
		return
	tree.auto_accept_quit = false
	for spec: String in arg.split(","):
		var p: PackedStringArray = spec.split(":")
		if p.size() < 9:
			cap.fail("ship_city: bad shot " + spec)
			continue
		await _shot(p)
	if _scene != null and is_instance_valid(_scene):
		_scene.queue_free()


func _load(track: String, tod: String) -> bool:
	var key: String = track + "/" + tod
	if key == _loaded:
		return true
	if _scene != null and is_instance_valid(_scene):
		_scene.queue_free()
		await cap.wait_frames(5)
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 0
	cfg.track_scene = String((TRACKS[track] as Array)[0])
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = tod
	_scene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	_scene.config = cfg
	tree.root.add_child(_scene)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(String((TRACKS[track] as Array)[1])))
	_samples = (data as Dictionary)["samples"]
	_loaded = key
	await cap.wait_frames(SETTLE_FRAMES)
	_scene.hud.visible = false
	return true


func _sample(s: float) -> Dictionary:
	var best: Dictionary = _samples[0]
	var bd: float = 1e12
	for d: Variant in _samples:
		var e: float = absf(float((d as Dictionary)["offset_m"]) - s)
		if e < bd:
			bd = e
			best = d
	return best


func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _shot(p: PackedStringArray) -> void:
	var name: String = p[0]
	await _load(p[1], p[2])
	var d: Dictionary = _sample(float(p[3]))
	var pos: Vector3 = _v3(d["pos"]) + _v3(d["right"]) * float(p[4]) + Vector3(0.0, float(p[5]), 0.0)
	var fwd: Vector3 = _v3(d["tangent"])
	fwd.y = 0.0
	fwd = fwd.normalized().rotated(Vector3.UP, deg_to_rad(float(p[6])))
	var cam := Camera3D.new()
	cam.fov = float(p[8])
	cam.far = 3000.0
	_scene.add_child(cam)
	cam.global_position = pos
	cam.look_at(pos + fwd, Vector3.UP)
	cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(float(p[7])))
	cam.current = true
	await cap.wait_frames(40)
	cam.current = true
	_scene.hud.visible = false
	await cap.wait_frames(3)
	var vp_rid: RID = tree.root.get_viewport_rid()
	print("ship_city: COUNTS %s draws=%d prims=%d" % [name,
		RenderingServer.viewport_get_render_info(vp_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		RenderingServer.viewport_get_render_info(vp_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
	var suffix: String = "" if Settings.get_preset_id() == "high" else "_" + Settings.get_preset_id()
	await cap.shot(name + suffix)
	cam.queue_free()
