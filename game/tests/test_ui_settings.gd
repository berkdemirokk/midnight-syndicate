extends "res://tests/test_case.gd"
## Settings screen: every control changes a real setting, the value is saved to its own config file and reloads,
## the audio bus and frame cap apply, touch targets are at least 88 px (132 px on the phone layout), the five
## tabs show one page each, and the ABOUT panel shows the whole third-party credits file.

const SCENE: String = "res://ui/menus/settings_menu.tscn"
const TEST_CFG: String = "user://test_ui_settings.cfg"
const TARGET_PX: float = 88.0
const LEVEL: float = 0.4
const CAM_SHAKE: float = 0.25
const TAB_COUNT: int = 5
const MIN_TARGETS: int = 15


func _pick(opt: OptionButton, index: int) -> void:
	opt.select(index)
	opt.item_selected.emit(index)


func _snapshot() -> Dictionary:
	var volumes: Dictionary = {}
	for key: String in Settings.AUDIO_BUSES:
		volumes[key] = Settings.get_volume(key)
	return {"preset": Settings.get_preset_id(), "fps": Settings.get_fps_cap(), "volumes": volumes,
		"steering": Settings.steering_mode, "auto_accel": Settings.auto_accelerate, "haptics": Settings.haptics,
		"difficulty": Settings.difficulty, "perf_card": Settings.perf_card,
		"shake": Settings.camera_shake, "lang": Settings.language}


## Puts every value back without writing any file (autosave is off while this runs).
func _restore(d: Dictionary) -> void:
	Settings.autosave = false
	Settings.set_preset(d["preset"])
	Settings.set_fps_cap(d["fps"])
	for key: String in d["volumes"]:
		Settings.set_volume(key, d["volumes"][key])
	Settings.set_steering_mode(d["steering"])
	Settings.set_auto_accelerate(d["auto_accel"])
	Settings.set_haptics(d["haptics"])
	Settings.set_difficulty(d["difficulty"])
	Settings.set_perf_card(d["perf_card"])
	Settings.set_camera_shake(d["shake"])
	Settings.set_language(d["lang"])


func _targets(node: Node, out: Array) -> void:
	if node is BaseButton or node is Range:
		out.append(node)
	for c: Node in node.get_children():
		_targets(c, out)


func _bus_db(key: String) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Settings.AUDIO_BUSES[key]))


func test_every_control_persists_and_applies() -> void:
	var before: Dictionary = _snapshot()
	var saved_path: String = Settings.config_path
	var saved_autosave: bool = Settings.autosave
	if FileAccess.file_exists(TEST_CFG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	Settings.config_path = TEST_CFG
	Settings.autosave = true
	var menu: SettingsMenu = add(load(SCENE).instantiate()) as SettingsMenu
	await frames(2)

	# GRAPHICS: quality preset and frame cap.
	_pick(menu.get("_preset_opt"), 0)
	check(Settings.get_preset_id() == "low", "quality preset not applied")
	_pick(menu.get("_fps_opt"), 0)
	check(Settings.get_fps_cap() == 30, "frame cap 30 not stored")
	check(Engine.max_fps == 30, "frame cap 30 not applied to Engine.max_fps")
	check(not (menu.get("_preset_desc") as Label).text.is_empty(), "preset description is empty")

	# CONTROLS: steering, auto-accelerate, haptics, camera shake, difficulty.
	_pick(menu.get("_steer_opt"), 1)
	_pick(menu.get("_diff_opt"), 2)
	check(Settings.difficulty == "hard", "difficulty not applied")
	check(Settings.difficulty_mult() > 1.0, "hard difficulty does not raise rival skill")
	check(Settings.steering_mode == "tilt", "steering mode not applied")
	var auto: CheckButton = menu.get("_auto_accel")
	auto.button_pressed = not Settings.auto_accelerate
	check(Settings.auto_accelerate == auto.button_pressed, "auto-accelerate toggle not applied")
	var haptic: CheckButton = menu.get("_haptics")
	haptic.button_pressed = not Settings.haptics
	check(Settings.haptics == haptic.button_pressed, "haptics toggle not applied")
	(menu.get("_shake") as HSlider).value = CAM_SHAKE
	check(absf(Settings.camera_shake - CAM_SHAKE) < 0.001, "camera shake not applied")

	# AUDIO: every bus slider drives its bus.
	var sliders: Dictionary = menu.get("_volume_sliders")
	for key: String in sliders:
		(sliders[key] as HSlider).value = LEVEL
		check(absf(Settings.get_volume(key) - LEVEL) < 0.001, "%s slider not stored" % key)
		check(absf(_bus_db(key) - linear_to_db(LEVEL)) < 0.01, "%s bus not at the slider level" % key)

	# LANGUAGE: the whole screen switches to Turkish.
	_pick(menu.get("_lang_opt"), 0)
	check(Settings.language == "tr", "language not stored")
	check(I18n.t("settings.title") == "AYARLAR", "title not translated")
	check((menu.get("_title") as Label).text == "AYARLAR", "title label not refreshed")
	check((menu.get("_tabs")[0] as Button).text == I18n.t("settings.graphics"), "tab text not refreshed")

	# Saved on each change: the file holds every value.
	var cfg := ConfigFile.new()
	check(cfg.load(TEST_CFG) == OK, "settings file not written")
	check(cfg.get_value("graphics", "preset", "") == "low", "preset not saved")
	check(cfg.get_value("graphics", "fps_cap", 0) == 30, "frame cap not saved")
	check(cfg.get_value("controls", "steering_mode", "") == "tilt", "steering not saved")
	check(absf(float(cfg.get_value("controls", "camera_shake", 0.0)) - CAM_SHAKE) < 0.001, "camera shake not saved")
	check(absf(float(cfg.get_value("audio", "master", 0.0)) - LEVEL) < 0.001, "volume not saved")
	check(cfg.get_value("general", "language", "") == "tr", "language not saved")

	# Reload: memory is changed to other values, load_settings() brings the saved ones back.
	Settings.autosave = false
	Settings.set_preset("high")
	Settings.set_fps_cap(60)
	Settings.set_language("en")
	Settings.set_camera_shake(0.9)
	Settings.load_settings()
	check(Settings.get_preset_id() == "low", "preset did not reload")
	check(Settings.get_fps_cap() == 30 and Engine.max_fps == 30, "frame cap did not reload")
	check(Settings.language == "tr", "language did not reload")
	check(absf(Settings.camera_shake - CAM_SHAKE) < 0.001, "camera shake did not reload")

	metric("frame_cap_applied", Engine.max_fps)
	await cleanup([menu])
	Settings.config_path = saved_path
	Settings.autosave = false
	_restore(before)
	Settings.autosave = saved_autosave
	if FileAccess.file_exists(TEST_CFG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))


