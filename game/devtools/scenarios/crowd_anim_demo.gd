extends "res://devtools/capture_scenario.gd"
## Animated near crowd prototype (world/crowd_anim/crowd_walkers.gd) on the Taksim street: the real race scene
## (autopilot, no rivals, no HUD), CrowdWalkers added under the track, a free camera at eye level on the road edge
## looking down the pavement. Per view two frames 0.5 s apart (walkers move), and COUNTS lines with the walkers shown
## and hidden, so the budget delta is in the log. Shots crowd_<tod>_<view>_<a|b>[_low].
## Options: --tod=day|sunset|night (default day).

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACK: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"
const TRACKS: Dictionary = {"taksim": TRACK, "galata": "res://world/istanbul_galata/istanbul_galata.tscn", "bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn"}  ## --track=taksim|bogaz|galata
const VIEWS: Dictionary = {"street": [160.0, 1.0], "corner": [420.0, -1.0]}  ## name -> [s, side of the pavement]


func run() -> void:
	var tod: String = "day"
	var track_key: String = "taksim"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tod="):
			tod = a.trim_prefix("--tod=")
		if a.begins_with("--track="):
			track_key = a.trim_prefix("--track=")
	tree.auto_accept_quit = false
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 0
	cfg.track_scene = TRACKS.get(track_key, TRACK)
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = tod
	var race: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	await cap.wait_seconds(4.0)
	var warm_s: float = 0.0  # the pre-race warm-up flies the route behind a black card: wait until it has gone
	while race.get_node_or_null("RaceWarmup") != null and warm_s < RaceWarmup.guard_s + 4.0:
		await cap.wait_seconds(0.1)
		warm_s += 0.1
	await cap.wait_seconds(0.4)
	if race.track == null:
		cap.fail("no track")
		return
	race.hud.visible = false
	var walkers := race.track.get_node_or_null("CrowdWalkers") as CrowdWalkers
	if walkers == null:
		walkers = CrowdWalkers.new()
		walkers.name = "CrowdWalkers"
		race.track.add_child(walkers)
	var suffix: String = "" if Settings.get_preset_id() == "high" else "_" + Settings.get_preset_id()
	if track_key != "taksim":
		suffix = "_" + track_key + suffix
	if GraphicsPreset.is_phone_profile():
		suffix += "_phone"
	var vp: RID = tree.root.get_viewport_rid()
	for view: String in VIEWS:
		var s: float = VIEWS[view][0]
		var side: float = VIEWS[view][1]
		var tr: Track = race.track
		var t: Vector3 = tr.get_tangent_at(s)
		t = Vector3(t.x, 0.0, t.z).normalized()
		var r: Vector3 = t.cross(Vector3.UP).normalized() * side
		var c: Vector3 = tr.get_point_at(s)
		var cam := Camera3D.new()
		cam.fov = 58.0
		race.add_child(cam)
		var eye: Vector3 = c + r * (tr.width * 0.5 - 1.5) + Vector3.UP * 1.6
		cam.global_transform = Transform3D(Basis.looking_at(c + t * 28.0 + r * (tr.width * 0.5 + 3.0) + Vector3.UP * 1.0 - eye, Vector3.UP), eye)
		cam.make_current()
		walkers.set("_cam_s", -1.0)  # reseed the pool around the new camera
		await cap.wait_frames(30)
		for car: Vector2 in walkers.cars:  # parked cars near the view (the walkers keep clear of them)
			var d: float = fposmod(car.x - s + tr.length * 0.5, tr.length) - tr.length * 0.5
			if d > -10.0 and d < 60.0:
				var p: Vector3 = tr.get_point_at(car.x)
				print("crowd_anim_demo: PARKED %s s=%.1f side=%+.0f near (%.1f, %.1f, %.1f)" % [view, car.x, car.y, p.x, p.y, p.z])
		for show: bool in [false, true]:
			walkers.visible = show
			await cap.wait_frames(4)
			print("crowd_anim_demo: COUNTS %s/%s%s walkers=%s draws=%d prims=%d %s" % [view, tod, suffix, show,
				RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
				walkers.cost()])
		await cap.shot("crowd_%s_%s_a%s" % [tod, view, suffix])
		await cap.wait_seconds(0.5)
		await cap.shot("crowd_%s_%s_b%s" % [tod, view, suffix])
		cam.queue_free()
		await cap.wait_frames(2)
	if track_key == "galata" and tod == "day":
		var sky_cam := Camera3D.new()
		race.add_child(sky_cam)
		sky_cam.fov = 42.0
		sky_cam.global_position = Vector3(-125, 7, 25)
		sky_cam.look_at(Vector3(-125, 28, -19))
		sky_cam.make_current()
		for step in range(3):
			await cap.wait_frames(20)
			await cap.shot("galata_flock_%d" % step)
	race.queue_free()
	await cap.wait_frames(5)
