extends "res://devtools/capture_scenario.gd"
## GOALS tab of the records screen (done and open goals with progress) and the goal-complete toast on the results
## screen, desktop and iPhone landscape, on a throwaway profile.

const RECORDS: String = "res://ui/menus/records_screen.tscn"
const RESULTS: String = "res://ui/menus/results_screen.tscn"
const PROFILE: String = "user://capture_goals.json"
const SETTLE_FRAMES: int = 40
const DESKTOP_W: int = 1920
const DESKTOP_H: int = 1080
const PHONE_W: int = 2556
const PHONE_H: int = 1179


func run() -> void:
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	GameState.record_result("ortakoy_night", 61.24, 1)
	GameState.record_result("wharf_sprint", 66.4, 3)
	GameState.record_result("drift_harbour", 60.0, 1, 1250.0)
	GameState.claim_goals()
	GameState.own_car("noctra_sable")
	GameState.own_car("car_b")
	for phone: bool in [false, true]:
		MSTheme.set_phone(phone)
		var w: int = PHONE_W if phone else DESKTOP_W
		var h: int = PHONE_H if phone else DESKTOP_H
		cap.set_size(w, h)
		var tag: String = "iphone" if phone else "desktop"
		for lang: String in ["en", "tr"]:
			Settings.set_language(lang)
			var screen: RecordsScreen = await cap.load_scene(RECORDS) as RecordsScreen
			screen.show_goals(true)
			await cap.wait_frames(SETTLE_FRAMES)
			await cap.shot("%s_goals_%s_%dx%d" % [tag, lang, w, h])
			if lang == "en":
				(screen.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).scroll_vertical = 100000
				await cap.wait_frames(10)
				await cap.shot("%s_goals_done_%dx%d" % [tag, w, h])
	Settings.set_language("en")
	MSTheme.set_phone(false)
	cap.set_size(DESKTOP_W, DESKTOP_H)
	var rewards: Dictionary = GameState.record_result("neon_strip_circuit", 130.0, 1)
	var results_node: ResultsScreen = await cap.load_scene(RESULTS) as ResultsScreen
	var rows: Array[Dictionary] = [
		{"name": "Nova Rike", "position": 1, "total_time": 130.0, "best_lap": 64.2, "is_player": true},
		{"name": "Kade Vorne", "position": 2, "total_time": 133.1, "best_lap": 65.0, "is_player": false}]
	results_node.show_results(rows, rewards)
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("desktop_results_toast_%dx%d" % [DESKTOP_W, DESKTOP_H])
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
