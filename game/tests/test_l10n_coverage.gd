extends "res://tests/test_case.gd"
## Every track, event, district, rival and chapter string the career shows exists in all four shipped languages
## (tr, en, es, ca): no missing language (which would fall back to English), no placeholder text, and the same
## format specifiers (%s, %d, ...) in every language.

const LANGS: Array[String] = ["tr", "en", "es", "ca"]
const FREE_RACE := preload("res://core/free_race.gd")


## {lang: text} for a key: the I18n table first, then any city pack's string table. {} when no table has it.
func _entry(key: String) -> Dictionary:
	if I18n.DICT.has(key):
		return I18n.DICT[key]
	for cid: String in CityCatalog.ids():
		var strings: Dictionary = CityCatalog.manifest(cid).get("strings", {})
		if strings.has(key) and strings[key] is Dictionary:
			return strings[key]
	return {}


func _specifiers(s: String) -> Array:
	var re := RegEx.create_from_string("%%|%[-+0-9.]*[sdfvxXc]")
	var out: Array = []
	for m: RegExMatch in re.search_all(s):
		if m.get_string() != "%%":
			out.append(m.get_string().right(1))
	out.sort()
	return out


## Every career-visible key of the Istanbul ladder, its districts and the inline city events (Barcelona).
func _career_keys() -> Array[String]:
	var keys: Array[String] = []
	var add := func(k: String) -> void:
		if not k.is_empty() and not keys.has(k):
			keys.append(k)
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		var ev: Dictionary = EventCatalog.find(id)
		add.call(EventCatalog.name_key(id))
		add.call(str(ev.get("boss_rival", "")))
		add.call("place." + str(ev.get("place", "ortakoy")))
		add.call("tod." + str(ev.get("tod", "night")))
		if EventCatalog.chapter_of(id) > 0:
			add.call(EventCatalog.chapter_name_key(EventCatalog.chapter_of(id)))
		if not _entry("event.%s.brief" % id).is_empty():
			add.call("event.%s.brief" % id)
	for d: int in range(1, DistrictCatalog.count() + 1):
		add.call(DistrictCatalog.name_key(d))
		add.call(DistrictCatalog.crew_key(d))
		add.call(DistrictCatalog.leader_key(d))
	for m: Dictionary in DistrictCatalog.MILESTONES:
		add.call("milestone.%s" % str(m["id"]))
	for k: String in FREE_RACE.TRACK_NAME_KEYS.values():
		add.call(k)
	for cid: String in CityCatalog.ids():
		if str(CityCatalog.manifest(cid).get("events_source", "inline")) != "inline":
			continue
		for eid: String in CityCatalog.event_ids(cid):
			var cev: Dictionary = CityCatalog.city_event(eid)
			add.call("event.%s.name" % eid)
			if cev.get("reverse", false) and not _entry("event.%s.reverse.name" % eid).is_empty():
				add.call("event.%s.reverse.name" % eid)
			add.call(str(cev.get("boss_rival", "")))
			add.call("tod." + str(cev.get("tod", "night")))
		for ch: Dictionary in (CityCatalog.manifest(cid).get("career", {}) as Dictionary).get("chapters", []):
			add.call(str(ch.get("name_key", "")))
	return keys


func test_career_keys_have_all_four_languages() -> void:
	var keys: Array[String] = _career_keys()
	var bad: Array[String] = []
	var placeholder := RegEx.create_from_string(r"(?i)\b(todo|tbd|fixme|xxx|lorem)\b|\?\?\?")
	for key: String in keys:
		var e: Dictionary = _entry(key)
		if e.is_empty():
			bad.append("%s: no entry" % key)
			continue
		var en_spec: Array = _specifiers(str(e.get("en", "")))
		for lang: String in LANGS:
			var s: String = str(e.get(lang, "")).strip_edges()
			if s.is_empty():
				bad.append("%s:%s missing" % [key, lang])
			elif placeholder.search(s) != null:
				bad.append("%s:%s placeholder" % [key, lang])
			elif _specifiers(s) != en_spec:
				bad.append("%s:%s format specifiers differ from en" % [key, lang])
	check(bad.is_empty(), "career strings lacking a language: %s" % str(bad))
	check(keys.size() > 100, "the key walk reached the whole career (%d keys)" % keys.size())
	metric("l10n_career_keys", keys.size())


## The four new Istanbul districts (6-9) and the twelve Barcelona events are named in every language, and the
## Spanish event names are translations, not the English text copied over.
func test_new_districts_and_barcelona_events_are_named() -> void:
	for d: int in [6, 7, 8, 9]:
		for k: String in [DistrictCatalog.name_key(d), DistrictCatalog.crew_key(d), DistrictCatalog.leader_key(d)]:
			for lang: String in LANGS:
				check(not str(_entry(k).get(lang, "")).is_empty(), "district %d key %s in %s" % [d, k, lang])
	var bcn: Array[String] = CityCatalog.event_ids("barcelona")
	check(bcn.size() == 12, "Barcelona has 12 events (%d)" % bcn.size())
	for eid: String in bcn:
		var e: Dictionary = _entry("event.%s.name" % eid)
		for lang: String in LANGS:
			check(not str(e.get(lang, "")).is_empty(), "%s name in %s" % [eid, lang])
		check(str(e.get("es", "")) != str(e.get("en", "")), "%s Spanish name is translated" % eid)


## The garage's own table (GarageText.DICT) has every key in tr, en, es and ca, with the same format specifiers
## (the Catalan garage was English on screen: 1 of 26 keys had a "ca" entry).
func test_garage_text_has_all_four_languages() -> void:
	check(GarageText.DICT.size() >= 26, "the garage table was read (%d keys)" % GarageText.DICT.size())
	for key: String in GarageText.DICT:
		var e: Dictionary = GarageText.DICT[key]
		var en_spec: Array = _specifiers(str(e.get("en", "")))
		for lang: String in LANGS:
			var s: String = str(e.get(lang, "")).strip_edges()
			check(not s.is_empty(), "GarageText %s in %s" % [key, lang])
			check(_specifiers(s) == en_spec, "GarageText %s in %s keeps the en format specifiers" % [key, lang])
		if not ["garage.car_buy", "garage.class_muscle", "garage.class_gt"].has(key) and str(e.get("en", "")).length() > 5:
			check(str(e.get("ca", "")) != str(e.get("en", "")), "GarageText %s: the Catalan text is not the English one" % key)


## Every city the world screen lists names itself, its country, its tagline and its tracks in all four languages:
## es and ca showed the English Istanbul tagline and track names.
func test_city_texts_have_all_four_languages() -> void:
	for cid: String in CityCatalog.ids():
		var m: Dictionary = CityCatalog.manifest(cid)
		var texts: Dictionary = {"names": m.get("names", {}), "country_names": m.get("country_names", {})}
		if m.has("tagline"):
			texts["tagline"] = m["tagline"]
		for t: Variant in m.get("tracks", []):
			texts["track " + str((t as Dictionary).get("id", ""))] = (t as Dictionary).get("names", {})
		for what: String in texts:
			for lang: String in LANGS:
				check(not str((texts[what] as Dictionary).get(lang, "")).strip_edges().is_empty(), "%s: %s in %s" % [cid, what, lang])
