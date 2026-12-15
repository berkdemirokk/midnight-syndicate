class_name OnboardingHints
extends CanvasLayer
## The guided first race: a three-step coach in the first career race (Ortakoy Night) for a player who just finished
## onboarding, and in the "How to play" replay (RaceConfig.tutorial) from the settings menu.
##   1. NITRO     clears on a nitro burn (the race opens on a straight with a full tank; 2026-12-14: drift came first)
##   2. DRIFT     shows before the next tight turn and clears after DRIFT_HOLD_S of drifting
##   3. JUNCTION  shows before the next tight turn (target speed far below the car's) and clears once the car is
##                CORNER_PAST_M past it, braked and without a heavy wall hit; a heavy hit re-arms it for the next tight
##                turn, and a turn taken without the brake ends the step with no tick
## Each prompt stays up until its action is done, then a tick shows for DONE_S; after STEP_GIVE_UP_S it leaves without a
## tick (at 40 s the drift prompt covered the road for most of a 55 s first race). SKIP or the
## results screen ends the set. The first race saves GameState hints_done when the first prompt shows, so the set never
## comes back there; the replay never writes the flag (or anything else). Runs in the race tree, so it pauses with it.

const EVENT_ID: String = "ortakoy_night"
const FIRST_DELAY_S: float = 2.0  ## of driving: counted from the moment the car rolls. Counted from the race load, the card covered the start lights (film of 2026-12-14)
const ROLLING_KMH: float = 20.0
const GAP_S: float = 1.5
const DONE_S: float = 1.2  ## the tick after a step
const STEP_GIVE_UP_S: float = 5.0  ## on screen: a step not done by then moves on (9 until 2026-12-14)
const DRIFT_HOLD_S: float = 1.0
const NITRO_HOLD_S: float = 0.5  ## the burn must run this long: a 1-3 frame blip of the pad does not clear the step
const HEAVY_HIT_IMPULSE: float = 10000.0  ## half of ChaseCamera.hit_impulse_full: the "heavy wall hit" there
const CORNER_LOOK_MIN_M: float = 40.0
const CORNER_LOOK_MAX_M: float = 120.0
const CORNER_LOOK_STEP_M: float = 10.0
const CORNER_SPEED_SHARE: float = 0.65  ## a turn counts as tight when its target speed is below this share of the car's
const CORNER_MIN_KMH: float = 60.0  ## below this the car is too slow for a junction prompt to mean anything
const CORNER_PAST_M: float = 15.0
const STEP_NITRO: int = 0
const STEP_DRIFT: int = 1
const STEP_JUNCTION: int = 2
const STEP_COUNT: int = 3
const LAYER: int = 15
const TITLE_PX: int = 48  ## large: read at a glance on a phone mid-race
const PHONE_TITLE_PX: int = 34  ## before the phone factor: two lines in the narrower panel
const BTN_PX: int = 20
const PANEL_TOP_PX: float = 150.0  ## below the top progress strip, between the place (left) and lap (right) cards
const PANEL_W: float = 760.0  ## clear of the place card (left) and the lap card (right)
const PHONE_PANEL_W: float = RaceHUD.STRIP_W + RaceHUD.PLATE_PAD * 2.0  ## at the HUD scale: the pause and camera buttons start right of this; at PANEL_W SKIP lay on the camera button
const STEP_KEYS: PackedStringArray = ["coach.nitro", "coach.drift", "coach.junction"]
const STEP_TOUCH_KEYS: PackedStringArray = ["coach.nitro_touch", "coach.drift_touch", "coach.junction"]

var _store: Node = null
var _replay: bool = false
var _car: Node3D = null  ## ArcadeCar in the game; duck-typed (is_drifting, nitro_active, speed_kmh, hit) so tests can feed a stand-in
var _track: Node = null  ## Track: length, get_progress, get_target_speed
var _index: int = 0
var _wait_s: float = FIRST_DELAY_S
var _step_s: float = 0.0
var _done_s: float = 0.0
var _drift_s: float = 0.0
var _nitro_s: float = 0.0
var _corner_s: float = -1.0  ## track offset of the armed junction; -1 = none yet
var _s: float = -1.0  ## the car's last track offset (progress hint)
var _hit: bool = false
var _braked: bool = false  ## the brake was used since the junction prompt came up
var _showing: bool = false
var _done: bool = false
var _panel: PanelContainer
var _text: Label
var _skip: Button