func test_tabs_show_one_page_each() -> void:
	var menu: SettingsMenu = add(load(SCENE).instantiate()) as SettingsMenu
	await frames(2)
	var pages: Array = menu.get("_pages")
	var tabs: Array = menu.get("_tabs")
	check(pages.size() == TAB_COUNT and tabs.size() == TAB_COUNT, "expected %d tabs and pages" % TAB_COUNT)
	for i: int in TAB_COUNT:
		menu.show_tab(i)
		var shown: int = 0
		for j: int in pages.size():
			if (pages[j] as Control).visible:
				shown += 1
				check(j == i, "tab %d shows page %d" % [i, j])
		check(shown == 1, "tab %d shows %d pages" % [i, shown])
		check((tabs[i] as Button).button_pressed, "tab %d not marked pressed" % i)
	await cleanup([menu])


func test_touch_targets_are_88_px_and_132_on_phone() -> void:
	for phone: bool in [false, true]:
		MSTheme.set_phone(phone)
		var menu: SettingsMenu = add(load(SCENE).instantiate()) as SettingsMenu
		await frames(2)
		var want: float = MSTheme.px(TARGET_PX)
		var seen: Array = []
		for i: int in TAB_COUNT:
			menu.show_tab(i)
			await frames(2)
			var targets: Array = []
			_targets(menu, targets)
			for t: Node in targets:
				var c: Control = t as Control
				if not c.is_visible_in_tree() or seen.has(c):
					continue
				seen.append(c)
				check(c.custom_minimum_size.y >= want - 0.5, "%s minimum %.0f px, want %.0f (phone=%s)" % [c.get_class(), c.custom_minimum_size.y, want, str(phone)])
				check(c.size.y >= want - 0.5, "%s rendered %.0f px, want %.0f (tab %d, phone=%s)" % [c.get_class(), c.size.y, want, i, str(phone)])
		check(seen.size() >= MIN_TARGETS, "only %d touch targets found" % seen.size())
		metric("targets_phone" if phone else "targets_desktop", seen.size())
		await cleanup([menu])
	MSTheme.set_phone(false)


## Every text key the screen uses has a TR and an EN entry, so no label falls back to the raw key.
func test_settings_text_has_tr_and_en() -> void:
	var menu: SettingsMenu = add(load(SCENE).instantiate()) as SettingsMenu
	await frames(2)
	var keys: Array = []
	for node: Object in menu.get("_texts"):
		keys.append(menu.get("_texts")[node])
	for opt: Object in menu.get("_options"):
		keys.append_array(menu.get("_options")[opt])
	keys.append_array(SettingsMenu.PRESET_DESC_KEYS)
	check(keys.size() > 20, "settings screen uses only %d text keys" % keys.size())
	for key: String in keys:
		var entry: Dictionary = I18n.DICT.get(key, {})
		check(entry.has("tr") and entry.has("en"), "text key %s missing TR or EN" % key)
	await cleanup([menu])


