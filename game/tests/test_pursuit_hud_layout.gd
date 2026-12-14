extends "res://tests/test_case.gd"
## Police HUD layout on a phone with a notch (UX-03, 2026-12-14): the radar starts right of the Dynamic Island, not under it.

const NOTCH: Vector4 = Vector4(162.0, 0.0, 162.0, 58.0)  ## the 2556x1179 notch and home bar at the 1080 canvas, as test_ui_fit uses it


func test_radar_stays_clear_of_the_notch() -> void:
	var sz := Vector2(2341.0, 1080.0)
	MSTheme.safe_override = Vector4.ZERO
	var flat: Rect2 = PursuitHud.radar_rect(sz)
	check(is_equal_approx(flat.position.x, PursuitHud.RADAR_POS.x), "no notch: the radar keeps its old place (%.0f)" % flat.position.x)
	MSTheme.safe_override = NOTCH
	var notched: Rect2 = PursuitHud.radar_rect(sz)
	MSTheme.safe_override = Vector4.ZERO
	check(notched.position.x >= NOTCH.x, "with the notch the radar starts at x %.0f, the island ends at %.0f" % [notched.position.x, NOTCH.x])
	check(is_equal_approx(notched.position.x - flat.position.x, NOTCH.x), "the radar moves by exactly the left inset")
	check(Rect2(Vector2(NOTCH.x, NOTCH.y), sz - Vector2(NOTCH.x + NOTCH.z, NOTCH.y + NOTCH.w)).encloses(notched), "the whole radar lies in the safe area")


## UX-11: the hiding-spot hint is set in the game's tracked face and lies under the heat segments, high above the car; the
## heat segments start under the gauge captions (they touched them).
func test_hint_and_heat_segments_have_their_own_room() -> void:
	for phone: bool in [true, false]:
		MSTheme.set_phone(phone)
		var hud: PursuitHud = add(PursuitHud.new()) as PursuitHud
		await frames(1)
		hud.set_heat(2, 5)
		hud.set_hint(I18n.t("pursuit.hide.seen"))
		await frames(2)
		var hint: Label = hud.get("_hint")
		var ts: float = RaceHUD.hud_scale()
		check(hint.get_theme_font("font") == MSTheme.font("tracked"), "the hint uses the game's typeface (phone %s)" % phone)
		check(hint.visible and hint.offset_top >= (PursuitHud.HEAT_Y_PX + PursuitHud.SEG_H_PX) * ts, "the hint lies under the heat segments (%.0f)" % hint.offset_top)
		check(hint.offset_top < 0.35 * 1080.0, "the hint stays high on the screen, far above the car (%.0f)" % hint.offset_top)
		# The gauges are drawn at y 164 with a caption of 18 px under a 10 px bar (_bar): its last pixel is at about 194 + 4.
		check(PursuitHud.HEAT_Y_PX >= 164.0 + PursuitHud.BAR_H_PX + 18.0 + 2.0 + 4.0 + 6.0, "the heat segments start clear of the gauge captions (%.0f)" % PursuitHud.HEAT_Y_PX)
		await cleanup([hud])
	MSTheme.set_phone(false)


func test_escape_banners_are_all_capitals() -> void:
	for lang: String in ["tr", "en", "es", "ca"]:
		Settings.set_language(lang)
		for key: String in ["pursuit.escaped", "pursuit.survived"]:
			var text: String = I18n.t(key) % 500
			var letters: String = text.replace("500", "").replace("+", "").replace(" ", "")
			check(letters == letters.to_upper(), "%s (%s) mixes capitals and lower case: %s" % [key, lang, text])
	Settings.set_language("en")
