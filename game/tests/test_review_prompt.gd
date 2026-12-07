extends "res://tests/test_case.gd"
## Rating request rules (ROADMAP step 8): the system sheet only after a win, never before MIN_WINS wins, once per app
## version and MIN_DAYS apart; the Settings Rate row stays hidden until the App Store id exists. No sheet on desktop.

const SCRATCH: String = "user://test_review_prompt.cfg"
const DAY: float = 86400.0


func _wipe() -> void:
	if FileAccess.file_exists(SCRATCH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH))


func test_review_rules() -> void:
	var saved: String = ReviewPrompt.state_path
	ReviewPrompt.state_path = SCRATCH
	_wipe()
	var now: float = 1_800_000_000.0
	var w: int = ReviewPrompt.MIN_WINS
	check(not ReviewPrompt.should_ask(false, w + 5, now, "1.0"), "a loss never asks")
	check(not ReviewPrompt.should_ask(true, w - 1, now, "1.0"), "the first wins never ask")
	check(ReviewPrompt.should_ask(true, w, now, "1.0"), "a win after MIN_WINS asks when never asked")
	ReviewPrompt._remember(now, "1.0")
	check(not ReviewPrompt.should_ask(true, w + 1, now + 400.0 * DAY, "1.0"), "never twice in one app version")
	check(not ReviewPrompt.should_ask(true, w + 1, now + (ReviewPrompt.MIN_DAYS - 1.0) * DAY, "1.1"), "a new version waits MIN_DAYS")
	check(ReviewPrompt.should_ask(true, w + 1, now + ReviewPrompt.MIN_DAYS * DAY, "1.1"), "a new version after MIN_DAYS asks")
	check(not ReviewPrompt.available(), "no system sheet without the iOS plugin")
	check(not ReviewPrompt.after_race(true, w + 9), "after_race does nothing on desktop")
	check(ReviewPrompt.write_review_url() == "" or ReviewPrompt.write_review_url().begins_with("https://apps.apple.com/app/id"), "write-review link shape")
	_wipe()
	ReviewPrompt.state_path = saved


func test_settings_rate_row_follows_store_id() -> void:
	var menu: SettingsMenu = add((load("res://ui/menus/settings_menu.tscn") as PackedScene).instantiate()) as SettingsMenu
	await frames(2)
	var rate: Button = menu.find_child("Rate", true, false) as Button
	check(rate != null, "Settings About has a Rate row")
	check(rate != null and rate.visible == (ReviewPrompt.APP_STORE_ID != ""), "Rate shows only with the App Store id")
	check(rate != null and rate.custom_minimum_size.y >= MSTheme.px(44.0) - 1.0, "Rate is a touch-size row")
	await cleanup([menu])
