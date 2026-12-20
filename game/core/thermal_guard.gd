class_name ThermalGuard
extends Node

## Native heat limits pacing and expensive passes immediately. Full preset switches wait for
## a safe load. The race-only frame window is also the fallback on systems without a provider.
const ThermalState: GDScript = preload("res://core/thermal_state.gd")
const THERMAL_UNKNOWN: int = ThermalState.UNKNOWN
const THERMAL_NOMINAL: int = ThermalState.NOMINAL
const THERMAL_FAIR: int = ThermalState.FAIR
const THERMAL_SERIOUS: int = ThermalState.SERIOUS
const THERMAL_CRITICAL: int = ThermalState.CRITICAL
const WINDOW_S: int = 20
const COOLDOWN_MS: int = 60000
const MIN_FPS_60: float = 52.0
const MIN_FPS_30: float = 27.0
const LAYER: int = 95
const NOTICE_S: float = 4.0
const NOTICE_PX: int = 22

static var step: int = 0
static var pending: bool = false
static var cooldown_until_ms: int = 0
static var _recovering: bool = false
static var _last_thermal_level: int = THERMAL_UNKNOWN
static var _nominal_since_ms: int = 0
static var _fair_since_ms: int = 0
static var thermal_plugin_available: bool:
	get:
		return ThermalState.plugin_available

var _race: RaceManager = null
var _secs := PackedFloat32Array()
var _sample_start_us: int = -1
var _acc_frames: int = 0


func watch(race: RaceManager) -> void:
	_race = race
	_secs.clear()
	_sample_start_us = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_PAUSED:
		_sample_start_us = -1


static func _get_thermal_state() -> int:
	return ThermalState.get_thermal_state()


## Called once a second by Settings, including menus and when a slower preset is already pending.
static func observe_native(level: int, now_ms: int) -> void:
	if not Settings.thermal_guard:
		return
	if level != _last_thermal_level:
		_last_thermal_level = level
		_nominal_since_ms = now_ms if level == THERMAL_NOMINAL else 0
		_fair_since_ms = now_ms if level == THERMAL_FAIR else 0
		if _recovering:
			_recovering = false
			pending = false
	if level >= THERMAL_SERIOUS:
		if level > Settings.thermal_pressure:
			Settings.set_thermal_pressure(level)
			pending = step < ladder(Settings.chosen_preset_id(), Settings.chosen_fps_cap()).size()
			cooldown_until_ms = now_ms + COOLDOWN_MS
		return
	if level == THERMAL_FAIR:
		if not Settings.thermal_load_reduced and now_ms - _fair_since_ms >= WINDOW_S * 1000:
			Settings.set_thermal_pressure(level)
		return
	if level != THERMAL_NOMINAL or now_ms < cooldown_until_ms or now_ms - _nominal_since_ms < COOLDOWN_MS:
		return
	if Settings.thermal_pressure >= THERMAL_SERIOUS:
		pending = false  # the queued hot tier is stale
		Settings.set_thermal_pressure(THERMAL_FAIR)
		cooldown_until_ms = now_ms + COOLDOWN_MS
	elif step > 0 and not pending:
		_recovering = true
		pending = true
	elif step == 0 and Settings.thermal_load_reduced:
		Settings.set_thermal_pressure(THERMAL_NOMINAL)


func _process(_delta: float) -> void:
	if not Settings.thermal_guard or not Settings.race_active() or not is_instance_valid(_race) \
			or _race.state != RaceManager.State.RACING or not _race.is_physics_processing() or _race.player_finished():
		_sample_start_us = -1
		return
	_sample_frame(Time.get_ticks_usec())


## Gameplay pace and finish slow motion scale delta. Only real elapsed time measures FPS.
func _sample_frame(now_us: int) -> void:
	if _sample_start_us < 0:
		_sample_start_us = now_us
		_acc_frames = 0
		return
	_acc_frames += 1
	var elapsed_us: int = now_us - _sample_start_us
	if elapsed_us < 1000000:
		return
	_secs.append(_acc_frames * 1000000.0 / elapsed_us)
	if _secs.size() > WINDOW_S:
		_secs.remove_at(0)
	_sample_start_us = now_us
	_acc_frames = 0
	var cap: int = Settings.get_fps_cap()
	if (pending and not _recovering) or not step_due(_secs, cap, Settings.dynamic_at_floor(), now_us / 1000, cooldown_until_ms):
		return
	if _recovering:
		_recovering = false
		pending = false
		cooldown_until_ms = now_us / 1000 + COOLDOWN_MS
	if step >= ladder(Settings.chosen_preset_id(), Settings.chosen_fps_cap()).size():
		return
	pending = true
	_secs.clear()
	if apply_now(cap):
		safe_point(self)