## Adds the coach to parent when it applies: the first career race (once), or any race with config.tutorial.
## store defaults to the GameState autoload. Returns null when it does not apply.
static func attach(parent: Node, config: RaceConfig, results: Control = null, store: Node = null) -> OnboardingHints:
	var gs: Node = store if store != null else GameState
	if config == null:
		return null
	var replay: bool = config.tutorial
	if not replay and (config.event_id != EVENT_ID or not gs.is_onboarded() or gs.hints_done()):
		return null
	var h := OnboardingHints.new()
	h._store = gs
	h._replay = replay
	parent.add_child(h)
	if results != null:
		results.visibility_changed.connect(h._on_results_visibility.bind(results))
	return h


## The player car and track of the race now on (called again by a retry, which starts the set over).
func bind(car: Node3D, track: Node) -> void:
	if is_instance_valid(_car) and _car.has_signal("hit") and _car.hit.is_connected(_on_hit):
		_car.hit.disconnect(_on_hit)
	_car = car
	_track = track
	if _car != null and _car.has_signal("hit"):
		_car.hit.connect(_on_hit)
	_index = 0
	_wait_s = FIRST_DELAY_S
	_showing = false
	_done_s = 0.0
	_drift_s = 0.0
	_corner_s = -1.0
	_s = -1.0
	if _panel != null:
		_panel.visible = false


func _ready() -> void:
	layer = LAYER
	_panel = PanelContainer.new()
	_panel.name = "HintPanel"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.offset_top = PANEL_TOP_PX * MSTheme.k() + MSTheme.safe_insets().y
	_panel.custom_minimum_size = Vector2(PHONE_PANEL_W * RaceHUD.hud_scale() if MSTheme.phone else PANEL_W, 0.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel.visible = false
	_panel.add_theme_stylebox_override("panel", MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE, 0.55), MSTheme.ACCENT, 4))  # soft graphite wash (no hard card), red edge
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 3))
	_panel.add_child(row)
	_text = MSTheme.make_label("", "bold", MSTheme.px(PHONE_TITLE_PX if MSTheme.phone else TITLE_PX), MSTheme.TEXT, true)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_text)
	_skip = Button.new()
	_skip.text = I18n.t("hint.skip")
	_skip.add_theme_font_size_override("font_size", MSTheme.px(BTN_PX))
	_skip.custom_minimum_size = Vector2(MSTheme.BUTTON_MIN_W * 0.4, MSTheme.button_h() * 0.8)
	_skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skip.pressed.connect(func() -> void: UiSounds.click())
	_skip.pressed.connect(_finish)
	row.add_child(_skip)


func _process(delta: float) -> void:
	if _done or _car == null:
		return
	if _done_s > 0.0:  # the tick of a finished step
		_done_s -= delta
		if _done_s <= 0.0:
			_panel.visible = false
			_wait_s = GAP_S
			if _index >= STEP_COUNT:
				_finish()
		return
	if not _showing:
		if _index == 0 and float(_car.get("speed_kmh")) < ROLLING_KMH:
			return  # still on the grid
		_wait_s -= delta
		if _wait_s <= 0.0:
			_show()
		return
	if _index == STEP_DRIFT and not _panel.visible:  # "in this corner": only with a corner coming
		_s = float(_track.get_progress(_car.global_position, _s))
		_panel.visible = corner_ahead(_track, _s, float(_car.get("speed_kmh")) / 3.6) >= 0.0
		return
	_step_s += delta
	if _step_s >= STEP_GIVE_UP_S and _index != STEP_JUNCTION:  # the junction prompt shows only before a turn
		_move_on()
		return
	match _index:
		STEP_DRIFT:
			_drift_s = _drift_s + delta if bool(_car.get("is_drifting")) else 0.0
			if _drift_s >= DRIFT_HOLD_S:
				_complete()
		STEP_NITRO:
			_nitro_s = _nitro_s + delta if bool(_car.get("nitro_active")) else 0.0
			if _nitro_s >= NITRO_HOLD_S:
				_complete()
		STEP_JUNCTION:
			_tick_junction()


