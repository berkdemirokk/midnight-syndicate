extends "res://devtools/capture_scenario.gd"
## Track D1 review sweep: every player-facing screen on the two App Store landscape sizes (2556x1179, 2868x1320)
## with the iPhone notch and home-bar insets previewed, in Turkish and English. Main menu, onboarding (both steps),
## loading card, garage (upgrades, paint), race HUD, pause, results, career, city map, store, records, settings
## (all five tabs). Runs on a temporary save, so the player's profile is never written.

const MockRace = preload("res://devtools/scenarios/ui_mock_race.gd")
const HudMock = preload("res://devtools/scenarios/ui_hud_mock.gd")
const PROFILE: String = "user://capture_ui_d1_sweep.json"
const SETTLE: int = 40
## Insets in window pixels: 59 pt sensor housing (62 pt on the 6.9") and 21 pt home bar at 3x.
const SIZES: Array[Vector2i] = [Vector2i(2556, 1179), Vector2i(2868, 1320)]
const INSETS: Array[Vector4] = [Vector4(177.0, 0.0, 177.0, 63.0), Vector4(186.0, 0.0, 186.0, 63.0)]


func run() -> void:
	var autosave: bool = Settings.autosave
	Settings.autosave = false
	var saved_lang: String = Settings.language
	MSTheme.set_phone(true)
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	GameState.record_result("wharf_sprint", 66.4, 1)
	var backdrop: Node = MockRace.make_backdrop()
	tree.root.add_child(backdrop)
	var hud_mock = HudMock.new()
	hud_mock.cap = cap
	hud_mock.tree = tree
	for i: int in SIZES.size():
		var size: Vector2i = SIZES[i]
		MSTheme.safe_override = INSETS[i]
		for lang: String in ["tr", "en"]:
			Settings.set_language(lang)
			var tag: String = "%s_%dx%d" % [lang, size.x, size.y]
			cap.set_size(size.x, size.y)
			await cap.wait_frames(6)
			await cap.load_scene("res://ui/menus/main_menu.tscn")
			await cap.wait_seconds(3.2)
			await cap.shot("main_" + tag)
			for s: int in [OnboardingScreen.STEP_LANGUAGE, OnboardingScreen.STEP_CONTROLS]:
				var ob: OnboardingScreen = await cap.load_scene("res://ui/menus/onboarding.tscn") as OnboardingScreen
				Settings.set_language(lang)
				ob.set_step(s)
				await cap.wait_frames(SETTLE)
				await cap.shot("onboarding%d_%s" % [s + 1, tag])
			var card_root := Control.new()
			card_root.theme = MSTheme.build()
			card_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			await cap.load_scene("res://ui/menus/records_screen.tscn")
			await cap.wait_frames(SETTLE)
			await cap.shot("records_" + tag)
			tree.root.add_child(card_root)
			var card: Control = (load("res://ui/menus/loading_card.gd") as Script).new() as Control
			card.set("tip_index", 0)  # same tip in every shot
			card_root.add_child(card)
			card.call("show_for", {"event": "ortakoy_night"})  # the event and a bar part-way, as a career goto shows them
			card.call("set_progress", 0.6)
			await cap.wait_frames(20)
			await cap.shot("loadcard_" + tag)
			card_root.queue_free()
			backdrop.visible = false  # the mock backdrop layer would cover the garage's 3D car
			var g: Variant = await cap.load_scene("res://ui/garage/garage.tscn")
			await cap.wait_seconds(1.3)
			for page: String in ["upgrades", "paint"]:
				g.get_hud().set_active_page(page)
				await cap.wait_frames(SETTLE)
				g.orbit.touch()
				await cap.shot("garage_%s_%s" % [page, tag])
			backdrop.visible = true
			var race = await hud_mock._build()
			await cap.wait_frames(SETTLE)
			for f: int in 30:
				race.race_time += 1.0 / 60.0
				await cap.wait_frames(1)
			await cap.shot("hud_" + tag)
			var pause: PauseMenu = await cap.load_scene("res://ui/menus/pause_menu.tscn") as PauseMenu
			pause.pause()
			await cap.wait_frames(SETTLE)
			await cap.shot("pause_" + tag)
			pause.resume()
			var res: ResultsScreen = await cap.load_scene("res://ui/menus/results_screen.tscn") as ResultsScreen
			var rows: Array[Dictionary] = []
			for r: int in 6:
				rows.append({"name": ["Vance Reyes", "Kato Mori", "Ilse Brandt", "Rafa Ortiz", "Nina Kowal", "Sol Vidal"][r], "position": r + 1, "total_time": 241.6 + float(r) * 3.2, "best_lap": 79.4 + float(r) * 0.6, "paint": "#e0a030", "is_player": r == 0})
			res.set_event_id("wharf_sprint")
			res.show_results(rows, GameState.record_result("wharf_sprint", 241.6, 1))
			await cap.wait_frames(120)
			await cap.shot("results_" + tag)
			for scene: String in ["event_select", "district_map", "store_menu"]:
				await cap.load_scene("res://ui/menus/%s.tscn" % scene)
				await cap.wait_frames(SETTLE)
				await cap.shot("%s_%s" % [scene, tag])
			for t: int in 5:
				var st: Node = await cap.load_scene("res://ui/menus/settings_menu.tscn")
				st.call("show_tab", t)
				await cap.wait_frames(SETTLE)
				await cap.shot("settings%d_%s" % [t, tag])
	MSTheme.safe_override = Vector4.ZERO
	MSTheme.set_phone(false)
	Settings.set_language(saved_lang)
	Settings.autosave = autosave
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
