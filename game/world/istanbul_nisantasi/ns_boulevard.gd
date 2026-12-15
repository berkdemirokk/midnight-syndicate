extends Node3D
## Nisantasi pavement life after the concept frame (docs/art/refs_local/districts/05_Nisantasi.png), on every preset:
##  - boulevard plane trees: the Greenery photo plane card (9-10 m) on the kerb side of both pavements, crowns arching
##    over the pavement and the outer lane, an in-ground uplight pool, a warm haze up the trunk into the crown and, at
##    night, string-light bulbs that sit on the crown of the card itself (ns_twinkle.gdshader). The race's Greenery
##    finds no room on these pavements (its crown probe hits the facades), so the trees are planted here;
##  - cafe terraces in front of every third boutique: CC0 table-and-chair sets (props_cc0/cafe_set.glb, Poly Haven, as
##    Yildirim) under a cream market umbrella (turned here, no asset);
##  - people: the Taksim crowd impostor cards, walking and standing along both pavements and around the terraces;
##  - black kerb bollards with a warm ring light (turned here) along both kerbs;
##  - burgundy district banners (make_banner.py) on the promenade lamps, and pale stone slabs on the pavement;
##  - at night, the strait bridge (Istanbul kit prop_skyline_bridge.glb, its lamps boosted) over the far end of the two
##    long straights, Tesvikiye and Abdi Ipekci.
## Everything stays clear of the parked cars (the builder parks them on these pavements), the facades and the props.
## No light sources: glows are additive unshaded cards. Child of the track: places on its first physics frame, after the
## track built its colliders and parked its cars.

const WORLD_MASK: int = 1
const EMIT_CELL_M: float = 60.0
const CAR_CLEAR_M: float = 2.9  ## from a parked car's centre (4.6 m long)

const TREE_STEP_M: float = 16.5  ## 11 m closed the crowns into one wall that hid every facade and boutique (GPU frames 2026-12-11); the concept shows the fronts between the trunks
const TREE_KERB_M: float = 1.0   ## trunk this far past the real kerb (track.get_kerb_span)
const TREE_SCALE: Vector2 = Vector2(0.84, 0.98)  ## of the 11.5 m photo plane: 9.7-11.3 m, crown reach about 4.2 m, so neighbours meet
const TREE_RANGE_M: float = 260.0
const GRID_CLEAR_M: Array[float] = [18.0, 50.0]  ## no tree from the grid to 30 m past the line: a photo card at the grid camera reads flat
const BULBS_PER_TREE: int = 42
const BULB_M: float = 0.2
## crown of the plane photo card in card space (fractions of the height): centre height, half width, half height
const CROWN: Vector3 = Vector3(0.64, 0.27, 0.22)
const POOL_RADIUS_M: float = 2.4
const TINT: Color = Color(1.0, 0.84, 0.67)  ## about 3500 K: a neutral warm white, not the shop orange
const TREE_SLIM: float = 0.72  ## card width factor: a plane's trunk is slim (0.4-0.5 m) under a high crown
const TREE_DAY_TINT: Color = Color(0.72, 0.63, 0.58)  ## the sunlit photo crowns read lime (as Bogaz): toward a dusty olive plane green
const TREE_NIGHT_GLOW: float = 0.45  ## of the photo's uplit night picture (Greenery uses 1.5): dark green crowns, lit edges

const CAFE: String = "res://assets/world/props_cc0/cafe_set.glb"
const CAFE_EVERY: int = 3        ## a terrace in front of every third shop front
const CAFE_OUT_M: float = 1.7    ## set centre in front of the facade
const CAFE_RANGE_M: Array[float] = [55.0, 50.0]  ## High/Medium, Low. A set is 3,000 triangles: 90 m on High drew sets too small to read (High night prims, round 2)

const CROWD_ATLAS: String = "res://assets/world/istanbul_taksim/crowd/taksim_crowd_atlas.png"
const CROWD_SHADER: String = "res://world/istanbul_taksim/taksim_crowd.gdshader"
const CROWD_TOD: Dictionary = {"day": [Vector3(0.95, 0.95, 0.95), 0.0], "sunset": [Vector3(0.9, 0.86, 0.82), 0.2], "night": [Vector3(0.85, 0.8, 0.76), 0.5]}
const PEOPLE_STEP_M: float = 2.6
const PEOPLE_DENSITY: Array[float] = [0.6, 0.35]  ## High/Medium, Low
const PEOPLE_RANGE_M: Array[float] = [130.0, 75.0]
const WALK_LEN_M: float = 8.0

const BOLLARD_STEP_M: float = 2.4
const BOLLARD_KERB_M: float = 0.35
const BOLLARD_RANGE_M: Array[float] = [110.0, 60.0]

