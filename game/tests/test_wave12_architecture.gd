extends "res://tests/test_case.gd"
## Wave 12 architecture: the roofscape and street-level detail kit (StreetDetail) on the photo rows of Bogaz, Galata
## and Maslak. The Blender pieces ship with vertex paint and one surface, the rows get real roof geometry on every
## district, the layer is near-field only and kept out of the mirror, and its worst-case triangles in the launch view
## stay inside the budget envelope (static mesh-data estimates, as test_perf_lane_c: a GPU peak is measured by the
## capture harness, not here).

const BOGAZ: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const GALATA: String = "res://world/istanbul_galata/istanbul_galata.tscn"
const MASLAK: String = "res://world/istanbul_maslak/istanbul_maslak.tscn"
const KINDS: PackedStringArray = ["ist_chimney_a", "ist_chimney_b", "ist_dormer_a", "ist_dormer_b", "ist_parapet_2m",
	"ist_eave_bracket", "ist_ridge_finial", "ist_roof_vent", "ist_roof_tank", "ist_antenna", "ist_roof_ac"]
## Worst case of the new layer in the launch frame on the tight track (Bogaz Low had 1,694 primitives of headroom at
## 228,306 / 230,000). The estimate sums every cell that can pass the visibility range test from the first grid slot:
## an upper bound, since the frustum culls part of it.
const LAUNCH_LOW_MAX_TRIS: int = 1200
const LAUNCH_LOW_MAX_DRAWS: int = 4


