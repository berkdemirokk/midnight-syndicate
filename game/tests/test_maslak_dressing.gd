extends "res://tests/test_case.gd"
## Maslak street dressing (world/istanbul_maslak/maslak_dressing.gd): placement rules on the real centreline and the
## kit meshes merged for MultiMesh. Pure data checks, no scene is loaded.

const CENTRE_PATH: String = "res://assets/world/istanbul_maslak/istanbul_maslak_centerline.json"
const KIT_PATH: String = "res://assets/world/maslak_kit/prop_maslak_shopfront_bay.glb"
const MIN_SIDEWALK_CLEAR_M: float = 8.5  ## the corridor (kerb) sits at about 8.9 m from the centreline on Maslak
const MAX_PIECE_TRIS: int = 2000


func _centre() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))
	return parsed if parsed is Dictionary else {}


func test_plan_places_podium_trees_and_planters() -> void:
	var centre: Dictionary = _centre()
	check(not centre.is_empty(), "centreline JSON missing")
	if centre.is_empty():
		return
	var recs: Array = MaslakDressing.plan(centre)
	var counts: Dictionary = {"shopfront": 0, "shopfront_b": 0, "lobby": 0, "planter": 0, "tree": 0}
	for r: Dictionary in recs:
		counts[r["kit"]] = int(counts[r["kit"]]) + 1
	counts["shopfront"] = int(counts["shopfront"]) + int(counts["shopfront_b"])  ## variant a and b are one podium type
	metric("shopfronts", counts["shopfront"])
	metric("lobbies", counts["lobby"])
	metric("planters", counts["planter"])
	metric("trees", counts["tree"])
	check(int(counts["shopfront"]) > 100, "only %d shopfront bays" % int(counts["shopfront"]))
	check(int(counts["lobby"]) > 10, "only %d lobby bays" % int(counts["lobby"]))
	check(int(counts["planter"]) > 20 and int(counts["planter"]) == int(counts["tree"]), "planters and trees do not pair up")
	for r: Dictionary in recs:
		check(float(r["clear_m"]) >= MIN_SIDEWALK_CLEAR_M, "%s at s=%.1f stands %.2f m from the centreline (corridor)" % [r["kit"], float(r["s"]), float(r["clear_m"])])
		check(not String(r["district"]).is_empty(), "piece without a district")
		var xf: Transform3D = r["xf"]
		check(is_equal_approx(xf.basis.y.y, 1.0) and xf.basis.z.length() > 0.99, "piece basis is not upright")
		if xf.basis.z.length() > 0.5 and String(r["kit"]) in ["shopfront", "shopfront_b", "lobby", "planter"]:
			check(absf(xf.basis.z.y) < 0.001, "%s is tilted" % r["kit"])
	var again: Array = MaslakDressing.plan(centre)
	check(again.size() == recs.size(), "placement is not deterministic")


func test_merged_kit_mesh_is_one_surface_per_part_and_small() -> void:
	var packed: PackedScene = load(KIT_PATH) as PackedScene
	check(packed != null, "shopfront kit GLB does not load (run the Godot import)")
	if packed == null:
		return
	var mesh: ArrayMesh = MaslakDressing.merge_scene(packed)
	check(mesh.get_surface_count() >= 4, "merged mesh has %d surfaces" % mesh.get_surface_count())
	var tris: int = 0
	for si: int in mesh.get_surface_count():
		var idx: PackedInt32Array = mesh.surface_get_arrays(si)[Mesh.ARRAY_INDEX]
		tris += idx.size() / 3
	metric("shopfront_tris", tris)
	check(tris > 0 and tris < MAX_PIECE_TRIS, "shopfront has %d triangles, limit %d" % [tris, MAX_PIECE_TRIS])