const BANNER_TEX: String = "res://assets/world/istanbul_nisantasi/banners/ns_banner.png"  ## make_banner.py
const BANNER_SIZE: Vector2 = Vector2(0.62, 1.7)
const BANNER_H_M: float = 3.55   ## centre height on the 4.9 m promenade lamp
const BANNER_OUT_M: float = 0.42  ## from the pole toward the road
const BANNER_RANGE_M: float = 160.0
## Pavement: the concept's honed marble slabs with granite bands (ns_marble.gdshader, the paving uniforms plus a grid that
## follows the street) in place of the grey setts.
const MARBLE: String = "res://world/istanbul_nisantasi/ns_marble.gdshader"
const PAVING_COLOUR: Color = Color(0.45, 0.42, 0.38)  ## grey-beige by day: 0.74 and then 0.56 still read as a pale slab in the sun (lead review rounds 3-4)
const PAVING_SLAB_M: float = 0.75
## The road's wetness (0.8 authored) took the slabs to 0.55: the concept's light stone keeps only a damp sheen.
const PAVING_WET: float = 0.35
## The track's 0.5 m barrier along the pavement edge (M_Concrete_Wall): pale stone read as a plastic jersey wall
## (lane D review 2026-12-08); dark polished granite reads as the concept's granite kerb and planter course.
const EDGE_COLOUR: Color = Color(0.16, 0.16, 0.17)
const EDGE_BLOCK_M: float = 1.2
const KIT: String = "res://assets/world/kits/istanbul/"
## Tesvikiye and Abdi Ipekci: [start, a point near the end] of each long street. The set lies far out on that chord: the
## streets sweep a few degrees, so the old "until the line turns 12 degrees" end stopped after 40-60 m and put the bridge
## 120-280 m from the race camera, inside VISTA_NEAR_M (culled; it only flickered in at one spot, GPU frames 2026-12-11).
const VISTA_S: Array[Vector2] = [Vector2(100.0, 440.0), Vector2(560.0, 860.0)]
## [model, metres along the chord, sideways, height, scale]; the cards face back up the street. Half scale at 650 m: about
## a fifth of the frame wide from mid-street, the deck (28 % of the card) just over the end blocks' roofline, the lit
## Asian-shore hills under it (their base behind the roofline seen from the street's start).
const VISTA_PARTS: Array = [["prop_skyline_asia_hills.glb", 610.0, 0.0, 56.0, 0.5], ["prop_skyline_bridge.glb", 650.0, 0.0, 71.0, 0.5]]
const VISTA_GLOW: Dictionary = {"night": 6.0}
const VISTA_NEAR_M: float = 300.0
const VISTA_FAR_M: float = 1600.0

var trees: Array[Transform3D] = []
var cafes: Array[Transform3D] = []
var umbrellas: Array[Transform3D] = []
var bollards: Array[Transform3D] = []
var people: Array = []  ## [Transform3D, Color custom] per person
var bulbs: int = 0
var vistas: Array[Node3D] = []
var banners: Array[Transform3D] = []
var paved: int = 0  ## pavement surfaces given the slab look
var _cars: Array[Vector2] = []
var _taken: Array[Vector3] = []  ## trunks and tables: people keep off them
var _k: float = 0.0
var _low: bool = false
var _rng := RandomNumberGenerator.new()
var _done: bool = false
var lamp_pools: int = 0
var _paved_yaw: Array = []  ## [global AABB, grid yaw] per pavement chunk


func _physics_process(_delta: float) -> void:
	if CityBuilder.build_pending(self):  # a spread build is still adding the colliders this reads
		return
	if _done:
		return
	_done = true
	set_physics_process(false)
	await _go()
	CityBuilder.helper_end(self)  # the grid waits for this (CityBuilder.helpers_idle)


func _go() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	var tod: String = String(track.get("time_of_day"))
	_k = 1.0 if tod == "night" else (0.45 if tod == "sunset" else 0.0)
	_low = Settings.get_preset_id() == "low"
	_rng.seed = 20261208
	# A spread load gives the frame back inside the loops and between the steps (helper_pause_physics); a plain one never suspends.
	_read_cars(track)
	await _trees(track)
	await CityBuilder.helper_pause_physics(self)
	_terraces(track)
	await CityBuilder.helper_pause_physics(self)
	await _bollards(track)
	await _people(track)
	await CityBuilder.helper_pause_physics(self)
	_vistas(track, tod)
	_banners(track)
	await CityBuilder.helper_pause_physics(self)
	_pave(track)
	await CityBuilder.helper_pause_physics(self)
	PhotoFronts.SIGN_SPACING.thin(track)
	await CityBuilder.helper_pause_physics(self)
	_build()
	if tod == "night":
		_night_palette(track)
	print("[NisantasiBoulevard] trees %d, bulbs %d, cafe sets %d, people %d, bollards %d, vistas %d, banners %d, paved %d, lamp pools %d" % [trees.size(), bulbs, cafes.size(), people.size(), bollards.size(), vistas.size(), banners.size(), paved, lamp_pools])


## Night palette (lead 2026-12-08, docs/research/NFS_ASPHALT_STUDY_2026-12-08.md): one dominant colour per district.
## Nisantasi = warm white about 2900 K (lead review 2026-12-08: concept05 is warm; the cool white of round 2 read as a car park).
## The shop fills sit a touch more neutral and less saturated than the lamps, so the boutique glass parts from the warm
## apartment windows by saturation and brightness, never by blue.
const NIGHT_LIGHT: Dictionary = {"lamp_head": Color(1.0, 0.77, 0.52), "neon_fill": Color(1.0, 0.86, 0.7)}
const NIGHT_POOL_TINT: Color = Color(0.95, 0.72, 0.5)
## Night pavement: darker honey marble with a wider slab-to-slab range and deeper veins, so the lit stone reads polished;
## at the day value it read as a pale slab brighter than the kerb (lead review 2026-12-08).
const PAVE_EDGE_SHOP_M: float = -0.2  ## shop pool: centre 3.8 m out, marble to 3.6 m from the facade
const PAVE_EDGE_LAMP_M: float = 0.6  ## lamp pool: the head stands about 0.6 m inside the kerb
const LAMP_POOL_R_M: float = 4.2
const LAMP_POOL_STRENGTH: float = 0.68  ## round 5: a step more contrast; the dark base stays
const PAVING_NIGHT_COLOUR: Color = Color(0.5, 0.45, 0.38)
const PAVING_NIGHT_TONE: float = 0.5
const PAVING_NIGHT_VEIN: float = 0.85


