extends "res://devtools/capture_scenario.gd"
## Car cost through the race start (needs a window, not headless; idea from yildirim_attr.gd --launch): the real race
## scene, autopilot player, 5 rivals (catalog mix), the chase camera from GO for --at seconds (default 10). Every frame
## reads the frame primitive count (all passes: shadows and the road mirror included, what PerfProbe reports) and the
## main viewport's visible primitives; each 0.25 s window prints its max, the peak frame prints every car's distance to
## the camera and which LOD meshes it draws. At the end the tree is paused and each car is hidden in turn: the drop is
## that car's share at that moment. No shots. Options: --track=city|maslak|bogaz|galata|yildirim|dolapdere|taksim|nisantasi (default city), --at=<s>.
## Summary line: "CAR_LAUNCH <track> <preset> peak_total=<n> peak_visible=<n> peak_at=<s> peak_draws=<n>".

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


func run() -> void:
	var track_key: String = _arg("--track=") if _arg("--track=") != "" else "city"
	var at_s: float = float(_arg("--at=")) if _arg("--at=") != "" else 10.0
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.rival_mix = true
	cfg.track_scene = String(TRACKS[track_key])
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = _arg("--tod=") if _arg("--tod=") != "" else "night"
	var race: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	await cap.wait_frames(20)
	var go: Array[int] = [0]
	race.race.race_started.connect(func() -> void: go[0] = Time.get_ticks_msec())
	var waited: float = 0.0
	while go[0] == 0 and waited < 30.0:
		await cap.wait_seconds(0.1)
		waited += 0.1
	if go[0] == 0:
		cap.fail("%s: race never started" % track_key)
		race.queue_free()
		return
	var peak: Array = [0, 0, 0, 0.0, ""]  # total, visible, draws, seconds after GO, car report at that frame
	var win: Array[int] = [0, 0, 0]
	var slot: int = 0
	while Time.get_ticks_msec() - go[0] < int(at_s * 1000.0):
		await cap.wait_frames(1)
		var t: float = (Time.get_ticks_msec() - go[0]) / 1000.0
		var s: int = int(t / 0.25)
		if s != slot:
			print("CAR_LAUNCH_WIN t=%.2f max_total=%d max_visible=%d max_draws=%d" % [slot * 0.25, win[0], win[1], win[2]])
			win = [0, 0, 0]
			slot = s
		var tot: int = _total()
		win = [maxi(win[0], tot), maxi(win[1], _visible()), maxi(win[2], _draws())]
		if tot > int(peak[0]):
			peak = [tot, _visible(), _draws(), t, _cars_report(race)]
	print("CAR_LAUNCH %s %s peak_total=%d peak_visible=%d peak_at=%.2f peak_draws=%d" % [track_key, Settings.get_preset_id(), peak[0], peak[1], peak[3], peak[2]])
	print("CAR_LAUNCH_PEAK_CARS %s" % peak[4])
	tree.paused = true
	await cap.wait_frames(10)
	var base: int = _total()
	print("CAR_ATTR total=%d cars: %s" % [base, _cars_report(race)])
	for car: Node in race.cars:
		var c3: Node3D = car as Node3D
		c3.visible = false
		await cap.wait_frames(4)
		print("CAR_ATTR  %8d  %s" % [base - _total(), car.name])
		c3.visible = true
		await cap.wait_frames(2)
		if "--meshes" in OS.get_cmdline_user_args() and c3.global_position.distance_to(tree.root.get_camera_3d().global_position) < 40.0:
			for n: Node in car.find_children("*", "GeometryInstance3D", true, false):  # which meshes of a near car carry its cost
				var gi: GeometryInstance3D = n as GeometryInstance3D
				if not gi.is_visible_in_tree():
					continue
				gi.visible = false
				await cap.wait_frames(4)
				var d: int = base - _total()
				gi.visible = true
				await cap.wait_frames(2)
				if d >= 300:
					print("CAR_ATTR    %8d  %s layers=%d shadow=%d range=%.1f-%.1f+%.1f fade=%d bias=%.2f lods=%s" % [d, car.get_path_to(gi), gi.layers, gi.cast_shadow, gi.visibility_range_begin, gi.visibility_range_end, gi.visibility_range_end_margin, gi.visibility_range_fade_mode, gi.lod_bias, _lod_counts(gi)])
	tree.paused = false
	race.queue_free()
	await cap.wait_frames(5)


## "<car> <dist>m L<lods drawn>" for every car: the LOD roots whose meshes are inside their visibility range from the camera.
func _cars_report(race: RaceScene) -> String:
	var cam: Camera3D = tree.root.get_camera_3d()
	var parts: PackedStringArray = []
	for car: ArcadeCar in race.cars:
		var lod: CarLod = race._car_lod(car)
		var d: float = car.global_position.distance_to(cam.global_position)
		var drawn: String = ""
		if lod != null:
			for i: int in lod.lods_drawn_at(lod.global_position.distance_to(cam.global_position)):
				drawn += str(i)
		parts.append("%s %.1fm L%s" % [car.name, d, drawn])
	return ", ".join(parts)


## Mesh LOD edge lengths per surface ("s0:0.002,0.010 s1:..."): which meshes carry levels the engine can pick.
func _lod_counts(gi: GeometryInstance3D) -> String:
	var mesh: Mesh = (gi as MeshInstance3D).mesh if gi is MeshInstance3D else ((gi as MultiMeshInstance3D).multimesh.mesh if gi is MultiMeshInstance3D else null)
	if not (mesh is ArrayMesh):
		return "-"
	var parts: PackedStringArray = []
	for s: int in mesh.get_surface_count():
		var e: PackedStringArray = []
		for lv: Array in CarDrawMerge.surface_lods(mesh as ArrayMesh, s):
			e.append("%.4f" % float(lv[0]))
		parts.append("s%d:%s" % [s, ",".join(e)])
	return " ".join(parts)


func _arg(prefix: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return ""


func _total() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)


func _visible() -> int:
	return RenderingServer.viewport_get_render_info(tree.root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)


func _draws() -> int:
	return RenderingServer.viewport_get_render_info(tree.root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
