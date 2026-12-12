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
