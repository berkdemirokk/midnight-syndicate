extends "res://tests/test_case.gd"
## UX-07 (2026-12-14): nothing in a career card ends in an ellipsis at the phone sizes in four languages, and a locked card
## carries a short line (stars or REP needed) at the card's normal size instead of the whole sentence set at 60 %.

const Fit = preload("res://tests/helpers/ui_fit.gd")
const PROFILE: String = "user://test_career_row_text.json"
const SELECT: String = "res://ui/menus/event_select.tscn"
const NOTCH: Vector4 = Vector4(162.0, 0.0, 162.0, 58.0)  ## 2556x1179 notch and home bar at the 1080 canvas
const PHONE_SIZES: Array = [[Vector2i(1920, 1080), false], [Vector2i(2341, 1080), true]]  ## 1334x750 and 2556x1179 in the 1080 canvas
var _bad: Array[String] = []


func _text_w(l: Label) -> float:
	return l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x


func _scan(screen: EventSelect, tag: String) -> int:
	var seen: int = 0
	var base: int = MSTheme.font_px(MSTheme.px(EventSelect.INFO_PX))
	for i: int in screen.get_row_count():
		var b: Button = screen._row_btns[i]
		if not b.is_visible_in_tree():
			continue
		seen += 1
		var id: String = EventCatalog.id_at(i)
		var name_l: Label = screen._row_name[i]
		var info_l: Label = screen._row_info[i]
		if _text_w(name_l) > name_l.size.x + 1.0:
			_bad.append("%s name %s \"%s\" needs %.0f of %.0f px" % [tag, id, name_l.text, _text_w(name_l), name_l.size.x])
		if _text_w(info_l) > info_l.size.x + 1.0:
			_bad.append("%s info %s \"%s\" needs %.0f of %.0f px" % [tag, id, info_l.text, _text_w(info_l), info_l.size.x])
		for l: Label in [name_l, info_l]:  # nothing below the 11 pt phone floor (30 px at the 1080 canvas)
			if l.get_theme_font_size("font_size") < MSTheme.FONT_FLOOR_PX:
				_bad.append("%s %s \"%s\" is set at %d px, under the %d px floor" % [tag, id, l.text, l.get_theme_font_size("font_size"), MSTheme.FONT_FLOOR_PX])
		if not GameState.is_event_unlocked(id) and info_l.get_theme_font_size("font_size") < base:
			_bad.append("%s locked line %s is set at %d px, the card's size is %d" % [tag, id, info_l.get_theme_font_size("font_size"), base])
	return seen


func _run(starred: bool) -> int:
	var views: int = 0
	if starred:
		for i: int in EventCatalog.count():
			GameState.record_result(EventCatalog.id_at(i), 60.0, 1, 5000.0)
	for spec: Array in PHONE_SIZES:
		MSTheme.set_phone(true)
		MSTheme.safe_override = NOTCH if spec[1] else Vector4.ZERO
		for lang: String in ["tr", "en", "es", "ca"]:
			Settings.set_language(lang)
			var screen: EventSelect = (load(SELECT) as PackedScene).instantiate() as EventSelect
			var sv: SubViewport = Fit.host(tree, screen, spec[0])
			await frames(4)
			for d: int in EventSelect.DISTRICT_COUNT:
				screen.select_district(d)
				await frames(4)
				var tag: String = "%s %s %s d%d" % [lang, spec[0], "starred" if starred else "fresh", d]
				views += 1 if _scan(screen, tag) > 0 else 0
			sv.queue_free()
			await frames(1)
	MSTheme.safe_override = Vector4.ZERO
	return views


func test_no_career_card_text_ends_in_an_ellipsis() -> void:
	var saved_path: String = GameState.save_path
	var saved_lang: String = Settings.language
	var saved_autosave: bool = Settings.autosave
	Settings.autosave = false
	_bad.clear()
	var views: int = 0
	for starred: bool in [false, true]:
		GameState.open_profile(PROFILE)
		GameState.reset_profile()
		views += await _run(starred)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(saved_path)
	Settings.set_language(saved_lang)
	Settings.autosave = saved_autosave
	MSTheme.set_phone(false)
	for line: String in _bad:
		print("CAREER_TEXT ", line)
	check(views == 2 * 2 * 4 * EventSelect.DISTRICT_COUNT, "%d of 80 district views had rows" % views)
	check(_bad.is_empty(), "%d career card texts are cut (first: %s)" % [_bad.size(), "; ".join(_bad.slice(0, 4))])


func test_locked_lines_are_short_and_the_sentence_stays_in_the_detail() -> void:
	var saved_lang: String = Settings.language
	for lang: String in ["tr", "en", "es", "ca"]:
		Settings.set_language(lang)
		check(I18n.t("career.lock.star") != "career.lock.star" and I18n.t("career.lock.star").length() <= 18, "%s: the star line is short (%s)" % [lang, I18n.t("career.lock.star")])
		check((I18n.t("career.lock.rep") % "1 200").length() <= 20, "%s: the REP line is short (%s)" % [lang, I18n.t("career.lock.rep")])
		check(I18n.t("career.lock.rep").contains("%s") and I18n.t("career.lock.rep").contains("REP") or lang == "tr", "%s: the REP line carries the number" % lang)
		check(EventSelect.lock_reason("wharf_sprint").length() > EventSelect.lock_short("wharf_sprint").length(), "%s: the detail keeps the longer sentence" % lang)
	Settings.set_language(saved_lang)
