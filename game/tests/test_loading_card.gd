extends "res://tests/test_case.gd"
## Router loading card (D1 2026-12-07 #16): it is no longer an empty wordmark. It carries one of the driving tips in
## the player's language, picks a tip again each time it shows, and the tip fits the phone screen.

const CARD: String = "res://ui/menus/loading_card.gd"
const Fit = preload("res://tests/helpers/ui_fit.gd")


func _card(index: int) -> Control:
	var c: Control = (load(CARD) as Script).new() as Control
	c.set("tip_index", index)
	return c


func test_card_shows_a_tip_in_both_languages() -> void:
	var lang: String = Settings.language
	for l: String in ["tr", "en"]:
		Settings.set_language(l)
		for phone: bool in [true, false]:
			MSTheme.set_phone(phone)
			var size: Vector2i = Fit.SIZES[1] if phone else Fit.SIZES[0]
			var c: Control = _card(2)
			var sv: SubViewport = Fit.host(tree, c, size)
			await frames(3)
			var tip: Label = c.find_child("Tip", true, false) as Label
			check(tip != null and tip.is_visible_in_tree(), "%s phone=%s: no visible tip" % [l, str(phone)])
			if tip != null:
				check(tip.text == I18n.t(LoadingScreen.tip_keys()[2]), "%s: tip text '%s' is not tip 3" % [l, tip.text])
				var r: Rect2 = tip.get_global_rect()
				check(Rect2(Vector2.ZERO, Vector2(size)).encloses(r), "%s phone=%s: tip %s leaves the screen" % [l, str(phone), str(r)])
				check(tip.get_line_count() <= 3, "%s phone=%s: tip wraps to %d lines" % [l, str(phone), tip.get_line_count()])
			sv.queue_free()
			await frames(1)
	MSTheme.set_phone(false)
	Settings.set_language(lang)


func test_tip_is_picked_again_each_time_the_card_shows() -> void:
	var c: Control = _card(0)
	add(c)
	await frames(1)
	var tip: Label = c.find_child("Tip", true, false) as Label
	check(tip.text == I18n.t(LoadingScreen.tip_keys()[0]), "first tip wrong")
	c.visible = false
	c.set("tip_index", 4)
	c.visible = true
	check(tip.text == I18n.t(LoadingScreen.tip_keys()[4]), "showing the card again did not change the tip")
	c.set("tip_index", -1)
	c.visible = false
	c.visible = true
	check(LoadingScreen.tip_keys().map(func(k: String) -> String: return I18n.t(k)).has(tip.text), "random tip '%s' is not a known tip" % tip.text)
	await cleanup([c])
