extends "res://devtools/capture_scenario.gd"
## Menu screens on the three phone render sizes the store and the audit use (1334x750, 2556x1179, 2868x1320), one
## language per run (--lang=tr|en): main menu, settings (graphics, about), results, pause, pause over settings,
## career, city map. Look at the frames for clipping, overlap and untranslated text.

const MockRace = preload("res://devtools/scenarios/ui_mock_race.gd")
const SIZES: Array[Vector2i] = [Vector2i(1334, 750), Vector2i(2556, 1179), Vector2i(2868, 1320)]
const PROFILE: String = "user://capture_ui_phone_sweep.json"
const SETTLE_FRAMES: int = 30


func run() -> void:
	MSTheme.set_phone(true)
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	GameState.record_result("wharf_sprint", 66.4, 1)
	GameState.record_result("neon_strip_circuit", 135.2, 3)
	var backdrop: Node = MockRace.make_backdrop()
	tree.root.add_child(backdrop)
	for size: Vector2i in SIZES:
		var tag: String = "%dx%d" % [size.x, size.y]
		cap.set_size(size.x, size.y)
		await cap.wait_frames(6)
		await cap.load_scene("res://ui/menus/main_menu.tscn")
		await cap.wait_seconds(3.2)
		await cap.shot("main_" + tag)
		for t: int in [0, 4]:
			var s: Node = await cap.load_scene("res://ui/menus/settings_menu.tscn")
			s.call("show_tab", t)
			await cap.wait_frames(SETTLE_FRAMES)
			await cap.shot("settings%d_%s" % [t, tag])
		var res: ResultsScreen = await cap.load_scene("res://ui/menus/results_screen.tscn") as ResultsScreen
		var rows: Array[Dictionary] = []
		for i: int in 6:
			rows.append({"name": ["Vance Reyes", "Kato Mori", "Ilse Brandt", "Rafa Ortiz", "Nina Kowal", "Sol Vidal"][i], "position": i + 1, "total_time": 241.6 + float(i) * 3.2, "best_lap": 79.4 + float(i) * 0.6, "paint": "#e0a030", "is_player": i == 1})
		var rewards: Dictionary = GameState.record_result("wharf_sprint", 241.6, 2)
		res.set_event_id("wharf_sprint")
		res.show_results(rows, rewards)
		await cap.wait_frames(120)
		await cap.shot("results_" + tag)
		var pause: PauseMenu = await cap.load_scene("res://ui/menus/pause_menu.tscn") as PauseMenu
		pause.pause()
		await cap.wait_frames(SETTLE_FRAMES)
		await cap.shot("pause_" + tag)
		pause.call("_on_settings")
		await cap.wait_frames(SETTLE_FRAMES)
		await cap.shot("pause_settings_" + tag)
		pause.resume()
		await cap.load_scene("res://ui/menus/event_select.tscn")
		await cap.wait_frames(SETTLE_FRAMES)
		await cap.shot("career_" + tag)
		await cap.load_scene("res://ui/menus/district_map.tscn")
		await cap.wait_frames(SETTLE_FRAMES)
		await cap.shot("map_" + tag)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	MSTheme.set_phone(false)