## Leaves the step without a tick.
func _move_on() -> void:
	_showing = false
	_index += 1
	_panel.visible = false
	_wait_s = GAP_S


## Index of the step on now (0 to 3; 3 when the set is over).
func current_step() -> int:
	return _index


func is_showing() -> bool:
	return _showing


func is_done() -> bool:
	return _done


func is_replay() -> bool:
	return _replay


## Track offset of the armed junction (-1 = none).
func junction_offset() -> float:
	return _corner_s


## First offset CORNER_LOOK_MIN_M..CORNER_LOOK_MAX_M ahead of s whose target speed is below CORNER_SPEED_SHARE of
## speed_ms (the next tight turn), or -1 when the road ahead is open.
static func corner_ahead(track: Node, s: float, speed_ms: float) -> float:
	if speed_ms * 3.6 < CORNER_MIN_KMH:
		return -1.0
	var lap: float = float(track.get("length"))  # offsets wrap at the lap length (not at the start line's offset)
	var d: float = CORNER_LOOK_MIN_M
	while d <= CORNER_LOOK_MAX_M:
		var at: float = fposmod(s + d, lap) if lap > 0.0 else s + d
		if float(track.get_target_speed(at)) < speed_ms * CORNER_SPEED_SHARE:
			return at
		d += CORNER_LOOK_STEP_M
	return -1.0


func _tick_junction() -> void:
	_s = float(_track.get_progress(_car.global_position, _s))
	if _corner_s < 0.0:
		_corner_s = corner_ahead(_track, _s, float(_car.get("speed_kmh")) / 3.6)
		_hit = false
		_braked = false
		_panel.visible = _corner_s >= 0.0  # the prompt shows only with a tight turn coming
		return
	var pedals: Variant = _car.get("input")
	_braked = _braked or (pedals != null and float(pedals.brake) > 0.0)
	var lap: float = float(_track.get("length"))
	var past: float = fposmod(_s - _corner_s, lap) if lap > 0.0 else _s - _corner_s
	if past >= CORNER_PAST_M and past < lap * 0.5:
		if _hit:
			_corner_s = -1.0  # a heavy wall hit in the turn: try again at the next one
		elif _braked:
			_complete()
		else:
			_move_on()


func _on_hit(impulse: float, _pos: Vector3) -> void:
	if impulse >= HEAVY_HIT_IMPULSE:
		_hit = true


func _show() -> void:
	if _index >= STEP_COUNT:
		_finish()
		return
	var touch: bool = MSTheme.phone or DisplayServer.is_touchscreen_available()
	_text.text = I18n.t(STEP_TOUCH_KEYS[_index] if touch else STEP_KEYS[_index])
	_text.add_theme_color_override("font_color", MSTheme.TEXT)
	_showing = true
	_step_s = 0.0
	_drift_s = 0.0
	_nitro_s = 0.0
	_corner_s = -1.0
	_panel.visible = _index == STEP_NITRO  # the other two wait for a tight turn ahead
	if not _replay:
		# Saved on the first prompt, so quitting mid-race never brings the set back (show once).
		_store.mark_hints_done()


## The step is done: a tick for DONE_S, then the next step.
func _complete() -> void:
	_showing = false
	_index += 1
	_text.text = I18n.t("coach.done")
	_text.add_theme_color_override("font_color", MSTheme.GO)
	_panel.visible = true
	_done_s = DONE_S
	UiSounds.confirm()


## Ends the set for good. The first race saves it as done; the replay saves nothing.
func _finish() -> void:
	if _done:
		return
	_done = true
	_showing = false
	_panel.visible = false
	if not _replay:
		_store.mark_hints_done()
	queue_free()


func _on_results_visibility(results: Control) -> void:
	if results.visible:
		_finish()
