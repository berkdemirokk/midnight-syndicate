extends "res://tests/test_case.gd"
## Yildirim street life (world/istanbul_yildirim/yildirim_street_life.gd): the track places people on the pavement in
## front of its shops, never on the road, within the draw budget (three figure models per 120 m chunk, two LODs), and
## laundry lines across the street high enough to clear the cars and the chase camera.

const SCENE_PATH: String = "res://world/istanbul_yildirim/istanbul_yildirim.tscn"
const MIN_PEOPLE: int = 30
const MAX_PEOPLE: int = 200
const MIN_LINES: int = 8
const LINE_CLEAR_M: float = 5.5


func test_people_and_laundry() -> void:
	var track: CityBuilder = (load(SCENE_PATH) as PackedScene).instantiate() as CityBuilder
	add(track)
	await frames(4)
	var life: YildirimStreetLife = track.get_node_or_null("StreetLife") as YildirimStreetLife
	check(life != null, "the Yildirim track has no StreetLife node")
	if life == null:
		await cleanup([track])
		return
	var n: int = life.placements.size()
	metric("yildirim_people", n)
	check(n >= MIN_PEOPLE and n <= MAX_PEOPLE, "%d people placed, want %d-%d" % [n, MIN_PEOPLE, MAX_PEOPLE])
	var half_road: float = float(track.get("width")) * 0.5
	var on_road: int = 0
	var per_chunk: Dictionary = {}
	for p: Dictionary in life.placements:
		var pos: Vector3 = p["pos"]
		var c: Vector3 = track.get_point_at(track.get_progress(pos))
		if Vector2(pos.x - c.x, pos.z - c.z).length() < half_road + 0.3:
			on_road += 1
		per_chunk[p["chunk"]] = true
	check(on_road == 0, "%d people stand on the road" % on_road)
	var people_mm: int = life.get_children().filter(func(c: Node) -> bool: return String(c.name).begins_with("people_")).size()
	metric("yildirim_people_multimeshes", people_mm)
	check(people_mm <= per_chunk.size() * 3 * 2, "%d people multimeshes for %d chunks: over 3 figures x 2 LODs a chunk" % [people_mm, per_chunk.size()])
	metric("yildirim_laundry_lines", life.lines.size())
	metric("yildirim_planters", life.planters.size())
	check(life.lines.size() >= MIN_LINES, "only %d laundry lines across the street" % life.lines.size())
	var low: int = 0
	for l: Dictionary in life.lines:
		var mid: Vector3 = ((l["a"] as Vector3) + (l["b"] as Vector3)) * 0.5
		if mid.y - track.get_point_at(track.get_progress(mid)).y < LINE_CLEAR_M:
			low += 1
	check(low == 0, "%d laundry lines hang under %.1f m over the road" % [low, LINE_CLEAR_M])
	await cleanup([track])


## Dressing (world/istanbul_yildirim/yildirim_dressing.gd): the skyline cards stand at the ends of both straights, the
## kahvehane terraces and bollards stay on the pavement, and the uplights stay few.
func test_dressing() -> void:
	var track: CityBuilder = (load(SCENE_PATH) as PackedScene).instantiate() as CityBuilder
	add(track)
	await frames(4)
	var dr: YildirimDressing = track.get_node_or_null("Dressing") as YildirimDressing
	check(dr != null, "the Yildirim track has no Dressing node")
	if dr == null:
		await cleanup([track])
		return
	metric("yildirim_vista_cards", dr.vistas.size())
	metric("yildirim_cafe_sets", dr.cafes.size())
	metric("yildirim_bollards", dr.bollards.size())
	metric("yildirim_terrace_trees", dr.trees.size())
	check(dr.vistas.size() >= 3, "only %d vista cards" % dr.vistas.size())
	var vi: YildirimVista = track.get_node_or_null("Vista") as YildirimVista
	check(vi != null, "the Yildirim track has no Vista node")
	if vi != null:
		metric("yildirim_vista_houses", vi.houses)
		metric("yildirim_vista_lit_windows", vi.lit_windows)
		metric("yildirim_vista_bridge_lights", vi.bridge_lights)
		check(vi.houses >= 300, "only %d hillside houses" % vi.houses)
		check(vi.minarets == 2, "%d minarets" % vi.minarets)
		check(vi.find_children("*", "MeshInstance3D", false, false).size() == 1, "the vista is not one mesh (one draw)")
	for k: String in dr.props_built:
		metric("yildirim_props_" + k, dr.props_built[k])
	check(int(dr.props_built["laundry"]) >= 2, "only %d laundry lines" % dr.props_built["laundry"])
	# red team CG3: the flat-colour kiosk, fountain and bakery fronts are left out of the release
	check(int(dr.props_built["bufe"]) == 0 and int(dr.props_built["cesme"]) == 0 and int(dr.props_built["bakery"]) == 0, "placeholder props are back: %s" % str(dr.props_built))
	check(dr.cafes.size() >= 6, "only %d cafe sets" % dr.cafes.size())
	# the start straight, in front of the race camera: street trees on both pavements and the hero terraces
	var straight_trees: int = 0
	for xf: Transform3D in dr.trees:
		var ps: float = track.get_progress(xf.origin)
		if ps >= YildirimDressing.STREET_S[0] - 10.0 and ps <= YildirimDressing.STREET_S[1] + 10.0:
			straight_trees += 1
	metric("yildirim_straight_trees", straight_trees)
	check(straight_trees >= 8, "only %d trees on the start straight" % straight_trees)
	metric("yildirim_people", dr.people.size())
	metric("yildirim_bunting_spans", dr.bunting_spans)
	check(dr.people.size() >= 30, "only %d people at the terraces and shop fronts" % dr.people.size())
	check(dr.bunting_spans >= 4, "only %d bunting spans" % dr.bunting_spans)
	var hero: int = 0
	for xf: Transform3D in dr.cafes:
		var hs: float = track.get_progress(xf.origin)
		if hs >= 75.0 and hs <= 120.0:
			hero += 1
	check(hero >= 6, "only %d hero cafe sets at s 75-120, in view of the car at 10 s (s 52)" % hero)
	check(dr.cafes.size() >= 26, "the hero terraces on the start straight are missing (%d cafe sets)" % dr.cafes.size())
	var on_road: int = 0
	var stand: Array[Transform3D] = dr.cafes + dr.bollards + dr.trees
	for pp: Array in dr.people:
		stand.append(pp[0])
	for xf: Transform3D in stand:
		var ps2: float = track.get_progress(xf.origin)
		var c: Vector3 = track.get_point_at(ps2)
		var tg: Vector3 = track.get_tangent_at(ps2)
		var lat: float = Vector3(xf.origin.x - c.x, 0.0, xf.origin.z - c.z).dot(Vector3(-tg.z, 0.0, tg.x).normalized())
		var span: Vector2 = track.get_kerb_span(ps2)  # the real kerb: track.width is 9.5 m, the road 12.6 m
		if lat < span.y + 0.3 and lat > span.x - 0.3:
			on_road += 1
	check(on_road == 0, "%d terrace pieces stand on the road" % on_road)
	var lights: int = dr.find_children("*", "OmniLight3D", false, false).size()
	check(lights <= YildirimDressing.UPLIGHTS, "%d uplights" % lights)
	await cleanup([track])
