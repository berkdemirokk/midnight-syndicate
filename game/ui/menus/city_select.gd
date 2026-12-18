class_name CitySelect
extends Control
## STREET EMPIRE — RULE THE WORLD. The world city screen: one card per listed city (CityCatalog), a detail panel with the
## preview (only a capture-harness frame is shown as gameplay; otherwise a plain country card labelled "no in-game
## capture yet"), country, tracks (ready / in production), career progress, ownership and the StoreKit price, and the
## city's events with RACE buttons.
## Istanbul ENTER opens the existing career screen. Other playable cities race straight from their event list.
## Unfinished cities: "in_development" shows an IN DEVELOPMENT badge (playable only in debug builds, never sold);
## "coming_soon" is a teaser with no button at all. Landscape, safe-area aware. Garage and cars stay global.
## Keyboard and controller: left/right move between cities, up/down through the event buttons, cancel goes back.

const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const EVENT_SELECT_SCENE: String = "res://ui/menus/event_select.tscn"
const RACE_SCENE: String = "res://race/race_scene.tscn"
const SCENE: String = "res://ui/menus/city_select.tscn"
const CARD_W: float = 300.0
const CARD_H: float = 124.0
const MAX_EVENT_ROWS: int = 6

var nav: Callable = Router.goto  ## scene change; tests swap in a recorder
var selected: String = ""
var _cards: Dictionary = {}  ## city id -> Button
var _title: Label
var _name: Label
var _country: Label
var _badge: Label
var _tagline: Label
var _preview: TextureRect
var _preview_card: ColorRect
var _preview_note: Label
var _tracks: Label
var _progress: Label
var _action: Button
var _events_box: VBoxContainer
var _back: Button
var _cards_scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = MSTheme.build()  # without it ENTER was the engine's grey button
	_build()
	var start: String = GameState.get_selected_city()
	select(start if CityCatalog.listed_ids().has(start) else CityCatalog.default_city())
	if IAPService.has_signal("products_changed"):
		IAPService.products_changed.connect(_refresh)
	if _cards.has(selected):
		(_cards[selected] as Button).grab_focus.call_deferred()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = MSTheme.GRAPHITE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# The selected city fills the screen (a capture-harness frame or a plain card), under a left-heavy scrim.
	_preview_card = ColorRect.new()
	_preview_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_preview_card)
	_preview = TextureRect.new()
	_preview.name = "Preview"
	_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_preview)
	add_child(_scrim(Vector2(0, 0), Vector2(1, 0), 0.96, 0.15))
	add_child(_scrim(Vector2(0, 1), Vector2(0, 0), 0.92, 0.0))
	var inset: Vector4 = MSTheme.safe_insets()
	var edge: float = MSTheme.px(MSTheme.SP_2XL)

	var head: Dictionary = MSTheme.screen_header(self, "", _on_back)
	_back = head["back"]
	_title = head["title"]
	_title.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_TITLE)))

	# bottom row: the city cards (left, scrolling) and ENTER, the one primary action, in the right thumb zone
	var bottom := HBoxContainer.new()
	bottom.name = "Bottom"
	bottom.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_L))
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	var card_h: float = maxf(MSTheme.px(CARD_H), MSTheme.button_h() * 1.4)
	bottom.offset_left = inset.x + edge
	bottom.offset_right = -(inset.z + edge)
	bottom.offset_bottom = -(inset.w + MSTheme.px(MSTheme.SP_XL))
	bottom.offset_top = bottom.offset_bottom - card_h
	add_child(bottom)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true  # a card reached by the keys or the pad scrolls into view whole
	_cards_scroll = scroll
	scroll.resized.connect(_fit_cards)
	bottom.add_child(scroll)
	var row := HBoxContainer.new()
	row.name = "Cities"
	row.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M))
	scroll.add_child(row)
	for id: String in CityCatalog.listed_ids():
		var b := Button.new()
		b.name = "City_" + id
		b.custom_minimum_size = Vector2(MSTheme.px(CARD_W), card_h)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # "Barcelona & Costa Garraf" wraps instead of being clipped
		b.add_theme_font_override("font", MSTheme.font("bold"))
		b.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_BODY)))
		b.add_theme_color_override("font_color", MSTheme.TITANIUM)
		b.add_theme_color_override("font_focus_color", MSTheme.PEARL)
		b.add_theme_color_override("font_pressed_color", MSTheme.PEARL)
		b.add_theme_stylebox_override("normal", MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE_2, 0.82), MSTheme.tint(MSTheme.TITANIUM, 0.25), 2))
		b.add_theme_stylebox_override("hover", MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE_3, 0.9), MSTheme.tint(MSTheme.TITANIUM, 0.6), 3))
		b.add_theme_stylebox_override("focus", MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE_3, 0.95), MSTheme.SELECTED, 6))
		b.add_theme_stylebox_override("pressed", MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE_3, 0.95), MSTheme.SELECTED, 6))
		b.pressed.connect(func() -> void: UiSounds.click())
		b.pressed.connect(select.bind(id))
		b.focus_entered.connect(select.bind(id))
		MSTheme.press_feedback(b)
		row.add_child(b)
		_cards[id] = b
	_action = Button.new()
	_action.name = "Action"
	_action.theme_type_variation = &"PrimaryButton"
	_action.custom_minimum_size = Vector2(MSTheme.px(340), card_h)
	_action.add_theme_font_override("font", MSTheme.font("slant"))
	_action.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_TITLE)))
	_action.pressed.connect(_on_action)
	MSTheme.press_feedback(_action)
	bottom.add_child(_action)

	# left: the city as the subject (badge, the name at hero size, country), then the details, scrolling
	var right := VBoxContainer.new()
	right.name = "Detail"
	right.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S))
	right.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	right.offset_left = inset.x + edge
	right.offset_top = MSTheme.header_bottom()
	right.offset_bottom = bottom.offset_top - MSTheme.px(MSTheme.SP_L)
	right.anchor_right = 0.5
	add_child(right)
	_badge = MSTheme.make_label("", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.GOLD)
	_badge.name = "Badge"
	right.add_child(_badge)
	# phone: the hero size ate the room the track list needs; the name shrinks to the column instead of wrapping or clipping
	_name = MSTheme.make_label("", "slant", MSTheme.px(MSTheme.TYPE_DISPLAY if MSTheme.phone else MSTheme.TYPE_HERO), MSTheme.PEARL, true, true)
	_name.clip_text = true
	right.add_child(_name)
	_country = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.TITANIUM)
	right.add_child(_country)
	# The long text scrolls (the notch capture showed it running into the home bar).
	var info_scroll := ScrollContainer.new()
	info_scroll.name = "InfoScroll"
	info_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(info_scroll)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S))
	info_scroll.add_child(info)
	_tagline = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.PEARL)
	_tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_tagline)
	_progress = MSTheme.make_label("", "bold", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.GOLD)
	_progress.name = "Progress"
	info.add_child(_progress)
	_tracks = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.TITANIUM)
	_tracks.name = "Tracks"
	_tracks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_tracks)
	_events_box = VBoxContainer.new()
	_events_box.name = "Events"
	_events_box.add_theme_constant_override("separation", MSTheme.px(6))
	info.add_child(_events_box)
	_preview_note = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
	_preview_note.name = "PreviewNote"
	_preview_note.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_preview_note.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_preview_note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_preview_note.offset_right = -(inset.z + edge)
	_preview_note.offset_bottom = bottom.offset_top - MSTheme.px(MSTheme.SP_M)
	add_child(_preview_note)
	MSTheme.stagger([_badge, _name, _country, info_scroll])


