extends "res://tests/test_case.gd"
## Results screen, phone layout: a level-up XP line wider than the narrow reward panel splits ("LEVEL UP" moves
## to the subtitle under the title) and the text block never reaches into the stars (they move up beside the place). Found on the 2868x1320 store
## results frame, 2026-11-29: the XP line ran past the panel and the stars sat on top of it.

const RESULTS: String = "res://ui/menus/results_screen.tscn"
const REWARDS: Dictionary = {"cash": 13200, "rep": 150, "stars": 3, "xp": 150, "level": 2, "level_up": true, "new_best": true}


func _open(phone: bool, lang: String, rewards: Dictionary) -> ResultsScreen:
	Settings.language = lang
	MSTheme.set_phone(phone)
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	add(screen)
	await frames(2)
	screen.set_event_id("ortakoy_night")
	var rows: Array[Dictionary] = [{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 20.0, "is_player": true}]
	screen.show_results(rows, rewards)
	screen.visible = true
	await frames(4)
	return screen


func test_level_up_line_fits_the_panel() -> void:
	var lang: String = Settings.language
	for phone: bool in [true, false]:
		for l: String in ["tr", "en"]:
			var tag: String = "%s %s" % ["phone" if phone else "desktop", l]
			var screen: ResultsScreen = await _open(phone, l, REWARDS)
			var xp: HudText = screen.get("_xp_tag") as HudText
			var slot_r: Rect2 = (screen.get("_reward_slot") as Control).get_global_rect()
			var level_up: String = I18n.t("results.level_up")
			check(screen.get_xp_text().contains(level_up), "%s: the whole line is still what the screen reports" % tag)
			check(xp.pos.x + xp.width() <= slot_r.end.x + 1.0, "%s: the XP line ends inside the panel (%.0f + %.0f, panel ends %.0f)" % [tag, xp.pos.x, xp.width(), slot_r.end.x])
			check(xp.pos.y + xp.height() <= slot_r.end.y + 1.0, "%s: the XP row ends inside the panel (%.0f, panel ends %.0f)" % [tag, xp.pos.y + xp.height(), slot_r.end.y])
			# a five-digit payout: the cash and REP pair shrinks to the column instead of running into the table
			var rep: HudText = screen.get("_rep_val") as HudText
			var rep_end: float = rep.pos.x + float(screen.get("_rep_final_w")) * float(rep.size_px) / float(screen.get("_reward_px"))
			check(rep_end <= slot_r.end.x + 1.0, "%s: the final REP value ends inside the panel (%.0f, panel ends %.0f)" % [tag, rep_end, slot_r.end.x])
			var best: HudText = screen.get("_best_tag") as HudText
			check(best.pos.x + best.width() <= slot_r.end.x + 1.0, "%s: NEW BEST ends inside the panel" % tag)
			check(xp.text.contains(level_up) != screen.get_subtitle_text().contains(level_up), "%s: LEVEL UP shows once, in the XP line or in the subtitle (xp '%s', subtitle '%s')" % [tag, xp.text, screen.get_subtitle_text()])
			await cleanup([screen])
	MSTheme.set_phone(false)
	Settings.language = lang


func test_online_dnf_cannot_win_or_show_offline_payouts() -> void:
	var screen := add((load(RESULTS) as PackedScene).instantiate()) as ResultsScreen
	var rows: Array[Dictionary] = [{"name": "Ada", "dnf": true, "position": 1, "is_player": true, "total_time": 0.0}]
	screen.show_results(rows, {"online": true})
	check(not screen._victory and screen._hero_place == 0, "first DNF cannot be a winner")
	check(screen._row_texts[0][2].text == I18n.t("net.dnf") and screen._row_texts[0][3].text.is_empty(), "DNF must not display a time or gap")
	check(screen.intro == null and not screen._cash_val.visible and not screen._rep_val.visible, "no offline prize sequence")
	check(screen._primary == screen._menu_btn and not screen._retry_btn.visible and not screen._next_btn.visible, "online result leaves via the menu")
	await cleanup([screen])


func test_no_level_up_is_plain() -> void:
	var lang: String = Settings.language
	var plain: Dictionary = REWARDS.merged({"level_up": false}, true)
	var screen: ResultsScreen = await _open(true, "en", plain)
	check(not screen.get_subtitle_text().contains(I18n.t("results.level_up")), "no level up: nothing about it in the subtitle")
	check((screen.get("_xp_tag") as HudText).text == screen.get_xp_text(), "no level up: the row shows the whole line")
	await cleanup([screen])
	MSTheme.set_phone(false)
	Settings.language = lang


## Over the finish orbit the reward sequence stands in the left half, clear of the notch. REP and the level-up line shared one
## row that was wider than this half: the first win of the career read "150 REP" with its plus sign cut off at the screen edge.
func test_reward_sequence_stays_on_screen() -> void:
	var lang: String = Settings.language
	for phone: bool in [true, false]:
		for l: String in ["tr", "en", "es", "ca"]:
			Settings.language = l
			MSTheme.set_phone(phone)
			var host := Control.new()
			host.size = Vector2(2556, 1179) if phone else Vector2(1920, 1080)
			add(host)
			var intro := ResultsIntro.new()
			intro.setup(1, "", I18n.t("results.level_up"), 3, 113200, 150, ResultsScreen.xp_text(REWARDS), true)
			host.add_child(intro)
			await frames(3)
			intro.settle()
			for lb: Label in [intro.place_label, intro.sub_label, intro.cash_label, intro.rep_label, intro.xp_label]:
				var r: Rect2 = lb.get_global_rect()
				var half: float = lb.get_theme_font("font").get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lb.get_theme_font_size("font_size")).x * 0.5
				var x: float = r.get_center().x
				check(x - half >= host.size.x * 0.06 and x + half <= host.size.x * ResultsIntro.TEXT_SPAN_OVER_RACE and r.position.y >= 0.0 and r.end.y <= host.size.y,
					"%s %s: '%s' stays clear of the notch, the car and the edges (x %.0f to %.0f, y %.0f to %.0f in %s)" % ["phone" if phone else "desktop", l, lb.text, x - half, x + half, r.position.y, r.end.y, host.size])
			await cleanup([host])
	MSTheme.set_phone(false)
	Settings.language = lang
