class_name MSTheme
extends RefCounted
## STREET EMPIRE look for every menu and the race HUD. Tokens and rules: docs/design/UI_STYLE.md and
## docs/brand/BRAND_GUIDELINES.md. Fonts are OFL files in assets/branding/fonts (Chakra Petch display, Inter UI, Anton wordmark) wrapped in
## FontVariation; shapes are StyleBoxFlat with chamfered corners and drawn textures.
## The class keeps its old name and constant names so every screen restyles through this one file. The old colour
## names are aliases of the brand tokens: CYAN is the accent (racing red), MAGENTA the focus ring (pearl).

# Brand tokens (docs/brand/BRAND_GUIDELINES.md).
const GRAPHITE: Color = Color(0.0627, 0.0706, 0.0784)  ## #101214 Carbon: the base
const GRAPHITE_2: Color = Color(0.094, 0.106, 0.129)  ## #181B21 raised surface
const GRAPHITE_3: Color = Color(0.141, 0.157, 0.173)  ## #24282C Graphite: hover surface, tracks
const RED: Color = Color(0.941, 0.267, 0.196)  ## #F04432 racing red: danger-adjacent HUD marks (minimap arrow, redline, touch), pursuit. NOT the brand accent: see ACCENT
const RED_DEEP: Color = Color(0.722, 0.165, 0.110)  ## #9C7C3F pressed gold
const TITANIUM: Color = Color(0.784, 0.773, 0.757)  ## #C8C5C1 secondary text, hairlines, inactive icons (warm grey)
const PEARL: Color = Color(0.945, 0.953, 0.949)  ## #F1F3F2 White: primary text, focus ring
const STEEL: Color = Color(0.557, 0.580, 0.616)  ## #8E949D captions (6.1:1 on graphite)
const GOLD: Color = Color(0.914, 0.722, 0.337)  ## #E9B856 currency, stars (sparingly)
const GO: Color = Color(0.333, 0.780, 0.557)  ## #55C78E owned, gained, personal best
const GOOD: Color = GO  ## the release HUD's name for "ahead" (lap delta); DANGER is behind

# Old names, kept so every screen picks up the brand without a rewrite.
const BG: Color = GRAPHITE
const PANEL_BG: Color = Color(0.094, 0.106, 0.129, 0.90)
const CYAN: Color = RED
const MAGENTA: Color = PEARL
const AMBER: Color = GOLD
const DANGER: Color = Color(1.0, 0.329, 0.251)  ## #FF5440 redline, wrong way, busted
const TEXT: Color = PEARL
const MUTED: Color = STEEL
const BORDER: Color = Color(0.784, 0.773, 0.757, 0.14)
const OUTLINE: Color = Color(0.0, 0.0, 0.0, 0.55)
const DISABLED_BG: Color = Color(0.094, 0.106, 0.129, 0.55)

const GRID_PX: int = 8
const SKEW_RATIO: float = 0.1405  ## tan(8 deg): italic lean of display type and painted boards
const CHAMFER_PX: int = 10  ## cut corner on buttons and panels (top-right and bottom-left)
const EMBOLDEN: float = 0.0
const TRACKING_PX: int = 2
const HUD_OUTLINE_PX: int = 3
const ICON_PX: int = 20
const CHECK_PX: int = 28  ## checkbox square, larger than the slider grabber so on/off reads at a glance
const BUTTON_MIN_W: float = 360.0
const FIT_LABEL: Script = preload("res://ui/theme/fit_label.gd")
const BUTTON_MIN_H: float = 64.0
const BUTTON_PAD_X: float = 28.0
const BUTTON_PAD_Y: float = 12.0
const FOCUS_PX: int = 2
const SIZE_BODY: int = 22
const SIZE_BUTTON: int = 24
const SIZE_SMALL: int = 16
const SIZE_HEAD: int = 44
const SAFE_MARGIN_PX: float = 24.0

## Touch phones get larger type and 44 pt touch targets. At the 1080 px base height an iPhone landscape screen is
## about 0.36 pt per px, so 44 pt is 124 px and 11 pt text is 30 px. Desktop keeps the base sizes (boost 1.0).
const PHONE_BOOST: float = 1.5
const PHONE_BUTTON_H: float = 124.0  ## 44.6 pt on a 393 pt tall iPhone screen
const PRIMARY_FILL: Color = RED
const PLATE_BG: Color = Color(0.039, 0.043, 0.051, 0.74)  ## backing plate under HUD clusters, readable on bright signage