## The states below a chosen tier and cap, one per step: lower tiers first, the 30 FPS cap last. Pure.
static func ladder(chosen_preset: String, chosen_cap: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var i: int = Settings.PRESET_IDS.find(chosen_preset)
	var cur: String = chosen_preset
	while i > 0:
		i -= 1
		cur = Settings.PRESET_IDS[i]
		out.append({"preset": cur, "fps": chosen_cap})
	if chosen_cap > 30:
		out.append({"preset": cur, "fps": 30})
	return out


## True when a step is due: a full window, dynamic resolution at its floor, cooldown over, median under the target. Pure.
static func step_due(secs: PackedFloat32Array, cap: int, dyn_at_floor: bool, now_ms: int, cooldown_until: int) -> bool:
	if secs.size() < WINDOW_S or not dyn_at_floor or now_ms < cooldown_until:
		return false
	return median(secs) < target_fps(cap)


static func target_fps(cap: int) -> float:
	return MIN_FPS_30 if cap <= 30 else MIN_FPS_60


## A serious native reading bypasses the 60 FPS wait. The FPS fallback alone keeps the 30-cap exception.
static func apply_now(cap: int, level: int = THERMAL_UNKNOWN) -> bool:
	return cap <= 30 or level >= THERMAL_SERIOUS


static func median(v: PackedFloat32Array) -> float:
	if v.is_empty():
		return 0.0
	var s: PackedFloat32Array = v.duplicate()
	s.sort()
	var n: int = s.size()
	return s[n / 2] if n % 2 == 1 else 0.5 * (s[n / 2 - 1] + s[n / 2])


## A full tier change can recreate render targets. Never call from the finish transition.
static func safe_point(host: Node) -> bool:
	if _recovering and thermal_plugin_available:
		observe_native(_get_thermal_state(), Time.get_ticks_msec())
	if not pending:
		return false
	pending = false
	var lad: Array[Dictionary] = ladder(Settings.chosen_preset_id(), Settings.chosen_fps_cap())
	var restoring: bool = _recovering
	_recovering = false
	if not Settings.thermal_guard or (step >= lad.size() and not restoring):
		return false
	if restoring:
		step -= 1
	elif Settings.thermal_pressure == THERMAL_CRITICAL:
		step = lad.size()
	else:
		step += 1
	if step == 0:
		Settings._drop_thermal_hold()
		Settings.changed.emit(Settings.SECTION_GRAPHICS)
		cooldown_until_ms = Time.get_ticks_msec() + COOLDOWN_MS
		return true
	var to: Dictionary = lad[step - 1]
	var cap_step: bool = str(to["preset"]) == Settings.get_preset_id()  ## same tier, so this step is the 30 FPS cap
	Settings.apply_thermal(str(to["preset"]), int(to["fps"]))
	cooldown_until_ms = Time.get_ticks_msec() + COOLDOWN_MS
	if not restoring and (step == 1 or Settings.thermal_pressure == THERMAL_CRITICAL) and host != null and host.is_inside_tree():
		show_notice(host, notice_text(str(to["preset"]), cap_step))
	return true


## Back to the chosen tier's ladder start: the player picked a tier or a cap, or switched the guard off.
static func reset_session() -> void:
	step = 0
	pending = false
	_recovering = false
	cooldown_until_ms = 0
	_last_thermal_level = THERMAL_UNKNOWN
	_nominal_since_ms = 0
	_fair_since_ms = 0


static func notice_text(preset_id: String, cap_step: bool) -> String:
	return I18n.t("thermal.notice") % ("30 FPS" if cap_step else I18n.t("settings.preset_" + preset_id))


## A short top-centre line that also runs while the tree is paused (the pause menu is a safe point).
static func show_notice(host: Node, text: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var label: Label = MSTheme.make_label(text, "bold", MSTheme.px(NOTICE_PX), MSTheme.GO, true)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = MSTheme.safe_insets().y + 24.0
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)
	host.add_child(layer)
	var tw: Tween = layer.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_interval(NOTICE_S)
	tw.tween_property(label, "modulate:a", 0.0, 0.4)
	tw.tween_callback(layer.queue_free)
