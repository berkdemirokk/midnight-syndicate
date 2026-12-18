extends "res://tests/test_case.gd"
## Main menu layout: every button is at least 88 px tall, PLAY is the tallest (primary) entry, CAREER and QUICK RACE
## are there, the showroom exists with a GPU, and QUICK RACE picks an unlocked race that is not a pursuit run.

const MAIN_MENU: String = "res://ui/menus/main_menu.tscn"


func test_menu_buttons_are_touch_size_and_race_leads() -> void:
	var menu: Node = add((load(MAIN_MENU) as PackedScene).instantiate())
	await frames(2)
	for b: Button in [menu.get("_quick_btn"), menu.get("_garage_btn"), menu.get("_pursuit_btn"), menu.get("_records_btn"), menu.get("_settings_btn"), menu.get("_quit_btn")]:
		check(b.custom_minimum_size.y >= 88.0, "%s is at least 88 px tall" % b.text)
	var left := menu.get_node("Scrim_left") as TextureRect
	check(left.anchor_right >= 0.3 and left.anchor_right < 0.5 and left.mouse_filter == Control.MOUSE_FILTER_IGNORE, "menu contrast stays behind the links and leaves the car and touch input clear")
	var race: Button = menu.get("_race_btn")
	await frames(1)
	var garage: Button = menu.get("_garage_btn")
	check(race.size.x * race.size.y > garage.size.x * garage.size.y, "RACE is the biggest button (area) on the menu")
	# STREET EMPIRE main screen (owner brief 2026-11-28: "prominent PLAY action", the car in a 3D showroom):
	# PLAY is the primary and starts the featured event; CAREER and QUICK RACE are nav entries; the showroom replaces
	# the 2D light sweep and hero stage (headless runs have no GPU, so the showroom is off there).
	check(race.text == I18n.t("menu.race") and race.theme_type_variation == &"PrimaryButton", "the primary entry is PLAY")
	check((menu.get("_career_btn") as Button).text == I18n.t("menu.career"), "CAREER is on the menu")
	check((menu.get("_quick_btn") as Button).text == I18n.t("menu.quick_race"), "QUICK RACE is on the menu")
	check(menu.get("stage") != null or not MainMenu.showroom_enabled, "the selected car showroom is on the menu when a GPU is there")
	await cleanup([menu as Node])


## OFF reduced motion: every intro item is fully visible at once, with no fade to wait for.
func test_reduced_motion_off_shows_menu_items_at_once() -> void:
	var prev_motion: String = Settings.reduced_motion
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_reduced_motion("off")
	var menu: Node = add((load(MAIN_MENU) as PackedScene).instantiate())
	await frames(2)
	var items: Array = menu.get("_intro_items")
	check(items.size() > 0, "the main menu has intro items")
	for c: Control in items:
		check(c.modulate.a == 1.0, "%s is fully visible under OFF" % c.name)
	Settings.set_reduced_motion(prev_motion)
	Settings.autosave = prev_autosave
	await cleanup([menu as Node])


func test_quick_race_picks_an_unlocked_ladder_race() -> void:
	var id: String = MainMenu.quick_race_id()
	check(id != "", "QUICK RACE finds a race")
	check(GameState.is_event_unlocked(id), "%s is an unlocked race" % id)
	check(str(EventCatalog.find(id).get("track", "")) != str(EventCatalog.find(MainMenu.featured_event_id()).get("track", "")), "QUICK RACE runs on another street than PLAY: %s" % id)
	check(not bool(EventCatalog.find(id).get("pursuit", false)), "QUICK RACE never starts a pursuit run")


