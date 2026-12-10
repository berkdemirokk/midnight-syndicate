extends "res://devtools/capture_scenario.gd"
## Bogaz landmarks and far shore: the real race scene, camera on the sea side of the road, per time of day.
## Shots bogaz_<view>_<tod>[_low]: mosque (hall from the road), shore (across the water at the Asian hills),
## bridge (the Bosphorus bridge from the shore road), quay (eye level along the railing and the yali).
## Options: --tods=day,sunset,night (default all), --views=a,b (default all). COUNTS lines print draws and prims.

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACK: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const VIEWS: PackedStringArray = ["mosque", "shore", "bridge", "quay"]


func run() -> void:
	var tods: PackedStringArray = _list("--tods=", PackedStringArray(["day", "sunset", "night"]))
	var views: PackedStringArray = _list("--views=", VIEWS)
	tree.auto_accept_quit = false
	RaceScene.warmup_enabled = false  # stills only: the pipeline warm-up walks the whole Bogaz route, hours on a CPU renderer (lavapipe)
	for tod: String in tods:
		await _one(tod, views)


func _list(prefix: String, fallback: PackedStringArray) -> PackedStringArray:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return PackedStringArray(a.trim_prefix(prefix).split(","))
	return fallback


func _one(tod: String, views: PackedStringArray) -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 0
	cfg.track_scene = TRACK
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = tod
	var race: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	await cap.wait_seconds(4.0)  # the intro fade and the first camera cut take a few seconds
	if race.track == null:
		cap.fail("%s: no track" % tod)
		race.queue_free()
		return
	race.hud.visible = false
	var suffix: String = "" if Settings.get_preset_id() == "high" else "_" + Settings.get_preset_id()
	for view: String in views:
		var v: Array = _view(race, view)
		print("bogaz_landmarks: view %s eye=%s target=%s" % [view, v[0], v[1]])
		var cam := Camera3D.new()
		cam.fov = float(v[2])
		cam.far = 6000.0
		race.add_child(cam)
		cam.global_transform = Transform3D(Basis.looking_at((v[1] as Vector3) - (v[0] as Vector3), Vector3.UP), v[0] as Vector3)
		cam.make_current()
		await cap.wait_frames(14)
		var vp: RID = tree.root.get_viewport_rid()
		print("bogaz_landmarks: COUNTS %s/%s%s draws=%d prims=%d" % [view, tod, suffix,
			RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
		await cap.shot("bogaz_%s_%s%s" % [view, tod, suffix])
		cam.queue_free()
		await cap.wait_frames(2)
	race.queue_free()
	await cap.wait_frames(5)


## [eye, target, fov] in world space. Track convention: right of the race direction = tangent x up, sea on the left.
func _view(race: RaceScene, view: String) -> Array:
	var tr: Track = race.track
	match view:
		"mosque":
			var s: float = 262.0
			var c: Vector3 = tr.get_point_at(s)
			var r: Vector3 = _right(tr, s)
			var lm: Landmarks = race.find_child("Landmarks", true, false) as Landmarks
			var hall: Vector3 = lm.hall_centre() if lm != null else tr.get_point_at(300.0) - r * 31.0 + Vector3.UP * 8.0
			return [c - r * 3.0 + Vector3.UP * 1.6, hall + Vector3.UP * 4.0, 55.0]
		"shore":
			var s2: float = 180.0
			var c2: Vector3 = tr.get_point_at(s2)
			var r2: Vector3 = _right(tr, s2)
			var f2: Vector3 = _fwd(tr, s2)
			return [c2 - r2 * 6.0 + Vector3.UP * 2.2, c2 - r2 * 600.0 + f2 * 150.0 + Vector3.UP * 70.0, 62.0]
		"bridge":
			var s3: float = 560.0
			var c3: Vector3 = tr.get_point_at(s3)
			var r3: Vector3 = _right(tr, s3)
			return [c3 - r3 * 6.0 + Vector3.UP * 2.0, FarScenery.CENTRE + Vector3.UP * 85.0, 62.0]
		_:
			var s4: float = 120.0
			var c4: Vector3 = tr.get_point_at(s4)
			var r4: Vector3 = _right(tr, s4)
			var f4: Vector3 = _fwd(tr, s4)
			return [c4 - r4 * 5.0 + Vector3.UP * 1.4, c4 + f4 * 70.0 + r4 * 6.0 + Vector3.UP * 4.0, 65.0]


func _fwd(tr: Track, s: float) -> Vector3:
	var t: Vector3 = tr.get_tangent_at(s)
	t.y = 0.0
	return t.normalized()


func _right(tr: Track, s: float) -> Vector3:
	return _fwd(tr, s).cross(Vector3.UP)
