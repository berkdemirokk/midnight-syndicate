class_name LoadingScreen
extends Control
## Full-screen loading card shown between a menu and a race. The race scene loads on a worker thread
## (ResourceLoader.load_threaded_request) while the card shows track, event, a tip and the real load progress,
## then hands over to Router. Params: TARGET_KEY (scene path) and NEXT_KEY (params for that scene).

const FREE_RACE: GDScript = preload("res://core/free_race.gd")  ## free race: the loading card names the track, not an event
const SCENE: String = "res://ui/menus/loading_screen.tscn"
const TARGET_KEY: String = "target"
const NEXT_KEY: String = "next"
const LoadingCardScript = preload("res://ui/menus/loading_card.gd")
const TIP_KEY: String = "tip"  ## optional fixed tip index (captures); absent = random
const TIP_COUNT: int = 6
const MIN_SHOW_S: float = 0.8  ## a card that flashes by for 50 ms reads as a glitch
const EVENT_PX: int = 36  ## event + car line, quieter than the hero
const BAR_H_PX: float = 10.0  ## thick red progress bar (UI_SYSTEM: at least px(8))
const SCRIM_TOP: float = 0.38  ## the bottom scrim starts this far down the screen
const TIP_W_PX: float = 1500.0
const LOAD_SHARE: float = 0.4  ## of the bar for a race: RaceWarmup puts the same card up in the race scene and fills the rest
static var warmup_from: float = 0.0  ## where that card's bar starts; set at the hand-over, 0 for a race opened without this screen
static var last_tip: int = 0  ## and the tip it goes on showing

var _target: String = ""
var _next: Dictionary = {}
var _tip: int = 0
var _progress: float = 0.0
var _elapsed: float = 0.0
var _done: bool = false
var _share: float = 1.0  ## of the bar that the load fills
var _packed: PackedScene = null  ## the loaded target, held until Router's change_scene_to_file finds it in the cache
var _track_path: String = ""  ## the race's track scene, loading on the worker next to the target ("" = none)
var _bar: LoadingBar
var _pct: Label
var _track: Label
var _event: Label
var _tip_label: Label
var nav: Callable = Router.goto  ## the hand-over; tests swap in a recorder


## Set before the node enters the tree (tests, captures). Without this, _ready reads the params from Router.
func configure(target: String, next: Dictionary, tip: int = -1) -> void:
	_target = target
	_next = next
	_tip = tip


## Params for Router.goto(LoadingScreen.SCENE, ...): the race (or any scene) to load behind the card.
static func params_for(target: String, next: Dictionary, tip: int = -1) -> Dictionary:
	return {TARGET_KEY: target, NEXT_KEY: next, TIP_KEY: tip}


## Tip keys for TR/EN, in order. tests check that every one exists in both languages.
static func tip_keys() -> Array[String]:
	var keys: Array[String] = []
	for i: int in range(1, TIP_COUNT + 1):
		keys.append("menu.tip_%d" % i)
	return keys


func _ready() -> void:
	if _target.is_empty() and _next.is_empty():
		var p: Dictionary = Router.take_params()
		_target = str(p.get(TARGET_KEY, ""))
		_next = p.get(NEXT_KEY, {}) as Dictionary
		_tip = int(p.get(TIP_KEY, -1))
	if _tip < 0:
		_tip = randi() % TIP_COUNT
	last_tip = _tip
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(MenuBackdrop.new(0.25))
	var cfg: RaceConfig = _next.get(RaceScene.CONFIG_PARAM, null) as RaceConfig
	add_child(LoadingCardScript.key_art(cfg.event_id if cfg != null and not EventCatalog.find(cfg.event_id).is_empty() else "", true))  # gap 10: the track behind the card
	_build()
	if _target.is_empty():
		return
	_share = LOAD_SHARE if cfg != null else 1.0
	PipelineWarmup.run(self)  ## first-use draws while the card is up
	var err: Error = ResourceLoader.load_threaded_request(_target)
	if err != OK:
		push_warning("LoadingScreen: no background load for %s, Router loads it directly" % _target)  # status reads INVALID: _process hands over
	# The race scene does not reference its track (RaceScene loads config.track_scene in _ready), so load the track here
	# too, on the worker, and hand it over (docs/release/STARTUP_HITCH_AUDIT_2026-12-08.md, 2a).
	if cfg != null and ResourceLoader.exists(cfg.track_scene) and ResourceLoader.load_threaded_request(cfg.track_scene) == OK:
		_track_path = cfg.track_scene


