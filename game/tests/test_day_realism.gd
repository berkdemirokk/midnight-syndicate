extends "res://tests/test_case.gd"
## Realism pass for Taksim, Nisantasi and Dolapdere (docs/art/REALISM_BRIEF_2026-12-07.md): night haze rows reach the
## environment, and the district dressing (IstanbulDressing) places its kerb props off the centre line and the racing line,
## with a bounded number of MultiMesh nodes (one per kind and 300 m cell, so draws stay near one per kind in range).

const TRACKS: Dictionary = {
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
	"dolapdere": "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
}
const UNTOUCHED_TRACK: String = "res://world/city_01/city_01.tscn"
const MAX_NODES_PER_DISTRICT: int = 150  ## MultiMeshInstance3D children (people add up to 4 models x ~21 cells); visibility ranges keep the drawn count low
const KERB_MIN_M: float = 7.5  ## kerb props stand at 7.9 m from the centre line (tolerance 0.4)
const LINE_MIN_M: float = 1.9  ## and at least this far from the racing line


func _load_track(path: String) -> CityBuilder:
	var t: CityBuilder = (load(path) as PackedScene).instantiate() as CityBuilder
	add(t)
	return t


func test_night_haze_rows_reach_the_environment() -> void:
	var tod: TimeOfDay = TimeOfDay.preset(TimeOfDay.NIGHT).for_track(TRACKS["taksim"])
	check(is_equal_approx(tod.night_fog_begin_m, 110.0) and tod.fog_density > 0.5 and tod.fog_aerial > 0.0, "Taksim night haze row not applied")
	var other: TimeOfDay = TimeOfDay.preset(TimeOfDay.NIGHT).for_track(UNTOUCHED_TRACK)
	check(other.night_fog_begin_m < 0.0 and other.fog_density < 0.0, "a track without a night row got haze")


func test_district_dressing_is_clear_and_bounded() -> void:
	for key: String in TRACKS:
		var track: CityBuilder = await _load_track(TRACKS[key])
		var district := IstanbulDressing.new()
		track.add_child(district)
		district.setup(track, TimeOfDay.NIGHT, true)
		var nodes: int = 0
		for child: Node in district.get_children():
			var mmi := child as MultiMeshInstance3D
			if mmi != null and mmi.multimesh != null:
				nodes += 1
		var kerb_props: int = int(district.placed.get("bollard", 0)) + int(district.placed.get("trash_can", 0)) + int(district.placed.get("dish_pole", 0)) + int(district.placed.get("person_business_man", 0)) + int(district.placed.get("person_casual_character", 0)) + int(district.placed.get("person_animated_woman", 0)) + int(district.placed.get("person_beach_character", 0))
		var worst_kerb: float = district.kerb_min_m
		var worst_line: float = district.kerb_line_min_m
		metric("%s_nodes" % key, nodes)
		metric("%s_kerb_props" % key, kerb_props)
		check(nodes <= MAX_NODES_PER_DISTRICT, "%s: %d MultiMesh nodes, limit %d" % [key, nodes, MAX_NODES_PER_DISTRICT])
		if kerb_props > 0:
			check(worst_kerb >= KERB_MIN_M, "%s: a kerb prop stands %.2f m from the centre line" % [key, worst_kerb])
			check(worst_line >= LINE_MIN_M, "%s: a kerb prop is %.2f m from the racing line" % [key, worst_line])
		if key == "taksim":
			check(district.placed.has("string_bulb") and district.get_node_or_null("TramRails") != null, "Taksim string lights or tram rails missing")
			check(district.road_materials.size() > 0 and int(district.placed.get("cobble_surfaces", 0)) > 0, "Taksim road has no cobble material")
			check(district.placed.has("heritage_tram") and district.get_node_or_null("HeritageTram") != null, "Taksim heritage tram missing")
			var tram: Node3D = district.get_node_or_null("HeritageTram") as Node3D
			if tram != null:
				check(absf(track.get_lateral_offset(tram.global_position)) >= KERB_MIN_M, "heritage tram stands on the road")
		if key == "dolapdere":
			check(district.placed.has("laundry_card"), "Dolapdere laundry cards missing")
			check(district.placed.has("road_patch") and district.placed.has("manhole"), "Dolapdere road patches or manholes missing")
		if key == "nisantasi":
			check(district.placed.has("bollard"), "Nisantasi bollards missing")
		tree.root.remove_child(track)  # the runner counts leftover root children as failures
		track.free()
