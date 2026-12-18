extends "res://tests/test_case.gd"
## Round 6 feel items on the results screen and the first launch (DIRECTIVE #054): the whole first payout and the wallet, the
## next event named at the lead button, the missing star named with the gap, first launch straight to onboarding.
## Every test uses its own user:// profile on the GameState autoload and restores the real one afterwards.

const RESULTS: String = "res://ui/menus/results_screen.tscn"
const FIRST_RACE: String = "ortakoy_night"
const MENU: String = "res://ui/menus/main_menu.tscn"
const ONBOARDING: String = "res://ui/menus/onboarding.tscn"


func _wipe(path: String) -> void:
	for p: String in [path, path + ".bak", path + ".tmp", path + ".bak.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _rows(player_pos: int, gap: float) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for i: int in 3:
		var pos: int = i + 1
		rows.append({"name": "Rival %d" % pos, "position": pos, "total_time": 55.0 + (gap if pos > 1 else 0.0) + float(maxi(pos - 2, 0)) * 2.0,
			"best_lap": 55.0, "is_player": pos == player_pos})
	return rows


## Fresh profile, the first race finished P2: returns the rewards and keeps the profile open for the screen.
func _first_race(path: String, position: int) -> Dictionary:
	_wipe(path)
	GameState.open_profile(path)
	return GameState.record_result(FIRST_RACE, 55.0, position)


func _screen(rewards: Dictionary, rows: Array[Dictionary]) -> ResultsScreen:
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	add(screen)
	await frames(2)
	screen.set_event_id(FIRST_RACE)
	screen.show_results(rows, rewards)
	await frames(2)
	return screen


func screen_cash(screen: ResultsScreen) -> int:
	return int(screen.intro.get("_cash")) if screen.intro != null else -1


func test_first_payout_counts_the_whole_sum_and_names_the_wallet() -> void:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true)}
	var path: String = "user://test_results_feel_a.json"
	var rewards: Dictionary = _first_race(path, 2)
	var race_cash: int = int(rewards["cash"])
	var goal_cash: int = 0
	for id: String in GameState.goals_unclaimed():
		goal_cash += ResultsScreen.GOALS.reward(id)
	check(int(rewards.get("first_bonus", 0)) == GameState.FIRST_RACE_BONUS, "the first race pays its bonus")
	check(goal_cash > 0, "the podium goal is waiting to be claimed (%d)" % goal_cash)
	var screen: ResultsScreen = await _screen(rewards, _rows(2, 0.02))
	var total: int = race_cash + GameState.FIRST_RACE_BONUS + goal_cash
	metric("first_payout_race_cash", race_cash)
	metric("first_payout_total", total)
	check(screen.intro != null, "the reward sequence runs")
	check(int(screen.intro.get("_cash")) == total, "the reward sequence counts %d (race %d + bonus %d + goals %d), has %d" % [total, race_cash, GameState.FIRST_RACE_BONUS, goal_cash, int(screen.intro.get("_cash"))])
	check(not screen._toast.visible, "bonus panel stays clear of the intro")
	await frames(60 * 4)  # the board's own count-up has finished
	check(screen._toast.visible, "bonus panel appears with the board")
	check(screen.get_reward_text()["cash"] == RaceHUD.money(total), "the board shows the whole payout %s, has %s" % [RaceHUD.money(total), screen.get_reward_text()["cash"]])
	check(screen.get_wallet_text() == I18n.t("results.wallet") % RaceHUD.money(GameState.get_cash()), "the wallet line shows the cash after the goal was claimed: %s" % screen.get_wallet_text())
	check(GameState.get_cash() == GameState.STARTER_CASH + total, "the wallet is the starter cash plus the whole payout (%d)" % GameState.get_cash())
	await cleanup([screen])
	# race 2: race cash only, no bonus; the wallet moves with it
	var r2: Dictionary = GameState.record_result("wharf_sprint", 60.0, 1)
	var wallet_before: int = GameState.get_cash()  # the race is recorded; the screen adds only what it claims (goals, milestones)
	var s2: ResultsScreen = await _screen(r2, _rows(1, 0.5))
	check(not r2.has("first_bonus"), "no second bonus")
	var claimed: int = GameState.get_cash() - wallet_before
	check(screen_cash(s2) == int(r2["cash"]) + claimed, "race 2 counts its race cash %d plus what the screen claimed %d, has %d" % [int(r2["cash"]), claimed, screen_cash(s2)])
	await cleanup([s2])
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	_wipe(path)


