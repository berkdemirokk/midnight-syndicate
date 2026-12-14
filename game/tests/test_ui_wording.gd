extends "res://tests/test_case.gd"
## UX-10 (2026-12-14): one word for time trial and one number format for REP and cash, in all four languages.
## The Turkish career row said "Zaman Turu" in the name and "ZAMAN YARIŞI" as the mode, the wallet showed REP as "1 339"
## next to cash as "262.232".

const LANGS: Array[String] = ["tr", "en", "es", "ca"]
const WORD: Dictionary = {"tr": "zaman turu", "en": "time trial", "es": "contrarreloj", "ca": "contrarellotge"}
const BANNED: Array[String] = ["kronometre", "zamana karşı", "zaman yarışı", "time attack", "crono "]


func test_time_trial_has_one_word_per_language() -> void:
	var saved: String = Settings.language
	for lang: String in LANGS:
		Settings.set_language(lang)
		for key: String in ["menu.mode_time_trial", "career.mode.time_trial"]:
			check(I18n.t(key).to_lower() == WORD[lang], "%s: %s is '%s', the word is '%s'" % [lang, key, I18n.t(key), WORD[lang]])
		var checked: int = 0
		for i: int in EventCatalog.count():
			var id: String = EventCatalog.id_at(i)
			if not (id.contains("time_trial") or id.contains("time_attack")):
				continue
			checked += 1
			var text: String = I18n.t(EventCatalog.name_key(id)).to_lower() + " | " + (I18n.t("event.%s.brief" % id).to_lower() if I18n.has_key("event.%s.brief" % id) else "")
			check(I18n.t(EventCatalog.name_key(id)).to_lower().contains(WORD[lang]), "%s: the name of %s says '%s' (%s)" % [lang, id, WORD[lang], I18n.t(EventCatalog.name_key(id))])
			for bad: String in BANNED:
				check(not text.contains(bad), "%s: %s still says '%s' (%s)" % [lang, id, bad, text])
		check(checked >= 5, "%s: only %d time trial events found" % [lang, checked])
	Settings.set_language(saved)


func test_rep_and_cash_use_one_number_format() -> void:
	var saved: String = Settings.language
	for lang: String in LANGS:
		Settings.set_language(lang)
		for v: int in [999, 1339, 262232, 1234567]:
			var money: String = RaceHUD.money(v)
			check(money.ends_with(RaceHUD.group_int(v)), "%s: cash %s and REP %s group alike" % [lang, money, RaceHUD.group_int(v)])
	Settings.set_language("tr")
	check(RaceHUD.group_int(1339) == "1.339" and RaceHUD.money(262232) == "₺262.232", "Turkish: REP 1.339 beside cash ₺262.232")
	Settings.set_language("en")
	check(RaceHUD.group_int(1240) == "1 240" and RaceHUD.group_int(-5) == "-5", "English keeps the space grouping")
	Settings.set_language(saved)
