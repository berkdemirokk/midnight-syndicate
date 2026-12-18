extends "res://tests/test_case.gd"
## Audit fixes: the pause panel hides while the Settings overlay is open and returns when it closes; the About page
## shows the local privacy summary and the public policy link.

const PAUSE: String = "res://ui/menus/pause_menu.tscn"
const SETTINGS: String = "res://ui/menus/settings_menu.tscn"


func test_pause_panel_hidden_behind_settings() -> void:
	var pause: PauseMenu = add((load(PAUSE) as PackedScene).instantiate()) as PauseMenu
	await frames(2)
	var centre: Control = pause.get("_centre") as Control
	pause.visible = true
	check(centre.visible, "pause panel visible before settings")
	pause.call("_on_settings")
	await frames(2)
	check(not centre.visible, "pause panel still visible behind the settings overlay")
	var s: SettingsMenu = pause.get("_settings") as SettingsMenu
	check(s != null and s.is_visible_in_tree(), "settings overlay did not open")
	s.closed.emit()
	await frames(2)
	check(centre.visible, "pause panel not restored after settings closed")
	check(pause.get("_settings") == null, "settings reference kept after close")
	await cleanup([pause])


func test_about_privacy_text_follows_owner_approval() -> void:
	var lang: String = Settings.language
	for l: String in Settings.LANGUAGES:
		Settings.set_language(l)
		var menu: SettingsMenu = add((load(SETTINGS) as PackedScene).instantiate()) as SettingsMenu
		await frames(2)
		var found: bool = false
		for n: Node in menu.find_children("*", "Label", true, false):
			if (n as Label).text == I18n.t("settings.privacy_text"):
				found = true
		check(found == SettingsMenu.PRIVACY_TEXT_APPROVED, "%s: privacy text shown=%s but approved=%s" % [l, found, SettingsMenu.PRIVACY_TEXT_APPROVED])
		check(not SettingsMenu.PRIVACY_TEXT_APPROVED or I18n.t("settings.privacy_text").length() > 80, "%s: privacy text missing" % l)
		var notice := I18n.t("settings.privacy_text")
		check(not IAPService.PURCHASES_ENABLED or notice.contains("Apple"), "%s: missing purchase processor" % l)
		check(not NetConfig.is_enabled() or notice.contains("IP"), "%s: missing network address disclosure" % l)
		await cleanup([menu])
	check(SettingsMenu.PRIVACY_TEXT_APPROVED, "approved privacy text must be shown")
	check(SettingsMenu.PRIVACY_URL.begins_with("https://") and SettingsMenu.SUPPORT_URL.begins_with("https://"), "public privacy and support URLs set")
	Settings.set_language(lang)


const Fit = preload("res://tests/helpers/ui_fit.gd")


func test_phone_main_menu_keeps_a_bottom_margin() -> void:
	MSTheme.set_phone(true)
	for size: Vector2i in Fit.SIZES:
		var node: Control = (load("res://ui/menus/main_menu.tscn") as PackedScene).instantiate() as Control
		var sv: SubViewport = Fit.host(tree, node, size)
		await frames(4)
		var nav: Control = node.find_child("Menu", true, false) as Control
		check(nav != null, "main menu has no nav column")
		if nav != null:
			var bottom: float = nav.get_global_rect().end.y
			check(bottom <= float(size.y) - 24.0, "%s: nav column ends at %.0f of %d, no bottom margin" % [size, bottom, size.y])
		sv.queue_free()
		await frames(1)
	MSTheme.set_phone(false)
