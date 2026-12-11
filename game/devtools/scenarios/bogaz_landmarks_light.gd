extends "res://devtools/scenarios/bogaz_landmarks.gd"
## Bogaz landmarks without the race: the Bogaz track scene (its own sky, sun, water, quay), its colour grade, the far
## shore with the bridge and the far mosque (FarScenery) and the near mosque (Landmarks), set up as RaceScene does it,
## and nothing else: no cars, traffic, crowd, street fronts or warm-up. For the CPU preview runner, where the full
## race scene on Bogaz does not finish (lavapipe). Same views and shot names as bogaz_landmarks, with a _light tag.
## Options: --tods=day,sunset,night (default day), --views=a,b (default mosque,bridge).


func run() -> void:
	var tods: PackedStringArray = _list("--tods=", PackedStringArray(["day"]))
	var views: PackedStringArray = _list("--views=", PackedStringArray(["mosque", "bridge"]))
	tree.auto_accept_quit = false
	for tod: String in tods:
		await _light(tod, views)


func _light(tod: String, views: PackedStringArray) -> void:
	var t0: int = Time.get_ticks_msec()
	var world := Node3D.new()
	world.name = "World"
	tree.root.add_child(world)
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	if "time_of_day" in track:
		track.set("time_of_day", tod)
	if not "--keep-buildings" in OS.get_cmdline_user_args():
		_strip_buildings(track)
	world.add_child(track)
	print("bogaz_landmarks_light: track in %d ms" % (Time.get_ticks_msec() - t0))
	TrackGrade.apply_to_world(world, TRACK, tod)
	var far := FarScenery.new()
	far.name = "FarScenery"
	world.add_child(far)
	far.setup(track, tod)
	var lm := Landmarks.new()
	lm.name = "Landmarks"
	world.add_child(lm)
	lm.setup(track)
	lm.set_night(1.0 if tod == "night" else (0.6 if tod == "sunset" else 0.0))
	print("bogaz_landmarks_light: landmarks in %d ms" % (Time.get_ticks_msec() - t0))
	await cap.wait_frames(PLACE_FRAMES)
	var suffix: String = ("" if Settings.get_preset_id() == "high" else "_" + Settings.get_preset_id()) + "_light"
	for view: String in views:
		var v: Array = _view_on(track, lm, view)
		var cam := Camera3D.new()
		cam.fov = float(v[2])
		cam.far = 6000.0
		world.add_child(cam)
		cam.global_transform = Transform3D(Basis.looking_at((v[1] as Vector3) - (v[0] as Vector3), Vector3.UP), v[0] as Vector3)
		cam.make_current()
		await cap.wait_frames(14)
		var vp: RID = tree.root.get_viewport_rid()
		print("bogaz_landmarks_light: COUNTS %s/%s%s draws=%d prims=%d (landmarks scene only, not the race budget)" % [view, tod, suffix,
			RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
		await cap.shot("bogaz_%s_%s%s" % [view, tod, suffix])
		cam.queue_free()
		await cap.wait_frames(2)
	world.queue_free()
	await cap.wait_frames(5)


const PREVIEW_LAYOUT: String = "user://bogaz_layout_no_buildings.json"
const PLACE_FRAMES: int = 4  ## Landmarks and FarScenery place themselves on the first physics tick


## The bogaz_landmarks views on a bare track (no RaceScene): same eye, target and fov.
func _view_on(tr: Track, lm: Landmarks, view: String) -> Array:
	match view:
		"mosque":
			var s: float = 262.0
			var c: Vector3 = tr.get_point_at(s)
			var r: Vector3 = _right(tr, s)
			return [c - r * 3.0 + Vector3.UP * 1.6, lm.hall_centre() + Vector3.UP * 4.0, 55.0]
		"bridge":
			var c3: Vector3 = tr.get_point_at(560.0)
			var r3: Vector3 = _right(tr, 560.0)
			return [c3 - r3 * 6.0 + Vector3.UP * 2.0, FarScenery.CENTRE + Vector3.UP * 85.0, 62.0]
		"mosque_close":  # nearer, for the relief: 70 m before the hall on the sea side of the road
			var s5: float = 262.0
			var c5: Vector3 = tr.get_point_at(s5)
			var r5: Vector3 = _right(tr, s5)
			var hall: Vector3 = lm.hall_centre()
			var eye: Vector3 = hall.lerp(c5 - r5 * 3.0, 0.55) + Vector3.UP * 3.0
			return [eye, hall + Vector3.UP * 8.0, 50.0]
		_:  # "bridge_close": the near tower and deck from the quay
			var c6: Vector3 = tr.get_point_at(560.0)
			var r6: Vector3 = _right(tr, 560.0)
			var eye6: Vector3 = c6 - r6 * 6.0 + Vector3.UP * 2.0
			return [eye6, eye6.lerp(FarScenery.CENTRE, 0.5) + Vector3.UP * 60.0, 34.0]



## lavapipe never finishes the shader compile of the first Bogaz kit building (bld_ahsap_row_c, verbose logs of runs
## 48641287327 and 48667094411), so this preview builds the track from a copy of its layout without the "building"
## instances: the far shore, the bridge, the mosques, the road, quay and props stay. --keep-buildings keeps them.
func _strip_buildings(track: Track) -> void:
	if not "layout_path" in track:
		return
	var src: String = String(track.get("layout_path"))
	var layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(src))
	if not layout is Dictionary:
		return
	var kept: Array = []
	for inst: Variant in (layout as Dictionary).get("instances", []):
		if not (inst is Dictionary and String((inst as Dictionary).get("kind", "")) == "building"):
			kept.append(inst)
	print("bogaz_landmarks_light: %d of %d layout instances kept (buildings left out, lavapipe preview only)" % [kept.size(), ((layout as Dictionary).get("instances", []) as Array).size()])
	(layout as Dictionary)["instances"] = kept
	var f := FileAccess.open(PREVIEW_LAYOUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(layout))
	f.close()
	track.set("layout_path", PREVIEW_LAYOUT)