## Whole cards only: the row shows as many cards as fit its width, evenly stretched, so no card (and no COMING SOON
## badge) is cut by the edge or by ENTER; the rest is a swipe or an arrow key away.
func _fit_cards() -> void:
	var sep: float = float(MSTheme.px(MSTheme.SP_M))
	var min_w: float = MSTheme.px(CARD_W)
	var w: float = _cards_scroll.size.x
	if w < min_w:
		return
	var n: int = maxi(1, int((w + sep) / (min_w * 0.8 + sep)))
	var cw: float = minf((w - sep * float(n - 1)) / float(n), min_w * 1.4)
	for b: Button in _cards.values():
		b.custom_minimum_size.x = cw


## A linear dark scrim from `from` (alpha a0) to `to` (alpha a1), in UV space of the full screen.
func _scrim(from: Vector2, to: Vector2, a0: float, a1: float) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(MSTheme.GRAPHITE.r, MSTheme.GRAPHITE.g, MSTheme.GRAPHITE.b, a0))
	g.set_color(1, Color(MSTheme.GRAPHITE.r, MSTheme.GRAPHITE.g, MSTheme.GRAPHITE.b, a1))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = from
	gt.fill_to = to
	gt.width = 256
	gt.height = 256
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Shows city id in the detail panel (and remembers it in the profile when it is playable).
func select(id: String) -> void:
	if not CityCatalog.has_city(id):
		return
	selected = id
	if CityCatalog.is_playable(id) and GameState.get_selected_city() != id:
		GameState.select_city(id)
	_refresh()


## The badge text of a city: one honest state, never "free" or a price for a city that cannot be played or bought.
static func badge_for(id: String) -> String:
	match CityCatalog.availability(id):
		CityCatalog.COMING_SOON:
			return I18n.t("city.coming_soon")
		CityCatalog.IN_DEVELOPMENT:
			return I18n.t("city.in_dev")
		CityCatalog.AVAILABLE:
			if CityCatalog.is_free(id):
				return I18n.t("city.free")
			return I18n.t("city.owned") if CityCatalog.owns(id) else ""
	return ""