func _night_palette(track: Track) -> void:
	for l: Node in track.get_node("Lighting").get_children():
		if l is Light3D:
			var src: String = String(l.name).rsplit("_", true, 1)[0]
			if NIGHT_LIGHT.has(src):
				(l as Light3D).light_color = NIGHT_LIGHT[src]
	var pools: GeometryInstance3D = track.find_child("LampPools_warm", true, false) as GeometryInstance3D
	if pools != null:
		(pools.material_override as ShaderMaterial).set_shader_parameter("tint", NIGHT_POOL_TINT)


func _read_cars(track: Track) -> void:
	var parked: Node = track.find_child("ParkedCars", true, false)
	if parked == null:
		return
	var seen: Dictionary = {}
	for n: Node in parked.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi: MultiMeshInstance3D = n
		for i: int in mmi.multimesh.instance_count:
			var o: Vector3 = mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
			var key := Vector2i(roundi(o.x * 4.0), roundi(o.z * 4.0))
			if not seen.has(key):
				seen[key] = true
				_cars.append(Vector2(o.x, o.z))


func _trees(track: Track) -> void:
	var s: float = GRID_CLEAR_M[0]
	while s < track.length - GRID_CLEAR_M[1]:
		await CityBuilder.helper_pause_physics(self)
		for side: float in [1.0, -1.0]:
			var ss: float = fposmod(s + (0.0 if side > 0.0 else TREE_STEP_M * 0.5), track.length)
			var p: Vector3 = track.get_point_at(ss)
			var right: Vector3 = _flat_right(track, ss) * side
			for nudge: float in [0.0, 2.0, -2.0, 4.0, -4.0]:
				var tp: Vector3 = p + right * (_kerb_out(track, ss, side) + TREE_KERB_M) + Vector3.UP.cross(right) * nudge
				var ty: float = _ground(tp, p.y)
				if is_nan(ty):
					continue
				tp.y = ty
				if not _off_road(track, tp, TREE_KERB_M - 0.2) or _near_car(tp, CAR_CLEAR_M) or not _clear(tp, 0.35):
					continue
				var sc: float = _rng.randf_range(TREE_SCALE.x, TREE_SCALE.y)
				trees.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(sc * TREE_SLIM, sc * 1.08, sc * TREE_SLIM)), tp))
				_taken.append(tp)
				break
		s += TREE_STEP_M


## Shop fronts from the kit catalog (anchor_sign_* of the first-row blocks, as ShopLight): a terrace of up to three
## sets against every third one, an umbrella over the middle set.
func _terraces(track: Track) -> void:
	var lay: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(track.get("layout_path"))))
	var cat: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(track.get("catalog_path"))))
	if not (lay is Dictionary and cat is Dictionary):
		return
	var shops: Dictionary = {}
	for b: Variant in (cat as Dictionary)["buildings"]:
		var xs: Array = []
		for a: Variant in (b as Dictionary).get("anchors", []):
			if String((a as Dictionary)["name"]).begins_with("anchor_sign_"):
				xs.append(float((a as Dictionary)["position"][0]))
		if not xs.is_empty():
			shops[String((b as Dictionary)["id"])] = xs
	var n: int = 0
	for v: Variant in (lay as Dictionary)["instances"]:
		var d: Dictionary = v
		if String(d["kind"]) != "building" or not shops.has(String(d["asset"])):
			continue
		var bx := Transform3D(Basis(Vector3.UP, float(d["yaw"])), Vector3(d["position"][0], d["position"][1], d["position"][2]))
		for x: float in shops[String(d["asset"])]:
			n += 1
			if n % CAFE_EVERY != 0:
				continue
			var row: Array[Transform3D] = []
			for k: int in 3:
				var c: Vector3 = bx * Vector3(x + (float(k) - 1.0) * 1.9, 0.0, CAFE_OUT_M)
				var gy: float = _ground(c, c.y)
				if is_nan(gy):
					continue
				c.y = gy
				if not _off_road(track, c, 1.4) or _near_car(c, CAR_CLEAR_M) or _near_taken(c, 1.3) or not _clear(c, 0.45):
					continue
				row.append(Transform3D(bx.basis.rotated(Vector3.UP, _rng.randf_range(-0.35, 0.35)), c))
			if row.is_empty():
				continue
			cafes.append_array(row)
			for r: Transform3D in row:
				_taken.append(r.origin)
			umbrellas.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)), row[row.size() / 2].origin))
			for r: Transform3D in row:  # one or two people at each table
				for j: int in _rng.randi_range(1, 2):
					var off := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized() * _rng.randf_range(0.8, 1.1)
					_person(track, r.origin + off, -off, 0.0)


