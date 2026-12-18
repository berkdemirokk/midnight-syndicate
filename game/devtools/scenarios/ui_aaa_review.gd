extends "res://devtools/capture_scenario.gd"
## AAA UI review frames: main menu, garage (paint, upgrades), race HUD, results at 1334x750 and 2556x1179, one language
## per run (--lang=tr|en). Frames: <screen>_<w>x<h>_<lang>. Temporary save.

const MockRace = preload("res://devtools/scenarios/ui_mock_race.gd")
const GARAGE: String = "res://ui/garage/garage.tscn"
const MENU: String = "res://ui/menus/main_menu.tscn"
const TEMP_SAVE: String = "user://capture_ui_aaa_review.json"
const CAR: String = "bosfor_yildirim"
const SIZES: Array[Vector2i] = [Vector2i(1334, 750), Vector2i(2556, 1179)]
const NAMES: PackedStringArray = ["Vance Reyes", "Kato Mori", "Ilse Brandt", "Rafa Ortiz", "Nina Kowal", "Sol Vidal"]


func run() -> void:
	var lang: String = "tr"
	var only: String = ""
	var sizes: Array[Vector2i] = SIZES.duplicate()
	var screens: PackedStringArray = ["garage", "collection", "upgrades", "modify", "paint", "rims"]
	var purchase: bool = true
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--accent="):
			MSTheme.set_accent(a.trim_prefix("--accent="))
		elif a.begins_with("--sizes="):
			sizes.clear()
			for w: String in a.trim_prefix("--sizes=").split(","):
				sizes.append(Vector2i(int(w.get_slice("x", 0)), int(w.get_slice("x", 1))))
		elif a.begins_with("--screens="):
			screens = a.trim_prefix("--screens=").split(",")
			purchase = screens.has("purchase")
			if purchase:
				screens.remove_at(screens.find("purchase"))
		if a.begins_with("--lang="):
			lang = a.trim_prefix("--lang=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 48500
	GameState.profile["rep"] = 1200
	GameState.buy_car(CAR, 0)
	GameState.select_car(CAR)
	GameState.record_result("wharf_sprint", 66.4, 1)
	Settings.set_language(lang)
	MSTheme.set_phone(true)
	var backdrop: CanvasLayer = MockRace.make_backdrop()
	tree.root.add_child(backdrop)
	for sz: Vector2i in sizes:
		var tag: String = "%dx%d_%s" % [sz.x, sz.y, lang]
		cap.set_size(sz.x, sz.y)
		await cap.wait_frames(6)
		backdrop.visible = false  # the 3D garage and the showroom must show through
		if only == "" or only == "menu":
			await cap.load_scene(MENU)
			await cap.wait_seconds(3.4)
			await cap.shot("menu_" + tag)
		if only == "" or only == "garage":
			var g: Variant = await cap.load_scene(GARAGE)
			await cap.wait_seconds(1.5)
			g.show_car(CAR)
			await cap.wait_seconds(1.5)
			g.go_view("overview")
			await cap.wait_seconds(1.6)
			g.orbit.touch()
			var hud: Node = g.get_hud()
			for scr: String in screens:
				hud.go_screen(scr)
				await cap.wait_frames(40)
				await cap.shot("garage_%s_%s" % [scr, tag])
			if purchase:
				hud.go_screen("garage")
				g.step_car(2)  # not the selected car: SELECT shows beside RACE
				await cap.wait_frames(40)
				await cap.shot("garage_select_%s" % tag)
				g.step_car(-1)
				hud.go_screen("collection")
				await cap.wait_frames(20)
				hud.go_screen("purchase")
				await cap.wait_frames(40)
				await cap.shot("garage_purchase_%s" % tag)
		backdrop.visible = true
		if only == "" or only == "hud":
			await _hud(tag, sz)
		if only == "" or only == "results":
			var res: ResultsScreen = await cap.load_scene("res://ui/menus/results_screen.tscn") as ResultsScreen
			var rows: Array[Dictionary] = []
			for i: int in 6:
				rows.append({"name": NAMES[i], "position": i + 1, "total_time": 241.6 + float(i) * 3.2, "best_lap": 79.4 + float(i) * 0.6, "paint": "#e0a030", "is_player": i == 0})
			rows[0]["is_player"] = true
			var rewards: Dictionary = GameState.record_result("wharf_sprint", 241.6, 1)
			res.set_event_id("wharf_sprint")
			res.show_results(rows, rewards)
			await cap.wait_seconds(1.2)
			await cap.shot("results_mid_" + tag)
			await cap.wait_seconds(6.0)
			await cap.shot("results_" + tag)
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	Settings.set_language("en")
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))


func _hud(tag: String, _sz: Vector2i) -> void:
	var hud: RaceHUD = await cap.load_scene("res://ui/hud/race_hud.tscn") as RaceHUD
	var car := ArcadeCar.new()
	var race = MockRace.new()
	race.total_laps = 3
	race.fake_position = 2
	race.fake_cars = 6
	race.fake_lap = 2
	race.fake_best = 58.61
	race.fake_lap_time = 22.84
	race.race_time = 74.2
	race.rivals.append(car)
	race.fake_progress[car.get_instance_id()] = 0.42
	var prog: Array[float] = [0.71, 0.55, 0.30, 0.12]
	for i: int in 4:
		var rival := ArcadeCar.new()
		race.rivals.append(rival)
		race.fake_progress[rival.get_instance_id()] = prog[i]
	var track: Node3D = (load("res://devtools/scenarios/ui_mock_track.gd") as Script).new()
	race.bind_preview(hud, car, track)
	car.speed_kmh = 187.4
	car.gear = 4
	car.rpm_norm = 0.82
	car.nitro_amount = 0.6
	car.nitro_active = true
	car.is_drifting = true
	car.drift_score = 1240.0
	car.drift_started.emit()
	await cap.wait_frames(40)
	for i: int in 60:
		race.race_time += 1.0 / 60.0
		await cap.wait_frames(1)
	await cap.shot("hud_" + tag)
