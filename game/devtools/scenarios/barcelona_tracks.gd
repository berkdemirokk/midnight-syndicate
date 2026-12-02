extends "res://devtools/capture_scenario.gd"
## Consolidated quality frames for every Barcelona track (cities/barcelona): the real race scene (autopilot, 3 rivals),
## per track and hour: grid (low chase view), street (eye level along the kerb), three free cameras on the racing line
## at 25 / 50 / 75 % of the lap, then one gameplay frame 3 s after GO with the HUD. Each shot writes a JSON with the perf
## probe (draw calls, primitives, frame time) next to the PNG, so High and Low budgets can be read off one run.
## Shots: bcn_<track>_<tod>_<view>[_low].png. Options: --track=eixample|montjuic|garraf|sitges (default all),
## --tod=day|sunset|night (default all). Low preset: add --preset=low (frames get the _low suffix).
## Local GPU run for all of it: tools/render_barcelona.ps1 (desktop numbers are never iPhone numbers).

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/kestrel_vanta/kestrel_vanta.tscn"
const CAR_SPEC: String = "res://vehicles/specs/kestrel_vanta.tres"
const TRACKS: Array[String] = ["eixample", "montjuic", "garraf", "sitges"]
const SETTLE_FRAMES: int = 40
const EYE_M: float = 1.4
const VIEW_FRACTIONS: Array[float] = [0.25, 0.5, 0.75]


func run() -> void:
	var only_tod: String = ""
	var only_track: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tod="):
			only_tod = a.trim_prefix("--tod=")
		elif a.begins_with("--track="):
			only_track = a.trim_prefix("--track=")
	tree.auto_accept_quit = false
	CityCatalog.dev_override = true
	for t: String in TRACKS:
		if only_track != "" and t != only_track:
			continue
		for tod: String in (PackedStringArray(["day", "sunset", "night"]) if only_tod == "" else PackedStringArray([only_tod])):
			await _one(t, tod)


func _suffix() -> String:
	return "_low" if "--preset=low" in OS.get_cmdline_user_args() else ""


func _one(t: String, tod: String) -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 3
	cfg.rival_mix = true
	cfg.track_scene = "res://world/barcelona_%s/barcelona_%s.tscn" % [t, t]
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = tod
	var race: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	await cap.wait_frames(SETTLE_FRAMES)
	# The pre-race warm-up flies the whole route behind a black card (RaceWarmup): a shot taken during it is black and
	# its counters are the fly-through (1.1M primitives on Eixample), not the grid view. Wait until it has finished.
	var warm_s: float = 0.0
	while race.get_node_or_null("RaceWarmup") != null and warm_s < RaceWarmup.guard_s + 4.0:
		await cap.wait_seconds(0.1)
		warm_s += 0.1
	await cap.wait_frames(4)
	if race.dev_track_used or race.dev_car_used or race.track == null or race.player == null:
		cap.fail("%s %s: dev track or car used, or no track" % [t, tod])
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
	for f: float in VIEW_FRACTIONS:
		var s: float = race.track.length * f
		var p: Vector3 = race.track.get_point_at(s)
		var tan_v: Vector3 = race.track.get_tangent_at(s)
		tan_v.y = 0.0
		var eye: Vector3 = p + Vector3.UP * EYE_M
		shots.append(["line%02d" % roundi(f * 100.0), eye, eye + tan_v.normalized() * 40.0 + Vector3.UP * 3.0, 62.0])
	for sh: Array in shots:
		var cam := Camera3D.new()
		cam.fov = float(sh[3])
		race.add_child(cam)
		cam.global_transform = Transform3D(Basis.looking_at((sh[2] as Vector3) - (sh[1] as Vector3), Vector3.UP), sh[1] as Vector3)
		cam.make_current()
		await cap.wait_frames(6)
		await cap.shot("bcn_%s_%s_%s%s" % [t, tod, sh[0], _suffix()])
		cam.queue_free()
		await cap.wait_frames(2)
	race.hud.visible = true
	var waited: float = 0.0
	while race.race.state != RaceManager.State.RACING and waited < 20.0:
		await cap.wait_seconds(0.1)
		waited += 0.1
	await cap.wait_seconds(3.0)
	await cap.shot("bcn_%s_%s_gameplay%s" % [t, tod, _suffix()])
	race.queue_free()
	await cap.wait_frames(5)
