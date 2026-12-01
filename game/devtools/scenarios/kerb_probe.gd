extends "res://devtools/capture_scenario.gd"
## Kerb / road-edge close look at one route distance: oblique shots (lit and wireframe) at a point on the road edge.
## godot ... capture_boot.tscn -- --capture=kerb_probe --track=bogaz --s=1482 --side=-1 [--tag=before]
## Shots kerb_<tag>_<track>_s<S>_lit, _wire. Tracks: bogaz, galata, maslak, city.

const TRACKS: Dictionary = {
	"bogaz": ["res://world/istanbul_bogaz/istanbul_bogaz.tscn", "res://assets/world/istanbul_bogaz/istanbul_bogaz_centerline.json"],
	"galata": ["res://world/istanbul_galata/istanbul_galata.tscn", "res://assets/world/istanbul_galata/istanbul_galata_centerline.json"],
	"maslak": ["res://world/istanbul_maslak/istanbul_maslak.tscn", "res://assets/world/istanbul_maslak/istanbul_maslak_centerline.json"],
	"city": ["res://world/city_01/city_01.tscn", "res://assets/world/city_01/city_01_centerline.json"],
}


func run() -> void:
	var key: String = "bogaz"
	var s_m: float = 1482.0
	var side: float = -1.0
	var tag: String = "x"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--track="):
			key = a.trim_prefix("--track=")
		elif a.begins_with("--s="):
			s_m = a.trim_prefix("--s=").to_float()
		elif a.begins_with("--side="):
			side = a.trim_prefix("--side=").to_float()
		elif a.begins_with("--tag="):
			tag = a.trim_prefix("--tag=")
	var city: Node = await cap.load_scene(TRACKS[key][0])
	if city == null:
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TRACKS[key][1]))
	var best: Dictionary = {}
	var fwd_e: Dictionary = {}
	var smp: Array = d["samples"]
	for i: int in smp.size():
		var e: Dictionary = smp[i]
		if best.is_empty() or absf(float(e["offset_m"]) - s_m) < absf(float(best["offset_m"]) - s_m):
			best = e
			fwd_e = smp[(i + 1) % smp.size()]
	var p: Array = best["pos"]
	var r: Array = best["right"]
	var t: Array = best["tangent"]
	var w: float = float(best["width"])
	var pt := Vector3(p[0], p[1], p[2]) + Vector3(r[0], 0, r[2]) * side * (w * 0.5 - 0.5)
	var back := Vector3(t[0], 0, t[2])
	var cam := Camera3D.new()
	cam.fov = 60.0
	city.add_child(cam)
	cam.current = true
	cam.global_position = pt - back * 9.0 + Vector3(r[0], 0, r[2]) * (-side) * 2.0 + Vector3(0, 3.2, 0)
	cam.look_at(pt + back * 3.0, Vector3.UP)
	await cap.wait_frames(40)
	var nm: String = "kerb_%s_%s_s%d" % [tag, key, int(s_m)]
	await cap.shot(nm + "_lit")
	tree.root.get_viewport().debug_draw = Viewport.DEBUG_DRAW_WIREFRAME
	await cap.wait_frames(4)
	await cap.shot(nm + "_wire")
	tree.root.get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED
