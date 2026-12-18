class_name ThermalGuard
extends Node

## Thermal step-down (lane F; lead-accepted 2026-12-08, docs/release/THERMAL_STEPDOWN_PROPOSAL.md). Godot 4.7.2 has
## no thermal API (no OS.get_thermal_state), so a sustained frame-rate drop stands in for heat. While a race runs
## (after GO, not paused) it keeps the fps of each full second; when the median of the last WINDOW_S seconds is under
## the target and dynamic resolution is at its floor, it decides one step down the ladder of the player's chosen tier:
## Quality -> Balanced -> Performance -> 30 FPS cap. The step waits for a safe point (results, pause, next race load),
## because a tier switch can compile shaders mid-race; only at the 30 FPS cap does it apply at once. Car paint
## reflections are in the paint pass on every tier, so they never drop. Session only: the settings file keeps the
## player's choice (Settings.chosen_preset_id); the next launch starts there again. Off: Settings.thermal_guard.

const WINDOW_S: int = 20
const COOLDOWN_MS: int = 60000
const MIN_FPS_60: float = 52.0
const MIN_FPS_30: float = 27.0
const LAYER: int = 95
const NOTICE_S: float = 4.0
const NOTICE_PX: int = 22

## iOS termal seviyeleri (ProcessInfo.thermalState): -1 UNKNOWN, 0 NOMINAL, 1 FAIR, 2 SERIOUS, 3 CRITICAL.
## Engine.get_singleton("ThermalStateProvider") iOS native plugin'den geliyor; yoksa -1 dondurulur.
const THERMAL_UNKNOWN: int = -1
const THERMAL_NOMINAL: int = 0
const THERMAL_FAIR: int = 1
const THERMAL_SERIOUS: int = 2
const THERMAL_CRITICAL: int = 3

## Session state: static, lives until the app quits, never saved.
static var step: int = 0  ## steps applied this session
static var pending: bool = false  ## a step decided in a race, waiting for a safe point
static var cooldown_until_ms: int = 0
static var _last_thermal_level: int = -1  ## son bildirilen termal seviye (histerezi için)
static var _nominal_since_ms: int = 0  ## NOMINAL sürüyor süresi (histerezi çıkış için)
## iOS native plugin'in Engine singleton'i olarak yuklu olup olmadigi. Plugin eksiginin UNKNOWN fallback
## arkasında gizlenmesini engellemek icin kullanilir.
static var thermal_plugin_available: bool = false

var _race: RaceManager = null
var _secs: PackedFloat32Array = PackedFloat32Array()  ## fps of each full second while racing, newest last
var _acc_s: float = 0.0
var _acc_frames: int = 0


## Starts watching a race. Each race starts a fresh window.
func watch(race: RaceManager) -> void:
	_race = race
	_secs = PackedFloat32Array()
	_acc_s = 0.0
	_acc_frames = 0


## iOS native ProcessInfo.thermalState'i Engine singleton'i üzerinden okur.
## Döndürür: -1 UNKNOWN, 0 NOMINAL, 1 FAIR, 2 SERIOUS, 3 CRITICAL.
static func _get_thermal_state() -> int:
	if not Engine.has_singleton("ThermalStateProvider"):
		thermal_plugin_available = false
		return THERMAL_UNKNOWN
	var native = Engine.get_singleton("ThermalStateProvider")
	if native == null:
		thermal_plugin_available = false
		return THERMAL_UNKNOWN
	thermal_plugin_available = true
	return native.get_thermal_state()