## The featured event shows its whole name (it wraps to a second line, no ellipsis) and the desktop district list never
## sits on the nav column.
func test_featured_name_whole_and_districts_clear_of_nav() -> void:
	var menu: Node = add((load(MAIN_MENU) as PackedScene).instantiate())
	await frames(3)
	var fname: Label = menu.find_child("FeaturedName", true, false) as Label
	check(fname != null, "featured name label missing")
	if fname != null:
		fname.text = "Istanbul Championship Grand Final"
		await frames(2)
		# 2026-12-14 (UI audit 10): the name is ONE line that shrinks to the card column; a second line grew up over the car.
		# It ellipsizes only below the shrink floor, so the card stays within its column at any language.
		check(fname.clip_text and fname.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, "the featured name ellipsizes as the last resort")
		check(fname.get_line_count() == 1, "the featured name needs %d lines" % fname.get_line_count())
		var fpx: int = fname.get_theme_font_size("font_size")
		var fits: bool = fname.get_theme_font("font").get_string_size(fname.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fpx).x <= fname.size.x + 1.0
		check(fits or fpx <= int(float(fname.get_meta("base_px")) * 0.7), "the featured name shrank to its column (%d px)" % fpx)
	var dist: Control = menu.find_child("Districts", true, false) as Control
	var nav: Control = menu.find_child("Menu", true, false) as Control
	if dist != null and nav != null and dist.visible:
		check(dist.get_global_rect().position.y >= nav.get_global_rect().end.y, "the district list overlaps the nav column")
	await cleanup([menu as Node])


## Gap 10: the phone hero car is framed in a span that runs PHONE_CAR_UNDER_CARD behind the featured card, so it stands
## larger than the bare gap allowed, and never past the screen edge.
func test_phone_hero_car_runs_behind_the_card() -> void:
	const Menu = preload("res://ui/menus/main_menu.gd")
	check(is_equal_approx(Menu.hero_right(0.6), 0.6 + Menu.PHONE_CAR_UNDER_CARD), "hero span ends past the card edge")
	check(Menu.hero_right(0.95) <= 0.98, "hero span stays on screen")
	check(Menu.PHONE_CAR_UNDER_CARD > 0.0 and Menu.PHONE_CAR_UNDER_CARD <= 0.15, "the car runs only a little behind the card")
	check(is_equal_approx(Menu.hero_fill(2556.0 / 1179.0), Menu.PHONE_CAR_GAP_FILL), "a wide phone keeps the full hero fill")
	check(Menu.hero_fill(1334.0 / 750.0) < Menu.PHONE_CAR_GAP_FILL * 0.9, "a 16:9 phone frames the car smaller, nose in frame")


## Apple rejects quit buttons: QUIT never shows on iOS (or Android), and stays on desktop.
func test_quit_hidden_on_ios_kept_on_desktop() -> void:
	check(not MainMenu.quit_allowed("iOS"), "no QUIT on iOS")
	check(not MainMenu.quit_allowed("Android"), "no QUIT on Android")
	for os_name: String in ["Windows", "macOS", "Linux"]:
		check(MainMenu.quit_allowed(os_name), "QUIT stays on " + os_name)
	var menu: Node = add((load(MAIN_MENU) as PackedScene).instantiate())
	await frames(1)
	check((menu.get("_quit_btn") as Button).visible == (MainMenu.quit_allowed(OS.get_name()) and not MSTheme.phone), "the QUIT button follows the platform rule")
	await cleanup([menu as Node])


## With one listed city there is nothing to choose: the CITIES link is hidden (release builds list Istanbul only).
func test_cities_link_needs_a_second_city() -> void:
	var menu: Node = add((load(MAIN_MENU) as PackedScene).instantiate())
	await frames(2)
	var link: Button = menu.find_child("Cities", true, false) as Button
	check(link != null and link.visible, "a debug build shows CITIES (it lists the cities in development)")
	await cleanup([menu as Node])
	CityCatalog.release_rules = true
	menu = add((load(MAIN_MENU) as PackedScene).instantiate())
	await frames(2)
	link = menu.find_child("Cities", true, false) as Button
	check(link != null and not link.visible, "CITIES is hidden when Istanbul is the only listed city")
	CityCatalog.release_rules = false
	await cleanup([menu as Node])
