extends "res://tests/test_case.gd"
## Flight log: the abnormal end rule, list limits, the report text and a corrupt file. Pure functions, no display.

const FL: GDScript = preload("res://core/flight_log.gd")


func test_abnormal_only_after_foreground() -> void:
	check(FL.is_abnormal({"state": "foreground"}), "foreground at next start = abnormal end")
	check(not FL.is_abnormal({"state": "background"}), "background is not abnormal")
	check(not FL.is_abnormal({"state": "quit"}), "clean quit is not abnormal")
	check(not FL.is_abnormal({}), "no previous session is not abnormal")


func test_only_interrupted_boot_or_menu_get_lightweight_menu() -> void:
	check(FL.interrupted_menu({"state": "foreground", "screen": ""}), "interrupted boot")
	check(FL.interrupted_menu({"state": "foreground", "screen": "res://ui/menus/main_menu.tscn"}), "interrupted menu")
	check(not FL.interrupted_menu({"state": "background", "screen": ""}), "normal suspension")
	check(not FL.interrupted_menu({"state": "foreground", "screen": "res://race/race_scene.tscn"}), "race interruption")


func test_begin_session_moves_only_abnormal() -> void:
	var d: Dictionary = FL.begin_session({"session": {"state": "foreground", "screen": "res://a.tscn"}, "abnormal": [], "races": [], "screens": []})
	check((d["abnormal"] as Array).size() == 1 and d["session"].is_empty(), "foreground session is listed and the session is cleared")
	d = FL.begin_session({"session": {"state": "quit"}, "abnormal": [], "races": [], "screens": []})
	check((d["abnormal"] as Array).is_empty(), "quit session is not listed")


func test_list_limits() -> void:
	var l: Array = []
	for i: int in 20:
		l = FL.trim(l, i, FL.KEEP_SCREENS)
	check(l.size() == FL.KEEP_SCREENS and l[0] == 8 and l[-1] == 19, "keeps the newest 12 screens")
	var ab: Array = []
	for i: int in 9:
		ab = FL.trim(ab, {"n": i}, FL.KEEP_ABNORMAL)
	check(ab.size() == 5 and ab[0]["n"] == 4, "keeps the newest 5 abnormal ends")


func test_report_has_key_lines_and_is_short() -> void:
	var races: Array = []
	for i: int in 10:
		races = FL.trim(races, FL.race_record({"event": "e%d" % i, "frames": 600, "sum_ms": 10000.0, "slow": 30, "hitch": 2, "max_ms": 70.0}), FL.KEEP_RACES)
	var d: Dictionary = {"session": {"build": "abc12345 main run 9", "model": "iPhone17,3", "os": "iOS 26", "state": "foreground"},
		"abnormal": [{"state": "foreground", "screen": "res://world/race.tscn", "up_s": 321, "static_mb": 900}], "races": races, "screens": [{"p": "res://ui/menus/main_menu.tscn", "ms": 410}]}
	var t: String = FL.report_text(d)
	check(t.contains("abc12345") and t.contains("iPhone17,3"), "build and device")
	check(t.contains("ABNORMAL ENDS") and t.contains("race.tscn") and t.contains("up 321s"), "abnormal end with screen and uptime")
	check(t.contains("avg 60 fps") or t.contains("avg 60.0 fps"), "race average fps from frames and time")
	check(t.contains("main_menu.tscn 410 ms"), "screen change time")
	check(t.split("\n").size() <= FL.REPORT_LINES, "at most 60 lines")


func test_corrupt_or_missing_file_starts_empty() -> void:
	for bad: String in ["", "{not json", "[1,2]", "42", "{\"session\": 5, \"races\": \"x\"}"]:
		var d: Dictionary = FL.parse(bad)
		check(d["session"].is_empty() and (d["races"] as Array).is_empty() and (d["abnormal"] as Array).is_empty(), "empty log for: " + bad)
	check(FL.report_text(FL.parse("garbage")).begins_with("FLIGHT LOG"), "report of an empty log still works")


func test_abnormal_end_retains_finish_checkpoint_and_memory() -> void:
	var finish := {"last": "saved", "save_ms": 3.25, "samples": [{"process_mb": 890, "thermal": 2}]}
	var prev := {"state": "foreground", "finish": finish}
	var d: Dictionary = FL.begin_session(FL.parse(JSON.stringify({"session": prev})))
	var report: String = FL.report_text(d)
	check(report.contains("saved") and report.contains("3.25"), "last completed finish action and save duration")
	check(report.contains("890") and report.contains("thermal"), "memory and heat survive relaunch")