func _process(delta: float) -> void:
	if _race == null or not is_instance_valid(_race) or _race.state != RaceManager.State.RACING or not Settings.thermal_guard:
		return
	if get_tree().paused:
		return
	_acc_s += delta
	_acc_frames += 1
	if _acc_s < 1.0:
		return
	_secs.append(float(_acc_frames) / _acc_s)
	if _secs.size() > WINDOW_S:
		_secs.remove_at(0)
	_acc_s = 0.0
	_acc_frames = 0
	if pending or step >= ladder(Settings.chosen_preset_id(), Settings.chosen_fps_cap()).size():
		return
	## P0: iOS gercek termal durumu (ProcessInfo.thermalState via Engine singleton).
	## NOMINAL: normal calisma, fps proxy aktif. FAIR: kontrollu izleme (cooldown daralir, surekli ise adim atilir).
	## SERIOUS: kademeli yuk azaltma (bir basamak asilir). CRITICAL: agresif termal koruma (30 FPS cap'a indirilir).
	## UNKNOWN: mevcut FPS-tabanli fallback. Histerezi ve cooldown ile surekli kalite degisimi engellenir.
	var tstate: int = _get_thermal_state()
	var now_ms: int = Time.get_ticks_msec()

	if tstate == THERMAL_UNKNOWN:
		# Plugin yok (iOS degil veya derleme hatasi): mevcut FPS-tabanli fallback.
		if not step_due(_secs, Settings.get_fps_cap(), Settings.dynamic_at_floor(), now_ms, cooldown_until_ms):
			return
		pending = true
		_secs = PackedFloat32Array()
		if apply_now(Settings.get_fps_cap()):
			safe_point(self)
		return

	if tstate == THERMAL_NOMINAL:
		_nominal_since_ms = now_ms if _nominal_since_ms == 0 else _nominal_since_ms
		# FPS proxy calismaya devam eder; termal basinc yok.
		if not step_due(_secs, Settings.get_fps_cap(), Settings.dynamic_at_floor(), now_ms, cooldown_until_ms):
			return
		pending = true
		_secs = PackedFloat32Array()
		if apply_now(Settings.get_fps_cap()):
			safe_point(self)
		return

	if tstate == THERMAL_FAIR:
		_nominal_since_ms = 0
		# Kontrollu izleme: cooldown'dan once adim at, ama sadece surekli FAIR oldugunda.
		if _last_thermal_level != THERMAL_FAIR:
			_last_thermal_level = THERMAL_FAIR
			return  # ilk karede atlamaz, bir sonraki surede sureklilik icin bekler
		if now_ms < cooldown_until_ms:
			return
		if not step_due(_secs, Settings.get_fps_cap(), Settings.dynamic_at_floor(), now_ms, cooldown_until_ms):
			return
		pending = true
		_secs = PackedFloat32Array()
		if apply_now(Settings.get_fps_cap()):
			safe_point(self)
		return

	if tstate >= THERMAL_SERIOUS:
		_nominal_since_ms = 0
		_last_thermal_level = tstate
		if now_ms < cooldown_until_ms:
			return
		pending = true
		_secs = PackedFloat32Array()
		# CRITICAL'ta 30 FPS cap'a forzla: apply_now zaten cap <= 30 ise true dondurur.
		if apply_now(Settings.get_fps_cap()):
			safe_point(self)
		return

	## UNKNOWN (plugin yok veya iOS degil): mevcut FPS-tabanli fallback.
	_nominal_since_ms = 0
	if not step_due(_secs, Settings.get_fps_cap(), Settings.dynamic_at_floor(), now_ms, cooldown_until_ms):
		return
	pending = true
	_secs = PackedFloat32Array()
	if apply_now(Settings.get_fps_cap()):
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


## Lead's exception: already at the 30 FPS cap and still under 27, a mid-race hitch costs less than waiting.
static func apply_now(cap: int) -> bool:
	return cap <= 30


static func median(v: PackedFloat32Array) -> float:
	if v.is_empty():
		return 0.0
	var s: PackedFloat32Array = v.duplicate()
	s.sort()
	var n: int = s.size()
	return s[n / 2] if n % 2 == 1 else 0.5 * (s[n / 2 - 1] + s[n / 2])


## Applies a pending step. Called at safe points: the results screen, the pause menu, the next race load. Returns true
## when a step was applied; the first one of the session shows a short notice (host: a node in the tree, or null).
static func safe_point(host: Node) -> bool:
	if not pending:
		return false
	pending = false
	var lad: Array[Dictionary] = ladder(Settings.chosen_preset_id(), Settings.chosen_fps_cap())
	if step >= lad.size() or not Settings.thermal_guard:
		return false
	var to: Dictionary = lad[step]
	var cap_step: bool = str(to["preset"]) == Settings.get_preset_id()  ## same tier, so this step is the 30 FPS cap
	Settings.apply_thermal(str(to["preset"]), int(to["fps"]))
	step += 1
	cooldown_until_ms = Time.get_ticks_msec() + COOLDOWN_MS
	if step == 1 and host != null and host.is_inside_tree():
		show_notice(host, notice_text(str(to["preset"]), cap_step))
	return true


## Back to the chosen tier's ladder start: the player picked a tier or a cap, or switched the guard off.
static func reset_session() -> void:
	step = 0
	pending = false
	cooldown_until_ms = 0
	_last_thermal_level = -1
	_nominal_since_ms = 0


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