func _build() -> void:
	var ins: Vector4 = MSTheme.safe_insets()
	var edge: float = MSTheme.px(MSTheme.SP_3XL)
	var low: float = MSTheme.px(MSTheme.SP_2XL)
	# bottom scrim so the words read over a bright track photo
	var g := Gradient.new()
	g.set_color(0, Color(MSTheme.BG, 0.0))
	g.set_color(1, Color(MSTheme.BG, 0.96))
	g.add_point(0.45, Color(MSTheme.BG, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	var scrim := TextureRect.new()
	scrim.name = "Scrim"
	scrim.texture = gt
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.anchor_top = SCRIM_TOP
	scrim.offset_top = 0.0
	add_child(scrim)
	var logo := Logotype.new(0.62 if not MSTheme.phone else 0.75, true)
	logo.name = "Logo"
	logo.position = Vector2(ins.x + edge, ins.y + MSTheme.px(MSTheme.SP_XL))
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	var col := VBoxContainer.new()
	col.name = "Card"
	col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.alignment = BoxContainer.ALIGNMENT_END
	col.offset_left = ins.x + edge
	col.offset_right = -(ins.z + edge)
	col.offset_bottom = -(ins.w + low)
	col.offset_top = col.offset_bottom - MSTheme.px(520.0)
	col.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var cfg: RaceConfig = _next.get(RaceScene.CONFIG_PARAM, null) as RaceConfig
	var ev: Dictionary = EventCatalog.find(cfg.event_id) if cfg != null else {}
	var free: bool = cfg != null and cfg.event_id == FREE_RACE.EVENT_ID
	var place: String = I18n.t(str(FREE_RACE.TRACK_NAME_KEYS.get(str(GameState.free_race_ctx.get("track", "")), ""))) if free else _place_name(ev)
	_track = MSTheme.make_label(place, "slant", MSTheme.px(MSTheme.TYPE_HERO), MSTheme.TEXT, true)
	_track.name = "Track"
	_track.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_track)
	# event + car on one quiet line
	var line := HBoxContainer.new()
	line.name = "EventLine"
	line.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_L))
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(line)
	_event = MSTheme.make_label(I18n.t("free.title") if free else _event_name(cfg, ev), "bold", MSTheme.px(MSTheme.TYPE_HEADING), MSTheme.TITANIUM, true)
	_event.name = "Event"
	line.add_child(_event)
	var car_id: String = _loading_car_id(cfg)
	if CarBrands.brand_id(car_id) != "":
		var brand := BrandBadge.new(MSTheme.px(EVENT_PX), MSTheme.px(EVENT_PX - 2), MSTheme.px(EVENT_PX + 8))
		brand.name = "Car"
		brand.set_car(car_id)
		line.add_child(brand)
	_tip_label = MSTheme.make_label(I18n.t(tip_keys()[_tip]), "body", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.TITANIUM, true)
	_tip_label.name = "Tip"
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.max_lines_visible = 2
	_tip_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tip_label.custom_minimum_size = Vector2(minf(MSTheme.px(TIP_W_PX), get_viewport_rect().size.x - ins.x - ins.z - 2.0 * edge), 0.0)
	col.add_child(_tip_label)
	# LOADING beside the percentage, then the bar across the bottom
	var meta := HBoxContainer.new()
	meta.name = "Meta"
	meta.alignment = BoxContainer.ALIGNMENT_END
	meta.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M))
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(meta)
	var cap: Label = MSTheme.make_label(I18n.t("menu.loading"), "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL, true)
	cap.name = "Caption"
	cap.size_flags_vertical = Control.SIZE_SHRINK_END
	meta.add_child(cap)
	_pct = MSTheme.make_label("0%", "digits", MSTheme.px(MSTheme.TYPE_HEADING), MSTheme.PEARL, true)
	_pct.name = "Percent"
	meta.add_child(_pct)
	_bar = LoadingBar.new()
	_bar.name = "Bar"
	_bar.custom_minimum_size = Vector2(0.0, MSTheme.px(BAR_H_PX))
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_bar)
	if not _target.is_empty():  # the race's warm-up card goes on from this picture: no second entrance
		MSTheme.stagger([_track, line, _tip_label, meta, _bar])


