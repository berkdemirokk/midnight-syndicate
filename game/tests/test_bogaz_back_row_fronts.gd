extends "res://tests/test_case.gd"
## Ortakoy: the back-row impostors that stand 19-22 m off the road (17 of them) were flat boxes beside the car; PhotoFronts
## gives them row houses and hides their LOD2 instance (not readable on the headless renderer, so only the count is checked).

const TRACK: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"


func test_near_back_row_gets_row_houses() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var pf := PhotoFronts.new()
	pf.name = "StreetFronts"
	track.add_child(pf)
	pf.setup(track, "day")
	await frames(2)
	check(pf._back_rows >= 10, "only %d near back-row buildings got row houses" % pf._back_rows)
	var roots: int = pf.find_children("BackRow_*", "Node3D", true, false).size()
	check(roots == pf._back_rows, "%d BackRow nodes for %d replaced rows (orphans stay behind)" % [roots, pf._back_rows])
	var unlimited: int = 0
	for row: MeshInstance3D in pf._buildings:
		unlimited += 1 if row.visibility_range_end == 0.0 else 0
	check(unlimited >= pf._back_rows, "back rows must draw at every distance, the impostor did")
	metric("back_rows", pf._back_rows)
	await cleanup([track])
