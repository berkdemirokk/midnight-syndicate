extends "res://tests/test_case.gd"
## Barcelona street-name plaques (prop_sign_bcn_plaque_*): the shipped GLBs and their textured materials, the catalog
## entries, and the placement in the four Barcelona layouts (each plaque flat on a first-row facade, 3.5 m up, at least 6 m
## from the centreline, every 60-90 m per side, counts per track). The four scenes build with no missing prop.

const KIT: String = "res://assets/world/kits/barcelona/"
const TRACKS: Dictionary = {
	"eixample": "res://world/barcelona_eixample/barcelona_eixample.tscn",
	"montjuic": "res://world/barcelona_montjuic/barcelona_montjuic.tscn",
	"garraf": "res://world/barcelona_garraf/barcelona_garraf.tscn",
	"sitges": "res://world/barcelona_sitges/barcelona_sitges.tscn",
}
## track -> [min plaques, max plaques, min per side]
const COUNTS: Dictionary = {
	"eixample": [24, 36, 10], "montjuic": [14, 26, 7], "garraf": [18, 32, 8], "sitges": [18, 32, 8],
}
const PLAQUE_COUNT: int = 9  ## 8 streets + the promenade
const MIN_FROM_CENTRE_M: float = 6.0
const MOUNT_Z: float = 3.5
const PLATE_H: float = 0.4
const MAX_TRIS: int = 60
## Half width of the wall the plaque corner sits on where it is not the bbox width / 2 (the bbox adds the 0.55 m eaves; a chamfer's front is the 16 / 18 m face)
const WALL_HALF: Dictionary = {"bld_bcn_med_white_a": 5.6, "bld_bcn_med_white_b": 7.8, "bld_bcn_xamfra_a": 8.0, "bld_bcn_xamfra_b": 9.0}


func _layout(track: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/barcelona_%s/barcelona_%s_layout.json" % [track, track]))


func _plaques(layout: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for v: Variant in layout["instances"]:
		var d: Dictionary = v
		if String(d.get("asset", "")).begins_with("sign_bcn_plaque_"):
			out.append(d)
	return out


func _vec(a: Variant) -> Vector3:
	var arr: Array = a
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))


func test_assets_load_and_are_textured() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KIT + "catalog.json"))
	var items: Dictionary = {}
	for v: Variant in catalog["items"]:
		var it: Dictionary = v
		if String(it["id"]).begins_with("sign_bcn_plaque_"):
			items[String(it["id"])] = it
	check(items.size() == PLAQUE_COUNT, "catalog has %d plaque items, want %d" % [items.size(), PLAQUE_COUNT])
	var mats: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KIT + "materials.json"))["materials"]
	for id: String in items:
		var it: Dictionary = items[id]
		check(String(it["category"]) == "sign" and String(it["mount"]) == "wall", "%s category/mount" % id)
		check(int(it["tris"]) > 0 and int(it["tris"]) < MAX_TRIS, "%s has %d tris, want < %d" % [id, int(it["tris"]), MAX_TRIS])
		var path: String = KIT + String(it["file"])
		check(ResourceLoader.exists(path), "%s missing" % path)
		var scene: PackedScene = load(path) as PackedScene
		check(scene != null, "%s does not load" % path)
		if scene == null:
			continue
		var root: Node3D = scene.instantiate() as Node3D
		var tris: int = 0
		var surfaces: int = 0
		for n: Node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (n as MeshInstance3D).mesh
			for s: int in mesh.get_surface_count():
				surfaces += 1
				var arr: Array = mesh.surface_get_arrays(s)
				tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		root.free()
		check(surfaces >= 1 and tris == int(it["tris"]), "%s mesh tris %d vs catalog %d" % [id, tris, int(it["tris"])])
		for m: Variant in it["materials"]:
			var mname: String = String(m)
			check(mats.has(mname), "%s: material %s not in materials.json" % [id, mname])
			var mat: Material = MaterialLibrary.get_material(mname)
			check(mat is StandardMaterial3D, "%s: %s is not a StandardMaterial3D" % [id, mname])
			var tex: Texture2D = (mat as StandardMaterial3D).albedo_texture if mat is StandardMaterial3D else null
			check(tex != null, "%s: %s has no albedo texture (unbound or flat colour)" % [id, mname])
			if tex != null:
				var sz: Vector2i = Vector2i(tex.get_size())
				# source 1024x512, imported with process/size_limit=256 (0.8 m plate, legible within ~10 m; ~0.35 MB instead of ~2.8 MB)
				check(sz == Vector2i(256, 128), "%s texture size %s, want 256x128 (size_limit 256)" % [mname, str(sz)])
	metric("plaque_assets", items.size())


