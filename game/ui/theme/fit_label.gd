extends Label
## A label whose text shrinks (down to MIN_SCALE of its first font size) until it fits the width its container gives it,
## instead of being clipped mid-letter. Re-fits when the text or the width changes. Made by MSTheme.make_fit_label().

const MIN_SCALE: float = 0.55

var _w: float = -1.0
var _t: String = ""


func _process(_delta: float) -> void:
	if size.x != _w or text != _t:
		fit()


func fit() -> void:
	_w = size.x
	_t = text
	if not has_meta("base_px"):
		set_meta("base_px", get_theme_font_size("font_size"))
	var base: int = int(get_meta("base_px"))
	var font: Font = get_theme_font("font")
	var px: int = base
	var floor_px: int = mini(base, maxi(int(base * MIN_SCALE), MSTheme.FONT_FLOOR_PX if MSTheme.phone else 0))  # never below the phone reading floor
	while _w > 0.0 and px > floor_px and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > _w:
		px -= 1
	add_theme_font_size_override("font_size", px)
