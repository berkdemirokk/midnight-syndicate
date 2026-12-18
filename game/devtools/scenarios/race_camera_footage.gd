extends "res://devtools/capture_scenario.gd"
## Continuous gameplay footage of the player's camera in a real Ortakoy (Istanbul Bogaz) race, autopilot player, 3 rivals.
## Writes JPG frames at 30 fps (the engine is capped to 30) from one second before GO to FOOTAGE_S after it, into
## evidence/screens/race_camera_footage/<view>/f_0000.jpg, plus frames.csv (race time, speed, camera pose per frame).
## --car=<catalog id> races another car than the Kagero, --footage=<s> after GO (default 19), --every=<n> keeps every nth frame.
## --cycle_at=<s after GO> presses the camera button five times there (a full cycle back to the same view): the view-name label shows on the frames after it.
## --mixed-grid uses the career rival pool instead of an identical grid.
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


func _log_recovery(rival: ArcadeCar, _contact: Vector3, scene: RaceScene) -> void:
	var start := scene.race.race_time
	for seconds: float in [0.0, 1.0, 2.0]:
		while is_instance_valid(scene) and scene.race.race_time < start + seconds:
			await tree.physics_frame
		if not is_instance_valid(rival) or not is_instance_valid(scene):
			return
		var road := scene.track.get_tangent_at(scene.track.get_progress(rival.global_position))
		var forward := -rival.global_basis.z
		print("[RECOVERY] t=%.2f elapsed=%.1f rival=%.1f player=%.1f heading=%.1f" % [start, seconds, rival.speed_kmh, scene.player.speed_kmh, rad_to_deg(forward.angle_to(road))])


func run() -> void:
	var view: String = ChaseCamera.DEFAULT_VIEW
	var car_scene: String = CAR_SCENE
	var car_spec: String = CAR_SPEC
	var footage_s: float = FOOTAGE_S
	var every: int = 1
	var cycle_at: float = -1.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--camview="):
			view = a.trim_prefix("--camview=")
		elif a.begins_with("--car="):
			car_scene = CarCatalog.scene_path(a.trim_prefix("--car="))
			car_spec = CarCatalog.spec_path(a.trim_prefix("--car="))
		elif a.begins_with("--footage="):
			footage_s = float(a.trim_prefix("--footage="))
		elif a.begins_with("--cycle_at="):
			cycle_at = float(a.trim_prefix("--cycle_at="))
		elif a.begins_with("--every="):
			every = maxi(int(a.trim_prefix("--every=")), 1)
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = not OS.get_cmdline_user_args().has("--player-assist")
	if not cfg.autopilot:
		Settings.steering_mode = "assist"
		Settings.auto_accelerate = true
	cfg.rival_mix = "--mixed-grid" in OS.get_cmdline_user_args()
	cfg.laps = 2
	cfg.opponent_count = 3
	cfg.track_scene = "res://world/istanbul_galata/istanbul_galata.tscn" if OS.get_cmdline_user_args().has("--galata") else CITY_SCENE
	cfg.car_scene = car_scene
	cfg.car_spec_path = car_spec
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	tree.auto_accept_quit = false
	await cap.wait_frames(SETTLE_FRAMES)
	if not cfg.autopilot and scene.player != null:
		var driver := scene.player.get_node_or_null("PlayerDriver") as PlayerDriver
		if driver != null:
			driver.touch_device = true
	if scene.dev_track_used or scene.dev_car_used:
		cap.fail("dev track or car in the footage run")
		return
	var kd := scene.find_child("Knockdown", true, false) as Knockdown
	if kd != null:
		kd.knocked_down.connect(_log_recovery.bind(scene))
	scene.race.race_started.connect(func() -> void: _go = true)
	scene.race.countdown_tick.connect(func(left: int) -> void: _one = _one or left == 1)
	while scene.get_node_or_null("RaceWarmup") != null:
		await cap.wait_frames(1)
	var dir: String = cap._output_dir().path_join(view)
	DirAccess.make_dir_recursive_absolute(dir)
	var csv: FileAccess = FileAccess.open(dir.path_join("frames.csv"), FileAccess.WRITE)
	csv.store_line("frame,race_time,kmh,fov,cam_x,cam_y,cam_z,view,steer_in,front_steer_rad,wheel_turn_rad,car_w_share,horizon,gx0,gy0,gx1,gy1,over_display")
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
		if cycle_at >= 0.0 and go_frame >= 0 and n - go_frame == int(cycle_at * FPS):
			for _t: int in 5:
				scene.camera.toggle_mode()
		if n % every == 0:
			tree.root.get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % n), 0.92)
		var p: Vector3 = scene.camera.global_position
		var cabin: Cockpit = Cockpit.of(scene.player)
		csv.store_line("%d,%.3f,%.1f,%.2f,%.2f,%.2f,%.2f,%s,%.3f,%.4f,%.3f,%.4f,%.4f,%s" % [n, scene.race.race_time, scene.player.speed_kmh, scene.camera.fov, p.x, p.y, p.z, scene.camera.view,
			scene.player.input.steer, scene.player.steer_angle_rad, cabin._turn if cabin != null else 0.0, _width_share(scene), _horizon(scene), _gauge_cols(scene, cabin)])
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