func _bollards(track: Track) -> void:
	var s: float = 0.0
	while s < track.length:
		await CityBuilder.helper_pause_physics(self)
		for side: float in [1.0, -1.0]:
			var p: Vector3 = track.get_point_at(s)
			var b: Vector3 = p + _flat_right(track, s) * side * (_kerb_out(track, s, side) + BOLLARD_KERB_M)
			var by: float = _ground(b, p.y)
			if is_nan(by):
				continue
			b.y = by
			if not _off_road(track, b, BOLLARD_KERB_M - 0.15) or _near_taken(b, 1.0) or _near_car(b, 2.5) or not _clear(b, 0.15):
				continue
			bollards.append(Transform3D(Basis(), b))
		s += BOLLARD_STEP_M


## Walking and standing people along both pavements, between the kerb bollards and the shop fronts.
func _people(track: Track) -> void:
	var density: float = PEOPLE_DENSITY[1] if _low else PEOPLE_DENSITY[0]
	var s: float = 1.0
	while s < track.length:
		await CityBuilder.helper_pause_physics(self)
		for side: float in [1.0, -1.0]:
			if _rng.randf() > density:
				continue
			var ss: float = fposmod(s + _rng.randf_range(-1.0, 1.0), track.length)
			var right: Vector3 = _flat_right(track, ss) * side
			var along: Vector3 = Vector3.UP.cross(right)
			var at: Vector3 = track.get_point_at(ss) + right * (_kerb_out(track, ss, side) + _rng.randf_range(1.0, 3.2))
			if _rng.randf() < 0.6:
				var dir: Vector3 = along * (1.0 if _rng.randf() < 0.5 else -1.0)
				var ok: bool = true
				for e: float in [-0.5, 0.5]:
					var end: Vector3 = at + dir * WALK_LEN_M * e
					if _near_car(end, 2.6) or _near_taken(end, 0.7) or not _off_road(track, end, 0.8):
						ok = false
				_person(track, at, dir if ok else -right, WALK_LEN_M if ok else 0.0)
			else:
				_person(track, at, (-right).rotated(Vector3.UP, _rng.randf_range(-1.2, 1.2)), 0.0)
		s += PEOPLE_STEP_M


func _person(track: Track, at: Vector3, face: Vector3, walk_len: float) -> void:
	var gy: float = _ground(at, at.y)
	if is_nan(gy):
		return
	at.y = gy
	if not _off_road(track, at, 0.7) or _near_car(at, 2.6) or _near_taken(at, 0.6) or not _clear(at, 0.25):
		return
	face.y = 0.0
	face = face.normalized() if face.length() > 0.01 else Vector3.FORWARD
	var b := Basis(face.cross(Vector3.UP).normalized() * -1.0, Vector3.UP, face)
	people.append([Transform3D(b, at), Color(float(_rng.randi_range(0, 7)) / 8.0, _rng.randf_range(0.93, 1.06), _rng.randf(), walk_len)])


## The bridge far out past the end of each long street, on the chord from its start to its end (VISTA_S).
func _vistas(track: Track, tod: String) -> void:
	# night only: by day the raised set would read as floating
	if tod != "night":
		return
	var glow: float = float(VISTA_GLOW.get(tod, 1.0))
	for se: Vector2 in VISTA_S:
		var p0: Vector3 = track.get_point_at(fposmod(se.x, track.length))
		var t0: Vector3 = track.get_point_at(fposmod(se.y, track.length)) - p0
		t0.y = 0.0
		t0 = t0.normalized()
		var right: Vector3 = t0.cross(Vector3.UP)
		for v: Array in VISTA_PARTS:
			var path: String = KIT + String(v[0])
			if not ResourceLoader.exists(path):
				continue
			var at: Vector3 = p0 + t0 * float(v[1]) + right * float(v[2]) + Vector3.UP * float(v[3])
			for flip: float in [0.0, PI]:  # the cards are one-sided: both turns, the one facing away is culled
				var root: Node3D = (load(path) as PackedScene).instantiate() as Node3D
				root.name = "Vista_%s_%d_%d" % [String(v[0]).get_basename(), int(se.x), int(flip)]
				root.transform = global_transform.affine_inverse() * Transform3D(Basis(Vector3.UP, atan2(-t0.x, -t0.z) + flip).scaled(Vector3.ONE * float(v[4])), at)
				add_child(root)
				MaterialLibrary.apply(root)
				for n: Node in root.find_children("*", "MeshInstance3D", true, false):
					var mi: MeshInstance3D = n
					if glow != 1.0:
						_boost_glow(mi, glow)
					mi.visibility_range_begin = VISTA_NEAR_M
					mi.visibility_range_end = VISTA_FAR_M
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				vistas.append(root)