func test_placement_per_track() -> void:
	for track: String in COUNTS:
		var layout: Dictionary = _layout(track)
		var centre: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/barcelona_%s/barcelona_%s_centerline.json" % [track, track]))
		var pts: Array[Vector2] = []
		for v: Variant in centre["samples"]:
			var p: Vector3 = _vec((v as Dictionary)["pos"])
			pts.append(Vector2(p.x, p.z))
		var buildings: Array[Dictionary] = []
		for v: Variant in layout["instances"]:
			var d: Dictionary = v
			if String(d["kind"]) == "building":
				buildings.append(d)
		var plaques: Array[Dictionary] = _plaques(layout)
		var lim: Array = COUNTS[track]
		metric(track + "_plaques", plaques.size())
		check(plaques.size() >= int(lim[0]) and plaques.size() <= int(lim[1]), "%s: %d plaques, want %d..%d" % [track, plaques.size(), int(lim[0]), int(lim[1])])
		var by_side: Dictionary = {"left": [], "right": []}
		var names: Dictionary = {}
		for p: Dictionary in plaques:
			by_side[String(p["side"])].append(float(p["s_offset_m"]))
			names[String(p["asset"])] = true
			check(String(p["category"]) == "facade", "%s: plaque category %s" % [track, String(p["category"])])
			var pos: Vector3 = _vec(p["position"])
			var yaw: float = float(p["yaw"])
			var host: Dictionary = {}
			for b: Dictionary in buildings:
				if String(b["asset"]) == String(p["host"]) and String(b["side"]) == String(p["side"]) and is_equal_approx(float(b["s_offset_m"]), float(p["s_offset_m"])):
					host = b
			check(not host.is_empty(), "%s: host building %s not found at s=%.1f" % [track, String(p["host"]), float(p["s_offset_m"])])
			if host.is_empty():
				continue
			check(is_equal_approx(float(host["yaw"]), yaw), "%s: plaque yaw differs from its facade at s=%.1f" % [track, float(p["s_offset_m"])])
			# facade-local coordinates: x along the wall, z out of it (front is +Z), y above the pavement
			var rel: Vector3 = pos - _vec(host["position"])
			var local_x: float = rel.x * cos(yaw) - rel.z * sin(yaw)
			var local_z: float = rel.x * sin(yaw) + rel.z * cos(yaw)
			var width: float = float(host["width_m"])
			var half: float = float(WALL_HALF.get(String(host["asset"]), width * 0.5))
			check(absf(local_x) <= half and absf(local_x) >= half - 1.2,
				"%s: plaque x %.2f not within 1.2 m of the corner of a %.1f m wall (s=%.1f)" % [track, local_x, half * 2.0, float(p["s_offset_m"])])
			check(local_z > 0.03 and local_z < 0.2, "%s: plaque stands %.3f m off the wall at s=%.1f" % [track, local_z, float(p["s_offset_m"])])
			var up: float = pos.y - float(host["position"][1]) + PLATE_H * 0.5
			check(absf(up - MOUNT_Z) < 0.01, "%s: plaque centre %.2f m up, want %.1f" % [track, up, MOUNT_Z])
			var best: float = INF
			for q: Vector2 in pts:
				best = minf(best, q.distance_to(Vector2(pos.x, pos.z)))
			check(best >= MIN_FROM_CENTRE_M, "%s: plaque %.2f m from the centreline at s=%.1f (want >= %.0f)" % [track, best, float(p["s_offset_m"]), MIN_FROM_CENTRE_M])
		for side: String in by_side:
			var ss: Array = by_side[side]
			ss.sort()
			check(ss.size() >= int(lim[2]), "%s: only %d plaques on the %s side" % [track, ss.size(), side])
			for i: int in range(1, ss.size()):
				var gap: float = float(ss[i]) - float(ss[i - 1])
				check(gap >= 28.0, "%s %s: plaques only %.1f m apart" % [track, side, gap])
		check(names.size() >= 6, "%s: only %d distinct street names" % [track, names.size()])
		if track == "garraf" or track == "sitges":
			check(names.has("sign_bcn_plaque_maritim_sirena"), "%s: no promenade plaque" % track)


func test_scenes_build_with_plaques() -> void:
	for track: String in TRACKS:
		var t: CityBuilder = (load(String(TRACKS[track])) as PackedScene).instantiate() as CityBuilder
		add(t)
		await frames(1)
		check(int(t.stats["missing_props"]) == 0, "%s: %d props missing" % [track, int(t.stats["missing_props"])])
		var drawn: int = 0
		for n: Node in t.find_children("*plaque*_plate", "MultiMeshInstance3D", true, false):
			drawn += (n as MultiMeshInstance3D).multimesh.instance_count
		check(drawn >= int(COUNTS[track][0]), "%s: %d plaque instances built, want >= %d" % [track, drawn, int(COUNTS[track][0])])
		metric(track + "_plaque_instances_built", drawn)
		await cleanup([t])
