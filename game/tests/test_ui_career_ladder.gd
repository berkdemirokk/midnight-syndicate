extends "res://tests/test_case.gd"
## Career ladder UI: four districts with the Ortakoy showcase in Arden Bay, a brief for every ladder race and an intro
## for every chapter in both languages, OWNED once a chapter's boss race is won, a track thumbnail for every event,
## and the REWARD caption of the pursuit cards.

const PROFILE: String = "user://test_ui_career_ladder_profile.json"

var _saved_path: String = ""
var _saved_language: String = "en"
var _saved_autosave: bool = true


func _begin() -> void:
	_saved_path = GameState.save_path
	_saved_language = Settings.language
	_saved_autosave = Settings.autosave
	Settings.autosave = false
	Settings.set_language("en")
	_wipe()
	GameState.open_profile(PROFILE)
	GameState.reset_profile()


func _end() -> void:
	_wipe()
	GameState.open_profile(_saved_path)
	Settings.set_language(_saved_language)
	Settings.autosave = _saved_autosave


func _wipe() -> void:
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_four_districts_with_showcase_in_arden_bay() -> void:
	check(EventSelect.DISTRICT_COUNT == 5, "five district tabs (Arden Bay, Maslak, Bosphorus, Police, Neighbourhoods)")
	check(EventSelect.DISTRICT_KEYS.size() == EventSelect.DISTRICT_COUNT, "one label per district tab")
	check(EventSelect.district_of("ortakoy_night") == EventSelect.D_ARDEN, "Ortakoy showcase sits in Arden Bay")
	var counts: Array[int] = [0, 0, 0, 0, 0]
	for i: int in EventCatalog.count():
		var d: int = EventSelect.district_of(EventCatalog.id_at(i))
		check(d >= 0 and d < EventSelect.DISTRICT_COUNT, "district in range: " + EventCatalog.id_at(i))
		if d >= 0 and d < EventSelect.DISTRICT_COUNT:
			counts[d] += 1
	var total: int = 0
	for n: int in counts:
		total += n
	check(total == EventCatalog.count(), "every event in one of the five tabs")
	check(counts[EventSelect.D_ARDEN] >= 2, "Arden Bay holds the showcase and the Neon Wharf races")
	for id: String in ["galata_duel", "yildirim_simit", "dolapdere_duel", "taksim_sprint", "nisantasi_elite"]:
		check(EventSelect.district_of(id) == EventSelect.D_NEIGHBOURHOODS, "%s sits in the Neighbourhoods tab, not Arden Bay" % id)


func test_briefs_and_chapter_intros_in_both_languages() -> void:
	_begin()
	for lang: String in ["tr", "en"]:
		Settings.set_language(lang)
		for i: int in EventCatalog.count():
			var id: String = EventCatalog.id_at(i)
			if EventCatalog.chapter_of(id) == 0 or EventCatalog.is_pursuit(id):
				continue
			var key: String = "event.%s.brief" % id
			check(I18n.has_key(key) and I18n.t(key) != key, "brief %s %s" % [lang, id])
		for ch: int in range(1, 5):
			var key: String = "chapter.%d.intro" % ch
			check(I18n.has_key(key) and I18n.t(key) != key, "chapter intro %s %d" % [lang, ch])
		var reward: String = "pursuit.reward"
		check(I18n.t(reward) != reward, "pursuit reward caption " + lang)
	_end()


func test_chapter_owned_once_its_boss_is_won() -> void:
	_begin()
	check(not EventSelect.chapter_owned(1), "chapter 1 is not owned at the start")
	GameState.record_result("overpass_duel", 100.0, 2)
	check(not EventSelect.chapter_owned(1), "a second place in the boss race does not own the chapter")
	GameState.record_result("overpass_duel", 99.0, 1)
	check(EventSelect.chapter_owned(1), "winning the chapter 1 boss owns chapter 1")
	check(not EventSelect.chapter_owned(2), "chapter 2 stays unowned")
	_end()


func test_every_event_has_a_track_thumbnail() -> void:
	for tr: String in ["city", "bogaz", "maslak"]:
		for tod: String in ["day", "sunset", "night"]:
			var p: String = "%s%s_%s.jpg" % [EventSelect.THUMB_DIR, tr, tod]
			check(ResourceLoader.exists(p), "thumbnail file " + p)
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		var p: String = EventSelect.thumb_path(id)
		check(p != "" and ResourceLoader.exists(p), "thumbnail for " + id)