## A burgundy district banner on every promenade lamp, hung on the road side of the pole, its face toward the cars
## that come up the street.
func _banners(track: Track) -> void:
	var lay: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(track.get("layout_path"))))
	if not lay is Dictionary:
		return
	for v: Variant in (lay as Dictionary)["instances"]:
		var d: Dictionary = v
		if String(d.get("category", "")) != "lamp":
			continue
		var lamp := Vector3(d["position"][0], d["position"][1], d["position"][2])
		var s: float = track.get_progress(lamp)
		var road: Vector3 = track.get_point_at(s) - lamp
		road.y = 0.0
		if road.length() < 0.5:
			continue
		var t: Vector3 = track.get_tangent_at(s)
		t.y = 0.0
		t = t.normalized()
		var at: Vector3 = lamp + road.normalized() * BANNER_OUT_M + Vector3.UP * BANNER_H_M
		# QuadMesh faces +Z: turn it to face against the race direction
		banners.append(Transform3D(Basis(Vector3.UP, atan2(-t.x, -t.z)), at))


## The pavement surfaces of the road mesh (M_Paving) get this track's copy of the shared paving material: pale warm
## stone, larger slabs. The copy keeps the time-of-day metadata, so the hour still scales it.
func _pave(track: Track) -> void:
	var copy: ShaderMaterial = null
	var edges: Array = []   # [mesh instance, surface] of the barrier, styled once the paving copy exists
	for n: Node in track.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null:
			continue
		for i: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(i)
			if m == null:
				continue
			if m.resource_name == "M_Concrete_Wall":
				edges.append([mi, i])
				continue
			if m.resource_name != "M_Paving" or not m is ShaderMaterial:
				continue
			if copy == null:
				copy = _stone(m as ShaderMaterial, PAVING_COLOUR.lerp(PAVING_NIGHT_COLOUR, _k), PAVING_SLAB_M)
				copy.set_shader_parameter("tone_spread", lerpf(0.26, PAVING_NIGHT_TONE, _k))
				copy.set_shader_parameter("vein_depth", lerpf(0.55, PAVING_NIGHT_VEIN, _k))
			mi.set_surface_override_material(i, copy)
			_street_yaw(track, mi)
			paved += 1
	if copy == null:
		return
	_light_pools(track, copy)
	var edge: ShaderMaterial = _stone(copy, EDGE_COLOUR, EDGE_BLOCK_M)
	edge.set_shader_parameter("band_every", 0)
	edge.set_shader_parameter("polish", 0.2)
	for e: Array in edges:
		(e[0] as MeshInstance3D).set_surface_override_material(e[1], edge)
		paved += 1
	GalataDistrict._lower_barriers(track)  # drawn at kerb height: the plane trunks stood in a black 0.55 m wall (2026-12-14); its collider keeps the full height


## The slab grid of a pavement chunk runs with the street at the chunk's centre (marble grid_yaw instance uniform).
func _street_yaw(track: Track, mi: MeshInstance3D) -> void:
	var c: Vector3 = mi.global_transform * mi.get_aabb().get_center()
	var t: Vector3 = track.get_tangent_at(track.get_progress(c))
	mi.set_instance_shader_parameter(&"grid_yaw", atan2(t.x, t.z))
	_paved_yaw.append([mi.global_transform * mi.get_aabb(), atan2(t.x, t.z)])


## The shop pools (shop_light.gd, ns_marble_pool.gdshader) light the marble under them: they take the stone look of the
## pavement copy and, per pool, the street yaw of the smallest pavement chunk under it, so the lit slabs line up.
## Street yaw of the smallest pavement chunk under o (marble grid_yaw), and the local z where the pavement ends.
func _pool_custom(o: Vector3, edge: float) -> Color:
	var best: float = INF
	var yaw: float = 0.0
	for e: Array in _paved_yaw:
		var box: AABB = e[0]
		if o.x < box.position.x or o.x > box.end.x or o.z < box.position.z or o.z > box.end.z:
			continue
		var area: float = box.size.x * box.size.z
		if area < best:
			best = area
			yaw = float(e[1])
	return Color(yaw, edge, 0.0, 0.0)


## A lit marble pool under every street lamp head (concept05: a pool at each lamp), same material as the shop pools,
## centred under the head, local +Z toward the road; the marble ends at the kerb just past the lamp. One draw.
func _lamp_pools(track: Track, shop: MultiMeshInstance3D) -> void:
	if _k <= 0.0:
		return
	var xfs: Array[Transform3D] = []
	for l: Node in track.get_node("Lighting").get_children():
		if not (l is Light3D and String(l.name).begins_with("lamp_head")):
			continue
		var p: Vector3 = (l as Node3D).global_position
		var dup: bool = false
		for q: Transform3D in xfs:
			dup = dup or Vector2(q.origin.x - p.x, q.origin.z - p.z).length() < 3.0
		if dup:
			continue
		var c: Vector3 = track.get_point_at(track.get_progress(p))
		var to_road := Vector3(c.x - p.x, 0.0, c.z - p.z)
		if to_road.length() < 1.0:
			continue
		var y: float = _ground(p, c.y + 0.2)
		if is_nan(y):
			continue
		to_road = to_road.normalized()
		var b := Basis(Vector3.UP.cross(to_road), Vector3.UP, to_road)
		xfs.append(Transform3D(b, Vector3(p.x, y + 0.03, p.z)))
	if xfs.is_empty():
		return
	var pl := PlaneMesh.new()
	pl.size = Vector2.ONE * LAMP_POOL_R_M * 2.0
	var mat: ShaderMaterial = (shop.material_override as ShaderMaterial).duplicate() as ShaderMaterial
	mat.set_shader_parameter("radius_m", LAMP_POOL_R_M)
	mat.set_shader_parameter("strength", LAMP_POOL_STRENGTH * _k)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = pl
	mm.instance_count = xfs.size()
	var inv: Transform3D = global_transform.affine_inverse()
	for i: int in xfs.size():
		mm.set_instance_transform(i, inv * xfs[i])
		mm.set_instance_custom_data(i, _pool_custom(xfs[i].origin, PAVE_EDGE_LAMP_M))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "LampMarblePools"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	lamp_pools = xfs.size()


