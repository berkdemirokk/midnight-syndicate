extends "res://devtools/capture_scenario.gd"
## Round 2 race moments in phone shape: a knockdown (call-out band, spinning rival, sparks) and the slipstream sign.
## Args: --event=<id> (default ortakoy_night), --size=WxH (default 2556x1179).

const SCENE: String = "res://race/race_scene.tscn"
const WAIT_MAX_S: float = 120.0


func run() -> void:
	var event_id: String = "ortakoy_night"
	var size := Vector2i(2556, 1179)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--event="):
			event_id = a.trim_prefix("--event=")
		elif a.begins_with("--size="):
			var p: PackedStringArray = a.trim_prefix("--size=").split("x")
			size = Vector2i(int(p[0]), int(p[1]))
	var cfg: RaceConfig = EventCatalog.config_for(event_id)
	cfg.autopilot = true
	cfg.use_garage_paint = false
	cfg.tutorial = true
	MSTheme.set_phone(true)
	cap.set_size(size.x, size.y)
	await cap.wait_frames(3)
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	var t0: int = Time.get_ticks_msec()
	while (scene.race == null or scene.race.state != RaceManager.State.RACING or scene.race.race_time < 4.0) and Time.get_ticks_msec() - t0 < int(WAIT_MAX_S * 1000.0):
		await cap.wait_frames(1)
	var kd: Knockdown = scene.find_child("Knockdown", true, false) as Knockdown
	var sl: Slipstream = scene.find_child("Slipstream", true, false) as Slipstream
	var track: Track = scene.track
	# Slipstream: the nearest rival 12 m ahead on the same line, the player at 160 km/h.
	var rival: ArcadeCar = kd.rivals[0]
	var s: float = track.get_progress(scene.player.global_position)
	var tan: Vector3 = track.get_tangent_at(s)
	for k: int in 50:
		var s_now: float = track.get_progress(scene.player.global_position, s)
		var f: Vector3 = -scene.player.global_transform.basis.z
		rival.global_position = scene.player.global_position + f * 12.0
		rival.global_transform = Transform3D(scene.player.global_transform.basis, rival.global_position)
		rival.linear_velocity = f * 44.0
		scene.player.linear_velocity = f * 44.5
		await cap.wait_frames(1)
	print("race_moments: slip active %s fill %.2f" % [sl.active, sl.fill])
	await _shot(scene, "moments_slipstream")
	# Knockdown: the rival 4.5 m ahead and slower, a hard hit.
	kd._since_s = Knockdown.COOLDOWN_S
	var f2: Vector3 = -scene.player.global_transform.basis.z
	rival.global_transform = Transform3D(scene.player.global_transform.basis, scene.player.global_position + f2 * 4.5)
	rival.linear_velocity = f2 * 30.0
	scene.player.linear_velocity = f2 * 44.0
	print("race_moments: knock %s" % kd.check_hit(rival, 14.0, 44.0, 158.0))
	var t_hit: float = scene.race.race_time
	var shot_at: Array[float] = [0.3, 0.9, 1.7]
	var names: Array[String] = ["moments_knock_a", "moments_knock_b", "moments_knock_c"]
	var k2: int = 0
	while k2 < shot_at.size():
		await cap.wait_frames(1)
		var dt: float = scene.race.race_time - t_hit
		var yaw: float = rad_to_deg(Vector3.FORWARD.signed_angle_to(-rival.global_transform.basis.z, Vector3.UP))
		var pyaw: float = rad_to_deg(Vector3.FORWARD.signed_angle_to(-scene.player.global_transform.basis.z, Vector3.UP))
		if int(dt * 10.0) != int((dt - 0.017) * 10.0):
			print("race_moments: t=%.1f rival %.0f km/h turned %.0f deg ai=%s" % [dt, rival.speed_kmh, wrapf(yaw - pyaw, -180.0, 180.0), (rival.get_node("AIDriver") as AIDriver).enabled])
		if dt >= shot_at[k2]:
			await _shot(scene, names[k2])
			k2 += 1

func _shot(scene: RaceScene, shot_name: String) -> void:
	var prev: float = Engine.time_scale
	Engine.time_scale = 0.0
	await cap.wait_frames(3)
	print("race_moments: %s at %.0f km/h" % [shot_name, scene.player.speed_kmh])
	await cap.shot(shot_name)
	Engine.time_scale = prev
