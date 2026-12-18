extends "res://tests/test_case.gd"
## Event dressing: kit files and surface counts, shader contract, placement off the race corridor on the Bosphorus
## track, day versus night pieces, the per-chunk node layout the draw budget depends on, and the crowd switch and
## per-chunk figure draw calls (at most 2 LODs per figure in a chunk, PALETTE_SIZE figures per chunk).

const TRACK: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const KIT: String = "res://assets/world/kits/event/"
const PNGS: PackedStringArray = ["banner_atlas.png", "crowd_atlas.png", "flag_tr.png", "awning_atlas.png",
	"awning_glow.png", "light_pool.png"]
const GLBS: Dictionary = {"event_barrier_0.glb": 1, "event_barrier_1.glb": 1, "event_barrier_2.glb": 1,
	"event_flag.glb": 2, "event_awning.glb": 1, "event_cafe_set.glb": 1}
const MAX_TRIS: int = 400  ## per kit piece; the whole kit is a few hundred triangles each
const MIN_PER_KIND: Dictionary = {"barrier": 150, "crowd": (40 if EventDressing.CROWD_ENABLED else 0), "flag": 30, "cafe": 5}


func test_barrier_print_band() -> void:
	var dressing := EventDressing.new()
	for i in 3:
		var kind := "barrier_%d" % i
		var mesh := dressing._barrier_mesh(kind)
		check(mesh == dressing._barrier_mesh(kind), "chunks reuse the same barrier mesh")
		var arrays := mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var band := Vector2(1, 0)
		for j in vertices.size():
			if vertices[j].z > 0.0 and absf(normals[j].z) > 0.9:
				band.x = minf(band.x, uv[j].y)
				band.y = maxf(band.y, uv[j].y)
		check(band.x <= 0.25 and band.y >= 0.75, "%s covers entire sponsor strip" % kind)
	dressing.free()


func _tris(mesh: Mesh) -> int:
	var total: int = 0
	for i: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(i)
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		total += (idx.size() if not idx.is_empty() else verts.size()) / 3
	return total


func test_kit_files_and_budget() -> void:
	for f: String in PNGS:
		check(ResourceLoader.exists(KIT + f), "missing texture " + f)
	for f: String in GLBS:
		check(FileAccess.file_exists(KIT + f), "missing GLB " + f)
		var mesh: Mesh = EventDressing._kit_mesh(f, [])
		check(mesh != null, "no mesh in " + f)
		if mesh == null:
			continue
		check(mesh.get_surface_count() == GLBS[f], "%s surfaces %d, want %d" % [f, mesh.get_surface_count(), GLBS[f]])
		var tris: int = _tris(mesh)
		metric("tris_" + f.get_basename(), tris)
		check(tris <= MAX_TRIS, "%s %d tris > %d" % [f, tris, MAX_TRIS])


func test_shader_contract() -> void:
	var flag: String = FileAccess.get_file_as_string("res://shaders/flag_wave.gdshader")
	check("UV.x" in flag, "flag must be pinned at the pole through UV.x")
	check("VERTEX.z" in flag and "TIME" in flag, "flag wave must be a vertex sine in TIME")
	check("blend_" not in flag and "ALPHA" not in flag, "flag must be opaque, not blended")
	check(EventDressing.CROWD_ENABLED, "crowd must be on: the licensed figures replace the flat cards")
	check(EventDressing.CROWD_LOD0_M < EventDressing.CROWD_LOD1_M, "crowd LOD0 must end before LOD1")


func test_placement_off_corridor_on_bogaz() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var d := EventDressing.new()
	track.add_child(d)
	d.setup(track, "night")
	await frames(3)
	var kinds: Dictionary = d.kind_counts()
	var barriers: int = 0
	for k: String in kinds:
		if k.begins_with("barrier"):
			barriers += int(kinds[k])
	var counts: Dictionary = {"barrier": barriers, "crowd": int(kinds.get("crowd", 0)),
		"flag": int(kinds.get("flag", 0)), "cafe": int(kinds.get("cafe", 0))}
	for k: String in MIN_PER_KIND:
		check(counts[k] >= MIN_PER_KIND[k], "%s placed %d, want >= %d" % [k, counts[k], MIN_PER_KIND[k]])
		metric("placed_" + k, counts[k])
	var edge: float = track.width * 0.5
	var min_lat: float = INF
	for p: Dictionary in d.placements:
		var lat: float = absf(float(p.lateral))
		min_lat = minf(min_lat, lat)
		check(lat > edge + 0.5, "%s inside the race corridor at lateral %.2f" % [p.kind, lat])
		check(absf(float(p.face.length()) - 1.0) < 0.01, "face direction not normalised for %s" % p.kind)
	metric("min_lateral_m", snappedf(min_lat, 0.01))
	metric("rejected", d.rejected)
	await cleanup([track])


func test_photo_kit_present() -> void:
	# sponsor boards: 4 cells of 512 x 256; spectator cards: 8 x 4 cells of 256 x 512 (front 0..10, back 16..26)
	var boards: Image = (load(EventDressing.BOARD_ATLAS) as Texture2D).get_image()
	check(boards != null and boards.get_size() == Vector2i(2048, 256), "sponsor board atlas must be 2048 x 256")
	var cards: Image = (load(EventDressing.CARDS_ATLAS) as Texture2D).get_image()
	check(cards != null and cards.get_size() == Vector2i(2048, 2048), "crowd card atlas must be 2048 x 2048")
	check(EventDressing.CARD_CELLS <= 16 and EventDressing.BOARD_COUNT == 4, "card cells and boards must fit the atlas cells")
	check(absf(EventDressing.CARD_W_M / EventDressing.CARD_H_M - 0.5) < 0.001, "card cell is 256 x 512: width is half the height")