func test_kit_pieces_ship_with_vertex_paint() -> void:
	for kind: String in KINDS:
		var mesh: Mesh = StreetDetail._mesh_of(StreetDetail.DIR + kind + ".glb")
		check(mesh != null, kind + " loads")
		if mesh == null:
			continue
		check(mesh.get_surface_count() == 1, "%s is one surface (one material in the merged mesh)" % kind)
		var arr: Array = mesh.surface_get_arrays(0)
		check(arr[Mesh.ARRAY_COLOR] != null, kind + " carries vertex colour")
		check((arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() > 0, kind + " has normals")
		var size: Vector3 = mesh.get_aabb().size
		check(size.x > 0.05 and size.y > 0.02 and size.z > 0.05, "%s has no volume: %s" % [kind, str(size)])
		metric("%s_tris" % kind, StreetDetail._tris(mesh))


func _populate(path: String, preset: String) -> Array:
	var prev: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_preset(preset)
	var track: Track = (load(path) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var rows: PhotoFronts = (GalataFronts.new() if path == GALATA else PhotoFronts.new()) as PhotoFronts
	rows.name = "StreetFronts"
	track.add_child(rows)
	rows.setup(track, "night")
	await frames(2)
	var detail: StreetDetail = rows.get_node_or_null("StreetDetail") as StreetDetail
	Settings.set_preset(prev)
	Settings.autosave = prev_autosave
	return [track, rows, detail]


func _counts(detail: Dictionary) -> int:
	var n: int = 0
	for k: String in detail:
		n += int(detail[k])
	return n


## Worst-case triangles and draws of the layer in the launch frame: a Camera3D behind the first grid slot,
## looking along the track, with the visibility range test and the real frustum (Godot's own planes) applied to each
## cell's merged AABB. A GPU peak still comes from the capture harness; this is the static upper estimate.
func _launch_view(detail: StreetDetail, track: Track, layout_path: String) -> Dictionary:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	var slots: Array = layout["racing"]["grid_slots"]
	var start := Vector3.ZERO
	if not slots.is_empty():
		var p: Array = (slots[0] as Dictionary)["pos"]
		start = Vector3(float(p[0]), float(p[1]), float(p[2]))
	var ahead: Vector3 = track.get_point_ahead(track.get_progress(start), 25.0)
	var forward: Vector3 = (ahead - start).normalized()
	var cam_xf := Transform3D(Basis.looking_at(forward, Vector3.UP), start - forward * 6.0 + Vector3.UP * 2.2)
	var planes: Array[Plane] = _frustum_planes(cam_xf, 62.0, 16.0 / 9.0, 0.05, 500.0)
	var range_m: float = StreetDetail.RANGE_LOW_M if Settings.get_preset_id() == "low" else StreetDetail.RANGE_HIGH_M
	var half_diag: float = StreetDetail.CELL_M * 0.5 * sqrt(2.0)
	var tris: int = 0
	var draws: int = 0
	for cell: Vector2i in detail.cell_tris:
		var centre := Vector3((float(cell.x) + 0.5) * StreetDetail.CELL_M, 0.0, (float(cell.y) + 0.5) * StreetDetail.CELL_M)
		var mi: MeshInstance3D = detail.get_node_or_null("Detail_%d_%d" % [cell.x, cell.y]) as MeshInstance3D
		if mi == null:
			continue
		var d: float = Vector2(centre.x, centre.z).distance_to(Vector2(start.x, start.z))
		if d - half_diag > range_m:
			continue
		var box: AABB = mi.mesh.get_aabb()
		box.position += centre
		var seen: bool = true
		for pl: Plane in planes:
			if not pl.is_point_over(box.get_support(pl.normal)):  # even the nearest corner is behind the plane: the box is out
				seen = false
				break
		if seen:
			tris += int(detail.cell_tris[cell])
			draws += 1
	return {"tris": tris, "draws": draws}


## The six planes of a perspective camera, normals pointing into the frustum (the camera is not in the tree, so
## Camera3D.get_frustum cannot be used).
static func _frustum_planes(xf: Transform3D, fov_deg: float, aspect: float, near: float, far: float) -> Array[Plane]:
	var f: Vector3 = -xf.basis.z
	var r: Vector3 = xf.basis.x
	var u: Vector3 = xf.basis.y
	var hv: float = tan(deg_to_rad(fov_deg) * 0.5)
	var hh: float = hv * aspect
	var planes: Array[Plane] = [Plane(f, xf.origin + f * near), Plane(-f, xf.origin + f * far),
		Plane((f + r / hh).normalized(), xf.origin), Plane((f - r / hh).normalized(), xf.origin),
		Plane((f + u / hv).normalized(), xf.origin), Plane((f - u / hv).normalized(), xf.origin)]
	return planes


func test_every_district_gets_roof_geometry() -> void:
	var layouts: Dictionary = {"istanbul_bogaz": PhotoFronts.SETS["istanbul_bogaz"]["layout"],
		"istanbul_maslak": PhotoFronts.SETS["istanbul_maslak"]["layout"],
		"istanbul_galata": PhotoFronts.SETS["istanbul_galata"]["layout"]}
	for pair: Array in [[BOGAZ, "high"], [MASLAK, "high"], [GALATA, "high"]]:
		var made: Array = await _populate(String(pair[0]), String(pair[1]))
		var rows: PhotoFronts = made[1]
		var detail: StreetDetail = made[2]
		var name: String = String(pair[0]).get_file().get_basename()
		check(detail != null, name + ": no StreetDetail node on the rows")
		if detail == null:
			await cleanup([made[0]])
			continue
		metric(name + "_pieces", _counts(detail.placed))
		metric(name + "_placed", detail.placed)
		metric(name + "_tris", detail.tris)
		var view: Dictionary = _launch_view(detail, made[0], String(layouts[name]))
		metric(name + "_high_launch_view_tris", int(view["tris"]))
		metric(name + "_high_launch_view_draws", int(view["draws"]))
		check(_counts(detail.placed) > 80, "%s: only %d architecture pieces" % [name, _counts(detail.placed)])
		check(int(detail.tris.get("near", 0)) > 800, "%s: only %d merged triangles" % [name, int(detail.tris.get("near", 0))])
		var meshes: Array[Node] = detail.find_children("Detail_*", "MeshInstance3D", true, false)
		check(meshes.size() > 0, name + ": no merged cell mesh")
		for n: Node in meshes:
			var mi: MeshInstance3D = n as MeshInstance3D
			check(mi.visibility_range_end == StreetDetail.RANGE_HIGH_M, "%s: %s is not near-field (%.0f m)" % [name, mi.name, mi.visibility_range_end])
			check(mi.layers == StreetDetail.MIRROR_SKIP_BIT, "%s: %s reaches the wet-road mirror" % [name, mi.name])
			check(mi.mesh.get_surface_count() == 1, "%s: %s is not one draw" % [name, mi.name])
		await cleanup([made[0]])


func test_pitched_roofs_get_chimneys_dormers_and_eaves() -> void:
	var made: Array = await _populate(BOGAZ, "high")
	var detail: StreetDetail = made[2]
	check(detail != null, "no StreetDetail on the Bogaz rows")
	if detail != null:
		for kind: String in ["ist_eave_bracket", "ist_chimney_a", "ist_dormer_a", "ist_ridge_finial"]:
			check(int(detail.placed.get(kind, 0)) > 0, "no %s on the Bogaz rows" % kind)
		check(int(detail.placed.get("ist_parapet_2m", 0)) == 0, "a pitched row got a flat-roof parapet")
	await cleanup([made[0]])


func test_flat_roofs_get_parapets_and_mechanicals() -> void:
	var made: Array = await _populate(MASLAK, "high")
	var detail: StreetDetail = made[2]
	check(detail != null, "no StreetDetail on the Maslak rows")
	if detail != null:
		check(int(detail.placed.get("ist_parapet_2m", 0)) > 30, "only %d parapet modules on the flat tower roofs" % int(detail.placed.get("ist_parapet_2m", 0)))
		var mech: int = int(detail.placed.get("ist_roof_tank", 0)) + int(detail.placed.get("ist_roof_ac", 0)) + int(detail.placed.get("ist_antenna", 0))
		check(mech > 0, "no rooftop mechanicals on the flat roofs")
		# The Maslak glass towers lost the stone bay on purpose (a9f0fc4fc: it ended in mid-air on the glass); a tower without the
		# no_podium flag still gets one.
		check(int(detail.placed.get("ist_podium_bay", 0)) == 0, "%d stone podium bays on the Maslak glass towers" % int(detail.placed.get("ist_podium_bay", 0)))
		var plain := StreetDetail.new()
		plain._dress({"xf": Transform3D(), "w": 25.0, "top_m": 66.0, "rise_m": 0.0, "depth_m": 20.0, "shop_m": 8.0})
		check(int(plain.placed.get("ist_podium_bay", 0)) == 6, "a 25 m tower row gets six podium bays, got %d" % int(plain.placed.get("ist_podium_bay", 0)))
		plain.free()
	await cleanup([made[0]])


func test_low_preset_thins_the_layer_and_stays_in_the_launch_budget() -> void:
	var prev: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_preset("low")
	var made: Array = await _populate(BOGAZ, "low")
	var detail: StreetDetail = made[2]
	check(detail != null, "no StreetDetail on Low")
	if detail != null:
		var view: Dictionary = _launch_view(detail, made[0], PhotoFronts.SETS["istanbul_bogaz"]["layout"])
		metric("bogaz_low_launch_view_tris", int(view["tris"]))
		metric("bogaz_low_launch_view_draws", int(view["draws"]))
		metric("bogaz_low_total_tris", int(detail.tris.get("near", 0)))
		metric("bogaz_low_placed", detail.placed)
		check(int(detail.placed.get("ist_dormer_a", 0)) + int(detail.placed.get("ist_dormer_b", 0)) == 0, "Low keeps the dormers")
		check(int(detail.placed.get("ist_roof_tank", 0)) == 0, "Low keeps the rooftop mechanicals")
		check(int(view["tris"]) <= LAUNCH_LOW_MAX_TRIS, "the layer costs %d triangles in the launch view, cap %d" % [int(view["tris"]), LAUNCH_LOW_MAX_TRIS])
		check(int(view["draws"]) <= LAUNCH_LOW_MAX_DRAWS, "the layer costs %d draws in the launch view, cap %d" % [int(view["draws"]), LAUNCH_LOW_MAX_DRAWS])
		for n: Node in detail.find_children("Detail_*", "MeshInstance3D", true, false):
			check((n as MeshInstance3D).visibility_range_end == StreetDetail.RANGE_LOW_M, "Low does not shorten the range")
	Settings.set_preset(prev)
	Settings.autosave = prev_autosave
	await cleanup([made[0]])


func test_placement_is_deterministic() -> void:
	var a: Array = await _populate(BOGAZ, "high")
	var first: Dictionary = (a[2] as StreetDetail).placed.duplicate() if a[2] != null else {}
	await cleanup([a[0]])
	var b: Array = await _populate(BOGAZ, "high")
	var second: Dictionary = (b[2] as StreetDetail).placed.duplicate() if b[2] != null else {}
	check(first == second, "the same street placed two different roofscapes")
	await cleanup([b[0]])


## Every piece sits in the roof zone of its house: not below the wall top by more than the
## rafter tail hangs, not above ridge + chimney, and not in front of the eave line.
func test_pieces_sit_in_the_roof_zone() -> void:
	var detail := StreetDetail.new()
	add(detail)
	var shops: Array = []
	for i: int in 12:
		shops.append({"xf": Transform3D(Basis(Vector3.UP, float(i) * 0.37), Vector3(200.0 + float(i) * 8.0, 0.0, -60.0)),
				"w": 6.4, "top_m": 15.0, "rise_m": 1.7, "depth_m": 7.0, "flat": false, "shop_m": 3.2})
	for i: int in 6:
		shops.append({"xf": Transform3D(Basis(Vector3.UP, 1.0 + float(i) * 0.5), Vector3(300.0 + float(i) * 9.0, 0.0, -20.0)),
				"w": 8.0, "top_m": 15.0, "rise_m": 0.0, "depth_m": 9.0, "flat": true, "shop_m": 2.0})
	detail.setup(shops, "night", false)
	var min_y: float = INF
	var max_y: float = -INF
	var min_z: float = INF
	for n: Node in detail.find_children("Detail_*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v: Vector3 in verts:
			min_y = minf(min_y, v.y + mi.global_position.y)
			max_y = maxf(max_y, v.y + mi.global_position.y)
			min_z = minf(min_z, v.z + mi.global_position.z)
	metric("roof_zone_min_y", snappedf(min_y, 0.01))
	metric("roof_zone_max_y", snappedf(max_y, 0.01))
	check(min_y > 13.5, "a roof piece hangs %.1f m below the 15 m wall top" % (15.0 - min_y))
	check(max_y < 15.0 + 1.7 + 2.6, "a roof piece rises %.1f m above the wall top" % (max_y - 15.0))
	check(min_z < -60.4, "nothing reaches the street side of the house (eave overhang missing)")
	detail.free()