func _light_pools(track: Track, stone: ShaderMaterial) -> void:
	var mmi: MultiMeshInstance3D = track.find_child("ShopPools", true, false) as MultiMeshInstance3D
	if mmi == null or not mmi.multimesh.use_custom_data:
		return
	var pm: ShaderMaterial = mmi.material_override as ShaderMaterial
	for p: String in ["base_colour", "stone_m", "joints", "granite_colour", "band_every", "tone_spread", "vein_depth"]:
		pm.set_shader_parameter(p, stone.get_shader_parameter(p))
	var mm: MultiMesh = mmi.multimesh
	var inv: Transform3D = mmi.global_transform.affine_inverse()
	for i: int in mm.instance_count:
		var xf: Transform3D = mmi.global_transform * mm.get_instance_transform(i)
		# the pool was laid at the building base, under the raised pavement (depth-hidden): lift it onto the stone,
		# measured 1.8 m in front of the facade
		var probe: Vector3 = xf.origin - xf.basis.z.normalized() * 2.0
		var y: float = _ground(probe, xf.origin.y)
		if not is_nan(y) and y + 0.03 > xf.origin.y:
			xf.origin.y = y + 0.03
			mm.set_instance_transform(i, inv * xf)
		var o: Vector3 = xf.origin
		mm.set_instance_custom_data(i, _pool_custom(o, PAVE_EDGE_SHOP_M))
	_lamp_pools(track, mmi)


## Copy of the road's paving material as light stone. TimeOfDay keeps its authored values in tod_* metas and scales
## wetness by the hour; the copy keeps that ratio, so a later TimeOfDay pass sets the same values again.
func _stone(src: ShaderMaterial, colour: Color, slab_m: float) -> ShaderMaterial:
	var c: ShaderMaterial = src.duplicate() as ShaderMaterial
	if c.shader.resource_path != MARBLE:
		c.shader = load(MARBLE) as Shader
	c.set_shader_parameter("base_colour", colour)
	c.set_shader_parameter("stone_m", slab_m)
	if c.has_meta(&"tod_base_colour"):
		c.set_meta(&"tod_base_colour", {"v": colour})
	var wet: float = float(c.get_shader_parameter("wetness"))
	var base: float = float((c.get_meta(&"tod_wetness") as Dictionary)["v"]) if c.has_meta(&"tod_wetness") else wet
	var ratio: float = wet / base if base > 0.0 else 1.0
	c.set_shader_parameter("wetness", minf(wet, PAVING_WET * ratio))
	if c.has_meta(&"tod_wetness"):
		c.set_meta(&"tod_wetness", {"v": minf(base, PAVING_WET)})
	return c


func _boost_glow(mi: MeshInstance3D, k: float) -> void:
	for i: int in mi.mesh.get_surface_count():
		var m: ShaderMaterial = mi.get_active_material(i) as ShaderMaterial
		if m == null or m.get_shader_parameter("glow_energy") == null:
			continue
		var c: ShaderMaterial = m.duplicate() as ShaderMaterial
		c.set_shader_parameter("glow_energy", float(m.get_shader_parameter("glow_energy")) * k)
		mi.set_surface_override_material(i, c)


