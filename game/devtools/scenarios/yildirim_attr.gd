extends "res://devtools/capture_scenario.gd"
## GPU primitive attribution for the Yildirim Loop (needs a window, not headless): the tod_tracks chase frame (5 rivals,
## --at seconds after GO, default 10), then the tree is paused and every group of the track and every car is hidden in
## turn; the drop in the viewport's primitive count (all passes, shadows included) is that group's share. No shots.
## Options: --tod=day|sunset|night, --at=<s>.

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACK: String = "res://world/istanbul_yildirim/istanbul_yildirim.tscn"


func run() -> void:
	var tod: String = "day"
	var at_s: float = 10.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tod="):
			tod = a.trim_prefix("--tod=")
		elif a.begins_with("--at="):
			at_s = float(a.trim_prefix("--at="))
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.rival_mix = true
	cfg.track_scene = TRACK
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = tod
	var street: bool = "--street" in OS.get_cmdline_user_args()
	if street:  # the yildirim_gate street shot: 3 rivals, ambient traffic, free camera 8 m ahead of the player on the grid
		cfg.opponent_count = 3
		cfg.traffic_enabled = true
	var race: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	await cap.wait_frames(20)
	if street:
		await cap.wait_frames(130)
		await cap.wait_seconds(6.0)
		var car: Node3D = race.player
		var fwd: Vector3 = -car.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var right: Vector3 = fwd.cross(Vector3.UP)
		var at: Vector3 = car.global_position
		race.hud.visible = false
		var cam := Camera3D.new()
		cam.fov = 60.0
		race.add_child(cam)
		var eye: Vector3 = at + fwd * 8.0 + right * 1.0 + Vector3.UP * 0.9
		cam.global_transform = Transform3D(Basis.looking_at(fwd * 52.0 + right * 8.0 + Vector3.UP * 4.1, Vector3.UP), eye)
		cam.make_current()
		for i: int in 90:
			await cap.wait_frames(1)
			print("FRAME %d prims=%d draws=%d" % [i, _prims(), _draws()])
		at_s = 0.0
	var go: Array[int] = [0]
	race.race.race_started.connect(func() -> void: go[0] = Time.get_ticks_msec())
	var waited: float = 0.0
	while go[0] == 0 and waited < 30.0:
		await cap.wait_seconds(0.1)
		waited += 0.1
	await cap.wait_seconds(at_s)
	tree.paused = true
	await cap.wait_frames(10)
	var base: int = _prims()
	print("ATTR %s %s total=%d draws=%d" % [tod, Settings.get_preset_id(), base, _draws()])
	var groups: Array = []
	var geo: Node = race.track.find_child("Geometry", true, false)
	for c: Node in geo.get_children():
		groups.append(["geo/" + String(c.name), [c]])
		if String(c.name) in ["FirstRow", "Props", "Road"]:
			var sub: Dictionary = {}
			for n: Node in c.find_children("*", "GeometryInstance3D", true, false):
				var k: String = String(n.name)
				if String(c.name) == "Props":
					k = _prop_key(k)
				elif String(c.name) == "Road":
					k = k.get_slice("_", 0)
				if not sub.has(k):
					sub[k] = []
				(sub[k] as Array).append(n)
			for k: String in sub.keys():
				if (sub[k] as Array).size() > 0:
					groups.append(["  %s/%s" % [c.name, k], sub[k]])
	for c: Node in race.track.get_children():
		if c != geo and c is Node3D:
			groups.append(["track/" + String(c.name), [c]])
	for car: Node in race.cars:
		groups.append(["car/%s dist=%.0f" % [car.name, car.global_position.distance_to(tree.root.get_camera_3d().global_position)], [car]])
	for c: Node in race.get_children():
		if c != race.track and not (c is RigidBody3D and race.cars.has(c)) and c is Node3D:
			groups.append(["race/" + String(c.name), [c]])
			for cc: Node in c.get_children():
				if cc is Node3D and cc != race.track and not (cc is RigidBody3D and race.cars.has(cc)):
					groups.append(["  race/%s/%s" % [c.name, cc.name], [cc]])
	for g: Array in groups:
		var nodes: Array = g[1]
		var was: Array = []
		for n: Node in nodes:
			was.append((n as Node3D).visible)
			(n as Node3D).visible = false
		await cap.wait_frames(4)
		var d: int = base - _prims()
		for i: int in nodes.size():
			(nodes[i] as Node3D).visible = was[i]
		await cap.wait_frames(2)
		if absi(d) >= 500 or String(g[0]).begins_with("car/"):
			print("ATTR  %8d  %s (%d nodes)" % [d, g[0], nodes.size()])
	var sun: DirectionalLight3D = race.track.find_child("Sun", true, false) as DirectionalLight3D
	if sun != null and sun.shadow_enabled:
		sun.shadow_enabled = false
		await cap.wait_frames(4)
		print("ATTR  %8d  sun shadow pass" % (base - _prims()))
		sun.shadow_enabled = true
	tree.paused = false
	race.queue_free()
	await cap.wait_frames(5)


func _prop_key(k: String) -> String:
	var re := RegEx.create_from_string("_[0-9]+_")
	var m: RegExMatch = re.search(k)
	var file: String = k.substr(0, m.get_start()) if m != null else k
	if file.begins_with("prop_sign"):
		return "sign" + ("_far" if k.contains("_far_") else "_near") + ("_back" if k.ends_with("_back") else "")
	return file + ("_far" if k.contains("_far_") else "")


func _prims() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)  # what PerfProbe reports


func _draws() -> int:
	return RenderingServer.viewport_get_render_info(tree.root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