## Share of the picture width the player's body shell covers on screen (its 8 AABB corners projected); 0 when it is behind the lens.
func _width_share(scene: RaceScene) -> float:
	var lod0: Node = scene.player.find_child("LOD0", true, false)
	var body: MeshInstance3D = lod0.find_child("body", true, false) as MeshInstance3D if lod0 != null else null
	if body == null or body.mesh == null:
		return 0.0
	var box: AABB = body.mesh.get_aabb()
	var lo: float = INF
	var hi: float = -INF
	for i: int in 8:
		var w: Vector3 = body.global_transform * box.get_endpoint(i)
		if scene.camera.is_position_behind(w):
			return 0.0
		var x: float = scene.camera.unproject_position(w).x
		lo = minf(lo, x)
		hi = maxf(hi, x)
	return (hi - lo) / tree.root.get_visible_rect().size.x


## Where the horizon lies in the picture, as a share of the height from the top (a far point straight ahead on the flat).
func _horizon(scene: RaceScene) -> float:
	var fwd: Vector3 = -scene.camera.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		return 0.0
	var far_pt: Vector3 = scene.camera.global_position + fwd.normalized() * 20000.0
	if scene.camera.is_position_behind(far_pt):
		return 0.0
	return scene.camera.unproject_position(far_pt).y / tree.root.get_visible_rect().size.y


## Driver view: the live display's screen box (its bezel corners projected, as shares of the picture) and how many wheel vertices
## stand over it ("gx0,gy0,gx1,gy1,over_display"; zeros when there is no display).
func _gauge_cols(scene: RaceScene, cabin: Cockpit) -> String:
	if cabin == null or cabin._gauge == null or not cabin._gauge.visible:
		return "0,0,0,0,0"
	var box := Rect2()
	var first: bool = true
	var half: Vector2 = (Cockpit.GAUGE_SIZE + Vector2.ONE * 2.0 * Cockpit.GAUGE_BEZEL_M) * 0.5
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector2 = scene.camera.unproject_position(cabin._gauge.global_transform * Vector3(c.x * half.x, c.y * half.y, 0.0))
		box = Rect2(p, Vector2.ZERO) if first else box.expand(p)
		first = false
	var near_limit: float = scene.camera.global_position.distance_to(cabin._gauge.global_position) - 0.005  ## only what stands nearer the eye than the display can cover it
	var over: int = 0  ## wheel vertices that stand nearer the eye than the display and inside its box on screen
	if cabin._pivot != null:
		for mi: Node in cabin._pivot.get_children():
			var m := mi as MeshInstance3D
			if m == null or m.mesh == null:
				continue
			for si: int in m.mesh.get_surface_count():
				var arrays: Array = m.mesh.surface_get_arrays(si)
				var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var used: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]  # the cut keeps every vertex of the cabin mesh: only these are the wheel's
				for i: int in range(0, used.size(), 3):
					if used[i] == used[i + 1] and used[i + 1] == used[i + 2]:  # placeholder triangle of an empty surface
						continue
					var w: Vector3 = m.global_transform * pts[used[i]]
					if scene.camera.is_position_behind(w) or scene.camera.global_position.distance_to(w) > near_limit:
						continue
					var p: Vector2 = scene.camera.unproject_position(w)
					if box.has_point(p):
						over += 1
	var vp: Vector2 = tree.root.get_visible_rect().size
	return "%.4f,%.4f,%.4f,%.4f,%d" % [box.position.x / vp.x, box.position.y / vp.y, box.end.x / vp.x, box.end.y / vp.y, over]