func test_credits_panel_shows_the_credits_file() -> void:
	var file_text: String = FileAccess.get_file_as_string("res://ui/credits_third_party.txt").strip_edges()
	check(not file_text.is_empty(), "credits file missing")
	var panel: CreditsPanel = add(CreditsPanel.new()) as CreditsPanel
	await frames(2)
	check(panel.shown_text() == CreditsPanel.full_text(), "panel does not show the whole credits file and the engine licence")
	check(panel.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "credits panel does not scroll")
	check(panel.shown_text().contains("CC BY 4.0"), "CC BY credit line missing from panel")
	check(panel.shown_text().contains("Godot Engine"), "Godot Engine licence missing from panel")
	await cleanup([panel])
	var menu: SettingsMenu = add(load(SCENE).instantiate()) as SettingsMenu
	await frames(2)
	var inner: CreditsPanel = menu.get("_credits")
	check(inner != null and inner.shown_text() == CreditsPanel.full_text(), "ABOUT tab does not show the credits file")
	check((menu.get("_version_lbl") as Label).text.contains(str(ProjectSettings.get_setting("application/config/version"))), "ABOUT tab has no version")
	# The buttons follow the URLs: visible exactly when a URL is set (both published on 2026-12-01).
	check((menu.get("_support_btn") as Button).visible == (SettingsMenu.SUPPORT_URL != ""), "support button visibility does not follow SUPPORT_URL")
	check((menu.get("_privacy_btn") as Button).visible == (SettingsMenu.PRIVACY_URL != ""), "privacy button visibility does not follow PRIVACY_URL")
	await cleanup([menu])


## D1 #11: on a phone a tab longer than the screen cuts its last row at the bottom edge. A fade marks "more below"
## while the list continues and goes away at the end of the list.
func test_long_tab_fades_its_cut_edge_until_scrolled_to_the_end() -> void:
	const Fit = preload("res://tests/helpers/ui_fit.gd")
	MSTheme.set_phone(true)
	var menu: SettingsMenu = load(SCENE).instantiate() as SettingsMenu
	var sv: SubViewport = Fit.host(tree, menu, Fit.SIZES[1])
	await frames(2)
	var scroll: ScrollContainer = menu.get("_scroll")
	var fade: ScrollFade = scroll.get_node_or_null("ScrollFade") as ScrollFade
	check(fade != null, "settings scroll has no ScrollFade")
	var long_tabs: int = 0
	for i: int in TAB_COUNT:
		menu.show_tab(i)
		scroll.scroll_vertical = 0
		await frames(3)
		var bar: VScrollBar = scroll.get_v_scroll_bar()
		var overflows: bool = bar.max_value - bar.page > 1.0
		check(fade.visible == overflows, "tab %d: fade visible=%s, list overflows=%s" % [i, str(fade.visible), str(overflows)])
		if not overflows:
			continue
		long_tabs += 1
		var r: Rect2 = scroll.get_global_rect()
		check(absf(fade.get_global_rect().end.y - r.end.y) < 1.5, "tab %d: fade not on the scroll's bottom edge" % i)
		check(fade.mouse_filter == Control.MOUSE_FILTER_IGNORE, "fade must not eat taps")
		scroll.scroll_vertical = int(bar.max_value)
		await frames(3)
		check(not fade.visible, "tab %d: fade still shown at the end of the list" % i)
	check(long_tabs > 0, "no settings tab overflows the phone screen: the test no longer covers the fade")
	metric("settings_long_tabs_phone", long_tabs)
	sv.queue_free()
	await frames(1)
	MSTheme.set_phone(false)


## D1 #12: the card under a page is as tall as the page, so the one-row LANGUAGE tab is no longer a screen-high
## empty plate; it also says what the setting changes.
func test_short_tab_card_hugs_its_content() -> void:
	const Fit = preload("res://tests/helpers/ui_fit.gd")
	MSTheme.set_phone(true)
	var menu: SettingsMenu = load(SCENE).instantiate() as SettingsMenu
	var sv: SubViewport = Fit.host(tree, menu, Fit.SIZES[1])
	await frames(2)
	menu.show_tab(3)  # LANGUAGE
	await frames(3)
	var scroll: ScrollContainer = menu.get("_scroll")
	var card: Control = scroll.get_children().filter(func(c: Node) -> bool: return c is PanelContainer)[0] as Control
	var tall: float = card.get_combined_minimum_size().y
	check(card.size.y <= tall + 1.0, "language card %.0f px tall, content needs %.0f px" % [card.size.y, tall])
	check(card.size.y < scroll.size.y * 0.6, "language card fills %.0f of %.0f px" % [card.size.y, scroll.size.y])
	check(I18n.has_key("settings.language_desc"), "language page has no description")
	sv.queue_free()
	await frames(1)
	MSTheme.set_phone(false)