# UI system 2026-12-08 (docs/ui/UI_SYSTEM.md). Type scale in base px at 1080 px; px() lifts it 1.5x on a phone.
const TYPE_HERO: int = 118  ## the one number a screen is about: finish position, speed
const TYPE_DISPLAY: int = 64  ## screen title, car name on the hero
const TYPE_TITLE: int = 40  ## card and section titles
const TYPE_HEADING: int = 30  ## stat values, button labels on a phone
const TYPE_BODY: int = 24  ## running text
const TYPE_LABEL: int = 20  ## caps captions; the phone floor (FONT_FLOOR_PX) still applies
# Spacing on the 8 px grid.
const SP_XS: int = 4
const SP_S: int = 8
const SP_M: int = 16
const SP_L: int = 24
const SP_XL: int = 32
const SP_2XL: int = 48
const SP_3XL: int = 64
# Motion: one authored move per screen, exponential ease-out, nothing bounces except the press release.
const MOTION_ENTER_S: float = 0.22
const MOTION_EXIT_S: float = 0.14
const MOTION_SLIDE_PX: float = 24.0
const MOTION_STAGGER_S: float = 0.04
const MOTION_PRESS_S: float = 0.06
const MOTION_RELEASE_S: float = 0.14
const MOTION_COUNT_S: float = 0.9
const PRESS_SCALE: float = 0.96

const FONT_DIR: String = "res://assets/branding/fonts/"
## A role is a file, or [variable file, weight]. Chakra Petch + Inter won the 2026-12-07 comparison (evidence/screens/
## ui_font_compare); the wordmark keeps Anton so it matches the printed brand on signs, boards and the icon.
const FONT_FILES: Dictionary = {
	"brand": "Anton-Regular.ttf",
	"display": "ChakraPetch-Bold.ttf",
	"ui_medium": ["Inter-Variable.ttf", 500],
	"ui_bold": ["Inter-Variable.ttf", 700],
	"ui_heavy": ["Inter-Variable.ttf", 800],
	"ui_light": ["Inter-Variable.ttf", 300],
}

## Brand accent presets: Acid Lime is the brand (owner 2026-12-12), gold is kept as a preset. ACCENT is only for primary actions,
## the selected state, progress and active controls. Danger / police / redline stay RED and DANGER, warning stays amber,
## success GO, locked STEEL, currency GOLD: the semantic tokens below do not follow the accent.
const ACCENTS: Dictionary = {
	"gold": {"accent": Color(0.788, 0.635, 0.353), "deep": Color(0.612, 0.486, 0.247), "hover": Color(0.87, 0.73, 0.45), "ink": Color(0.063, 0.071, 0.086)},
	"lime": {"accent": Color(0.776, 0.945, 0.208), "deep": Color(0.545, 0.690, 0.122), "hover": Color(0.851, 0.984, 0.396), "ink": Color(0.063, 0.071, 0.078)},  ## Acid Lime #C6F135, Carbon #101214 label
}
static var ACCENT: Color = Color(0.776, 0.945, 0.208)  ## Acid Lime #C6F135, the brand (owner-approved 2026-12-12)
static var ACCENT_DEEP: Color = Color(0.545, 0.690, 0.122)
static var ACCENT_HOVER: Color = Color(0.851, 0.984, 0.396)
static var ACCENT_INK: Color = Color(0.063, 0.071, 0.078)  ## the dark label on a filled accent bar
static var accent_name: String = "lime"

# Semantic tokens: one meaning each. primary and selected follow the accent; the rest never do.
static var PRIMARY: Color = ACCENT
static var SELECTED: Color = ACCENT
const SUCCESS: Color = GO
const WARNING: Color = Color(0.980, 0.690, 0.200)  ## amber: caution, low fuel
const LOCKED: Color = STEEL
const CURRENCY: Color = GOLD


static func set_accent(name: String) -> void:
	var key: String = "lime" if name == "green" else name
	var a: Dictionary = ACCENTS.get(key, ACCENTS["lime"])
	accent_name = key if ACCENTS.has(key) else "lime"
	ACCENT = a["accent"]
	ACCENT_DEEP = a["deep"]
	ACCENT_HOVER = a["hover"]
	ACCENT_INK = a["ink"]
	PRIMARY = ACCENT
	SELECTED = ACCENT
	_theme = null
	_textures.clear()


