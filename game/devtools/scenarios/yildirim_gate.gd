extends "res://devtools/capture_scenario.gd"
## Quality gate frames for the Yildirim Loop (Bayrampasa): the real race scene (autopilot, 3 rivals), no HUD, at day,
## sunset and night: grid (low chase view on the quay), street (eye level along the land side), and for every view in
## VIEWS a free camera on the racing line (metres along the line, yaw off the race direction, pitch up), then one
## gameplay frame 3 s after GO with the HUD. Shots: yildirim_<tod>_<view>[_low]. Option: --tod=day|sunset|night.

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACK: String = "res://world/istanbul_yildirim/istanbul_yildirim.tscn"
const SETTLE_FRAMES: int = 150
const EYE_M: float = 1.4
const LAYOUT: String = "res://assets/world/istanbul_yildirim/istanbul_yildirim_layout.json"
## s = metres along the racing line from the line's origin (the start/finish line is at finish_offset_m); yaw off the race direction, pitch up.
const VIEWS: Array[Dictionary] = [
	{"name": "balkan_run", "s": 120.0, "yaw": 0.0, "pitch": 5.0},
	{"name": "balkan_sweep", "s": 380.0, "yaw": 0.0, "pitch": 6.0},
	{"name": "sadullah_approach", "s": 640.0, "yaw": 0.0, "pitch": 7.0},
	{"name": "hairpin", "s": 770.0, "yaw": -35.0, "pitch": 6.0},
	{"name": "millet_climb", "s": 930.0, "yaw": 0.0, "pitch": 8.0},
	{"name": "millet_peak", "s": 1070.0, "yaw": 0.0, "pitch": 5.0},
	{"name": "millet_descent", "s": 1200.0, "yaw": 0.0, "pitch": 6.0},
	{"name": "basgil_corner", "s": 1340.0, "yaw": 0.0, "pitch": 6.0},
	{"name": "start_straight", "s": 1500.0, "yaw": 0.0, "pitch": 5.0},
]


func run() -> void:
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tod="):
			only = a.trim_prefix("--tod=")
	tree.auto_accept_quit = false
	for tod: String in (PackedStringArray(["day", "sunset", "night"]) if only == "" else PackedStringArray([only])):
		await _one(tod)


## "_low" for a run with --preset=low, so the Low frames sit beside the High ones.
func _suffix() -> String:
	return "_low" if "--preset=low" in OS.get_cmdline_user_args() else ""


