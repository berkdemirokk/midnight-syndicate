extends "res://devtools/capture_scenario.gd"
## UI audit (2026-12-08): every menu screen and the race HUD at iPhone 2556x1179 on the phone profile, one language per
## run (--lang=tr|en, default tr; --notch previews the iPhone safe area). Throwaway profile with cash, two cars and two results. Shots ui_<screen>_<lang>:
## onboarding, main, garage (overview, paint, rims, upgrades), city, career, map, loading (pre-race), hud, pause,
## pause_settings, results_intro, results, settings0 (graphics) .. settings4, store, records, pursuit (police chase entry). docs/ui/UI_AUDIT_2026-12-08.md ranks them.

const MockRace = preload("res://devtools/scenarios/ui_mock_race.gd")
const MOCK_TRACK: String = "res://devtools/scenarios/ui_mock_track.gd"
const PROFILE: String = "user://capture_ui_audit.json"
const W: int = 2556
const H: int = 1179
const SETTLE_FRAMES: int = 30
const NOTCH_SAFE: Vector4 = Vector4(177.0, 0.0, 177.0, 63.0)  ## window px, as garage_q85 PHONE_SAFE
const CARS: Array[String] = ["bosfor_yildirim", "noctra_sable"]


func run() -> void:
	var lang: String = "tr"
	var sizes: Array[Vector2i] = [Vector2i(W, H)]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			lang = a.trim_prefix("--lang=")
		elif a.begins_with("--sizes="):  # e.g. --sizes=1334x750,2556x1179: one pass per size, shots get a _<w>x<h> suffix
			sizes.clear()
			for w: String in a.trim_prefix("--sizes=").split(","):
				sizes.append(Vector2i(int(w.get_slice("x", 0)), int(w.get_slice("x", 1))))
	for sz: Vector2i in sizes:
		await _pass(sz, lang, sizes.size() > 1 or sz != Vector2i(W, H))


