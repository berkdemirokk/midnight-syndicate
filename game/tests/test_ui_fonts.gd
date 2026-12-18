extends "res://tests/test_case.gd"
## Shipped UI faces (owner order 2026-12-07): Chakra Petch display, Inter UI from one variable file at three weights,
## Anton for the wordmark only. Each role loads its own file (never Godot's fallback font) and draws every Turkish
## letter and the lira sign; the UI weights differ, so bold labels really are bolder than body text.

const TURKISH: String = "ğĞşŞıİçÇöÖüÜ₺"


func test_every_role_loads_its_file_and_covers_turkish() -> void:
	MSTheme.use_fonts({})
	for kind: String in ["body", "bold", "digits", "tracked", "display", "slant", "brand"]:
		var f: Font = MSTheme.font(kind)
		var base: Font = (f as FontVariation).base_font
		check(base != ThemeDB.fallback_font, "%s falls back to Godot's default font" % kind)
		if kind == "brand":
			continue  # the wordmark draws only STREET EMPIRE
		for ch: String in TURKISH:
			check(f.has_char(ch.unicode_at(0)), "%s cannot draw %s" % [kind, ch])


func test_ui_weights_differ() -> void:
	MSTheme.use_fonts({})
	var px: int = 40
	var body: float = MSTheme.font("body").get_string_size("YARIŞ 286", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var bold: float = MSTheme.font("bold").get_string_size("YARIŞ 286", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	check(bold > body, "bold (%.1f px) is not wider than body (%.1f px): the variable weight is not applied" % [bold, body])


func test_title_face_leans_right_and_keeps_its_baseline() -> void:
	var m: Transform2D = (MSTheme.font("slant") as FontVariation).variation_transform
	check(m.x.y > 0.1, "the title face does not lean (x axis %s)" % m.x)
	check(is_zero_approx(m.y.x), "the title face is sheared upwards (y axis %s): letters step down" % m.y)


func test_primary_button_focus_frame_follows_the_slant() -> void:
	var th: Theme = MSTheme.build()
	var bar: StyleBoxFlat = th.get_stylebox("normal", "PrimaryButton") as StyleBoxFlat
	var frame: StyleBoxFlat = th.get_stylebox("focus", "PrimaryButton") as StyleBoxFlat
	check(frame.skew == bar.skew, "focus frame skew %s, button skew %s" % [frame.skew, bar.skew])