static var phone: bool = OS.has_feature("mobile")
static var safe_override: Vector4 = Vector4.ZERO  ## captures preview an iPhone notch and home bar on desktop; zero asks the platform
static var _theme: Theme = null
static var _fonts: Dictionary = {}
static var _files: Dictionary = {}
static var _textures: Dictionary = {}
static var _font_override: Dictionary = {}  ## id -> Font; captures compare candidate faces without shipping them


## Swaps the font files (keys as in FONT_FILES) and drops every cached font and the theme; empty restores the shipped set.
static func use_fonts(files: Dictionary) -> void:
	_font_override = files
	_files.clear()
	_fonts.clear()
	_theme = null


## Switches phone layout on or off (tests and captures use it to preview the iPhone build on desktop).
static func set_phone(on: bool) -> void:
	if phone != on:
		phone = on
		_theme = null


static func k() -> float:
	return PHONE_BOOST if phone else 1.0


## Pixel size scaled for the current device class.
static func px(v: float) -> int:
	return roundi(v * k())


## Phone text never goes below 11 pt: 30 px at the 1080 px base (see PHONE_BOOST). Takes an already scaled px size.
const FONT_FLOOR_PX: int = 30

static func font_px(px_scaled: int) -> int:
	return maxi(px_scaled, FONT_FLOOR_PX) if phone else px_scaled


static func button_h() -> float:
	return PHONE_BUTTON_H if phone else BUTTON_MIN_H


static func tint(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


## One shipped font file, or Godot's fallback font when the file is missing (a stripped test checkout).
static func _file(id: String) -> Font:
	if _files.has(id):
		return _files[id] as Font
	if _font_override.has(id):
		_files[id] = _font_override[id]
		return _files[id] as Font
	var entry: Variant = FONT_FILES[id]
	var path: String = FONT_DIR + str(entry[0] if entry is Array else entry)
	var f: Font = load(path) as Font if ResourceLoader.exists(path) else null
	if f == null:
		f = ThemeDB.fallback_font
	elif entry is Array:
		var v := FontVariation.new()
		v.base_font = f
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): int(entry[1])}  # int tag: the "wght" string key left the weight unapplied
		f = v
	_files[id] = f
	return f


## Type rule: "slant" (the italic) = screen titles and car names; "bold" = panel headers, rows and buttons;
## "tracked" capitals = captions; "digits" = every number. One role per kind: do not mix them for the same thing.
## kind:
##   "elegant" Inter Light, wide-tracked: the big car name and quiet titles (set the tracking per size with elegant())
##   "body"    Inter Medium, running text
##   "bold"    Inter ExtraBold, buttons and titles in the UI face
##   "digits"  Inter ExtraBold with tabular figures (times, money, counters)
##   "tracked" Inter Bold, spaced: captions and labels in capitals
##   "display" Chakra Petch Bold, upright: headlines, big numbers (speed, position)
##   "slant"   Chakra Petch Bold leaning 8 degrees: hero titles, menu entries
##   "brand"   Anton, upright: the STREET EMPIRE wordmark only (Logotype leans it)
static func font(kind: String) -> Font:
	if _fonts.has(kind):
		return _fonts[kind] as Font
	var f := FontVariation.new()
	match kind:
		"bold":
			f.base_font = _file("ui_heavy")
		"digits":
			f.base_font = _file("ui_heavy")
			f.opentype_features = {"tnum": 1}
		"tracked":
			f.base_font = _file("ui_bold")
			f.spacing_glyph = TRACKING_PX
		"display":
			f.base_font = _file("display")
			f.spacing_glyph = 1
		"brand":
			f.base_font = _file("brand")
			f.spacing_glyph = 1
		"elegant":
			f.base_font = _file("ui_light")
			f.spacing_glyph = 10
		"slant":
			f.base_font = _file("display")
			f.spacing_glyph = 1
			# the slant goes into the x axis vector (Godot FontVariation docs); in the y one the letters stepped down like saw teeth
			f.variation_transform = Transform2D(Vector2(1.0, SKEW_RATIO), Vector2(0.0, 1.0), Vector2.ZERO)
		_:
			f.base_font = _file("ui_medium")
	# nested FontVariation drops the inner weight: lift it onto this variation
	var inner: FontVariation = f.base_font as FontVariation
	if inner != null:
		f.variation_opentype = inner.variation_opentype
		f.base_font = inner.base_font
	_fonts[kind] = f
	return f


## Wide-tracked light face (the owner target's car name): `tracking_px` between glyphs, cached per value.
static func elegant(tracking_px: int) -> Font:
	var key: String = "elegant_%d" % tracking_px
	if _fonts.has(key):
		return _fonts[key] as Font
	var f := FontVariation.new()
	f.base_font = _file("ui_light")
	var inner: FontVariation = f.base_font as FontVariation
	if inner != null:
		f.variation_opentype = inner.variation_opentype
		f.base_font = inner.base_font
	f.spacing_glyph = tracking_px
	_fonts[key] = f
	return f


