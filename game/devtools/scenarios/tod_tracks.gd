extends "res://devtools/capture_scenario.gd"
## Time of day on every track: the real race scene, autopilot player, 5 rivals, one chase-view shot 10 s after GO
## for each track (City 01, Maslak, Bogaz) at day, sunset and night. Shots are named <track>_<tod> (plus _<preset>
## when the preset is not high), e.g. city_day.png, maslak_sunset_low.png.
## Optional user args: --only=<track>:<tod> (one combination, e.g. --only=maslak:day), --tracks=city,maslak,
## --tods=day,night. Fails when the dev track, dev mule or DevWatermark shows up, or the race never starts.

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACKS: Dictionary = {
	"city": "res://world/city_01/city_01.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"yildirim": "res://world/istanbul_yildirim/istanbul_yildirim.tscn",
	"dolapdere": "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
}
const TODS: PackedStringArray = ["day", "sunset", "night"]
const OPPONENTS: int = 5
const SETTLE_FRAMES: int = 20
const WAIT_MAX_S: float = 30.0
const RACING_SHOT_S: float = 10.0

var _scene: RaceScene
var _go_ms: int = 0
var _go_seen: bool = false


func run() -> void:
	var tracks: PackedStringArray = _list_arg("--tracks=", PackedStringArray(TRACKS.keys()))
	var tods: PackedStringArray = _list_arg("--tods=", TODS)
	var only: String = _arg("--only=")
	if only != "":
		tracks = PackedStringArray([only.get_slice(":", 0)])
		tods = PackedStringArray([only.get_slice(":", 1)])
	tree.auto_accept_quit = false
	for t: String in tracks:
		for tod_id: String in tods:
			await _one(t, tod_id)
			if not is_instance_valid(tree.root):
				return


