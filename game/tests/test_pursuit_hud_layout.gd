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
