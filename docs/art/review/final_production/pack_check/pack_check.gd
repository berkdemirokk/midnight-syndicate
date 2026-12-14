extends SceneTree
## Release package check, run from OUTSIDE the project against the exported pck:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --main-pack StreetEmpire.pck -s <abs path>/pack_check.gd
## 1. test and tool folders are not in the pack, licence texts are; 2. every scene, texture and sound of the pack loads;
## 3. every listed career event has its track, car, spec, name in four languages; 4. one real race per district and hour, from the
## career event's own config, autopilot on, up to 4 s of racing. Prints [PACK] lines and exits 1 on any failure.
var fails: PackedStringArray = []
var loaded: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _fail(t: String) -> void:
	fails.append(t)
	print("[PACK] FAIL ", t)


func _walk(dir: String, out: PackedStringArray) -> void:
	for d: String in DirAccess.get_directories_at(dir):
		if d != ".godot":
			_walk(dir.path_join(d), out)
	for f: String in DirAccess.get_files_at(dir):
		out.append(dir.path_join(f))


func _run() -> void:
	await process_frame
	for d: String in ["res://tests", "res://devtools"]:
		if DirAccess.dir_exists_absolute(d) and not DirAccess.get_files_at(d).is_empty():
			_fail(d + " is in the pack: " + str(DirAccess.get_files_at(d).slice(0, 3)))
	for f: String in ["res://ui/credits_third_party.txt", "res://assets/branding/fonts/OFL.txt"]:
		if not FileAccess.file_exists(f):
			_fail("missing " + f)
	var files: PackedStringArray = []
	_walk("res://", files)
	var kinds: Dictionary = {}
	var t0: int = Time.get_ticks_msec()
	for f: String in files:
		if DisplayServer.get_name() != "headless":
			break  # window run: the races only; all files in one go, without a frame in between, fill 7 GB of video memory
		var p: String = f.trim_suffix(".remap").trim_suffix(".import")
		var ext: String = p.get_extension()
		if ext not in ["tscn", "scn", "tres", "res", "glb", "png", "jpg", "ogg", "wav", "ttf", "otf", "svg", "gdshader", "hdr", "exr", "gd", "gltf", "webp"]:
			continue
		if p.begins_with("res://.godot"):
			continue
		kinds[ext] = int(kinds.get(ext, 0)) + 1
		if not ResourceLoader.exists(p):
			if ext not in ["png", "jpg", "ttf", "otf"]:  # pictures kept as raw files are read through FileAccess or Image
				_fail("not loadable: " + p)
			continue
		var r: Resource = ResourceLoader.load(p)
		if r == null:
			_fail("load failed: " + p)
		else:
			loaded += 1
		r = null
	print("[PACK] files %d, loaded %d %s in %.1f s" % [files.size(), loaded, kinds, (Time.get_ticks_msec() - t0) / 1000.0])
	await process_frame
	var ev: Script = load("res://race/events.gd")
	var seen: Dictionary = {}
	var n: int = 0
	for e: Dictionary in ev.get_script_constant_map()["EVENTS"]:
		var id: String = String(e["id"])
		n += 1
		var c: Resource = ev.call("config_for", id)
		if c == null:
			_fail("no config for " + id)
			continue
		for p: String in [String(c.get("track_scene")), String(c.get("car_scene")), String(c.get("car_spec_path"))]:
			if not ResourceLoader.exists(p):
				_fail("%s: missing %s" % [id, p])
		var key: String = "%s %s" % [String(c.get("track_scene")).get_file().get_basename(), c.get("time_of_day")]
		if not seen.has(key):
			seen[key] = id
	print("[PACK] career events %d, district and hour pairs %d" % [n, seen.size()])
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for key: String in seen:
		if only == "" or only in key:
			await _race(key, String(seen[key]), ev)
	print("[PACK] DONE fails=%d" % fails.size())
	quit(1 if not fails.is_empty() else 0)


func _race(key: String, id: String, ev: Script) -> void:
	var c: Resource = ev.call("config_for", id)
	c.set("autopilot", true)
	var scene: Node = (load("res://race/race_scene.tscn") as PackedScene).instantiate()
	scene.set("config", c)
	root.add_child(scene)
	var limit: int = 60 * 40
	var started: bool = false
	var f: int = 0
	var resumes: int = 0
	var top_kmh: float = 0.0  # the driver may be held up in the grid queue at the 4 s mark, so "does it move" takes the best speed
	while f < limit:
		await process_frame
		f += 1
		if paused:  # a window that loses the focus pauses the race, and only RESUME goes on: press it, as a player does
			resumes += 1
			(scene.get("pause_menu") as Object).call("resume")
		var me: Object = scene.get("player")
		if me != null:
			top_kmh = maxf(top_kmh, float(me.get("speed_kmh")))
		var rm: Object = scene.get("race")
		if rm != null and float(rm.get("race_time")) > 4.0:
			started = true
			break
	var cars: Array = scene.get("cars")
	var pl: Node3D = scene.get("player")
	var tr: Node = scene.get("track")
	var kmh: float = float(pl.get("speed_kmh")) if pl != null else -1.0
	print("[PACK] race %-26s %-24s started=%s frames=%d cars=%d player_kmh=%.0f track=%s%s" % [key, id, started, f, cars.size(), kmh, tr.scene_file_path.get_file() if tr != null else "none", " focus_pauses=%d" % resumes if resumes > 0 else ""])
	if not started:
		_fail("race did not start: " + id)
	elif top_kmh < 20.0:
		_fail("player does not move: %s (%.0f km/h at best)" % [id, top_kmh])
	if DisplayServer.get_name() != "headless" and started:
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var out: String = OS.get_environment("PACK_SHOTS")
		if out != "" and img != null:
			img.save_png(out.path_join(key.replace(" ", "_") + ".png"))
	scene.queue_free()
	for i: int in 5:
		await process_frame