func _refresh() -> void:
	_title.text = I18n.t("city.title")
	_back.text = I18n.t("city.back")
	for id: String in _cards:
		var b: Button = _cards[id]
		var badge: String = badge_for(id)
		b.text = CityCatalog.display_name(id) + ("\n" + badge if not badge.is_empty() else "")
		b.modulate = Color(1, 1, 1, 1.0 if CityCatalog.availability(id) != CityCatalog.COMING_SOON else 0.6)
	if selected.is_empty():
		return
	var id: String = selected
	_name.text = CityCatalog.display_name(id)
	_country.text = CityCatalog.country_name(id)
	_tagline.text = CityCatalog.tagline(id)
	var badge: String = badge_for(id)
	if CityCatalog.availability(id) == CityCatalog.IN_DEVELOPMENT and CityCatalog.dev_unlocked():
		badge += "  ·  " + I18n.t("city.dev_preview")
	_badge.text = badge
	# Preview: a capture-harness frame or a plain card. Never a painted image presented as gameplay.
	var p: String = CityCatalog.preview_path(id)
	_preview.texture = load(p) as Texture2D if not p.is_empty() else null
	_preview_card.color = MSTheme.tint(MSTheme.GRAPHITE_3, 1.0) if p.is_empty() else MSTheme.GRAPHITE
	_preview_note.text = "" if CityCatalog.preview_is_capture(id) else I18n.t("city.no_preview")
	# Tracks and progress. A teaser lists nothing as playable.
	var all: Array = CityCatalog.tracks(id)
	var ready: Array = CityCatalog.playable_tracks(id)
	if all.is_empty():
		_tracks.text = ""
	else:
		var names: PackedStringArray = []
		for t: Dictionary in all:
			var is_ready: bool = ready.has(t)
			names.append(("● " if is_ready else "○ ") + CityCatalog.track_name(id, str(t["id"])))
		_tracks.text = (I18n.t("city.tracks") % [ready.size(), all.size()]) + "\n" + "   ".join(names)
	var prog: Vector2i = CityCatalog.progress(id)
	_progress.text = I18n.t("city.progress") % [prog.x, prog.y] if prog.y > 0 else ""
	_refresh_action(id)
	_fill_events(id)


func _refresh_action(id: String) -> void:
	_action.visible = true
	_action.disabled = false
	if CityCatalog.is_playable(id):
		_action.text = I18n.t("city.enter")
	elif CityCatalog.is_purchasable(id) and not IAPService.enabled:
		_action.visible = false  # purchases switched off (IAPService.PURCHASES_ENABLED): a city for sale shows no buy button
	elif CityCatalog.is_purchasable(id):
		var price: String = IAPService.price_text(CityCatalog.sku(id))
		_action.text = I18n.t("city.buy") % price if not price.is_empty() else I18n.t("city.price_wait")
		_action.disabled = not IAPService.can_buy(CityCatalog.sku(id))
	elif CityCatalog.availability(id) == CityCatalog.COMING_SOON:
		_action.visible = false
	else:
		_action.text = I18n.t("city.locked")
		_action.disabled = true


## Event rows of a playable non-default city (the default city uses its own career screen behind ENTER).
func _fill_events(id: String) -> void:
	for c: Node in _events_box.get_children():
		c.queue_free()
	if not CityCatalog.is_playable(id) or id == CityCatalog.default_city():
		return
	var head: Label = MSTheme.make_label(I18n.t("city.events"), "display", MSTheme.px(22), MSTheme.STEEL)
	_events_box.add_child(head)
	var shown: int = 0
	for eid: String in CityCatalog.event_ids(id):
		if shown >= MAX_EVENT_ROWS:
			break
		shown += 1
		var b := Button.new()
		b.name = "Event_" + eid
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, MSTheme.button_h())
		var stars: int = GameState.event_stars(eid)
		var star_txt: String = "★".repeat(stars) + "☆".repeat(GameState.MAX_STARS - stars)
		var ok: bool = GameState.is_event_unlocked(eid)
		var raceable: bool = CityCatalog.raceable_event_ids(id).has(eid)
		var suffix: String = "" if ok else ("  ·  " + I18n.t("city.event_locked" if raceable else "city.not_built"))
		b.text = "%s   %s%s" % [star_txt, CityCatalog.event_name(eid), suffix]
		b.disabled = not ok
		b.pressed.connect(start_event.bind(eid))
		_events_box.add_child(b)


## Starts a city event through the loading screen (same path as every career race).
func start_event(eid: String) -> bool:
	if not GameState.is_event_unlocked(eid):
		return false
	var cfg: RaceConfig = EventCatalog.config_for(eid)
	if cfg == null:
		return false
	nav.call(LoadingScreen.SCENE, LoadingScreen.params_for(RACE_SCENE, {RaceScene.CONFIG_PARAM: cfg}))
	return true


func _on_action() -> void:
	var id: String = selected
	if CityCatalog.is_playable(id):
		GameState.select_city(id)
		if id == CityCatalog.default_city():
			nav.call(EVENT_SELECT_SCENE, {})
		else:
			var raceable: Array[String] = CityCatalog.raceable_event_ids(id)
			for eid: String in raceable:
				if GameState.is_event_unlocked(eid) and GameState.event_stars(eid) == 0:
					start_event(eid)
					return
			if not raceable.is_empty():
				start_event(raceable[0])
	elif CityCatalog.is_purchasable(id) and IAPService.enabled:
		IAPService.buy(CityCatalog.sku(id))


func _on_back() -> void:
	nav.call(MENU_SCENE, {})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()
