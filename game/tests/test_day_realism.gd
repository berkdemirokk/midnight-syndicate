extends "res://tests/test_case.gd"
## Realism pass for Taksim, Nisantasi and Dolapdere (docs/art/REALISM_BRIEF_2026-12-07.md): night haze rows reach the
## environment, and the district dressing (IstanbulDressing) places its props on the High and Low paths: kerb props
## off the centre line and the racing line, a bounded number of MultiMesh nodes, and fewer people and bulbs on Low.

const TRACKS: Dictionary = {
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
	"dolapdere": "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
}
const UNTOUCHED_TRACK: String = "res://world/city_01/city_01.tscn"
const MAX_NODES_PER_DISTRICT: int = 150  ## MultiMeshInstance3D and rail nodes; visibility ranges keep the drawn count low
const KERB_MIN_M: float = 7.5  ## kerb props stand at 7.9 m from the centre line (tolerance 0.4)
const LINE_MIN_M: float = 1.9  ## and at least this far from the racing line


func _load_track(path: String) -> CityBuilder:
	var t: CityBuilder = (load(path) as PackedScene).instantiate() as CityBuilder
	add(t)
	return t


## Sum of the placed counts whose kind starts with prefix (people are one kind per model).
static func _placed_sum(d: IstanbulDressing, prefix: String) -> int:
	var total: int = 0
	for kind: String in d.placed:
		if kind.begins_with(prefix):
			total += int(d.placed[kind])
	return total


static func _nodes(d: IstanbulDressing) -> int:
	var n: int = 0
	for child: Node in d.get_children():
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			n += 1
	return n


func test_night_haze_rows_reach_the_environment() -> void:
	var sun := DirectionalLight3D.new()
	var env := Environment.new()
	TimeOfDay.preset(TimeOfDay.NIGHT).for_track(TRACKS["taksim"]).apply_environment(env, sun)
	check(is_equal_approx(env.fog_depth_begin, 110.0) and is_equal_approx(env.fog_depth_end, 720.0), "Taksim night haze did not reach the environment (begin %.1f)" % env.fog_depth_begin)
	check(is_equal_approx(env.fog_density, 0.55) and is_equal_approx(env.fog_aerial_perspective, 0.5), "Taksim night density or aerial perspective not applied")
	var other := Environment.new()
	other.fog_depth_begin = 240.0
	other.fog_depth_end = 1300.0
	other.fog_density = 0.01
	other.fog_aerial_perspective = 0.0
	TimeOfDay.preset(TimeOfDay.NIGHT).for_track(UNTOUCHED_TRACK).apply_environment(other, sun)
	check(is_equal_approx(other.fog_depth_begin, 240.0) and is_equal_approx(other.fog_density, 0.01) and is_equal_approx(other.fog_aerial_perspective, 0.0), "a track without a night row changed the builder fog")
	sun.free()


func test_district_dressing_is_clear_and_bounded() -> void:
	for key: String in TRACKS:
		var track: CityBuilder = await _load_track(TRACKS[key])
		var high := IstanbulDressing.new()
		track.add_child(high)
		high.setup(track, TimeOfDay.NIGHT, false)
		var low := IstanbulDressing.new()
		track.add_child(low)
		low.setup(track, TimeOfDay.NIGHT, true)

		var nodes: int = _nodes(high)
		metric("%s_high_nodes" % key, nodes)
		metric("%s_low_nodes" % key, _nodes(low))
		check(nodes <= MAX_NODES_PER_DISTRICT, "%s High: %d MultiMesh nodes, limit %d" % [key, nodes, MAX_NODES_PER_DISTRICT])
		check(_nodes(low) <= nodes, "%s: Low has more nodes than High" % key)

		# Low is thinner: fewer people, and the string lights on a wider spacing.
		var people_high: int = _placed_sum(high, "person_")
		var people_low: int = _placed_sum(low, "person_")
		metric("%s_people_high" % key, people_high)
		metric("%s_people_low" % key, people_low)
		if people_high > 0:
			check(people_low < people_high, "%s: Low places %d people, High %d (Low must be fewer)" % [key, people_low, people_high])
		if key == "taksim":
			var bulbs_high: int = int(high.placed.get("string_bulb", 0))
			var bulbs_low: int = int(low.placed.get("string_bulb", 0))
			check(bulbs_high > 0 and bulbs_low > 0 and bulbs_low < bulbs_high, "Taksim string lights: Low %d, High %d" % [bulbs_low, bulbs_high])

		# Clearance, measured at the accepted placements (High path).
		var kerb_placed: int = int(high.placed.get("bollard", 0)) + int(high.placed.get("trash_can", 0)) + int(high.placed.get("dish_pole", 0)) + _placed_sum(high, "person_")
		if kerb_placed > 0:
			check(high.kerb_min_m >= KERB_MIN_M, "%s: a kerb prop stands %.2f m from the centre line" % [key, high.kerb_min_m])
			check(high.kerb_line_min_m >= LINE_MIN_M, "%s: a kerb prop is %.2f m from the racing line" % [key, high.kerb_line_min_m])

		if key == "taksim":
			check(high.placed.has("string_bulb") and _has_child_prefix(high, "TramRails"), "Taksim string lights or tram rails missing")
			check(high.road_materials.size() > 0 and int(high.placed.get("cobble_surfaces", 0)) > 0, "Taksim road has no cobble material")
			check(high.placed.has("heritage_tram") and high.get_node_or_null("HeritageTram") != null, "Taksim heritage tram missing")
			var tram: Node3D = high.get_node_or_null("HeritageTram") as Node3D
			if tram != null:
				check(absf(track.get_lateral_offset(tram.global_position)) >= KERB_MIN_M, "heritage tram stands on the road")
		if key == "dolapdere":
			check(high.placed.has("laundry_card"), "Dolapdere laundry cards missing")
			check(high.placed.has("road_patch") and high.placed.has("manhole"), "Dolapdere road patches or manholes missing")
		if key == "nisantasi":
			check(high.placed.has("bollard"), "Nisantasi bollards missing")

		tree.root.remove_child(track)  # the runner counts leftover root children as failures
		track.free()


static func _has_child_prefix(d: Node, prefix: String) -> bool:
	for child: Node in d.get_children():
		if child.name.begins_with(prefix):
			return true
	return false