func _build() -> void:
	var inv: Transform3D = global_transform.affine_inverse()
	var li: int = 1 if _low else 0
	var tree_data: Array[Color] = []
	for i: int in trees.size():
		tree_data.append(Color(0.5 * float(i % 2), 0.0, 0.0, 0.0))
	# own tinted copy (Greenery keeps it in its leaf list, so the hour still sets its sky fill)
	var tree_mat: ShaderMaterial = Greenery.tinted_photo_material("plane", TREE_DAY_TINT)
	tree_mat.set_shader_parameter("night_glow", TREE_NIGHT_GLOW)
	tree_mat.set_shader_parameter("translucency", 0.35)
	_emit("trees", Greenery._photo_mesh("plane"), trees, inv, TREE_RANGE_M, tree_data, tree_mat, not _low)
	_emit("cafe", StreetDetail._mesh_of(CAFE), cafes, inv, CAFE_RANGE_M[li])
	_emit("umbrella", _umbrella_mesh(), umbrellas, inv, CAFE_RANGE_M[li])
	_emit("bollard", _bollard_mesh(), bollards, inv, BOLLARD_RANGE_M[li])
	_emit("banner", _banner_mesh(), banners, inv, BANNER_RANGE_M)
	_emit_people(inv, PEOPLE_RANGE_M[li])
	if _k <= 0.0 or trees.is_empty():
		return
	var pool: Array[Transform3D] = []
	var haze: Array[Transform3D] = []
	var bulb_xf: Array[Transform3D] = []
	var bulb_data: Array[Color] = []
	var h: float = 11.5  # Greenery.PHOTO plane h_m
	for t: Transform3D in trees:
		var sc: float = t.basis.get_scale().y / 1.08
		pool.append(Transform3D(Basis.IDENTITY, t.origin + Vector3.UP * 0.05))
		# the in-ground uplight on the trunk only: two crossed slim glows from the pit to the first boughs
		for a: float in [0.0, PI * 0.5]:
			haze.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(0.45, 1.6, 1.0)), t.origin + Vector3.UP * 2.0 * sc))
		# bulbs on the crown of the card itself: one of its three planes, inside the crown ellipse
		for i: int in BULBS_PER_TREE:
			var a: float = _rng.randf() * TAU
			var r: float = sqrt(_rng.randf()) * 0.92
			var local := Vector3(cos(a) * r * CROWN.y * h, (CROWN.x + sin(a) * r * CROWN.z) * h, 0.0)
			local = Basis(Vector3.UP, float(_rng.randi_range(0, 2)) * PI / 3.0) * local
			bulb_xf.append(Transform3D(Basis.IDENTITY, t * local))
			bulb_data.append(Color(_rng.randf(), 0.0, 0.0, 0.0))
	bulbs = bulb_xf.size()
	_emit("tree_pool", _plane(POOL_RADIUS_M, false), pool, inv, 160.0, [], _glow_mat(POOL_RADIUS_M, 0.28 * _k, false))
	_emit("tree_haze", _plane(1.6, true), haze, inv, 200.0, [], _glow_mat(1.6, 0.1 * _k, true))
	var q := QuadMesh.new()
	q.size = Vector2.ONE * BULB_M
	var bm := ShaderMaterial.new()
	bm.shader = load("res://world/istanbul_nisantasi/ns_twinkle.gdshader") as Shader
	bm.set_shader_parameter("strength", 3.0 * _k)
	_emit("tree_bulbs", q, bulb_xf, inv, TREE_RANGE_M, bulb_data, bm)


func _emit_people(inv: Transform3D, end_m: float) -> void:
	if people.is_empty() or not ResourceLoader.exists(CROWD_ATLAS):
		return
	var look: Array = CROWD_TOD.get(String(get_parent().get("time_of_day")), CROWD_TOD["night"])
	var mat := ShaderMaterial.new()
	mat.shader = load(CROWD_SHADER) as Shader
	mat.set_shader_parameter("atlas", load(CROWD_ATLAS))
	mat.set_shader_parameter("tone", look[0])
	mat.set_shader_parameter("fill", float(look[1]))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var xfs: Array[Transform3D] = []
	var data: Array[Color] = []
	for pp: Array in people:
		xfs.append(pp[0])
		data.append(pp[1])
	_emit("people", quad, xfs, inv, end_m, data, mat)


