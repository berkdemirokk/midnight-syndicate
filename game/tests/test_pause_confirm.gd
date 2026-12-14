extends "res://tests/test_case.gd"
## UX-09 (2026-12-14): RESTART and QUIT TO MENU in the pause menu ask once. The first press turns the same button into
## the question for about 3 s, the second press acts; time, a focus change or closing the menu takes the question back.

const PAUSE_PATH: String = "res://ui/menus/pause_menu.tscn"


func _menu() -> PauseMenu:
	var pm: PauseMenu = add((load(PAUSE_PATH) as PackedScene).instantiate()) as PauseMenu
	return pm


func test_restart_and_quit_ask_before_they_act() -> void:
	Settings.set_language("en")
	var pm: PauseMenu = _menu()
	await frames(1)
	var hits: Dictionary = {"restart": 0, "quit": 0}
	pm.restart_requested.connect(func() -> void: hits["restart"] += 1)
	pm.quit_requested.connect(func() -> void: hits["quit"] += 1)
	pm.pause()
	for spec: Array in [["_restart_btn", "restart", "RESTART"], ["_quit_btn", "quit", "QUIT TO MENU"]]:
		var b: Button = pm.get(spec[0]) as Button
		check(b.text == spec[2], "%s starts with its plain label" % spec[1])
		b.pressed.emit()
		check(hits[spec[1]] == 0, "the first press on %s does nothing yet" % spec[1])
		check(pm.is_asking() and b.text == I18n.t("pause.%s.ask" % spec[1]) and b.text != spec[2], "%s turns into the question (%s)" % [spec[1], b.text])
		check(pm.is_paused_menu_open() and tree.paused, "%s: the menu stays open and the race stays paused while it asks" % spec[1])
		b.pressed.emit()
		check(hits[spec[1]] == 1, "the second press on %s acts" % spec[1])
		check(not pm.is_asking(), "%s: nothing asks any more" % spec[1])
		pm.pause()
	pm.resume()
	await cleanup([pm])


func test_the_question_goes_away_by_itself_and_by_moving_on() -> void:
	Settings.set_language("en")
	var pm: PauseMenu = _menu()
	await frames(1)
	var hits: Array[int] = [0]
	pm.restart_requested.connect(func() -> void: hits[0] += 1)
	pm.pause()
	pm._restart_btn.grab_focus()  # a real press focuses the button first
	pm._restart_btn.pressed.emit()
	await frames(int(PauseMenu.CONFIRM_S * 60.0) + 20)
	check(not pm.is_asking() and pm._restart_btn.text == "RESTART", "after about 3 s the question is taken back (%s)" % pm._restart_btn.text)
	pm._restart_btn.pressed.emit()
	check(hits[0] == 0, "a press after the time is a first press again")
	pm._settings_btn.grab_focus()  # the pad or keyboard moves on
	check(not pm.is_asking() and pm._restart_btn.text == "RESTART", "moving the focus away takes the question back")
	pm._quit_btn.pressed.emit()
	pm._restart_btn.pressed.emit()
	check(hits[0] == 0 and pm._quit_btn.text == "QUIT TO MENU" and pm._restart_btn.text != "RESTART", "asking on one button ends the question on the other")
	pm.resume()
	check(not pm.is_asking() and pm._restart_btn.text == "RESTART", "closing the menu takes the question back")
	await cleanup([pm])


func test_the_question_fits_its_button_in_four_languages() -> void:
	var bad: Array[String] = []
	for lang: String in ["tr", "en", "es", "ca"]:
		Settings.set_language(lang)
		for phone: bool in [true, false]:
			MSTheme.set_phone(phone)
			var pm: PauseMenu = _menu()
			await frames(2)
			pm.pause()
			for spec: Array in [["_restart_btn", "pause.restart.ask"], ["_quit_btn", "pause.quit.ask"]]:
				var b: Button = pm.get(spec[0]) as Button
				check(I18n.has_key(spec[1]) and I18n.t(spec[1]) != I18n.t(spec[1].replace(".ask", "")), "%s has its own text in %s" % [spec[1], lang])
				b.pressed.emit()
				await frames(2)
				var font: Font = b.get_theme_font("font")
				var px: int = b.get_theme_font_size("font_size")
				var w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				if w > b.size.x - 2.0 * MSTheme.px(MSTheme.SP_L):
					bad.append("%s %s %s: %.0f px of %.0f" % [lang, "phone" if phone else "desktop", b.text, w, b.size.x])
				pm._disarm()
			pm.resume()
			await cleanup([pm])
	MSTheme.set_phone(false)
	Settings.set_language("en")
	check(bad.is_empty(), "questions wider than their button: %s" % "; ".join(bad))
