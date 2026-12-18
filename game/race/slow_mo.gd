class_name SlowMo
extends Node
## Short slow motion for race moments (a knockdown, the finish line). Engine.time_scale drops to `scale` for `hold_s`
## of REAL time, then eases back to the race pace over `ease_s`. Audio is not scaled by Engine.time_scale, so sound keeps its pitch.
## Runs while the tree is paused, so a pause never leaves the scale changed; leaving the tree (retry frees the World,
## leaving the race frees the scene) restores 1.0. Reduced motion other than "high" gives none. RaceScene builds one under
## its World. Frozen captures (time_scale 0 set by a devtool) are never touched.

const MIN_GAP_S: float = 8.0  ## between two moments (the finish ignores it)

const OFFLINE_PACE: float = 0.8
var _pace: float = 1.0
var active: bool = false
var triggered: int = 0  ## moments started this race (tests read it)
var _scale: float = 1.0
var _hold_s: float = 0.0
var _ease_s: float = 0.0
var _start_us: int = 0
var _last_ms: int = -1000000


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Keep rivals, traffic, the race clock and the player on the same simulation clock.
func set_pace(value: float) -> void:
	if _pace == value:
		return
	_pace = value
	restore()


## Starts a moment. Returns false when it is not allowed (reduced motion, paused, too soon, frozen capture).
func trigger(scale: float, hold_s: float, ease_s: float = 0.25, ignore_gap: bool = false) -> bool:
	var now_ms: int = Time.get_ticks_msec()
	if Settings.reduced_motion != "high" or not is_inside_tree() or get_tree().paused or is_zero_approx(Engine.time_scale):
		return false
	if active and not ignore_gap:
		return false
	if not ignore_gap and float(now_ms - _last_ms) < MIN_GAP_S * 1000.0:
		return false
	_last_ms = now_ms
	_scale = scale
	_hold_s = hold_s
	_ease_s = maxf(ease_s, 0.01)
	_start_us = Time.get_ticks_usec()
	active = true
	triggered += 1
	Engine.time_scale = scale
	return true


func _process(_delta: float) -> void:
	if is_zero_approx(Engine.time_scale):
		active = false
		return
	if get_tree().paused:
		if active or _pace != 1.0:
			restore()
		return
	if not active:
		if _pace != 1.0 and Engine.time_scale == 1.0:
			Engine.time_scale = _pace
		return
	var t: float = float(Time.get_ticks_usec() - _start_us) / 1000000.0
	if t >= _hold_s + _ease_s:
		restore()
	elif t > _hold_s:
		Engine.time_scale = lerpf(_scale, _pace, smoothstep(0.0, 1.0, (t - _hold_s) / _ease_s))


func restore() -> void:
	active = false
	if not is_zero_approx(Engine.time_scale):
		Engine.time_scale = 1.0 if get_tree().paused else _pace


func _exit_tree() -> void:
	if active or _pace != 1.0:
		_pace = 1.0
		restore()
