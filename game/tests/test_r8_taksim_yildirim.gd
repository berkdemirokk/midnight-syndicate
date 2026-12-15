extends "res://tests/test_case.gd"
## Round 8 day-reel fixes: Yildirim's far hill no longer swallows the road (day: the car drove inside it), its cleared
## flank is dressed with houses, and the night skyline cards are not built by day.

const YILDIRIM: String = "res://world/istanbul_yildirim/istanbul_yildirim.tscn"


func test_day_vista_keeps_off_the_road() -> void:
	var track: CityBuilder = (load(YILDIRIM) as PackedScene).instantiate() as CityBuilder
	track.time_of_day = "day"
	add(track)
	await frames(4)
	var dr: YildirimDressing = track.get_node_or_null("Dressing") as YildirimDressing
	check(dr != null and dr.vistas.is_empty(), "the night skyline cards are built by day")
	var vi: YildirimVista = track.get_node_or_null("Vista") as YildirimVista
	check(vi != null, "no Vista node")
	if vi == null:
		await cleanup([track])
		return
	var mi: MeshInstance3D = vi.get_node("vista_far") as MeshInstance3D
	var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var near: int = 0
	var i: int = 0
	while i < verts.size():
		var w: Vector3 = mi.global_transform * verts[i]
		var p: Vector3 = w - vi._o
		var u: float = p.dot(vi._r)
		var d: float = p.dot(vi._f)
		for q: Vector3 in vi._road:
			if (q.x - u) * (q.x - u) + (q.y - d) * (q.y - d) < 30.0 * 30.0 and p.y > q.z + 0.5:
				near += 1
				break
		i += 5
	metric("yildirim_vista_verts_over_road", near)
	metric("yildirim_day_vista_houses", vi.houses)
	check(vi.houses >= 150, "only %d day hillside houses: the cleared flank reads bare" % vi.houses)
	check(near == 0, "%d sampled vista vertices stand over the road within 30 m" % near)
	await cleanup([track])


## 2026-12-15 city lane: no tree grows round a street lamp of the layout, and a bollard row never stands twice.
func test_trees_clear_of_lamps_and_one_bollard_per_spot() -> void:
	var track: CityBuilder = (load(YILDIRIM) as PackedScene).instantiate() as CityBuilder
	track.time_of_day = "day"
	add(track)
	await frames(4)
	var dr: YildirimDressing = track.get_node_or_null("Dressing") as YildirimDressing
	check(dr != null and dr.trees.size() > 0, "no trees placed")
	if dr == null:
		await cleanup([track])
		return
	var lay: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/istanbul_yildirim/istanbul_yildirim_layout.json"))
	var nearest: float = 1e9
	for d: Dictionary in lay["instances"]:
		if String(d.get("category", "")) != "lamp":
			continue
		var lp: Array = d["position"]
		for t: Transform3D in dr.trees:
			nearest = minf(nearest, Vector2(float(lp[0]), float(lp[2])).distance_to(Vector2(t.origin.x, t.origin.z)))
	metric("yildirim_tree_to_lamp_min_m", nearest)
	check(nearest >= dr.LAMP_TREE_CLEAR_M, "a tree stands %.2f m from a street lamp" % nearest)
	var rows: Array[Transform3D] = [Transform3D(Basis(), Vector3.ZERO), Transform3D(Basis(), Vector3(0.3, 0.0, 0.2)), Transform3D(Basis(), Vector3(1.8, 0.0, 0.0))]
	check(YildirimDressing._one_per_spot(rows).size() == 2, "two bollards 0.36 m apart were both kept")
	await cleanup([track])
