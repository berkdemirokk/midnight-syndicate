extends Control
## STREET EMPIRE loading card: graphite studio, the wordmark, LOADING and a red rule. Router shows it inside its fade
## (scene loads are synchronous, so the card is what the player sees while the next scene loads). Static by design:
## nothing animates while the main thread is blocked. Each time it shows it carries one of the race loading screen's
## driving tips, the event it leads to (when the router hands one over) and the real load progress of the next scene,
## which Router loads on a worker thread while the card is up (D1 2026-12-07 #16). Captured by
## devtools/scenarios/ui_loading_card.gd.

const ART_DIR: String = "res://assets/ui/track_art/"  ## full-screen frames, 1600x900 (tools/track_art.py)
const RULE_W: float = 220.0
const TIP_PX: float = 22.0
const TIP_W: float = 900.0

const EVENT_PX: float = 34.0
const BAR_W: float = 420.0
const BAR_H: float = 4.0

var tip_index: int = -1  ## -1 = a new random tip each time the card shows; set for captures and tests
var _tip: Label
var _event: Label
var _track: ColorRect
var _fill: ColorRect
var _art: TextureRect


func _init() -> void:
	name = "LoadingCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var back := MenuBackdrop.new(0.0, 0.9)
	add_child(back)
	var art: Control = key_art("", false)
	add_child(art)
	_art = art.get_node("Art") as TextureRect
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.add_theme_constant_override("separation", 28)
	add_child(col)
	var logo := Logotype.new(0.9 if not MSTheme.phone else 1.0, false)
	logo.name = "Logo"
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(logo)
	var bar := ColorRect.new()
	bar.color = MSTheme.ACCENT
	bar.custom_minimum_size = Vector2(RULE_W, 3.0)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar)
	_event = MSTheme.make_label("", "slant", MSTheme.px(EVENT_PX), MSTheme.TEXT, false)
	_event.name = "Event"
	_event.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event.visible = false
	col.add_child(_event)
	_track = ColorRect.new()
	_track.name = "Progress"
	_track.color = MSTheme.tint(MSTheme.TITANIUM, 0.18)
	_track.custom_minimum_size = Vector2(MSTheme.px(BAR_W), MSTheme.px(BAR_H))
	_track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.visible = false
	col.add_child(_track)
	_fill = ColorRect.new()
	_fill.color = MSTheme.ACCENT
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(_fill)
	var cap: Label = MSTheme.make_label(I18n.t("common.loading"), "tracked", MSTheme.px(14), MSTheme.STEEL)
	cap.name = "Caption"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cap)
	_tip = MSTheme.make_label("", "tracked", MSTheme.px(TIP_PX), MSTheme.MUTED, false)
	_tip.name = "Tip"
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(minf(MSTheme.px(TIP_W), get_viewport_rect().size.x * 0.8), 0.0)
	_tip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_tip)
	show_tip()


## Called by Router before the card fades in: the event this goto leads to (empty hides the line) and an empty bar.
func show_for(params: Dictionary) -> void:
	if _event == null:
		return
	var name_text: String = event_name(params)
	_show_art(_art, event_id(params))
	_event.text = name_text
	_event.visible = name_text != ""
	_track.visible = false
	_fill.size = Vector2.ZERO


## Real load progress 0..1 of the next scene; the bar shows from the first call.
func set_progress(p: float) -> void:
	if _track == null:
		return
	_track.visible = true
	_fill.size = Vector2(_track.custom_minimum_size.x * clampf(p, 0.0, 1.0), _track.custom_minimum_size.y)


## The event a goto's params lead to: a race config behind the loading screen, or a career "event" id. "" if none.
static func event_id(params: Dictionary) -> String:
	var id: String = ""
	var cfg: RaceConfig = (params.get(LoadingScreen.NEXT_KEY, {}) as Dictionary).get(RaceScene.CONFIG_PARAM, null) as RaceConfig
	if cfg != null:
		id = cfg.event_id
	elif params.has("event"):
		id = str(params["event"])
	return "" if id.is_empty() or EventCatalog.find(id).is_empty() else id


static func event_name(params: Dictionary) -> String:
	var id: String = event_id(params)
	if id.is_empty():
		return ""
	var key: String = EventCatalog.name_key(id)
	return I18n.t(key) if I18n.has_key(key) else ""


## The full-screen picture of an event's district and hour: a frame of the current build (track_art.gd scenario), or its
## career card where no larger one exists (the Barcelona pack).
static func art_path(id: String) -> String:
	var thumb: String = EventSelect.thumb_path(id) if not id.is_empty() else ""
	var big: String = ART_DIR + thumb.get_file()
	return big if not thumb.is_empty() and ResourceLoader.exists(big) else thumb


## Key art (gap 10, 2026-12-07): the event's track frame (art_path) fills the
## screen behind the text, dimmed under a gradient so the words stay readable. Hidden when there is no event. bottom:
## the text sits at the bottom (race loading screen), so the shade is heaviest there; else it is heaviest at the edges.
static func key_art(id: String, bottom: bool) -> Control:
	var root := Control.new()
	root.name = "KeyArt"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var art := TextureRect.new()
	art.name = "Art"
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.modulate = Color(0.78, 0.78, 0.82)
	root.add_child(art)
	var g := Gradient.new()
	g.set_color(0, Color(MSTheme.BG, 0.35 if bottom else 0.5))
	g.set_color(1, Color(MSTheme.BG, 0.94))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	if bottom:
		gt.fill_from = Vector2(0.5, 0.0)
		gt.fill_to = Vector2(0.5, 1.0)
	else:
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.05, 1.05)
	var shade := TextureRect.new()
	shade.name = "Shade"
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.add_child(shade)
	_show_art(art, id)
	return root


static func _show_art(art: TextureRect, id: String) -> void:
	var path: String = art_path(id)
	art.texture = load(path) as Texture2D if not path.is_empty() else null
	art.visible = art.texture != null


## Puts a tip on the card: tip_index when set, else a random one. The router calls nothing: showing the card does it.
func show_tip() -> void:
	if _tip == null:
		return
	var keys: Array[String] = LoadingScreen.tip_keys()
	var i: int = tip_index if tip_index >= 0 else randi() % keys.size()
	_tip.text = I18n.t(keys[i % keys.size()])


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		show_tip()
