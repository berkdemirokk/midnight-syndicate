extends "res://devtools/capture_scenario.gd"
## Results board variants for the AAA UI review: 4th place, drift score, elimination out lap, pursuit evade bonus with a
## district conquered, the board over the race world (mock backdrop), desktop. One language per run (--lang=tr|en|es),
## --variants=p4,drift,elim,pursuit,over,desk (default all), --sizes=1334x750,2556x1179 (default both).
## Frames: results_<variant>_<w>x<h>_<lang>, taken 7 s after show_results (after the reward sequence).

const MockRace = preload("res://devtools/scenarios/ui_mock_race.gd")
const RESULTS: String = "res://ui/menus/results_screen.tscn"
const PROFILE: String = "user://capture_ui_results_aaa.json"
const NAMES: PackedStringArray = ["Vance Reyes", "Kato Mori", "Ilse Brandt", "Rafa Ortiz", "Nina Kowal", "Sol Vidal"]
const WAIT_S: float = 7.0


func run() -> void:
	var lang: String = "tr"
	var variants: PackedStringArray = ["p4", "drift", "elim", "pursuit", "over", "desk"]
	var sizes: Array[Vector2i] = [Vector2i(1334, 750), Vector2i(2556, 1179)]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			lang = a.trim_prefix("--lang=")
		elif a.begins_with("--variants="):
			variants = a.trim_prefix("--variants=").split(",")
		elif a.begins_with("--sizes="):
			sizes.clear()
			for s: String in a.trim_prefix("--sizes=").split(","):
				sizes.append(Vector2i(int(s.get_slice("x", 0)), int(s.get_slice("x", 1))))
	Settings.set_language(lang)
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	GameState.record_result("wharf_sprint", 66.4, 1)
	tree.root.add_child(MockRace.make_backdrop())
	for v: String in variants:
		if v == "desk":
			MSTheme.set_phone(false)
			await _one(v, Vector2i(1920, 1080), lang)
			continue
		MSTheme.set_phone(true)
		for sz: Vector2i in sizes:
			await _one(v, sz, lang)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	MSTheme.set_phone(false)


func _one(variant: String, sz: Vector2i, lang: String) -> void:
	cap.set_size(sz.x, sz.y)
	await cap.wait_frames(6)
	var res: ResultsScreen
	var host: Control = null
	if variant == "over":
		var gs := GDScript.new()
		gs.source_code = "extends Control\nvar results_screen: Node\n"
		gs.reload()
		host = gs.new() as Control
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		res = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
		host.add_child(res)
		host.set("results_screen", res)
		tree.root.add_child(host)
		await cap.wait_frames(2)
	else:
		res = await cap.load_scene(RESULTS) as ResultsScreen
	var player: int = 4 if variant == "p4" else (2 if variant == "over" else 1)
	var rows: Array[Dictionary] = []
	for i: int in 6:
		rows.append({"name": NAMES[i], "position": i + 1, "total_time": 241.6 + float(i) * 3.2, "best_lap": 79.4 + float(i) * 0.6, "paint": ["#e0a030", "#2fd3ff", "#d6336c", "#8a8f98", "#5a7d3a", "#f2f2f2"][i], "is_player": i + 1 == player})
	var rewards: Dictionary = GameState.record_result("wharf_sprint", 241.6, player)
	rewards["new_best"] = player <= 2
	rewards["best_delta"] = -1.46 if player <= 2 else 3.24
	match variant:
		"p4":
			rewards["stars"] = 1
		"drift":
			rewards["mode"] = RaceConfig.MODE_DRIFT
			rows[0]["score"] = 48210.0
		"elim":
			rewards["mode"] = RaceConfig.MODE_ELIMINATION
			for i: int in 3:
				rows[3 + i]["out_lap"] = 2 + i
		"pursuit":
			rewards["evade_bonus"] = 1200
			rewards["conquered"] = 1
			rewards["conquest_cash"] = 25000
			rewards["level_up"] = true
			rewards["xp"] = 320
			rewards["level"] = 7
	res.set_event_id("wharf_sprint")
	res.show_results(rows, rewards)
	await cap.wait_seconds(WAIT_S)
	await cap.shot("results_%s_%dx%d" % [variant, sz.x, sz.y])
	if res._toast != null and res._wallet_tag.text != "":
		var gap: float = res._local_rect(res._toast.get_child(-1) as Control).position.y - res._wallet_tag.pos.y - res._wallet_tag.height()
		if gap < 0.0:
			cap.fail("goal covers payout in %s %s by %.1f pixels" % [variant, sz, -gap])
	if host != null:
		host.queue_free()
	else:
		res.queue_free()
	await cap.wait_frames(2)
