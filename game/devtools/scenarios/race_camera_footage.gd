extends "res://devtools/capture_scenario.gd"
## Continuous gameplay footage of the player's camera in a real Ortakoy (Istanbul Bogaz) race, autopilot player, 3 rivals.
## Writes JPG frames at 30 fps (the engine is capped to 30) from one second before GO to FOOTAGE_S after it, into
## evidence/screens/race_camera_footage/<view>/f_0000.jpg, plus frames.csv (race time, speed, camera pose per frame).
## --car=<catalog id> races another car than the Kagero, --footage=<s> after GO (default 19), --every=<n> keeps every nth frame.
## Force the view with --camview=near (chase) or --camview=bumper (hood/bumper); use --size=1280x720.
## Encode: ffmpeg -framerate 30 -i f_%04d.jpg -c:v libx264 -crf 24 -pix_fmt yuv420p out.mp4

const SCENE: String = "res://race/race_scene.tscn"
const CITY_SCENE: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const FPS: int = 30
const FOOTAGE_S: float = 19.0  ## after GO
const WAIT_MAX_S: float = 40.0
const SETTLE_FRAMES: int = 20

var _go: bool = false
var _one: bool = false


func run() -> void:
	var view: String = "near"
	var car_scene: String = CAR_SCENE
	var car_spec: String = CAR_SPEC
	var footage_s: float = FOOTAGE_S
	var every: int = 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--camview="):
			view = a.trim_prefix("--camview=")
		elif a.begins_with("--car="):
			car_scene = CarCatalog.scene_path(a.trim_prefix("--car="))
			car_spec = CarCatalog.spec_path(a.trim_prefix("--car="))
		elif a.begins_with("--footage="):
			footage_s = float(a.trim_prefix("--footage="))
		elif a.begins_with("--every="):
			every = maxi(int(a.trim_prefix("--every=")), 1)
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 3
	cfg.track_scene = CITY_SCENE
	cfg.car_scene = car_scene
	cfg.car_spec_path = car_spec
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	tree.auto_accept_quit = false
	await cap.wait_frames(SETTLE_FRAMES)
	if scene.dev_track_used or scene.dev_car_used:
		cap.fail("dev track or car in the footage run")
		return
	scene.race.race_started.connect(func() -> void: _go = true)
	scene.race.countdown_tick.connect(func(left: int) -> void: _one = _one or left == 1)
	while scene.get_node_or_null("RaceWarmup") != null:
		await cap.wait_frames(1)
	var dir: String = cap._output_dir().path_join(view)
	DirAccess.make_dir_recursive_absolute(dir)
	var csv: FileAccess = FileAccess.open(dir.path_join("frames.csv"), FileAccess.WRITE)
	csv.store_line("frame,race_time,kmh,fov,cam_x,cam_y,cam_z,view,steer_in,front_steer_rad,wheel_turn_rad")
	Engine.max_fps = FPS
	var n: int = 0
	var go_frame: int = -1
	var waited: float = 0.0
	# wait until LEAD_S before GO, then record
	while not _one:
		await cap.wait_frames(1)
		waited += 1.0 / FPS
		if waited > WAIT_MAX_S:
			cap.fail("countdown never reached the record point")
			return
	while true:
		await RenderingServer.frame_post_draw
		if _go and go_frame < 0:
			go_frame = n
		if n % every == 0:
			tree.root.get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % n), 0.92)
		var p: Vector3 = scene.camera.global_position
		var cabin: Cockpit = Cockpit.of(scene.player)
		csv.store_line("%d,%.3f,%.1f,%.2f,%.2f,%.2f,%.2f,%s,%.3f,%.4f,%.3f" % [n, scene.race.race_time, scene.player.speed_kmh, scene.camera.fov, p.x, p.y, p.z, scene.camera.view,
			scene.player.input.steer, scene.player.steer_angle_rad, cabin._turn if cabin != null else 0.0])
		n += 1
		if go_frame >= 0 and n - go_frame >= int(footage_s * FPS):
			break
		if n > int((WAIT_MAX_S + footage_s + 5.0) * FPS):
			cap.fail("footage never ended")
			break
	csv.close()
	Engine.max_fps = 0
	print("race_camera_footage: %d frames, GO at frame %d, view %s, dir %s" % [n, go_frame, view, dir])
	await cap.shot("last_frame_" + view)
