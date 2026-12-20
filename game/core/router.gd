extends Node
## Scene changes with a short fade through black. The fade is skipped headless and during capture,
## so goto() never waits on a tween there.

signal scene_changed(path: String)
signal scene_changing

@export_range(0.0, 2.0, 0.01) var fade_seconds: float = 0.12

var current_path: String = ""
var _params: Dictionary = {}
var _busy: bool = false
var _fade_enabled: bool = true
var _rect: ColorRect = null
var _card: Control = null
const LOADING_CARD: String = "res://ui/menus/loading_card.gd"
const RACE_SCENE: String = "res://race/race_scene.tscn"
## What the menu screens share, kept between visits so a screen opened a second time does not read, decode and upload it
## again (a phone then compiles and uploads it again too). Dropped when a race starts loading; shaders stay for the session.
var _held: Dictionary = {}  ## path -> Resource (textures, car scenes, menu scenes)
var _held_shaders: Dictionary = {}  ## path -> Shader
var _held_cars: Array[String] = []  ## the car scenes the showroom and the garage used last (2: the stage's and the one browsed)
var _parked: Dictionary = {}  ## key -> Node (a built 3D stage, out of the tree)
var _warm_gen: int = 0  ## bumped by drop_held(): a warm-up that finishes after a race started loading is thrown away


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
		drop_held()
		MemoryRelief.on_memory_warning(get_tree())


func _exit_tree() -> void:
	drop_held()  # a parked 3D stage must go before the renderer does


## load(path), kept until drop_held(). The resource cache frees a resource the moment nothing holds it, so the next
## screen that wants it would read it again.
func hold(path: String) -> Resource:
	var into: Dictionary = _held_shaders if path.ends_with(".gdshader") else _held
	if not into.has(path):
		into[path] = load(path)
	return into[path]


## hold() for a car scene. Only the last two stay: a garage visit browses thirty cars and each is a few MB of meshes and textures.
func hold_car(path: String) -> PackedScene:
	_held_cars.erase(path)
	_held_cars.append(path)
	var packed: PackedScene = hold(path) as PackedScene
	while _held_cars.size() > 2:
		_held.erase(_held_cars.pop_front())
	return packed


## Keeps a built node (the main menu's showroom) out of the tree until take_parked() asks for it again.
func park(key: String, node: Node) -> void:
	if _parked.has(key) and _parked[key] != node:
		(_parked[key] as Node).free()
	_parked[key] = node


## The node parked under key without taking it, or null.
func parked_peek(key: String) -> Node:
	return _parked.get(key) as Node


## The node parked under key, or null. The caller owns it again.
func take_parked(key: String) -> Node:
	var n: Node = _parked.get(key) as Node
	_parked.erase(key)
	return n


## Frees everything held for the menus: a race needs the memory, and the next menu visit rebuilds on demand.
func drop_held() -> void:
	_warm_gen += 1
	_held.clear()
	for n: Variant in _parked.values():
		if is_instance_valid(n):
			(n as Node).free()
	_parked.clear()


## Reads the menu scenes the player is likely to open next on worker threads while the current screen idles, and keeps
## them in _held, so the tap finds them ready (goto() then skips the threaded load). delay_s lets the screen draw first.
## A result nobody takes would stay pinned by the loader for the session, so every request is taken here.
func warm(paths: Array, delay_s: float = 0.6) -> void:
	if _held.size() > 0 and paths.all(func(p: Variant) -> bool: return _held.has(p)):
		return
	var gen: int = _warm_gen
	await get_tree().create_timer(delay_s).timeout
	if gen != _warm_gen:
		return  # The player already left the menu. Do not compete with the track load.
	var todo: Array[String] = []
	for p: Variant in paths:
		var path: String = str(p)
		if _held.has(path) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path) == OK:
			todo.append(path)
	while not todo.is_empty():
		await get_tree().process_frame
		for path: String in todo.duplicate():
			var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			todo.erase(path)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				var res: Resource = ResourceLoader.load_threaded_get(path)
				if gen == _warm_gen and res != null and not _held.has(path):
					_held[path] = res


## Changes to scene_path. params are handed to the new scene through take_params().
## Returns once the new scene is the current scene (change_scene_to_file itself is deferred).
func goto(scene_path: String, params: Dictionary = {}) -> void:
	if _busy:
		push_warning("Router: busy, ignoring goto " + scene_path)
		return
	_busy = true
	scene_changing.emit()
	_params = params.duplicate()
	# One loading picture from the menu to the grid: plain black in front of the loading screen, and no fade behind it, because
	# the race scene opens on the same picture (RaceWarmup).
	var fade: bool = _fade_enabled and not get_tree().current_scene is LoadingScreen
	var with_card: bool = scene_path != LoadingScreen.SCENE
	var to_race: bool = scene_path == LoadingScreen.SCENE or scene_path == RACE_SCENE
	if to_race:
		drop_held()
	if fade:
		if _card != null and _card.has_method("show_for"):
			_card.call("show_for", params)
		await _fade(1.0, with_card)
	var cur: Node = get_tree().current_scene
	if cur != null and not to_race and cur.has_method("park_3d"):
		cur.call("park_3d")  # screen is black: the leaving screen hands its built 3D stage over for the next visit
	if await _change(scene_path, not to_race):
		await get_tree().scene_changed
		if fade:
			# The first frames of a new 3D screen are its slowest (shaders, probes, uploads): they draw behind the black.
			await get_tree().process_frame
			await get_tree().process_frame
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
func _change(path: String, keep: bool = false) -> bool:
	if keep and _held.has(path):
		return get_tree().change_scene_to_packed(_held[path] as PackedScene) == OK
	if _fade_enabled and _card != null and _card.has_method("set_progress"):
		var packed: PackedScene = await _load_threaded(path)
		if packed != null:
			if keep:
				_held[path] = packed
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