## Soft gradient laid over a scene so type reads on it without a plate: `from_edge` is the side the dark starts at
## ("left", "right", "top", "bottom"), `reach` the share of the screen it covers (alpha eases out, no hard edge).
## Add it under the content; it ignores the mouse.
static func scrim(from_edge: String, reach: float = 0.5, alpha: float = 0.8, ground: Color = GRAPHITE) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([tint(ground, alpha), tint(ground, alpha * 0.42), tint(ground, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 256
	var horizontal: bool = from_edge == "left" or from_edge == "right"
	gt.fill_from = Vector2(1.0, 0.0) if from_edge == "right" else (Vector2(0.0, 1.0) if from_edge == "bottom" else Vector2.ZERO)
	gt.fill_to = Vector2.ZERO if horizontal and from_edge == "right" else (Vector2(1.0, 0.0) if horizontal else (Vector2.ZERO if from_edge == "bottom" else Vector2(0.0, 1.0)))
	var tr := TextureRect.new()
	tr.name = "Scrim_" + from_edge
	tr.texture = gt
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match from_edge:
		"left":
			tr.anchor_right = reach
			tr.anchor_bottom = 1.0
		"right":
			tr.anchor_left = 1.0 - reach
			tr.anchor_right = 1.0
			tr.anchor_bottom = 1.0
		"top":
			tr.anchor_right = 1.0
			tr.anchor_bottom = reach
		_:
			tr.anchor_top = 1.0 - reach
			tr.anchor_right = 1.0
			tr.anchor_bottom = 1.0
	return tr


## Panel box: flat fill, hairline border, top-right and bottom-left corners cut at 45 degrees (corner_detail 1 draws
## a radius as one straight segment). The old parallelogram skew is gone; the name stays for the callers.
static func box(bg: Color, border: Color, border_px: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_px)
	sb.corner_detail = 1
	sb.corner_radius_top_right = CHAMFER_PX
	sb.corner_radius_bottom_left = CHAMFER_PX
	sb.anti_aliasing = true
	sb.content_margin_left = BUTTON_PAD_X * (1.0 + (k() - 1.0) * 0.5)
	sb.content_margin_right = sb.content_margin_left
	sb.content_margin_top = BUTTON_PAD_Y
	sb.content_margin_bottom = BUTTON_PAD_Y
	return sb


## Square-cornered card (settings rows, wide tables inside scroll areas).
static func card(bg: Color, border: Color, border_px: int = 1) -> StyleBoxFlat:
	var sb: StyleBoxFlat = box(bg, border, border_px)
	sb.corner_radius_top_right = 2
	sb.corner_radius_bottom_left = 2
	sb.corner_radius_top_left = 2
	sb.corner_radius_bottom_right = 2
	sb.corner_detail = 3
	return sb


## Accent edge: a box with a thick left border in `edge` (selected rows, the active tab, the featured card).
static func edged(bg: Color, edge: Color, edge_px: int = 4) -> StyleBoxFlat:
	var sb: StyleBoxFlat = box(bg, Color(edge.r, edge.g, edge.b, 0.0), 0)
	sb.border_color = edge
	sb.border_width_left = edge_px
	return sb


static func make_label(text: String, kind: String, px: int, color: Color = TEXT, outlined: bool = false, fit: bool = false) -> Label:
	var l: Label = FIT_LABEL.new() if fit else Label.new()  # fit: the text shrinks to its width instead of being clipped
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", font_px(px))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", HUD_OUTLINE_PX if outlined else 0)
	return l


## The back chevron of the icon set turned to point down: the dropdown arrow.
static func dropdown_arrow(size_px: int) -> ImageTexture:
	var img: Image = GarageHud._line_icon_texture("back", size_px).get_image()
	img.rotate_90(COUNTERCLOCKWISE)
	return ImageTexture.create_from_image(img)


static func disc_texture(px: int, col: Color) -> ImageTexture:
	var key: String = "disc_%d_%s" % [px, col.to_html()]
	if _textures.has(key):
		return _textures[key] as ImageTexture
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var c: float = px * 0.5
	for y: int in px:
		for x: int in px:
			var d: float = Vector2(x + 0.5 - c, y + 0.5 - c).length()
			img.set_pixel(x, y, Color(col.r, col.g, col.b, col.a * clampf(c - d, 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	_textures[key] = tex
	return tex


## Square checkbox texture: filled red with a pearl tick when on, a titanium outline when off.
static func check_texture(px: int, filled: bool) -> ImageTexture:
	var key: String = "check_%d_%s" % [px, str(filled)]
	if _textures.has(key):
		return _textures[key] as ImageTexture
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y: int in px:
		for x: int in px:
			var edge: bool = x < FOCUS_PX or y < FOCUS_PX or x >= px - FOCUS_PX or y >= px - FOCUS_PX
			if filled:
				img.set_pixel(x, y, ACCENT)
			elif edge:
				img.set_pixel(x, y, tint(TITANIUM, 0.7))
	if filled:
		# tick: short stroke down-right, long stroke up-right
		var s: float = float(px)
		for i: int in 200:
			var t: float = float(i) / 199.0
			var p: Vector2 = Vector2(0.24, 0.52).lerp(Vector2(0.42, 0.70), t / 0.35) if t < 0.35 else Vector2(0.42, 0.70).lerp(Vector2(0.78, 0.30), (t - 0.35) / 0.65)
			for oy: int in range(-1, 2):
				for ox: int in range(-1, 2):
					var q := Vector2i(int(p.x * s) + ox, int(p.y * s) + oy)
					if q.x >= 0 and q.y >= 0 and q.x < px and q.y < px:
						img.set_pixel(q.x, q.y, PEARL)
	var tex := ImageTexture.create_from_image(img)
	_textures[key] = tex
	return tex


## BACK (UI_SYSTEM): a ghost button with a left chevron, at least 44 pt tall on a phone. Every screen uses this one,
## placed top-left at the safe inset (place_back) or as the first child of a top bar.
static func back_button(handler: Callable, text: String = "") -> Button:
	var b := Button.new()
	b.name = "Back"
	b.theme_type_variation = &"GhostButton"
	b.text = text if not text.is_empty() else I18n.t("common.back")
	b.icon = GarageHud._line_icon_texture("back", px(22))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(px(150), button_h())
	b.add_theme_font_override("font", font("bold"))
	b.add_theme_font_size_override("font_size", font_px(px(TYPE_LABEL + 2)))
	b.pressed.connect(func() -> void: UiSounds.back())
	b.pressed.connect(handler)
	press_feedback(b)
	return b


## Pins `b` to the top-left of a full-rect parent, SP_2XL in from the safe inset (the same spot on every screen).
static func place_back(b: Control) -> void:
	var ins: Vector4 = safe_insets()
	b.set_anchors_preset(Control.PRESET_TOP_LEFT)
	b.position = Vector2(ins.x + px(SP_2XL) * 0.5, ins.y + px(SP_L))


## Screen header (UI_SYSTEM): BACK top-left at the safe inset, then the screen title in `slant` at TYPE_DISPLAY on the
## same baseline, and an optional right-hand slot (wallet, level). Added to a full-rect `parent`; returns
## {"bar": HBoxContainer, "back": Button, "title": Label, "right": HBoxContainer}. Content starts at header_bottom().
static func screen_header(parent: Control, title: String, back_handler: Callable) -> Dictionary:
	var ins: Vector4 = safe_insets()
	var bar := HBoxContainer.new()
	bar.name = "Header"
	bar.add_theme_constant_override("separation", px(SP_L))
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = ins.x + px(SP_XL)
	bar.offset_right = -(ins.z + px(SP_2XL))
	bar.offset_top = ins.y + px(SP_M)
	bar.offset_bottom = bar.offset_top + button_h()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	var back: Button = back_button(back_handler)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(back)
	var t: Label = make_label(title, "slant", px(TYPE_DISPLAY), TEXT, false, true)  # a long ES/CA title shrinks beside the right slot
	t.name = "Title"
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	bar.add_child(t)
	var right := HBoxContainer.new()
	right.name = "Right"
	right.add_theme_constant_override("separation", px(SP_M))
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(right)
	return {"bar": bar, "back": back, "title": t, "right": right}


## Canvas y where content starts under screen_header() (header plus SP_L).
static func header_bottom() -> float:
	return safe_insets().y + px(SP_M) + button_h() + px(SP_L)


## Safe-area insets in window pixels as (left, top, right, bottom). Zero when the platform reports none.
static func safe_insets() -> Vector4:
	if safe_override != Vector4.ZERO:
		return safe_override
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var screen: Vector2i = DisplayServer.screen_get_size()
	if safe.size.x <= 0 or safe.size.y <= 0 or screen.x <= 0 or screen.y <= 0:
		return Vector4.ZERO
	return Vector4(
		maxf(float(safe.position.x), 0.0),
		maxf(float(safe.position.y), 0.0),
		maxf(float(screen.x - safe.end.x), 0.0),
		maxf(float(screen.y - safe.end.y), 0.0))


static func build() -> Theme:
	if _theme != null:
		return _theme
	var th := Theme.new()
	th.default_font = font("body")
	th.default_font_size = px(SIZE_BODY)
	th.set_color("font_color", "Label", TEXT)
	th.set_color("font_outline_color", "Label", OUTLINE)
	th.set_constant("outline_size", "Label", 0)

	# Secondary buttons: graphite plate, hairline; hover lifts the surface and draws a red left edge.
	# Secondary buttons: a soft warm-white wash, no outline (a frame round every control is the old look); hover and
	# press draw the red edge on the left.
	var b_normal: StyleBoxFlat = box(tint(PEARL, 0.07), Color(0, 0, 0, 0), 0)
	var b_hover: StyleBoxFlat = box(tint(PEARL, 0.13), ACCENT, 0)
	b_hover.border_width_left = 4
	var b_pressed: StyleBoxFlat = box(tint(PEARL, 0.07), ACCENT, 0)  # the selected state: the normal dark plate, a 4 px lime bar, a lime label (was an olive block)
	b_pressed.border_width_left = 4
	var b_disabled: StyleBoxFlat = box(DISABLED_BG, tint(STEEL, 0.18))
	var b_focus := StyleBoxFlat.new()
	b_focus.draw_center = false
	b_focus.set_border_width_all(FOCUS_PX)
	b_focus.border_color = ACCENT  # a keyboard or pad focus ring is the same lime as the selected state
	b_focus.corner_detail = 1
	b_focus.corner_radius_top_right = CHAMFER_PX
	b_focus.corner_radius_bottom_left = CHAMFER_PX
	b_focus.expand_margin_left = 3.0
	b_focus.expand_margin_right = 3.0
	b_focus.expand_margin_top = 3.0
	b_focus.expand_margin_bottom = 3.0
	th.set_stylebox("normal", "Button", b_normal)
	th.set_stylebox("hover", "Button", b_hover)
	th.set_stylebox("pressed", "Button", b_pressed)
	th.set_stylebox("disabled", "Button", b_disabled)
	th.set_stylebox("focus", "Button", b_focus)
	th.set_color("font_color", "Button", TEXT)
	th.set_color("font_hover_color", "Button", PEARL)
	th.set_color("font_pressed_color", "Button", ACCENT)
	th.set_color("font_focus_color", "Button", PEARL)
	th.set_color("font_hover_pressed_color", "Button", ACCENT)
	th.set_color("font_disabled_color", "Button", tint(STEEL, 0.7))
	th.set_font("font", "Button", font("bold"))
	th.set_font_size("font_size", "Button", px(SIZE_BUTTON))

	# Primary call to action: solid racing red, pearl label. One per screen (PLAY, START, NEXT EVENT).
	th.set_type_variation("PrimaryButton", "Button")
	# Primary call to action (V2 #009): a filled accent bar, angled, with a dark label. Secondary buttons stay plain.
	var p_norm: StyleBoxFlat = box(ACCENT, ACCENT, 0)
	var p_hover: StyleBoxFlat = box(ACCENT_HOVER, ACCENT_HOVER, 0)
	var p_press: StyleBoxFlat = box(ACCENT_DEEP, ACCENT_DEEP, 0)
	for sb: StyleBoxFlat in [p_norm, p_hover, p_press]:
		sb.skew = Vector2(0.16, 0.0)
		sb.corner_radius_top_right = 0
		sb.corner_radius_bottom_left = 0
	th.set_stylebox("normal", "PrimaryButton", p_norm)
	th.set_stylebox("hover", "PrimaryButton", p_hover)
	th.set_stylebox("pressed", "PrimaryButton", p_press)
	th.set_stylebox("disabled", "PrimaryButton", b_disabled)
	var p_focus: StyleBoxFlat = b_focus.duplicate() as StyleBoxFlat  # the straight Button frame stuck out of the slanted bar
	p_focus.skew = p_norm.skew
	p_focus.corner_radius_top_right = 0
	p_focus.corner_radius_bottom_left = 0
	th.set_stylebox("focus", "PrimaryButton", p_focus)
	th.set_color("font_color", "PrimaryButton", ACCENT_INK)
	th.set_color("font_hover_color", "PrimaryButton", ACCENT_INK)
	th.set_color("font_pressed_color", "PrimaryButton", ACCENT_INK)
	th.set_color("font_focus_color", "PrimaryButton", ACCENT_INK)
	th.set_color("font_hover_pressed_color", "PrimaryButton", ACCENT_INK)
	th.set_color("font_disabled_color", "PrimaryButton", tint(STEEL, 0.7))

	# Quiet text button (BACK, links): no plate until hovered.
	th.set_type_variation("GhostButton", "Button")
	var ghost: StyleBoxFlat = box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0)
	th.set_stylebox("normal", "GhostButton", ghost)
	th.set_stylebox("hover", "GhostButton", box(tint(PEARL, 0.06), Color(0, 0, 0, 0), 0))
	th.set_stylebox("pressed", "GhostButton", box(tint(PEARL, 0.10), Color(0, 0, 0, 0), 0))
	th.set_stylebox("disabled", "GhostButton", ghost)
	th.set_color("font_color", "GhostButton", TITANIUM)
	th.set_color("font_hover_color", "GhostButton", PEARL)
	th.set_color("font_focus_color", "GhostButton", PEARL)

	th.set_stylebox("panel", "PanelContainer", box(PANEL_BG, BORDER))
	th.set_stylebox("panel", "Panel", box(PANEL_BG, BORDER))

	th.set_stylebox("normal", "OptionButton", b_normal)
	th.set_stylebox("hover", "OptionButton", b_hover)
	th.set_stylebox("pressed", "OptionButton", b_pressed)
	th.set_stylebox("focus", "OptionButton", b_focus)
	th.set_stylebox("disabled", "OptionButton", b_disabled)
	th.set_icon("arrow", "OptionButton", dropdown_arrow(px(24)))  # the engine's own arrow is ~8 px and vanishes on the dark plate
	th.set_constant("arrow_margin", "OptionButton", px(14))
	th.set_color("font_color", "OptionButton", TEXT)
	th.set_color("font_hover_color", "OptionButton", PEARL)
	th.set_color("font_focus_color", "OptionButton", TEXT)
	th.set_font("font", "OptionButton", font("bold"))
	th.set_font_size("font_size", "OptionButton", px(SIZE_BUTTON))
	th.set_stylebox("panel", "PopupMenu", card(GRAPHITE_2, tint(TITANIUM, 0.25)))
	th.set_stylebox("hover", "PopupMenu", card(GRAPHITE_3, Color(0, 0, 0, 0), 0))
	th.set_color("font_color", "PopupMenu", TEXT)
	th.set_color("font_hover_color", "PopupMenu", PEARL)
	th.set_font("font", "PopupMenu", font("body"))
	th.set_font_size("font_size", "PopupMenu", px(SIZE_BODY))

	var slider_bg: StyleBoxFlat = card(tint(TITANIUM, 0.14), Color(0, 0, 0, 0), 0)
	slider_bg.content_margin_top = 3.0
	slider_bg.content_margin_bottom = 3.0
	slider_bg.content_margin_left = 0.0
	slider_bg.content_margin_right = 0.0
	var slider_fill: StyleBoxFlat = card(ACCENT, Color(0, 0, 0, 0), 0)
	slider_fill.content_margin_top = 3.0
	slider_fill.content_margin_bottom = 3.0
	slider_fill.content_margin_left = 0.0
	slider_fill.content_margin_right = 0.0
	th.set_stylebox("slider", "HSlider", slider_bg)
	th.set_stylebox("grabber_area", "HSlider", slider_fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)
	th.set_icon("grabber", "HSlider", disc_texture(px(ICON_PX + 8), PEARL))
	th.set_icon("grabber_highlight", "HSlider", disc_texture(px(ICON_PX + 10), PEARL))
	th.set_constant("grabber_offset", "HSlider", 0)

	th.set_icon("checked", "CheckButton", check_texture(px(CHECK_PX + 8), true))
	th.set_icon("unchecked", "CheckButton", check_texture(px(CHECK_PX + 8), false))
	th.set_icon("checked", "CheckBox", check_texture(px(CHECK_PX + 8), true))
	th.set_icon("unchecked", "CheckBox", check_texture(px(CHECK_PX + 8), false))
	th.set_color("font_color", "CheckButton", TEXT)
	th.set_color("font_hover_color", "CheckButton", PEARL)
	th.set_color("font_focus_color", "CheckButton", TEXT)
	for st: String in ["font_pressed_color", "font_hover_pressed_color"]:  # a switch that is on is not a selected row: keep its label pearl
		th.set_color(st, "CheckButton", TEXT)
		th.set_color(st, "CheckBox", TEXT)
	th.set_font("font", "CheckButton", font("bold"))
	th.set_font_size("font_size", "CheckButton", px(SIZE_BUTTON))
	var none: StyleBoxFlat = box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0)
	none.content_margin_left = 0.0
	none.content_margin_right = 0.0
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		th.set_stylebox(state, "CheckButton", none)
	th.set_stylebox("focus", "CheckButton", b_focus)

	th.set_stylebox("background", "ProgressBar", slider_bg)
	th.set_stylebox("fill", "ProgressBar", slider_fill)

	# Slim scroll bars: 6 px wide (12 on a phone, still draggable), no padding from box().
	var bar_w: float = 3.0 * k()
	for sb_name: String in ["VScrollBar", "HScrollBar"]:
		var styles: Dictionary = {
			"scroll": tint(TITANIUM, 0.06), "grabber": tint(TITANIUM, 0.35),
			"grabber_highlight": tint(PEARL, 0.6), "grabber_pressed": ACCENT,
		}
		for key: String in styles:
			var sb: StyleBoxFlat = card(styles[key], Color(0, 0, 0, 0), 0)
			sb.content_margin_left = bar_w
			sb.content_margin_right = bar_w
			sb.content_margin_top = bar_w
			sb.content_margin_bottom = bar_w
			th.set_stylebox(key, sb_name, sb)

	th.set_constant("separation", "VBoxContainer", GRID_PX * 2)
	th.set_constant("separation", "HBoxContainer", GRID_PX * 2)
	th.set_constant("h_separation", "GridContainer", GRID_PX * 2)
	th.set_constant("v_separation", "GridContainer", GRID_PX)
	_theme = th
	return th


## Settings.reduced_motion "off" keeps every UI move still (fades stay, slides and scales go).
static func _still() -> bool:
	var st: Node = Engine.get_main_loop().root.get_node_or_null("Settings") if Engine.get_main_loop() is SceneTree else null
	return st != null and str(st.get("reduced_motion")) == "off"


## Screen or floating panel entrance: fade in and slide MOTION_SLIDE_PX from the right, expo ease-out.
## Use on nodes a container does not place (a container would snap the slide); container children use fade_in().
static func enter(c: Control, delay: float = 0.0) -> Tween:
	var tw: Tween = c.create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	c.modulate.a = 0.0
	tw.tween_property(c, "modulate:a", 1.0, MOTION_ENTER_S).set_delay(delay)
	if not _still():
		var to: Vector2 = c.position
		c.position = to + Vector2(MOTION_SLIDE_PX, 0.0)
		tw.parallel().tween_property(c, "position", to, MOTION_ENTER_S).set_delay(delay)
	return tw


## Fade a list of items in one after another (rows, cards), MOTION_STAGGER_S apart.
static func stagger(items: Array, delay: float = 0.0) -> void:
	for i: int in items.size():
		var c: CanvasItem = items[i] as CanvasItem
		if c == null:
			continue
		c.modulate.a = 0.0
		c.create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT) 			.tween_property(c, "modulate:a", 1.0, MOTION_ENTER_S).set_delay(delay + MOTION_STAGGER_S * i)


## Press feedback: the button dips to PRESS_SCALE on touch and springs back on release.
static func press_feedback(b: BaseButton) -> void:
	if b.has_meta("ms_press"):
		return
	b.set_meta("ms_press", true)
	b.button_down.connect(func() -> void: _press_to(b, PRESS_SCALE, MOTION_PRESS_S, Tween.TRANS_QUAD))
	b.button_up.connect(func() -> void: _press_to(b, 1.0, MOTION_RELEASE_S, Tween.TRANS_BACK))


static func _press_to(b: BaseButton, s: float, t: float, trans: Tween.TransitionType) -> void:
	if _still() or not b.is_inside_tree():
		return
	b.pivot_offset = b.size * 0.5
	b.create_tween().set_trans(trans).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2(s, s), t)


## Counts a number up on `label` with expo ease-out; `fmt` turns the int into text (money, rep, time).
static func count_up(label: Label, to: int, fmt: Callable, dur: float = MOTION_COUNT_S, from: int = 0) -> Tween:
	var tw: Tween = label.create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: label.text = str(fmt.call(roundi(v))), float(from), float(to), dur)
	return tw