func test_day_builds_no_lights() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var d := EventDressing.new()
	track.add_child(d)
	d.setup(track, "day")
	await frames(3)
	for n: Node in d.get_children():
		var nm: String = String(n.name)
		check(not (nm.begins_with("cafe_bulb") or nm.begins_with("cafe_pool") or nm.begins_with("cafe_cable")),
			"day must not build " + nm)
	check(d.get_children().size() > 0, "day still builds barriers, crowds, flags and awnings")
	await cleanup([track])


func test_night_per_chunk_nodes_have_ranges() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var d := EventDressing.new()
	track.add_child(d)
	d.setup(track, "night")
	await frames(3)
	var nodes: int = 0
	for n: Node in d.get_children():
		nodes += 1
		if n is GeometryInstance3D:
			var gi: GeometryInstance3D = n as GeometryInstance3D
			check(gi.visibility_range_end > 0.0, "%s has no visibility range" % n.name)
			check(gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s casts shadows" % n.name)
	metric("event_nodes_night", nodes)
	await cleanup([track])


func test_event_chunks_share_geometry_but_keep_separate_transforms() -> void:
	var d := add(EventDressing.new()) as EventDressing
	for i in 2:
		var items := [{"pos": Vector3.RIGHT * i * 20.0, "face": Vector3.FORWARD}]
		d._build_group("flag", i, items, Transform3D.IDENTITY)
		d._build_group("cafe", i, items, Transform3D.IDENTITY)
	for name: String in ["flag", "cafe_awning", "cafe_set", "cafe_bulb", "cafe_pool"]:
		var a := (d.get_node(name + "_c0") as MultiMeshInstance3D).multimesh
		var b := (d.get_node(name + "_c1") as MultiMeshInstance3D).multimesh
		check(a != b and a.mesh == b.mesh, name + " should share geometry but keep per-chunk instances")
	await cleanup([d])


func test_crowd_nodes_per_chunk_are_bounded() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var d := EventDressing.new()
	track.add_child(d)
	d.setup(track, "night")
	await frames(3)
	var per_chunk: Dictionary = {}
	for n: Node in d.get_children():
		if String(n.name).begins_with("crowd_"):
			var key: String = String(n.name).get_slice("_", 1)  # crowd_c<chunk>_<figure>_lod<n>
			per_chunk[key] = int(per_chunk.get(key, 0)) + 1
	var worst: int = 0
	for key: String in per_chunk:
		worst = maxi(worst, int(per_chunk[key]))
	metric("crowd_nodes_per_chunk_max", worst)
	check(worst <= 2 * EventDressing.PALETTE_SIZE, "crowd nodes in one chunk %d > %d" % [worst, 2 * EventDressing.PALETTE_SIZE])
	await cleanup([track])


## Low preset: barriers and sponsor boards only, each node ends at the Low range (race_scene.gd sets both).
func test_low_barriers_only() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var d := EventDressing.new()
	d.barriers_only = true
	d.barrier_range_m = 120.0
	track.add_child(d)
	d.setup(track, "sunset")
	await frames(3)
	var kinds: Dictionary = d.kind_counts()
	check(not kinds.is_empty(), "no barriers placed on Low")
	for k: String in kinds:
		check(k.begins_with("barrier_"), "Low placed a %s" % k)
	var nodes: int = 0
	for n: Node in d.get_children():
		if n is GeometryInstance3D:
			nodes += 1
			check((n as GeometryInstance3D).visibility_range_end <= 120.0, "%s draws past the Low range" % n.name)
	metric("event_nodes_low", nodes)
	await cleanup([track])


## Open water side (Bogaz, sea on the left): no barrier on that side outside the start/finish zone, the land side and the
## grid zone keep theirs. The row hid the Bosphorus in the chase view (gap audit 2026-12-09 #8).
func test_open_sea_side_keeps_only_the_grid_barriers() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var d := EventDressing.new()
	d.open_side = -1.0
	track.add_child(d)
	d.setup(track, "night")
	await frames(3)
	var sea_in_zone: int = 0
	var sea_outside: int = 0
	var land: int = 0
	for p: Dictionary in d.placements:
		if not String(p.kind).begins_with("barrier"):
			continue
		if float(p.lateral) > 0.0:
			land += 1
		elif d._in_start_zone(float(p.s)):
			sea_in_zone += 1
		else:
			sea_outside += 1
	check(sea_outside == 0, "%d sea-side barriers outside the start/finish zone" % sea_outside)
	check(sea_in_zone >= 20, "sea-side grid barriers %d, want >= 20 (the grid keeps its race-event row)" % sea_in_zone)
	check(land >= 150, "land-side barriers %d, want >= 150" % land)
	metric("sea_barriers_grid", sea_in_zone)
	metric("land_barriers", land)
	await cleanup([track])

## Bogaz in the race: both sides open. Barriers stand only in the start/finish zone, on both sides of the grid.
func test_open_both_sides_keeps_only_the_grid_barriers() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var d := EventDressing.new()
	d.open_side = -1.0
	d.open_both = true
	track.add_child(d)
	d.setup(track, "night")
	await frames(3)
	var in_zone: Array[int] = [0, 0]  # sea, land
	var outside: int = 0
	for p: Dictionary in d.placements:
		if not String(p.kind).begins_with("barrier"):
			continue
		if d._in_start_zone(float(p.s)):
			in_zone[1 if float(p.lateral) > 0.0 else 0] += 1
		else:
			outside += 1
	check(outside == 0, "%d barriers outside the start/finish zone" % outside)
	check(in_zone[0] >= 20 and in_zone[1] >= 20, "grid barriers sea %d land %d, want >= 20 each" % [in_zone[0], in_zone[1]])
	metric("open_both_grid_barriers", in_zone)
	await cleanup([track])
