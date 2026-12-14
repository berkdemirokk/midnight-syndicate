extends "res://tests/test_case.gd"
## Router loading card (D1 2026-12-07 #16): it is no longer an empty wordmark. It carries one of the driving tips in
## the player's language, picks a tip again each time it shows, and the tip fits the phone screen.

const CARD: String = "res://ui/menus/loading_card.gd"
const LoadingCardScript = preload("res://ui/menus/loading_card.gd")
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


## The card names the event a goto leads to (a race behind the loading screen, or a career "event" id) and shows the
## real load progress the router feeds it; a plain menu goto shows neither.
func test_card_names_the_event_and_shows_progress() -> void:
	var lang: String = Settings.language
	Settings.set_language("en")
	var c: Control = _card(0)
	add(c)
	await frames(1)
	var ev_label: Label = c.find_child("Event", true, false) as Label
	var bar: Control = c.find_child("Progress", true, false) as Control
	var want: String = I18n.t(EventCatalog.name_key("ortakoy_night"))
	c.call("show_for", {"event": "ortakoy_night"})
	check(ev_label.visible and ev_label.text == want, "career goto: event '%s', want '%s'" % [ev_label.text, want])
	var race: Dictionary = LoadingScreen.params_for("res://x.tscn", {RaceScene.CONFIG_PARAM: EventCatalog.config_for("ortakoy_night")})
	check(LoadingCardScript.event_name(race) == want, "race goto names the event: '%s'" % LoadingCardScript.event_name(race))
	check(not bar.visible, "no bar before the first progress")
	c.call("set_progress", 0.5)
	var fill: Control = bar.get_child(0) as Control
	check(bar.visible and is_equal_approx(fill.size.x, bar.custom_minimum_size.x * 0.5), "bar fill %.0f of %.0f at 50%%" % [fill.size.x, bar.custom_minimum_size.x])
	c.call("show_for", {})
	check(not ev_label.visible and not bar.visible, "menu goto: no event line, no bar")
	check(LoadingCardScript.event_name({"event": "no_such_event"}) == "", "unknown event id gives no name")
	await cleanup([c])
	Settings.set_language(lang)


## Gap 10: the event's track frame fills the screen behind the card text, dimmed under a shade; a goto without an
## event shows no art. The race loading screen builds the same art from its race config.
func test_key_art_shows_the_event_track() -> void:
	var c: Control = _card(0)
	add(c)
	await frames(1)
	var art: TextureRect = c.find_child("Art", true, false) as TextureRect
	check(art != null, "card has a key art slot")
	c.call("show_for", {"event": "ortakoy_night"})
	check(art.visible and art.texture != null, "career goto shows the track frame")
	check(art.texture.resource_path == LoadingCardScript.art_path("ortakoy_night"), "art is the event's picture: %s" % art.texture.resource_path)
	check(art.texture.resource_path.get_file() == EventSelect.thumb_path("ortakoy_night").get_file(), "same district and hour as its career card")
	check(art.texture.get_width() >= 1600, "sharp on a full screen: %d px wide" % art.texture.get_width())
	check(art.find_child("Shade", false, false) != null, "the art is shaded so the text reads")
	c.call("show_for", {})
	check(not art.visible, "menu goto: no key art")
	await cleanup([c])
	var standalone: Control = LoadingCardScript.key_art("ortakoy_night", true)
	check((standalone.get_node("Art") as TextureRect).texture != null, "race loading screen art from the event id")
	var empty: Control = LoadingCardScript.key_art("", true)
	check(not (empty.get_node("Art") as TextureRect).visible, "no event: hidden")
	standalone.free()
	empty.free()
