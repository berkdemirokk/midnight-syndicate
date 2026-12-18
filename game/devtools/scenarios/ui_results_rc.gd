extends "res://devtools/capture_scenario.gd"
## Results board (after the reward sequence) at the phone sizes, Turkish (--lang=en|es for the others).
## Frames: results_<w>x<h>_<lang> with the next event open, results_nonext_<w>x<h>_<lang> with it locked.

const MockRace = preload("res://devtools/scenarios/ui_mock_race.gd")
const SIZES: Array[Vector2i] = [Vector2i(1334, 750), Vector2i(2556, 1179)]
const PROFILE: String = "user://capture_ui_results_rc.json"
const NAMES: PackedStringArray = ["Vance Reyes", "Kato Mori", "Ilse Brandt", "Rafa Ortiz", "Nina Kowal", "Sol Vidal"]


func run() -> void:
	var lang: String = "tr"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			lang = a.trim_prefix("--lang=")
	Settings.set_language(lang)
	MSTheme.set_phone(true)
	GameState.open_profile(PROFILE)
	var backdrop: Node = MockRace.make_backdrop()
	tree.root.add_child(backdrop)
	for variant: String in ["", "nonext_"]:
		for size: Vector2i in SIZES:
			GameState.reset_profile()
			if variant == "":
				GameState.record_result("wharf_sprint", 66.4, 1)
			cap.set_size(size.x, size.y)
			await cap.wait_frames(6)
			var res: ResultsScreen = await cap.load_scene("res://ui/menus/results_screen.tscn") as ResultsScreen
			var rows: Array[Dictionary] = []
			for i: int in 6:
				rows.append({"name": NAMES[i], "position": i + 1, "total_time": 241.6 + float(i) * 3.2, "best_lap": 79.4 + float(i) * 0.6, "paint": "#e0a030", "is_player": i == 1})
			var rewards: Dictionary = GameState.record_result("wharf_sprint", 241.6, 2)
			res.set_event_id("wharf_sprint")
			res.show_results(rows, rewards)
			await cap.wait_seconds(7.0)
			await cap.shot("results_%s%dx%d_%s" % [variant, size.x, size.y, lang])
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	MSTheme.set_phone(false)