## The player's car on this card: the race config's car when it is a catalog car, else the selected one.
func _loading_car_id(cfg: RaceConfig) -> String:
	if cfg != null:
		for id: String in CarCatalog.available_ids():
			if CarCatalog.scene_path(id) == cfg.car_scene:
				return id
	return CarCatalog.race_car_id()


## Track name of the event's place ("MASLAK" / "BOĞAZ"); empty for a race without an event.
func _place_name(ev: Dictionary) -> String:
	var place: String = str(ev.get("place", ""))
	return I18n.t("place." + place) if I18n.has_key("place." + place) else ""


func _event_name(cfg: RaceConfig, ev: Dictionary) -> String:
	if cfg == null or ev.is_empty():
		return ""
	var key: String = EventCatalog.name_key(cfg.event_id)
	return I18n.t(key) if I18n.has_key(key) else cfg.event_id


## Progress shown on the bar, 0 to 1. Also driven directly by captures.
func set_progress(v: float) -> void:
	_progress = clampf(v, 0.0, 1.0)
	if _bar != null:
		_bar.value = _progress
		_bar.queue_redraw()
		_pct.text = I18n.t("hud.percent") % roundi(_progress * 100.0)


func _process(delta: float) -> void:
	if _done or _target.is_empty():
		return
	_elapsed += delta
	var prog: Array = []
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_target, prog)
	var p: float = float(prog[0]) if not prog.is_empty() else _progress
	var track_busy: bool = false
	if not _track_path.is_empty():
		var tprog: Array = []
		track_busy = ResourceLoader.load_threaded_get_status(_track_path, tprog) == ResourceLoader.THREAD_LOAD_IN_PROGRESS
		p = 0.5 * (p + (float(tprog[0]) if not tprog.is_empty() else 1.0))
	set_progress(maxf(p * _share, _progress))
	var loaded: bool = status == ResourceLoader.THREAD_LOAD_LOADED and not track_busy and _elapsed >= MIN_SHOW_S
	var failed: bool = status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	# Router ignores goto() while it is still fading this card in (a long first frame can outrun the fade).
	if (loaded or failed) and not Router._busy:
		_finish()


## Hands over to the target scene. A failed background load falls through to Router, which reports it.
func _finish() -> void:
	if _done:
		return
	_done = true
	set_progress(_share)
	warmup_from = _share if _share < 1.0 else 0.0
	if ResourceLoader.load_threaded_get_status(_target) == ResourceLoader.THREAD_LOAD_LOADED:
		_packed = ResourceLoader.load_threaded_get(_target) as PackedScene  # releases the loader task; without it the scene stays pinned
	if not _track_path.is_empty() and ResourceLoader.load_threaded_get_status(_track_path) == ResourceLoader.THREAD_LOAD_LOADED:
		RaceScene.preloaded_track = ResourceLoader.load_threaded_get(_track_path) as PackedScene  # a failed load: RaceScene loads it itself
	PerfCard.begin_session(get_tree())  ## the race starts here; the card is off in headless runs
	nav.call(_target, _next)


## Left before the hand-over (Router moved on, or the scene was replaced): take the finished background loads so the
## loader stops pinning them, and drop them. A load still running is left to finish and is released by the cache.
func _exit_tree() -> void:
	if _done:
		return
	for path: String in [_target, _track_path]:
		if not path.is_empty() and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(path)


## Thick progress bar: a graphite track and a racing-red fill, drawn in one pass.
class LoadingBar extends Control:
	var value: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), MSTheme.GRAPHITE_3)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * value, size.y)), MSTheme.ACCENT)
