extends "res://tests/test_case.gd"
## Police run texts are shown whole in four languages at the four shipped sizes: no card line is cut on the run select,
## the detail panel there shows the full survive goal ("ESCAPE OR SURVIVE 2:30"), and the goal row of the career list
## stays inside the screen. The goal got longer on 2026-12-14 (it names both ways to win); a card line of about 690 px
## cut it off with an ellipsis, so the cards now carry the time alone.

const Fit = preload("res://tests/helpers/ui_fit.gd")
const SIZES: Array = [[Vector2i(1920, 1080), true], [Vector2i(2341, 1080), true], [Vector2i(1920, 1080), false], [Vector2i(1920, 1440), true]]
const SURVIVE_RUNS: Array[String] = ["pursuit_wharf_survive", "pursuit_maslak_survive", "pursuit_bogaz_survive"]
const LADDER_SURVIVE: String = "pursuit_harbour_chase"
const PROFILE: String = "user://test_pursuit_text_fit.json"

var _bad: Array[String] = []


func _text_px(lab: Label) -> float:
	return lab.get_theme_font("font").get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.get_theme_font_size("font_size")).x


func test_police_run_texts_are_not_cut() -> void:
	var saved_path: String = GameState.save_path
	var saved_lang: String = Settings.language
	var saved_autosave: bool = Settings.autosave
	Settings.autosave = false
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	_bad.clear()
	var cards: int = 0
	var details: int = 0
	var rows: int = 0
	for spec: Array in SIZES:
		MSTheme.set_phone(spec[1])
		for lang: String in ["tr", "en", "es", "ca"]:
			Settings.set_language(lang)
			var tag: String = "%s %s%s" % [lang, spec[0], " phone" if spec[1] else " desktop"]
			var sel: Control = (load("res://race/pursuit/pursuit_select.tscn") as PackedScene).instantiate() as Control
			var sv: SubViewport = Fit.host(tree, sel, spec[0])
			await frames(4)
			for id: String in PursuitSelect.run_ids():
				var card: Node = sel.find_child("Run_" + id, true, false)
				for l: Node in card.find_children("*", "Label", true, false):
					cards += 1
					var lab: Label = l as Label
					if _text_px(lab) > lab.size.x + 1.0:
						_bad.append("%s card %s: \"%s\" needs %.0f px of %.0f" % [tag, id, lab.text, _text_px(lab), lab.size.x])
			for id: String in SURVIVE_RUNS:
				sel.call("select", id)
				await frames(2)
				var ev: Dictionary = EventCatalog.find(id)
				var goal: String = I18n.t("pursuit.goal.survive") % [int(ev["survive_s"]) / 60, int(ev["survive_s"]) % 60]
				var rules: Label = sel.find_child("DetailRules", true, false) as Label
				details += 1
				if not rules.text.contains(goal) or rules.get_line_count() > rules.get_visible_line_count():
					_bad.append("%s detail %s: \"%s\" shows %d of %d lines" % [tag, id, rules.text, rules.get_visible_line_count(), rules.get_line_count()])
			sv.queue_free()
			await frames(1)
			var career: EventSelect = (load("res://ui/menus/event_select.tscn") as PackedScene).instantiate() as EventSelect
			var sv2: SubViewport = Fit.host(tree, career, spec[0])
			await frames(4)
			for i: int in EventCatalog.count():
				if EventCatalog.id_at(i) == LADDER_SURVIVE:
					career.select(i)
			await frames(3)
			var word: String = I18n.t("pursuit.goal.survive").get_slice("%", 0).strip_edges()
			var screen := Rect2(Vector2.ZERO, Vector2(spec[0]))
			for l: Node in career.find_children("*", "Label", true, false):
				var lab: Label = l as Label
				if lab.is_visible_in_tree() and lab.text.contains(word):
					rows += 1
					if _text_px(lab) > lab.size.x + 1.0 or not screen.encloses(lab.get_global_rect()):
						_bad.append("%s career goal: \"%s\" needs %.0f px of %.0f at %s" % [tag, lab.text, _text_px(lab), lab.size.x, lab.get_global_rect()])
			sv2.queue_free()
			await frames(1)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(saved_path)
	Settings.set_language(saved_lang)
	Settings.autosave = saved_autosave
	MSTheme.set_phone(false)
	for line: String in _bad:
		print("PURSUIT_TEXT ", line)
	check(cards >= 16 * 2 * PursuitSelect.run_ids().size(), "only %d card labels were checked" % cards)
	check(details == 16 * SURVIVE_RUNS.size(), "only %d detail panels were checked" % details)
	check(rows >= 16, "the career list showed the survive goal %d times, 16 expected (one per size and language)" % rows)
	check(_bad.is_empty(), "%d police run texts are cut (first: %s)" % [_bad.size(), "; ".join(_bad.slice(0, 2))])