func test_next_event_line_and_the_missing_star() -> void:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true)}
	var path: String = "user://test_results_feel_b.json"
	var rewards: Dictionary = _first_race(path, 2)
	var screen: ResultsScreen = await _screen(rewards, _rows(2, 0.02))
	var variants: Array = ResultsScreen.next_event_variants("wharf_sprint")
	var full: String = " ".join(PackedStringArray(variants[0]))
	check(screen.get_next_event_id() == "wharf_sprint", "a podium opens the next race")
	check(full.contains("+" + RaceHUD.money(GameState.win_cash("wharf_sprint"))), "the fullest layout names the win cash")
	check(full.contains(I18n.t("place.galata")) and full.contains(I18n.t("tod.day")) and full.contains(I18n.t(EventCatalog.name_key("wharf_sprint"))), "and the name, place and time of day")
	var shown: String = screen.get_next_info_text()
	check(shown == "" or shown.contains(I18n.t(EventCatalog.name_key("wharf_sprint"))), "what is shown names the race: '%s'" % shown)
	check(screen.get_subtitle_text() == I18n.t("results.third_star"), "2 stars on a ladder race name the 3rd: %s" % screen.get_subtitle_text())
	var suffix: HudText = screen.get("_hero_suffix")
	check(suffix.text.contains(ResultsScreen.fmt_gap(0.02)), "second within 0.5 s shows the gap next to the place: '%s'" % suffix.text)
	await cleanup([screen])
	# 2nd by 1.5 s: the star is named, no gap
	var s2: ResultsScreen = await _screen(rewards, _rows(2, 1.5))
	check(s2.get_subtitle_text() == I18n.t("results.third_star"), "the 3rd star is named at any gap")
	check(not (s2.get("_hero_suffix") as HudText).text.contains("+"), "no gap beyond 0.5 s")
	await cleanup([s2])
	# a win: 3 stars, nothing to name
	var r1: Dictionary = GameState.record_result(FIRST_RACE, 54.0, 1)
	var s3: ResultsScreen = await _screen(r1, _rows(1, 0.5))
	check(s3.get_subtitle_text() != I18n.t("results.third_star"), "3 stars: no hint")
	check(not (s3.get("_hero_suffix") as HudText).text.contains("+"), "a win shows no gap")
	await cleanup([s3])
	# four languages carry the new strings, none empty
	for key: String in ["results.wallet", "results.third_star"]:
		for lang: String in ["en", "tr", "es", "ca"]:
			check(not str((I18n.DICT[key] as Dictionary).get(lang, "")).is_empty(), "%s has %s" % [key, lang])
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	_wipe(path)


func test_first_launch_goes_straight_to_onboarding_without_building_the_menu() -> void:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true)}
	var path: String = "user://test_results_feel_c.json"
	_wipe(path)
	GameState.open_profile(path)  # fresh: not onboarded
	var calls: Array = []
	var menu: Node = (load(MENU) as PackedScene).instantiate()
	menu.set("nav", func(scene: String, _params: Dictionary) -> void: calls.append(scene))
	var prev: Node = tree.current_scene
	tree.change_scene_to_node(menu)  # the menu is the running scene while _ready runs, as at app start
	await frames(3)
	check(tree.current_scene == menu, "the menu is the running scene")
	check(calls == [ONBOARDING], "first launch asks for onboarding once (%s)" % str(calls))
	check(menu.get_child_count() == 0, "and the menu built nothing (%d children: no backdrop, stage, scrims or foreground)" % menu.get_child_count())
	check(menu.get("_race_btn") == null, "no foreground")
	menu.queue_free()
	await frames(2)
	if prev != null:
		tree.current_scene = prev
	# an onboarded player gets the whole menu
	GameState.set_onboarded()
	var menu2: Node = (load(MENU) as PackedScene).instantiate()
	var calls2: Array = []
	menu2.set("nav", func(scene: String, _params: Dictionary) -> void: calls2.append(scene))
	tree.change_scene_to_node(menu2)
	await frames(3)
	check(calls2.is_empty(), "an onboarded player is not redirected")
	check(menu2.get_child_count() > 3, "the menu is built for an onboarded player")
	menu2.queue_free()
	await frames(2)
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	_wipe(path)


