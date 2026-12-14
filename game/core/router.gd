extends Node
## Scene changes with a short fade through black. The fade is skipped headless and during capture,
## so goto() never waits on a tween there.

signal scene_changed(path: String)

@export_range(0.0, 2.0, 0.01) var fade_seconds: float = 0.25

var current_path: String = ""
var _params: Dictionary = {}
var _busy: bool = false
var _fade_enabled: bool = true
var _rect: ColorRect = null
var _card: Control = null
const LOADING_CARD: String = "res://ui/menus/loading_card.gd"


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_rect = ColorRect.new()
	_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_rect)
	# STREET EMPIRE loading card inside the fade: shown while the next scene loads, faded with the rect.
	if ResourceLoader.exists(LOADING_CARD):
		_card = (load(LOADING_CARD) as Script).new() as Control
		_card.modulate.a = 0.0
		_card.visible = false
		_rect.add_child(_card)
	_fade_enabled = DisplayServer.get_name() != "headless" and fade_seconds > 0.0 and not _is_capture_run()
	get_tree().scene_changed.connect(_on_tree_scene_changed)


## Gap audit row 3: iOS memory warning (propagated to every node) frees what rebuilds on demand.
func _notification(what: int) -> void:
	if what == NOTIFICATION_OS_MEMORY_WARNING:
		MemoryRelief.on_memory_warning(get_tree())


## Changes to scene_path. params are handed to the new scene through take_params().
## Returns once the new scene is the current scene (change_scene_to_file itself is deferred).
func goto(scene_path: String, params: Dictionary = {}) -> void:
	if _busy:
		push_warning("Router: busy, ignoring goto " + scene_path)
		return
	_busy = true
	_params = params.duplicate()
	# One loading picture from the menu to the grid: plain black in front of the loading screen, and no fade behind it, because
	# the race scene opens on the same picture (RaceWarmup).
	var fade: bool = _fade_enabled and not get_tree().current_scene is LoadingScreen
	var with_card: bool = scene_path != LoadingScreen.SCENE
	if fade:
		if _card != null and _card.has_method("show_for"):
			_card.call("show_for", params)
		await _fade(1.0, with_card)
	if await _change(scene_path):
		await get_tree().scene_changed
		if fade:
			await _fade(0.0, with_card)
	_busy = false


## Returns the params given to the last goto() and clears them.
func take_params() -> Dictionary:
	var p: Dictionary = _params
	_params = {}
	return p


func reload() -> void:
	var path: String = current_path
	if path.is_empty() and get_tree().current_scene != null:
		path = get_tree().current_scene.scene_file_path
	if path.is_empty():
		push_warning("Router: nothing to reload")
		return
	goto(path, {})


## Returns false if the scene cannot be loaded. The switch itself happens at the end of the frame. Behind the loading
## card (fade on) the scene loads on a worker thread and the card shows its real progress; otherwise it loads in place.
func _change(path: String) -> bool:
	if _fade_enabled and _card != null and _card.has_method("set_progress"):
		var packed: PackedScene = await _load_threaded(path)
		if packed != null:
			return get_tree().change_scene_to_packed(packed) == OK
	var err: Error = get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Router: cannot change scene to %s (error %d)" % [path, err])
		return false
	return true


## Loads path on a worker thread, feeding the card's bar each frame. null when the threaded load fails (the caller
## falls back to a plain load, which reports the error).
func _load_threaded(path: String) -> PackedScene:
	if ResourceLoader.load_threaded_request(path) != OK:
		return null
	var progress: Array = []
	while true:
		var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path, progress)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_card.call("set_progress", 1.0)
			return ResourceLoader.load_threaded_get(path) as PackedScene
		if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return null
		_card.call("set_progress", float(progress[0]) if not progress.is_empty() else 0.0)
		await get_tree().process_frame
	return null


func _on_tree_scene_changed() -> void:
	var cur: Node = get_tree().current_scene
	current_path = cur.scene_file_path if cur != null else ""
	scene_changed.emit(current_path)


func _fade(alpha: float, with_card: bool) -> void:
	if fade_seconds <= 0.0:
		return
	var tw: Tween = create_tween()
	tw.tween_property(_rect, "color:a", alpha, fade_seconds)
	if _card != null and with_card:
		_card.visible = true
		tw.parallel().tween_property(_card, "modulate:a", alpha, fade_seconds)
	await tw.finished
	if _card != null and alpha <= 0.0:
		_card.visible = false


func _is_capture_run() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			return true
	return false