func _one(track_key: String, tod_id: String) -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 1 if "--flow" in OS.get_cmdline_user_args() else 2
	cfg.opponent_count = OPPONENTS
	cfg.track_scene = String(TRACKS[track_key])
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = tod_id
	cfg.rival_mix = true  # rivals drive a mix of catalog cars, as in the career, not six copies of the player's car
	cfg.event_id = "tod_%s" % track_key  # the grid is seeded by the event id (CarCatalog.rival_models): the default id gave every track the same six rivals, a career race has its own
	_go_seen = false
	_scene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	_scene.config = cfg
	MSTheme.set_phone("--phone" in OS.get_cmdline_user_args())  # --phone: iPhone HUD layout for the race capture
	tree.root.add_child(_scene)
	await cap.wait_frames(SETTLE_FRAMES)
	if "--diag-hide-skids" in OS.get_cmdline_user_args():
		var hidden: int = 0
		for node: Node in _scene.find_children("*", "MeshInstance3D", true, false):
			if node is SkidMarks:
				(node as SkidMarks).layers = 0  # _rebuild updates visible, but does not change render layers.
				hidden += 1
		print("tod_tracks: diagnostic hid %d skid meshes" % hidden)
	if "--diag-hide-contact-shadow" in OS.get_cmdline_user_args():
		var hidden_shadows: int = 0
		for node: Node in _scene.find_children("*", "GeometryInstance3D", true, false):
			if node is ContactShadow or node.name == "ContactShadowParked":
				(node as GeometryInstance3D).layers = 0
				hidden_shadows += 1
		print("tod_tracks: diagnostic hid %d contact shadow meshes" % hidden_shadows)
	if "--diag-no-road-ao" in OS.get_cmdline_user_args():
		var surfaces: int = 0
		for node: Node in _scene.track.find_children("*", "MeshInstance3D", true, false):
			var mesh_node: MeshInstance3D = node as MeshInstance3D
			if mesh_node.mesh == null:
				continue
			for surface: int in mesh_node.mesh.get_surface_count():
				var mat: ShaderMaterial = mesh_node.get_active_material(surface) as ShaderMaterial
				if mat != null and mat.shader != null and mat.shader.resource_path == "res://shaders/wet_asphalt.gdshader":
					print("tod_tracks: AO diagnostic %s surface %d before=%s texture=%s" % [mesh_node.get_path(), surface, str(mat.get_shader_parameter("ao_strength")), str(mat.get_shader_parameter("ao_tex"))])
					mat.set_shader_parameter("ao_strength", 0.0)
					surfaces += 1
		print("tod_tracks: diagnostic disabled road AO on %d asphalt surfaces" % surfaces)
		if surfaces == 0:
			cap.fail("road AO diagnostic found no asphalt surfaces")
	if "--diag-remove-player-visual" in OS.get_cmdline_user_args():
		var hidden_player: int = 0
		for node: Node in _scene.player.find_children("*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).layers = 0
			hidden_player += 1
		print("tod_tracks: diagnostic hid %d player geometry nodes" % hidden_player)
		if hidden_player == 0:
			cap.fail("player visual diagnostic found no geometry")
	if "--diag-hide-markings" in OS.get_cmdline_user_args():
		var hidden_markings: int = 0
		for node: Node in _scene.track.find_children("*", "MeshInstance3D", true, false):
			if node.name.begins_with("markings_"):
				(node as MeshInstance3D).layers = 0
				hidden_markings += 1
		print("tod_tracks: diagnostic hid %d marking meshes" % hidden_markings)
		if hidden_markings == 0:
			cap.fail("marking diagnostic found no marking meshes")
	if "--diag-flat-asphalt" in OS.get_cmdline_user_args():
		var flat := StandardMaterial3D.new()
		flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flat.albedo_color = Color(0.3, 0.3, 0.3)
		var flat_surfaces: int = 0
		for node: Node in _scene.track.find_children("*", "MeshInstance3D", true, false):
			var road_mesh: MeshInstance3D = node as MeshInstance3D
			if road_mesh.mesh == null:
				continue
			for surface: int in road_mesh.mesh.get_surface_count():
				var road_mat: ShaderMaterial = road_mesh.get_active_material(surface) as ShaderMaterial
				if road_mat != null and road_mat.shader != null and road_mat.shader.resource_path == "res://shaders/wet_asphalt.gdshader":
					road_mesh.set_surface_override_material(surface, flat)
					flat_surfaces += 1
		print("tod_tracks: diagnostic replaced %d asphalt surfaces with flat material" % flat_surfaces)
		if flat_surfaces == 0:
			cap.fail("flat asphalt diagnostic found no asphalt surfaces")
	if "--diag-road-unsplit" in OS.get_cmdline_user_args():
		var unsplit_sources: int = 0
		var hidden_pieces: int = 0
		for node: Node in _scene.track.find_children("road_*", "MeshInstance3D", true, false):
			var source: MeshInstance3D = node as MeshInstance3D
			if not source.has_meta(MeshSplitter.FAR_META) or source.mesh == null:
				continue
			source.visibility_range_begin = 0.0
			source.visibility_range_end = 0.0
			unsplit_sources += 1
			for child: Node in source.get_children():
				if child is MeshInstance3D and child.name.begins_with(String(source.name) + "_p"):
					(child as MeshInstance3D).layers = 0
					hidden_pieces += 1
		print("tod_tracks: diagnostic enabled %d full road meshes and hid %d split pieces" % [unsplit_sources, hidden_pieces])
		if unsplit_sources == 0 or hidden_pieces == 0:
			cap.fail("road unsplit diagnostic found no source meshes or pieces")
	if "--diag-no-lamp-pools" in OS.get_cmdline_user_args():
		var pool_draws: int = 0
		var pool_instances: int = 0
		for node: Node in _scene.track.find_children("LampPools_*", "MultiMeshInstance3D", true, false):
			var pool: MultiMeshInstance3D = node as MultiMeshInstance3D
			pool.layers = 0
			pool_draws += 1
			if pool.multimesh != null:
				pool_instances += pool.multimesh.instance_count
		print("tod_tracks: diagnostic hid %d lamp-pool draws containing %d instances" % [pool_draws, pool_instances])
		if pool_draws == 0:
			cap.fail("lamp-pool diagnostic found no meshes")
	if MSTheme.phone:  # the autopilot race builds no touch pads and a desktop has no touchscreen: add the phone player's pads, unbound
		var touch: TouchControls = (load(RaceScene.TOUCH_SCENE) as PackedScene).instantiate() as TouchControls
		touch.force_visible = true
		_scene.hud.add_child(touch)
	if _scene.dev_track_used or _scene.dev_car_used or _scene.find_child("DevWatermark", true, false) != null:
		cap.fail("%s/%s: dev track, dev mule or DevWatermark present" % [track_key, tod_id])
		_scene.queue_free()
		return
	if "--flow" in OS.get_cmdline_user_args():
		await _flow(track_key, tod_id)
		_scene.queue_free()
		await cap.wait_frames(5)
		return
	_scene.race.race_started.connect(_on_go)
	var waited: float = 0.0
	while not _go_seen and waited < WAIT_MAX_S:
		await cap.wait_seconds(0.1)
		waited += 0.1
	if not _go_seen:
		cap.fail("%s/%s: race never started" % [track_key, tod_id])
		_scene.queue_free()
		return
	var since_go: float = (Time.get_ticks_msec() - _go_ms) / 1000.0
	var at_s: float = float(_arg("--at=")) if _arg("--at=") != "" else RACING_SHOT_S  # --at=5: shot 5 s after GO, named <track>_<tod>_t5
	if "--trace" in OS.get_cmdline_user_args():  # --trace: one line per wall second with the sim clock and every car
		var next_s: float = 0.0
		while (Time.get_ticks_msec() - _go_ms) / 1000.0 < at_s:
			await cap.wait_frames(1)
			var w: float = (Time.get_ticks_msec() - _go_ms) / 1000.0
			if w >= next_s:
				next_s += 1.0
				_print_trace(w)
	elif "--sim-clock" in OS.get_cmdline_user_args():  # --sim-clock: at_s on the race clock, not the wall clock (lavapipe runs slower than real time; before/after pairs land at the same spot)
		while _scene.race.race_time < at_s:
			await cap.wait_frames(1)
	elif since_go < at_s:
		await cap.wait_seconds(at_s - since_go)
	var suffix: String = "" if Settings.get_preset_id() == "high" else "_" + Settings.get_preset_id()
	if "--diag-hide-skids" in OS.get_cmdline_user_args():
		suffix += "_no_skids"  # Keep the reference capture intact.
	if "--diag-hide-contact-shadow" in OS.get_cmdline_user_args():
		suffix += "_no_contact_shadow"
	if "--diag-no-road-ao" in OS.get_cmdline_user_args():
		suffix += "_no_road_ao"
	if "--diag-remove-player-visual" in OS.get_cmdline_user_args():
		suffix += "_no_player_visual"
	if "--diag-hide-markings" in OS.get_cmdline_user_args():
		suffix += "_no_markings"
	if "--diag-flat-asphalt" in OS.get_cmdline_user_args():
		suffix += "_flat_asphalt"
	if "--diag-road-unsplit" in OS.get_cmdline_user_args():
		suffix += "_road_unsplit"
	if "--diag-no-lamp-pools" in OS.get_cmdline_user_args():
		suffix += "_no_lamp_pools"
	if _arg("--at=") != "":
		suffix += "_t" + _arg("--at=")
	if "--no-roadside" in OS.get_cmdline_user_args():
		suffix += "_no_roadside"  # RoadsideRhythm A/B
	var sun: Light3D = _scene.track.find_child("Sun", true, false) as Light3D
	print("tod_tracks: %s/%s sun=%s shadow=%s" % [track_key, tod_id, str(sun != null), str(sun != null and sun.shadow_enabled)])
	if "--casters" in OS.get_cmdline_user_args():
		_print_casters()
	if "--red" in OS.get_cmdline_user_args():
		_print_reds()
	if _arg("--diag-ray=") != "":
		_diag_mesh_ray(_arg("--diag-ray="))
	if "--nohud" in OS.get_cmdline_user_args():  # --nohud: clean frame (career track thumbnails), shot name gets _nohud
		_scene.hud.visible = false
		suffix += "_nohud"
		await cap.wait_frames(3)
	await cap.wait_frames(2)
	var vp_rid: RID = tree.root.get_viewport_rid()
	var ps: float = _scene.track.get_progress(_scene.player.global_position)
	print("tod_tracks: player s=%.1f lat=%.1f kmh=%.0f sim=%.2f" % [ps, _scene.track.get_lateral_offset(_scene.player.global_position, ps), _scene.player.speed_kmh, _scene.race.race_time])
	_print_framing()
	print("tod_tracks: COUNTS %s/%s%s draws=%d prims=%d" % [track_key, tod_id, suffix,
		RenderingServer.viewport_get_render_info(vp_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		RenderingServer.viewport_get_render_info(vp_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
	await cap.shot("%s_%s%s" % [track_key, tod_id, suffix])
	if "--sky" in OS.get_cmdline_user_args():
		await _sky_shot("%s_%s%s_sky" % [track_key, tod_id, suffix])
	if "--facade" in OS.get_cmdline_user_args():
		await _facade_shot("%s_%s%s_facade" % [track_key, tod_id, suffix])
	if _arg("--spot=") != "":
		await _spot_shots("%s_%s%s_spot" % [track_key, tod_id, suffix])
	_scene.queue_free()
	await cap.wait_frames(5)


## Diagnostic: render-mesh triangle hits, not physics colliders. Results are sorted nearest first.
func _diag_mesh_ray(pixel_arg: String) -> void:
	var cam: Camera3D = tree.root.get_viewport().get_camera_3d()
	for pair: String in pixel_arg.split(";"):
		var xy: PackedStringArray = pair.split(",")
		if xy.size() != 2:
			continue
		var pixel := Vector2(float(xy[0]), float(xy[1]))
		var origin: Vector3 = cam.project_ray_origin(pixel)
		var direction: Vector3 = cam.project_ray_normal(pixel)
		var hits: Array = []
		for node: Node in _scene.track.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = node as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree() or (mi.layers & cam.cull_mask) == 0:
				continue
			var inv: Transform3D = mi.global_transform.affine_inverse()
			var ro: Vector3 = inv * origin
			var rd: Vector3 = inv.basis * direction
			for s: int in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
					continue
				var arrays: Array = mi.mesh.surface_get_arrays(s)
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var count: int = indices.size() if not indices.is_empty() else verts.size()
				for i: int in range(0, count - 2, 3):
					var a: Vector3 = verts[indices[i] if not indices.is_empty() else i]
					var b: Vector3 = verts[indices[i + 1] if not indices.is_empty() else i + 1]
					var c: Vector3 = verts[indices[i + 2] if not indices.is_empty() else i + 2]
					var point: Variant = Geometry3D.ray_intersects_triangle(ro, rd, a, b, c)
					if point == null:
						continue
					var world: Vector3 = mi.global_transform * (point as Vector3)
					var normal: Vector3 = (b - a).cross(c - a).normalized()
					var material: Material = mi.get_active_material(s)
					hits.append([origin.distance_to(world), str(mi.get_path()), s, str(material.resource_name) if material != null else "null", str(normal), str((mi.global_transform.basis.inverse().transposed() * normal).normalized()), normal.dot(rd)])
		hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("tod_tracks: mesh ray pixel=%s nearest=%s fields=[distance,path,surface,material,local_normal,world_normal,ray_dot_local_normal]" % [pair, str(hits.slice(0, 10))])


## --flow: a one-lap race, then grid intro, results screen and one replay shot, all at this hour (<track>_<tod>_grid,
## _results, _replay). Slow (a whole lap).
func _flow(track_key: String, tod_id: String) -> void:
	var waited: float = 0.0
	while not _scene.camera.intro_active() and waited < 30.0:
		await cap.wait_seconds(0.1)
		waited += 0.1
	while _scene.camera.intro_active() and _scene.camera.intro_progress() < 0.5:
		await cap.wait_frames(1)
	await cap.shot("%s_%s_grid" % [track_key, tod_id])
	waited = 0.0
	while not _scene.results_screen.visible and waited < 300.0:
		await cap.wait_seconds(0.5)
		waited += 0.5
	if not _scene.results_screen.visible:
		cap.fail("%s/%s: results never appeared" % [track_key, tod_id])
		return
	await cap.wait_seconds(1.0)
	await cap.shot("%s_%s_results" % [track_key, tod_id])
	await cap.wait_seconds(5.0)  # the intro has handed over to the board over the finish orbit
	await cap.shot("%s_%s_results_board" % [track_key, tod_id])
	_scene.results_screen._replay_btn.pressed.emit()
	await cap.wait_seconds(6.0)
	await cap.shot("%s_%s_replay" % [track_key, tod_id])


## Diagnostic (--casters): shadow casters of the scene grouped by their top two ancestors under the race scene.
func _print_casters() -> void:
	var groups: Dictionary = {}
	for n: Node in _scene.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n as GeometryInstance3D
		if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not gi.is_visible_in_tree():
			continue
		var rel: PackedStringArray = String(_scene.get_path_to(gi)).split("/")
		var key: String = "/".join(rel.slice(0, 4 if "Geometry" in rel else 3))
		groups[key] = int(groups.get(key, 0)) + 1
	for k: String in groups:
		print("tod_tracks: casters %s = %d" % [k, groups[k]])


## Diagnostic (--red): what covers screen pixel --px=x,y (default 1870,510): every mesh within 150 m whose projected
## AABB contains it, smallest first, with its materials.
func _print_reds() -> void:
	for spec: String in (_arg("--px=") if _arg("--px=") != "" else "1870,510").split(";"):
		var px: PackedStringArray = spec.split(",")
		print("tod_tracks: px %s" % spec)
		_print_reds_at(Vector2(float(px[0]), float(px[1])))


func _print_reds_at(target: Vector2) -> void:
	var cam: Camera3D = tree.root.get_viewport().get_camera_3d()
	var vp: Vector2 = Vector2(cam.get_viewport().get_visible_rect().size)
	print("tod_tracks: viewport %s" % str(vp))
	var hits: Array = []
	for nb: Node in _scene.find_children("*newspaper_box*", "MultiMeshInstance3D", true, false):
		var nm: MultiMesh = (nb as MultiMeshInstance3D).multimesh
		for si3: int in nm.mesh.get_surface_count():
			var mm3: StandardMaterial3D = nm.mesh.surface_get_material(si3) as StandardMaterial3D
			if mm3 != null:
				print("tod_tracks: paper %s %s albedo=%s metal=%s rough=%s shading=%s" % [nb.name, mm3.resource_name, str(mm3.albedo_color), str(mm3.metallic), str(mm3.roughness), str(mm3.shading_mode)])
	for n: Node in _scene.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n as GeometryInstance3D
		if not gi.is_visible_in_tree() or "RigidBody3D" in String(_scene.get_path_to(gi)):
			continue
		var box: AABB = gi.get_aabb()
		if gi is MultiMeshInstance3D:
			var mmi: MultiMeshInstance3D = gi as MultiMeshInstance3D
			if mmi.multimesh == null or mmi.multimesh.mesh == null:
				continue
			var mb: AABB = mmi.multimesh.mesh.get_aabb()
			for k: int in mmi.multimesh.instance_count:
				var ixf: Transform3D = mmi.global_transform * mmi.multimesh.get_instance_transform(k)
				var lo2 := Vector2(1e9, 1e9)
				var hi2 := Vector2(-1e9, -1e9)
				var ok2: bool = true
				for i2: int in 8:
					var w2: Vector3 = ixf * mb.get_endpoint(i2)
					if cam.is_position_behind(w2):
						ok2 = false
						break
					var sp2: Vector2 = cam.unproject_position(w2)
					lo2 = lo2.min(sp2)
					hi2 = hi2.max(sp2)
				if ok2 and target.x >= lo2.x and target.x <= hi2.x and target.y >= lo2.y and target.y <= hi2.y:
					var mats2: PackedStringArray = []
					for si2: int in mmi.multimesh.mesh.get_surface_count():
						var m2: Material = mmi.multimesh.mesh.surface_get_material(si2)
						var sm2: StandardMaterial3D = m2 as StandardMaterial3D
						var tag: String = m2.resource_name if m2 != null else "null"
						if sm2 != null:
							tag += " albedo=%s metal=%s rough=%s emis=%s vc=%s" % [str(sm2.albedo_color), str(sm2.metallic), str(sm2.roughness), str(sm2.emission_enabled), str(sm2.vertex_color_use_as_albedo)]
							tag += " shade=%d transp=%d amb_off=%s unshaded_cull=%d tex=%s nrm=%s ao=%s" % [sm2.shading_mode, sm2.transparency, str(sm2.disable_ambient_light), sm2.cull_mode, str(sm2.albedo_texture != null), str(sm2.normal_enabled), str(sm2.ao_enabled)]
						mats2.append(tag)
					print("tod_tracks: mmhit area=%.0f %s #%d mats=%s override=%s" % [(hi2.x - lo2.x) * (hi2.y - lo2.y), _scene.get_path_to(mmi), k, str(mats2), str(mmi.material_override)])
			continue
		var lo := Vector2(1e9, 1e9)
		var hi := Vector2(-1e9, -1e9)
		var ok: bool = true
		for i: int in 8:
			var w: Vector3 = gi.global_transform * box.get_endpoint(i)
			if cam.is_position_behind(w):
				ok = false
				break
			var sp: Vector2 = cam.unproject_position(w)
			lo = lo.min(sp)
			hi = hi.max(sp)
		if ok and target.x >= lo.x and target.x <= hi.x and target.y >= lo.y and target.y <= hi.y:
			var d: float = (gi.global_transform * box.get_center()).distance_to(cam.global_position)
			hits.append([(hi.x - lo.x) * (hi.y - lo.y), d, gi])
	hits.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	_ray_pick(cam, target, hits)
	for h: Array in hits.slice(0, 8):
		var g: GeometryInstance3D = h[2]
		var mn: PackedStringArray = []
		var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else null
		if mesh != null:
			for si: int in mesh.get_surface_count():
				var m: Material = (g as MeshInstance3D).get_surface_override_material(si)
				if m == null:
					m = mesh.surface_get_material(si)
				mn.append(m.resource_name if m != null else "null")
		print("tod_tracks: hit area=%.0f dist=%.1f %s mats=%s override=%s size=%s" % [h[0], h[1], _scene.get_path_to(g), str(mn), str(g.material_override), str(g.get_aabb().size)])


## Exact pick for --red: the ray through the pixel against every triangle of the meshes whose screen box holds it;
## (every visible MeshInstance3D whose box the ray crosses; hits is unused) prints the nearest three surfaces it hits (mesh path, surface index, material, distance).
func _ray_pick(cam: Camera3D, target: Vector2, hits: Array) -> void:
	var o: Vector3 = cam.project_ray_origin(target)
	var d: Vector3 = cam.project_ray_normal(target)
	var found: Array = []
	for n: Node in _scene.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or (mi.layers & cam.cull_mask) == 0:  # mirror-only copies live on another layer
			continue
		var inv: Transform3D = mi.global_transform.affine_inverse()
		var lo: Vector3 = inv * o
		var ld: Vector3 = (inv.basis * d).normalized()
		if mi.get_aabb().intersects_ray(lo, ld) == null:
			continue
		for si: int in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for t: int in range(0, idx.size() - 2, 3):
				var hp: Variant = Geometry3D.ray_intersects_triangle(lo, ld, v[idx[t]], v[idx[t + 1]], v[idx[t + 2]])
				if hp != null:
					var m: Material = mi.get_surface_override_material(si)
					if m == null:
						m = mi.mesh.surface_get_material(si)
					var nrm: Vector3 = (v[idx[t + 1]] - v[idx[t]]).cross(v[idx[t + 2]] - v[idx[t]]).normalized()
					var vn: String = " back" if ld.dot(nrm) < 0.0 else " front"  # Godot front faces wind clockwise: the cross product points out of the back
					if arr[Mesh.ARRAY_NORMAL] != null:
						vn += " vn=%s" % str((arr[Mesh.ARRAY_NORMAL] as PackedVector3Array)[idx[t]])
					if arr[Mesh.ARRAY_COLOR] != null:
						vn += " vc=%s" % str((arr[Mesh.ARRAY_COLOR] as PackedColorArray)[idx[t]])
					if m is StandardMaterial3D:
						var st: StandardMaterial3D = m
						vn += " std albedo=%s tex=%s vc_albedo=%s ao=%s shade=%d" % [str(st.albedo_color), str(st.albedo_texture != null), str(st.vertex_color_use_as_albedo), str(st.ao_enabled), st.shading_mode]
					vn += " at=%s vis=%.0f-%.0f cam_d=%.0f" % [str(mi.global_transform * (hp as Vector3)), mi.visibility_range_begin, mi.visibility_range_end, mi.global_transform.origin.distance_to(o)]
					found.append([o.distance_to(mi.global_transform * (hp as Vector3)), _scene.get_path_to(mi), si, (m.resource_name if m != null else "null") + vn, nrm, m])
	for n: Node in _scene.find_children("*", "MultiMeshInstance3D", true, false):  # impostors, props: per instance
		var mmi: MultiMeshInstance3D = n as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.multimesh.mesh == null or not mmi.is_visible_in_tree() or (mmi.layers & cam.cull_mask) == 0:
			continue
		var mesh: Mesh = mmi.multimesh.mesh
		var shown: int = mmi.multimesh.visible_instance_count if mmi.multimesh.visible_instance_count >= 0 else mmi.multimesh.instance_count
		for k: int in shown:
			var xf: Transform3D = mmi.global_transform * mmi.multimesh.get_instance_transform(k)
			var inv: Transform3D = xf.affine_inverse()
			var lo: Vector3 = inv * o
			var ld: Vector3 = (inv.basis * d).normalized()
			if mesh.get_aabb().intersects_ray(lo, ld) == null:
				continue
			for si: int in mesh.get_surface_count():
				var arr: Array = mesh.surface_get_arrays(si)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
				for t: int in range(0, idx.size() - 2, 3):
					var hp: Variant = Geometry3D.ray_intersects_triangle(lo, ld, v[idx[t]], v[idx[t + 1]], v[idx[t + 2]])
					if hp != null:
						var m: Material = mmi.material_override if mmi.material_override != null else mesh.surface_get_material(si)
						var nrm: Vector3 = (v[idx[t + 1]] - v[idx[t]]).cross(v[idx[t + 2]] - v[idx[t]]).normalized()
						var side: String = " back" if ld.dot(nrm) < 0.0 else " front"
						var vn: String = (" vn=%s" % str((arr[Mesh.ARRAY_NORMAL] as PackedVector3Array)[idx[t]])) if arr[Mesh.ARRAY_NORMAL] != null else ""
						vn += " vis=%.0f-%.0f cam_d=%.0f" % [mmi.visibility_range_begin, mmi.visibility_range_end, xf.origin.distance_to(o)]
						found.append([o.distance_to(xf * (hp as Vector3)), "%s #%d" % [_scene.get_path_to(mmi), k], si, (m.resource_name if m != null else "null") + side + vn, nrm, m])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for f: Array in found.slice(0, 5):
		var extra: String = ""
		if f[5] is ShaderMaterial:
			var sm: ShaderMaterial = f[5]
			extra = " shader=%s" % sm.shader.resource_path
		print("tod_tracks: ray dist=%.1f %s surf=%d mat=%s local_n=%s%s" % [f[0], f[1], f[2], f[3], str(f[4]), extra])


## Diagnostic (--sky): a wide camera 4 m above the player, looking along the car and 25 degrees up, so the sky,
## the sun and the skyline show without the HUD.
func _sky_shot(shot_name: String) -> void:
	var cam := Camera3D.new()
	cam.fov = 80.0
	tree.root.add_child(cam)
	var p: Vector3 = _scene.player.global_position
	var fwd: Vector3 = -_scene.player.global_transform.basis.z
	fwd.y = 0.0
	cam.global_position = p + Vector3.UP * 4.0
	cam.look_at(cam.global_position + fwd.normalized() * 10.0 + Vector3.UP * 5.0)
	cam.current = true
	_scene.hud.visible = false
	await cap.wait_frames(3)
	await cap.shot(shot_name)
	cam.queue_free()
	_scene.camera.make_current()
	_scene.hud.visible = true


## Diagnostic (--spot=s:lat:h:look_lat:ahead[:look_h[:x:y:z]],...): a free camera at track offset s, lat m right of the centre line,
## h m up, aimed at the point ahead m further on, look_lat m right and look_h (default h/2) up. One shot per spot (<name>_<i>), no HUD;
## with --red the pixel pick runs on each spot camera.
func _spot_shots(shot_name: String) -> void:
	var cam := Camera3D.new()
	cam.fov = 60.0
	tree.root.add_child(cam)
	_scene.hud.visible = false
	var i: int = 0
	for spec: String in _arg("--spot=").split(","):
		var v: PackedStringArray = spec.split(":")
		var s: float = float(v[0])
		var tan_v: Vector3 = _scene.track.get_tangent_at(s)
		tan_v.y = 0.0
		var right: Vector3 = tan_v.normalized().cross(Vector3.UP)
		var h: float = float(v[2])
		var s2: float = s + float(v[4])
		var right2: Vector3 = _scene.track.get_tangent_at(s2).cross(Vector3.UP).normalized()
		cam.global_position = _scene.track.get_point_at(s) + right * float(v[1]) + Vector3.UP * h
		if v.size() > 8:  # :x:y:z aims at a world point instead
			cam.look_at(Vector3(float(v[6]), float(v[7]), float(v[8])))
		else:
			cam.look_at(_scene.track.get_point_at(s2) + right2 * float(v[3]) + Vector3.UP * (float(v[5]) if v.size() > 5 else h * 0.5))
		cam.current = true
		await cap.wait_frames(8)
		if "--red" in OS.get_cmdline_user_args():
			print("tod_tracks: spot %d" % i)
			_print_reds()
		await cap.shot("%s_%d" % [shot_name, i])
		i += 1
	cam.queue_free()
	_scene.camera.make_current()
	_scene.hud.visible = true


## Diagnostic (--facade): close facade angle. Camera 2.2 m above the player, looking at the right-hand frontage 6 m
## ahead and 4 m up, 55 degree fov, so wall material, signs, shop windows and street lights show at pavement distance.
func _facade_shot(shot_name: String) -> void:
	var cam := Camera3D.new()
	cam.fov = 55.0
	tree.root.add_child(cam)
	var p: Vector3 = _scene.player.global_position
	var fwd: Vector3 = -_scene.player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP)
	cam.global_position = p + Vector3.UP * 2.2
	cam.look_at(cam.global_position + right * 14.0 + fwd * 6.0 + Vector3.UP * 4.0)
	cam.current = true
	_scene.hud.visible = false
	await cap.wait_frames(3)
	await cap.shot(shot_name)
	cam.queue_free()
	_scene.camera.make_current()
	_scene.hud.visible = true


func _print_trace(wall_s: float) -> void:
	var line: String = "tod_tracks: trace wall=%.1f sim=%.2f" % [wall_s, _scene.race.race_time]
	for car: ArcadeCar in _scene.cars:
		var s: float = _scene.track.get_progress(car.global_position)
		var lat: float = _scene.track.get_lateral_offset(car.global_position, s)
		var fwd: Vector3 = -car.global_transform.basis.z
		var tan_v: Vector3 = _scene.track.get_tangent_at(s)
		var yaw_err: float = rad_to_deg(Vector2(fwd.x, fwd.z).angle_to(Vector2(tan_v.x, tan_v.z)))
		var d: AIDriver = car.get_node_or_null("AIDriver") as AIDriver
		line += " | %s%s p%.3f l%5.1f yaw%4d v%3d g%d k%d" % [String(car.name).left(6), "*" if car == _scene.player else "", _scene.race.get_lap_progress(car), lat, int(yaw_err), int(car.speed_kmh), car.gear, d.stuck_count if d != null else -1]
	print(line)


func _on_go() -> void:
	_go_seen = true
	_go_ms = Time.get_ticks_msec()


func _arg(prefix: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return ""


func _list_arg(prefix: String, fallback: PackedStringArray) -> PackedStringArray:
	var v: String = _arg(prefix)
	return PackedStringArray(v.split(",")) if v != "" else fallback


## Chase framing: camera in the car's flat frame (back, up), lens, car pitch, speed, and where the rear bumper
## bottom (car space 0, -0.3, +2.3) lands on screen as a share of the height (1.0 = bottom edge). Read between frames:
## the camera has not followed the car yet, so it reads about a frame late (trust the picture).
func _print_framing() -> void:
	var cam: Camera3D = tree.root.get_viewport().get_camera_3d()
	var car: Node3D = _scene.player
	var xf: Transform3D = car.global_transform
	var fwd: Vector3 = Vector3(-xf.basis.z.x, 0.0, -xf.basis.z.z).normalized()
	var rel: Vector3 = cam.global_position - xf.origin
	var bumper: Vector3 = xf * Vector3(0.0, -0.3, 2.3)
	var vp: Vector2 = Vector2(cam.get_viewport().get_visible_rect().size)
	var py: float = cam.unproject_position(bumper).y / vp.y
	var cc: ChaseCamera = _scene.camera
	var anchor: Vector3 = xf.origin + Vector3.UP * cc.wall_ray_height_m
	var probe: Dictionary = cc._cast(anchor, anchor + (cam.global_position - anchor) * 1.6)
	print("tod_tracks: framing chase_fraction=%.2f wall_limit=%.2f ceiling=%.2f mode=%d hit=%s" % [cc._chase_fraction, cc._wall_limit, cc._ceiling_height_m, cc.mode, str(probe.get("collider", null)) + " " + (str((probe["collider"] as Node).get_path()) if probe.has("collider") else "")])
	print("tod_tracks: framing back=%.2f up=%.2f fov=%.1f car_pitch=%.1f cam_pitch=%.1f speed=%d bumper_y=%.3f" % [-rel.dot(fwd), rel.y, cam.fov, rad_to_deg(asin(clampf(-xf.basis.z.y, -1.0, 1.0))), rad_to_deg(asin(clampf(-cam.global_transform.basis.z.y, -1.0, 1.0))), int(_scene.player.speed_kmh), py])