## No text overflow: the next-event line stays on screen and clear of the buttons, the wallet and the place with its gap stay
## inside the hero column, in four languages on three phone sizes.
func test_new_lines_fit_on_phone_sizes() -> void:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true)}
	var lang: String = Settings.language
	var path: String = "user://test_results_feel_d.json"
	var rewards: Dictionary = _first_race(path, 2)
	var win0: Vector2i = tree.root.size
	MSTheme.set_phone(true)
	for size: Vector2 in [Vector2(1334, 750), Vector2(1704, 786), Vector2(2556, 1179)]:
		for l: String in ["tr", "en", "es", "ca"]:
			Settings.language = l
			tree.root.size = Vector2i(size)  # the screen sizes itself to the window, as on the phone
			var host: Control = null
			var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
			add(screen)
			await frames(3)
			screen.set_event_id(FIRST_RACE)
			screen.show_results(_rows(2, 0.02), rewards.duplicate())
			await frames(4)
			var tag: String = "%s %dx%d (canvas %dx%d)" % [l, int(size.x), int(size.y), int(screen.size.x), int(screen.size.y)]
			var info: HudText = screen.get("_next_info")
			var info2: HudText = screen.get("_next_info2")
			var wallet: HudText = screen.get("_wallet_tag")
			var suffix: HudText = screen.get("_hero_suffix")
			var slot: Rect2 = (screen.get("_reward_slot") as Control).get_global_rect()
			var host_r: Rect2 = screen.get_global_rect()  # the canvas the stretch gives this window
			check(slot.size.x > 200.0, "%s: the screen has a real layout (hero column %.0f wide)" % [tag, slot.size.x])
			check(wallet.text != "" and wallet.pos.x + wallet.width() <= slot.end.x + 1.0, "%s: the wallet line ends inside the hero column (%.0f of %.0f)" % [tag, wallet.pos.x + wallet.width(), slot.end.x])
			check(wallet.pos.y + wallet.height() <= slot.end.y + 1.0, "%s: the wallet row ends inside the hero column" % tag)
			check(suffix.pos.x + suffix.width() <= slot.end.x + 1.0, "%s: the place and its gap end inside the hero column (%.0f of %.0f)" % [tag, suffix.pos.x + suffix.width(), slot.end.x])
			if info.pos.x > -1000.0:
				var r := Rect2(info.pos, Vector2(info.width(), info.height()))
				if info2.text != "":
					r = r.merge(Rect2(info2.pos, Vector2(info2.width(), info2.height())))
				metric("next_line_" + tag.replace(" ", "_"), screen.get_next_info_text().replace("\n", " / "))
				check(host_r.encloses(r), "%s: the next-event line is on screen (%s)" % [tag, str(r)])
				for b: Button in (screen.get("_buttons") as Array):
					if b.visible:
						check(not r.intersects(b.get_global_rect()), "%s: the next-event line is clear of the %s button" % [tag, b.text])
			else:
				metric("next_line_hidden_" + tag.replace(" ", "_"), 1)
				check(size.x < 1500.0, "%s: the next-event line may only be left out on the narrow phone" % tag)
			await cleanup([screen])
	tree.root.size = win0
	MSTheme.set_phone(false)
	Settings.language = lang
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	_wipe(path)