func _one(tod: String) -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 3
	cfg.rival_mix = true
	cfg.traffic_enabled = true  # as the starter event runs it: one lane of ambient traffic on the 9.5 m street
	cfg.track_scene = TRACK
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = tod
	var race: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.wait_seconds(6.0)  # the route warm-up fly-through covers the first frames: a grid shot taken before it ends is black
	if race.dev_track_used or race.dev_car_used or race.track == null or race.player == null:
		cap.fail("%s: dev track or car used, or no track" % tod)
		race.queue_free()
		return
	var car: Node3D = race.player
	var fwd: Vector3 = -car.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP)
	var at: Vector3 = car.global_position
	race.hud.visible = false
	var shots: Array = [
		["grid", at - fwd * 5.2 - right * 0.6 + Vector3.UP * 0.75, at + fwd * 30.0 + Vector3.UP * 3.5, 62.0],
		["street", at + fwd * 8.0 + right * 1.0 + Vector3.UP * 0.9, at + fwd * 60.0 + right * 9.0 + Vector3.UP * 5.0, 60.0],
	]
	var lay: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	var sign_shots: Dictionary = {}
	for inst: Variant in lay["instances"]:
		var d: Dictionary = inst
		var asset: String = String(d["asset"])
		var basis := Basis(Vector3.UP, float(d["yaw"]))
		var at_p: Vector3 = Vector3(d["position"][0], d["position"][1], d["position"][2])
		# both faces of a blade sign (text must read the right way round from either side, nothing across it) and a fascia
		# board at 14 m, inside the range where its two text LODs cross-fade (the struck-through look of the first gate)
		if asset == "sign_blade_eczane_sefa" and not sign_shots.has("blade"):
			sign_shots["blade"] = true
			var c: Vector3 = at_p + basis * Vector3(0.0, 0.0, 0.7)
			shots.append(["sign_blade_front", c + basis.x * 5.0 - Vector3.UP * 0.6, c, 50.0])
			shots.append(["sign_blade_back", c - basis.x * 5.0 - Vector3.UP * 0.6, c, 50.0])
		elif asset == "sign_box_pide_salonu_ocak_8m" and not sign_shots.has("box"):
			sign_shots["box"] = true
			var c2: Vector3 = at_p + Vector3.UP * 0.5
			shots.append(["sign_box_14m", c2 + basis.z * 8.0 + basis.x * 11.5 - Vector3.UP * 2.0, c2, 50.0])
		if String(d["asset"]) == "sign_shato":
			var sp: Array = d["position"]
			var sign_c: Vector3 = Vector3(sp[0], sp[1] + 0.8, sp[2])
			var nrm: Vector3 = Vector3(sin(float(d["yaw"])), 0.0, cos(float(d["yaw"])))
			var s_sign: float = float(d["s_offset_m"]) * race.track.length / float(lay["lap_length"])  # layout arc length to racing-line length
			var to_road: Vector3 = race.track.get_point_at(s_sign) - sign_c
			to_road.y = 0.0
			if nrm.dot(to_road) < 0.0:
				nrm = -nrm  # the facade normal that points at the street, whichever side the block stands on
			shots.append(["shato_close", sign_c + nrm * 11.0 - Vector3.UP * 1.6, sign_c, 50.0])
			# what the race camera sees: behind a car on the racing line, 12, 25 and 45 m before the sign, chase height, chase field of view
			for back_m: float in [45.0, 25.0, 12.0]:
				var rp: Vector3 = race.track.get_point_at(s_sign - back_m)
				var rt: Vector3 = race.track.get_tangent_at(s_sign - back_m)
				rt.y = 0.0
				var eye_c: Vector3 = rp - rt.normalized() * 6.5 + Vector3.UP * 2.3
				shots.append(["shato_racecam_%d" % int(back_m), eye_c, rp + rt.normalized() * 25.0 + Vector3.UP * 1.6, 70.0])
	# the cesme shots go after the gameplay frame: the race runs on during free-camera shots, and two extra shots in
	# front of it moved the gameplay frame 10 s later in the race (a rival beside the player instead of ahead)
	var late: Array = []
	var dr: Node = race.track.get_node_or_null("Dressing")
	if dr != null and dr.get("cesme_at") != null and (dr.get("cesme_at") as Vector3) != Vector3.INF:
		# the stone fountain by the hero terrace, from across the pavement at standing height, and from the road
		var cz: Vector3 = dr.get("cesme_at")
		var cf: Vector3 = dr.get("cesme_face")
		var side: Vector3 = cf.cross(Vector3.UP).normalized()
		late.append(["cesme", cz + cf * 7.5 + side * 2.5 + Vector3.UP * 1.6, cz + Vector3.UP * 1.6, 55.0])
		late.append(["cesme_road", cz + cf * 9.0 - side * 12.0 + Vector3.UP * 1.4, cz + Vector3.UP * 2.0, 62.0])
	for v: Dictionary in VIEWS:
		var p: Vector3 = race.track.get_point_at(float(v["s"]))
		var t: Vector3 = race.track.get_tangent_at(float(v["s"]))
		t.y = 0.0
		var dir: Vector3 = t.normalized().rotated(Vector3.UP, deg_to_rad(float(v["yaw"])))
		var eye: Vector3 = p + Vector3.UP * EYE_M
		shots.append([str(v["name"]), eye, eye + dir * 40.0 + Vector3.UP * 40.0 * tan(deg_to_rad(float(v["pitch"]))), 62.0])
	for s: Array in shots:
		var cam := Camera3D.new()
		cam.fov = float(s[3])
		race.add_child(cam)
		cam.global_transform = Transform3D(Basis.looking_at((s[2] as Vector3) - (s[1] as Vector3), Vector3.UP), s[1] as Vector3)
		cam.make_current()
		await cap.wait_frames(6)
		await cap.shot("yildirim_%s_%s%s" % [tod, s[0], _suffix()])
		cam.queue_free()
		await cap.wait_frames(2)
	race.hud.visible = true
	var waited: float = 0.0
	while race.race.state != RaceManager.State.RACING and waited < 20.0:
		await cap.wait_seconds(0.1)
		waited += 0.1
	await cap.wait_seconds(3.0)
	await cap.shot("yildirim_%s_gameplay%s" % [tod, _suffix()])
	race.hud.visible = false
	for s: Array in late:
		var cam := Camera3D.new()
		cam.fov = float(s[3])
		race.add_child(cam)
		cam.global_transform = Transform3D(Basis.looking_at((s[2] as Vector3) - (s[1] as Vector3), Vector3.UP), s[1] as Vector3)
		cam.make_current()
		await cap.wait_frames(6)
		await cap.shot("yildirim_%s_%s%s" % [tod, s[0], _suffix()])
		cam.queue_free()
		await cap.wait_frames(2)
	race.queue_free()
	await cap.wait_frames(5)