## One MultiMesh per EMIT_CELL_M cell (culled per cell), in this node's space.
func _emit(tag: String, mesh: Mesh, xfs: Array[Transform3D], inv: Transform3D, end_m: float, data: Array[Color] = [],
		mat: Material = null, shadows: bool = false) -> void:
	if mesh == null or xfs.is_empty():
		return
	var cells: Dictionary = {}
	for i: int in xfs.size():
		var o: Vector3 = xfs[i].origin
		var k := Vector2i(floori(o.x / EMIT_CELL_M), floori(o.z / EMIT_CELL_M))
		if not cells.has(k):
			cells[k] = []
		(cells[k] as Array).append(i)
	for k: Vector2i in cells:
		var ids: Array = cells[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = not data.is_empty()
		mm.mesh = mesh
		mm.instance_count = ids.size()
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for j: int in ids.size():
			var xf: Transform3D = inv * xfs[int(ids[j])]
			mm.set_instance_transform(j, xf)
			if not data.is_empty():
				mm.set_instance_custom_data(j, data[int(ids[j])])
			lo = lo.min(xf.origin)
			hi = hi.max(xf.origin)
		if mat != null:  # billboards and glows: the mesh's own AABB does not cover a turned card
			mm.custom_aabb = AABB(lo - Vector3(3.0, 1.0, 3.0), hi - lo + Vector3(6.0, 12.0, 6.0))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%d_%d" % [tag, k.x, k.y]
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.visibility_range_end = end_m
		if not shadows:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


func _plane(radius: float, vertical: bool) -> Mesh:
	if vertical:
		var q := QuadMesh.new()  # XY plane
		q.size = Vector2.ONE * radius * 2.0
		return q
	var pl := PlaneMesh.new()
	pl.size = Vector2.ONE * radius * 2.0
	return pl


func _glow_mat(radius: float, strength: float, vertical: bool) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/glow_pool.gdshader") as Shader
	sm.set_shader_parameter("tint", TINT)
	sm.set_shader_parameter("strength", strength)
	sm.set_shader_parameter("radius_m", radius)
	sm.set_shader_parameter("vertical", vertical)
	return sm


## Market umbrella: a turned eight-panel canopy (2.8 m across, scalloped valance) on a dark pole. Canopy cream canvas,
## its underside warmed by the terrace at night.
func _umbrella_mesh() -> Mesh:
	var mesh := ArrayMesh.new()
	_lathe(mesh, [Vector2(0.0, 2.62), Vector2(0.5, 2.5), Vector2(1.0, 2.32), Vector2(1.4, 2.16), Vector2(1.42, 1.98)], 8, false)
	var canvas := StandardMaterial3D.new()
	canvas.albedo_color = Color(0.76, 0.72, 0.63)
	canvas.roughness = 0.9
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	canvas.emission_enabled = _k > 0.0
	canvas.emission = Color(1.0, 0.72, 0.45)
	canvas.emission_energy_multiplier = 0.08 * _k
	mesh.surface_set_material(0, canvas)
	_lathe(mesh, [Vector2(0.03, 0.0), Vector2(0.03, 2.62), Vector2(0.0, 2.66)], 8, true)
	mesh.surface_set_material(1, _dark(0.35, 0.8))
	return mesh


## District banner: one cloth quad, both faces, lit a little by its lamp at night.
func _banner_mesh() -> Mesh:
	var q := QuadMesh.new()
	q.size = BANNER_SIZE
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load(BANNER_TEX) as Texture2D
	m.albedo_texture = tex
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = _k > 0.0
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.35 * _k
	q.material = m
	return q


## Kerb bollard: a 0.95 m black steel post with a domed cap and a warm ring light under the cap.
func _bollard_mesh() -> Mesh:
	var mesh := ArrayMesh.new()
	_lathe(mesh, [Vector2(0.11, 0.0), Vector2(0.105, 0.74), Vector2(0.105, 0.86), Vector2(0.1, 0.92), Vector2(0.06, 0.96), Vector2(0.0, 0.97)], 10, true)
	mesh.surface_set_material(0, _dark(0.32, 0.85))
	_lathe(mesh, [Vector2(0.108, 0.76), Vector2(0.108, 0.84)], 10, true)
	var ring := StandardMaterial3D.new()
	ring.albedo_color = Color(0.9, 0.82, 0.66)
	ring.emission_enabled = true
	ring.emission = Color(1.0, 0.74, 0.45)
	ring.emission_energy_multiplier = 0.15 + 3.2 * _k
	mesh.surface_set_material(1, ring)
	return mesh


func _dark(rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.03, 0.032)
	m.roughness = rough
	m.metallic = metal
	return m


## Surface of revolution of a (radius, height) profile, added to mesh as one surface.
func _lathe(mesh: ArrayMesh, prof: Array, seg: int, smooth: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if smooth:
		st.set_smooth_group(0)
	else:
		st.set_smooth_group(-1)
	for i: int in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		for k: int in seg:
			var u0: float = TAU * float(k) / float(seg)
			var u1: float = TAU * float(k + 1) / float(seg)
			var p00 := Vector3(cos(u0) * a.x, a.y, sin(u0) * a.x)
			var p01 := Vector3(cos(u1) * a.x, a.y, sin(u1) * a.x)
			var p10 := Vector3(cos(u0) * b.x, b.y, sin(u0) * b.x)
			var p11 := Vector3(cos(u1) * b.x, b.y, sin(u1) * b.x)
			for v: Vector3 in [p00, p11, p10, p00, p01, p11]:  # outward faces front (Godot: clockwise)
				st.add_vertex(v)
	st.generate_normals()
	st.commit(mesh)


func _flat_right(track: Track, s: float) -> Vector3:
	var t: Vector3 = track.get_tangent_at(s)
	t.y = 0.0
	return t.normalized().cross(Vector3.UP)


func _near_car(p: Vector3, r: float) -> bool:
	var q := Vector2(p.x, p.z)
	for c: Vector2 in _cars:
		if q.distance_to(c) < r:
			return true
	return false


func _near_taken(p: Vector3, r: float) -> bool:
	for t: Vector3 in _taken:
		if Vector2(p.x - t.x, p.z - t.z).length() < r:
			return true
	return false


## Distance from the line to the real kerb on one side (track.get_kerb_span), not track.width * 0.5: the road is wider than the scene's width.
func _kerb_out(track: Track, s: float, side: float) -> float:
	var span: Vector2 = track.get_kerb_span(s)
	return span.y if side > 0.0 else -span.x


## True when pos stands more than margin outside the real kerb, measured to the nearest line sample.
func _off_road(track: Track, pos: Vector3, margin: float) -> bool:
	var s: float = track.get_progress(pos)
	var c: Vector3 = track.get_point_at(s)
	var lat: float = Vector3(pos.x - c.x, 0.0, pos.z - c.z).dot(_flat_right(track, s))
	var span: Vector2 = track.get_kerb_span(s)
	return lat > span.y + margin or lat < span.x - margin


func _ground(pos: Vector3, ref_y: float) -> float:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var at := Vector3(pos.x, ref_y, pos.z)
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.2, at + Vector3.DOWN * 2.5, WORLD_MASK))
	if hit.is_empty():
		return NAN
	var y: float = (hit["position"] as Vector3).y
	return y if absf(y - ref_y) < 1.2 else NAN


func _clear(pos: Vector3, r: float) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var body := SphereShape3D.new()
	body.radius = r
	for hh: float in [0.5, 1.2]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = body
		q.transform = Transform3D(Basis(), pos + Vector3.UP * hh)
		q.collision_mask = WORLD_MASK
		if not space.intersect_shape(q, 1).is_empty():
			return false
	return true