func _pass(sz: Vector2i, lang: String, sized_tag: bool) -> void:
	# --notch: iPhone notch and home bar in landscape (59 pt sides, 21 pt bottom at 3x); shots get a _notch suffix
	var notch: bool = OS.get_cmdline_user_args().has("--notch")
	MSTheme.safe_override = NOTCH_SAFE if notch else Vector4.ZERO
	var saved_language: String = Settings.language
	Settings.set_language(lang)
	MSTheme.set_phone(not OS.get_cmdline_user_args().has("--desktop"))
	cap.set_size(sz.x, sz.y)
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	GameState.profile["cash"] = 250000
	GameState.profile["rep"] = 4200
	for c: String in CARS:
		if not GameState.has_car(c):
			CarCatalog.buy(c)
	GameState.select_car(CARS[0])
	GameState.record_result("wharf_sprint", 66.4, 1)
	GameState.record_result("neon_strip_circuit", 135.2, 3)
	await cap.wait_frames(6)
	var t: String = "_" + lang + ("_notch" if notch else "") + (("_%dx%d" % [sz.x, sz.y]) if sized_tag else "")

	var main := await cap.load_scene("res://ui/menus/main_menu.tscn") as MainMenu
	await cap.wait_seconds(3.2)
	await cap.shot("ui_main" + t)
	main.open_profile()
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("ui_profile" + t)
	main._close_profile()

	var g: Variant = await cap.load_scene("res://ui/garage/garage.tscn")
	await cap.wait_seconds(1.5)
	g.show_car(CARS[0])
	await cap.wait_seconds(1.5)
	g.go_view("overview")
	await cap.wait_seconds(1.6)
	await cap.shot("ui_garage" + t)
	var garage_hud := g.get_hud() as GarageHud
	garage_hud.go_screen("collection")
	await cap.wait_seconds(0.8)
	await cap.shot("ui_collection" + t)
	garage_hud._jump_to("kestrel_marten")
	await cap.wait_seconds(1.2)
	await cap.shot("ui_purchase" + t)
	g.show_car(CARS[0])
	garage_hud.go_screen("modify")
	await cap.wait_seconds(0.8)
	await cap.shot("ui_modify" + t)
	for page: String in ["paint", "rims", "upgrades"]:
		(g.get_hud() as GarageHud).set_active_page(page)
		await cap.wait_seconds(0.8)
		await cap.shot("ui_garage_%s%s" % [page, t])

	for s: Array in [["city", "res://ui/menus/city_select.tscn"], ["career", "res://ui/menus/event_select.tscn"],
			["map", "res://ui/menus/district_map.tscn"], ["store", "res://ui/menus/store_menu.tscn"],
			["records", "res://ui/menus/records_screen.tscn"], ["pursuit", "res://race/pursuit/pursuit_select.tscn"]]:
		await cap.load_scene(s[1])
		await cap.wait_frames(SETTLE_FRAMES)
		await cap.shot("ui_%s%s" % [s[0], t])

	var backdrop: CanvasLayer = MockRace.make_backdrop()
	tree.root.add_child(backdrop)
	var race = await _hud()
	await cap.wait_frames(40)
	for i: int in 60:
		race.race_time += 1.0 / 60.0
		await cap.wait_frames(1)
	await cap.shot("ui_hud" + t)
	var touch: TouchControls = (load("res://vehicles/touch/touch_controls.tscn") as PackedScene).instantiate() as TouchControls
	tree.root.add_child(touch)
	touch.force_visible = true
	touch.visible = true
	touch._on_viewport_resized()
	touch.set_nitro(0.6, false, 0.15)  # no driver here: the HUD mock's tank
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("ui_hud_touch" + t)
	touch.queue_free()
	var notice: Node = (load("res://ui/save_notice.gd") as Script).new()
	tree.root.add_child(notice)
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("ui_save_notice" + t)
	notice.queue_free()

	var pause: PauseMenu = await cap.load_scene("res://ui/menus/pause_menu.tscn") as PauseMenu
	pause.pause()
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("ui_pause" + t)
	pause.call("_on_settings")
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("ui_pause_settings" + t)
	pause.resume()

	var res: ResultsScreen = await cap.load_scene("res://ui/menus/results_screen.tscn") as ResultsScreen
	var rows: Array[Dictionary] = []
	for i: int in 6:
		rows.append({"name": ["Vance Reyes", "Kato Mori", "Ilse Brandt", "Rafa Ortiz", "Nina Kowal", "Sol Vidal"][i], "position": i + 1,
			"total_time": 241.6 + float(i) * 3.2, "best_lap": 79.4 + float(i) * 0.6, "paint": "#e0a030", "is_player": i == 1})
	var rewards: Dictionary = GameState.record_result("wharf_sprint", 241.6, 2)
	res.set_event_id("wharf_sprint")
	res.show_results(rows, rewards)
	await cap.wait_frames(90)
	if res.intro != null:  # the reward sequence: every beat landed, just before it fades to the board
		res.intro.settle()
		await cap.wait_frames(2)
		await cap.shot("ui_results_intro" + t)
		res.intro.finish()
	await cap.wait_frames(120)
	await cap.shot("ui_results" + t)
	backdrop.queue_free()

	for tab: int in 5:
		var st: Node = await cap.load_scene("res://ui/menus/settings_menu.tscn")
		st.call("show_tab", tab)
		await cap.wait_frames(SETTLE_FRAMES)
		await cap.shot("ui_settings%d%s" % [tab, t])

	# pre-race loading card at a fixed progress (routed with no target, so nothing loads)
	var cfg: RaceConfig = EventCatalog.config_for("maslak_sprint")
	await Router.goto(LoadingScreen.SCENE, LoadingScreen.params_for("", {RaceScene.CONFIG_PARAM: cfg}, 1))
	await cap.wait_frames(SETTLE_FRAMES)
	var card: LoadingScreen = tree.current_scene as LoadingScreen
	if card != null:
		card.set_progress(0.62)
		await cap.wait_frames(2)
		await cap.shot("ui_loading" + t)
		card.queue_free()  # cap.load_scene does not free a scene Router loaded: it would sit under the next pass's garage and HUD

	# last: the onboarding screen applies its default language (Turkish) when it opens
	await cap.load_scene("res://ui/menus/onboarding.tscn")
	await cap.wait_seconds(1.5)
	await cap.shot("ui_onboarding" + t)

	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	MSTheme.set_phone(false)
	MSTheme.safe_override = Vector4.ZERO
	Settings.set_language(saved_language)
	MSTheme.safe_override = Vector4.ZERO


## Race HUD with mock values (as ui_hud_mock): 187 km/h, gear 4, nitro 60 % firing, P2 of 6, lap 2 of 3, drift popup.
func _hud() -> Object:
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
	for p: float in [0.71, 0.55, 0.30, 0.12]:
		var rival := ArcadeCar.new()
		race.rivals.append(rival)
		race.fake_progress[rival.get_instance_id()] = p
	race.bind_preview(hud, car, (load(MOCK_TRACK) as Script).new())
	car.speed_kmh = 187.4
	car.gear = 4
	car.rpm_norm = 0.82
	car.nitro_amount = 0.6
	car.nitro_active = true
	car.is_drifting = true
	car.drift_score = 1240.0
	car.drift_started.emit()
	return race
