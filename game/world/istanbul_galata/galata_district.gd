class_name GalataDistrict
extends RefCounted
## Scenery of the Karakoy - Galata track beyond what CityBuilder places: the far shore, ferry and water lights across
## the strait (FarScenery without its bridge: this quay looks at open water), the tower on its square, the photo-fronted
## rows with 3D shop fronts, and the race-day dressing. RaceScene calls dress() for a track scene with TRACK_KEY.

const TRACK_KEY: String = "istanbul_galata"
## The skyline tower: on the line of sight down the street from the grid and the 10 s chase view (heading about 28 degrees
## north of east at s 1230), 500 m on (measured: camera (-93, -113) facing (0.75, -0.66) 10 s after GO), 7 degrees right of the view axis, in the clear sky between the two tram poles and the right-hand rows. 2.2 times the model: 136 m, the tower on its hill.
## 2026-12-11: 16 m further right (camera right (0.66, 0.75)) at 3.0x: the wider tower sat behind the left tram mast.
## 2026-12-14: 30 m down. The roofs at the street's end are lower than its foot was, so the plinth hung in the sky.
const SKYLINE_AT: Vector3 = Vector3(324.6, -30.0, -380.0)
const SKYLINE_YAW: float = 5.32  ## 2.18 + PI: the door porch turned away (at 3.0x it read as a pale box stuck on the base)
const SKYLINE_SCALE: float = 3.0  ## 2.2 read as a small grey post at the street end; the concept closes the view with it


## A coroutine: in a spread load (the track is a CityBuilder with spread_build) it gives the frame back to the loading card
## between its parts, and PhotoFronts.setup does inside its own loops; a plain build never suspends (`await` on it costs nothing).
static func dress(world: Node, track: Track, time_of_day_id: String, night: bool) -> void:
	var city: CityBuilder = track as CityBuilder
	var spread: bool = city != null and city.spread_build
	MaterialLibrary.pave_ground(track)  # the square under the tower was bare brown ground, black in the shade
	var far := FarScenery.new()
	far.name = "FarScenery"
	far.with_bridge = false
	world.add_child(far)
	far.setup(track, time_of_day_id)
	_add_headland(world, night)
	if time_of_day_id == "day":
		_add_gulls(world)
	if await _gap(world, spread):
		return
	var tower := GalataTower.new()
	tower.name = "Landmarks"
	world.add_child(tower)
	tower.setup(track)
	tower.set_night(1.0 if night else (0.6 if time_of_day_id == "sunset" else 0.0))
	_dress_square(tower, Settings.get_preset_id() == "low")
	if await _gap(world, spread):
		return
	var sky := GalataTower.new()  # the same tower on the skyline of the race-day street (far LOD, scaled up)
	sky.name = "SkylineTower"
	world.add_child(sky)
	sky.setup_skyline(SKYLINE_AT, SKYLINE_YAW, SKYLINE_SCALE)
	sky.set_night(1.0 if night else (0.6 if time_of_day_id == "sunset" else 0.0))
	var rows := GalataFronts.new()
	rows.name = "StreetFronts"
	world.add_child(rows)
	await rows.setup(track, time_of_day_id)
	if await _gap(world, spread):
		return
	_drop_repeated_sign(track)
	if await _gap(world, spread):
		return
	var decor := GalataDecor.new()  # cumba bays, balconies, string course and downpipes on the photo rows
	decor.name = "FacadeDecor"
	world.add_child(decor)
	decor.setup(track, rows, time_of_day_id, Settings.get_preset_id() == "low")
	if await _gap(world, spread):
		return
	var props := GalataProps.new()  # lanterns, awnings and climbing vines on the same house list (galata_props.gd)
	props.name = "StreetDressing"
	world.add_child(props)
	if decor.trim != null:
		for mount: Transform3D in decor.trim.passage_lamps:
			props._put_world("galata_lantern_wall", mount)
	props.setup(rows, time_of_day_id, Settings.get_preset_id() == "low")
	if await _gap(world, spread):
		return
	if Settings.get_preset_id() != "low":
		var dressing := EventDressing.new()
		dressing.name = "EventDressing"
		# board wall on the grid only: down the street it hid the shopfronts' ground floor (concept 02_Galata: open pavement, cafe tables)
		dressing.barriers_only = true
		dressing.open_both = true
		dressing.barrier_pavement_height_m = 0.15  # measured sidewalk, below the preserved 0.70 m collision wall
		dressing.child_entered_tree.connect(func(n: Node) -> void: _skip_mirror(n))  # its MultiMeshes are built on the first physics tick
		world.add_child(dressing)
		dressing.setup(track, time_of_day_id)
		if await _gap(world, spread):
			return
		# RaceScene tags only the track's props for the High road mirror: this dressing was drawn twice (369 draws, High night)
		for root: Node in [decor, props, tower]:
			for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
				_skip_mirror(n)  # the lanterns too: 0.3 m glass is a dot in the third-size mirror; the wet streaks come from the shader
		if await _gap(world, spread):
			return
		for n: Node in rows.find_children("*", "GeometryInstance3D", true, false):
			if not String(n.name).begins_with("Row_"):  # the lit house pictures make the streaks; shop glass, pools and props do not
				_skip_mirror(n)
		if await _gap(world, spread):
			return
		for n: Node in track.find_children("*tram_rail*", "GeometryInstance3D", true, false):
			_skip_mirror(n)  # mirrored tram poles were thin pale lines across the setts
		# RaceScene made mirror copies of the kit houses' LOD1 before the photo rows hid them: 29 draws of hidden houses
		for root: Node in rows.get("_replaced"):
			for n: Node in root.find_children("*_mirror", "GeometryInstance3D", true, false):
				(n as GeometryInstance3D).visible = false
	if await _gap(world, spread):
		return
	_lower_barriers(track)
	if await _gap(world, spread):
		return
	sink_rails(track)
	if await _gap(world, spread):
		return
	if night:
		_wet_pavements(track)


## Three small groups over the square, upper street and quay. One draw, no physics or script ticks.
## Each half has a solid body, swept inner wing, tapered flight feathers and a fork of the tail.
static func _add_gulls(world: Node) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var beak := Vector3(0.0, 0.025, 0.39)
		var breast := Vector3(0.0, -0.09, 0.04)
		var back := Vector3(0.0, 0.075, 0.0)
		var shoulder := Vector3(side * 0.08, 0.0, 0.11)
		var hip := Vector3(side * 0.065, 0.0, -0.14)
		var tail := Vector3(side * 0.145, 0.045, -0.36)
		var wrist := Vector3(side * 0.44, 0.105, 0.13)
		var elbow := Vector3(side * 0.37, 0.065, -0.09)
		var tip := Vector3(side * 0.88, 0.015, -0.21)
		for point: Vector3 in [
				beak, shoulder, breast, beak, back, shoulder, shoulder, back, hip, shoulder, hip, breast,
				hip, tail, back, back, tail, Vector3(0.0, 0.03, -0.32), hip, breast, tail,
				shoulder, hip, wrist, hip, elbow, wrist, elbow, tip, wrist]:
			surface.add_vertex(point)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = surface.commit()
	var roosts := [Vector3(-125, 26, -19), Vector3(-8, 26, -170), Vector3(320, 28, -35)]
	mm.instance_count = roosts.size() * 5
	for i: int in mm.instance_count:
		var centre: Vector3 = roosts[floori(i / 5.0)]
		centre.y += (i % 5) * 0.85
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, centre))
		mm.set_instance_custom_data(i, Color(float(i % 5) / 5.0, fmod(i * 0.618, 1.0), fmod(i * 0.413, 1.0), 1.0))
	var flock := MultiMeshInstance3D.new()
	flock.name = "GalataGulls"
	flock.multimesh = mm
	flock.extra_cull_margin = 24.0
	flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/istanbul_galata/galata_gull.gdshader")
	flock.material_override = mat
	_skip_mirror(flock)
	world.add_child(flock)


## Coroutine: one frame back to the loading card in a spread load; true when the node left the tree meanwhile (dress stops).
static func _gap(world: Node, spread: bool) -> bool:
	if not spread:
		return false
	if not is_instance_valid(world) or not world.is_inside_tree():
		return true
	await world.get_tree().process_frame
	return not is_instance_valid(world) or not world.is_inside_tree()


## The road's 0.55 m stone plinth along both kerbs read as a black slab at night in front of the shopfronts (concept
## 02_Galata: open pavement at shop level). Drawn at kerb height like Bogaz's land side (CityBuilder._lower_land_barrier,
## same centreline data); only the mesh changes, the plinth collider keeps the full wall.
const KERB_TOP_M: float = 0.32


static func _lower_barriers(track: Node) -> void:
	var city := track as CityBuilder
	if city == null or city._c_y.is_empty():
		return
	var c_y: PackedFloat32Array = city._c_y
	var hint: int = -1
	for n: Node in track.find_children("structure*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_surface_count() != 1:
			continue
		var arr: Array = mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i: int in verts.size():
			var w: Vector3 = mi.global_transform * verts[i]
			hint = city._nearest_c_xz(Vector2(w.x, w.z), hint)
			if w.y > c_y[hint] + KERB_TOP_M:
				var v: Vector3 = verts[i]
				v.y -= w.y - (c_y[hint] + KERB_TOP_M)
				verts[i] = v
		arr[Mesh.ARRAY_VERTEX] = verts
		var low := ArrayMesh.new()
		low.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		# A new sibling, not mi.mesh = low: swapping the base of a built instance logged 27 renderer errors per race
		# (instance_set_base: dep_instance->array_index == -1, career-bot run 48712905424); the original is hidden.
		var lowered := MeshInstance3D.new()
		lowered.name = String(mi.name) + "_low"
		lowered.mesh = low
		lowered.transform = mi.transform
		lowered.layers = mi.layers
		lowered.cast_shadow = mi.cast_shadow
		lowered.visibility_range_begin = mi.visibility_range_begin
		lowered.visibility_range_end = mi.visibility_range_end
		lowered.visibility_range_begin_margin = mi.visibility_range_begin_margin
		lowered.visibility_range_end_margin = mi.visibility_range_end_margin
		lowered.visibility_range_fade_mode = mi.visibility_range_fade_mode
		lowered.set_surface_override_material(0, city._kit_shader_material("kerb"))
		mi.visible = false
		mi.add_sibling(lowered)


## The kit's tram rails are straight 12 m pieces on a curved, cambered road: at full height they were pale pipes, sunk 7 cm
## in dark steel (until 2026-12-14) they broke into loose black bars. The track bed goes (rails, slab, edge stones and
## the rail grooves, which share the masts' material); the masts and wires stay. Bogaz uses the same kit.
const RAIL_SINK_M: float = 0.07
const BED_BOX_M: Vector2 = Vector2(1.0, 0.1)  ## the grooves: half width and top; the masts stand 2.3 m off the middle
const TRACK_BED: PackedStringArray = ["M_Rail", "M_Cobble", "M_Concrete"]


static func sink_rails(track: Node) -> void:
	var bare: Dictionary = {}  # mesh -> its copy without the track bed
	for n: Node in track.find_children("*tram_rail*", "MultiMeshInstance3D", true, false):
		var mmi := n as MultiMeshInstance3D
		var mesh := mmi.multimesh.mesh as ArrayMesh
		mmi.position.y -= RAIL_SINK_M
		if mesh == null:
			continue
		if not bare.has(mesh) and not bare.values().has(mesh):
			var copy := ArrayMesh.new()  # built anew: a duplicate keeps the old shadow mesh, whose surfaces go by index
			for i: int in mesh.get_surface_count():
				var m := mesh.surface_get_material(i)
				if m != null and TRACK_BED.has(m.resource_name):
					continue
				var arrays: Array = mesh.surface_get_arrays(i)
				arrays[Mesh.ARRAY_INDEX] = _off_the_bed(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX])
				copy.add_surface_from_arrays(mesh.surface_get_primitive_type(i), arrays)
				copy.surface_set_material(copy.get_surface_count() - 1, m)
			bare[mesh] = copy
		if bare.has(mesh):
			mmi.multimesh.mesh = bare[mesh]


## The triangles that do not lie wholly inside the track bed (BED_BOX_M).
static func _off_the_bed(verts: PackedVector3Array, index: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for t: int in range(0, index.size(), 3):
		for k: int in 3:
			var v: Vector3 = verts[index[t + k]]
			if v.y > BED_BOX_M.y or absf(v.z) > BED_BOX_M.x:
				out.append_array(index.slice(t, t + 3))
				break
	return out


## Night: the pavements were dry beige next to the dark wet setts (a flat pale wedge at the frame's lower left, High).
## A wet copy of their paving material (paving.gdshader darkens and glosses with wetness); the kit material stays shared.
const PAVEMENT_WET: float = 0.4  ## 0.6 glossed the near pavement into hard orange bars of facade light (High)


static func _wet_pavements(track: Node) -> void:
	var wet: Dictionary = {}
	for n: Node in track.find_children("sidewalk_*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i: int in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			if m == null or m.shader == null or not m.shader.resource_path.ends_with("paving.gdshader"):
				continue
			if not wet.has(m):
				var w: ShaderMaterial = m.duplicate() as ShaderMaterial
				var authored: Variant = m.get_shader_parameter("wetness")
				w.set_shader_parameter("wetness", maxf(float(authored) if authored != null else 0.0, PAVEMENT_WET))
				wet[m] = w
			mi.set_surface_override_material(i, wet[m])


## Leaves a mesh out of the planar road mirror (RaceScene's mirror-skip layer; the race camera still draws it).
static func _skip_mirror(n: Node) -> void:
	if n is GeometryInstance3D:
		var gi := n as GeometryInstance3D
		gi.layers = (gi.layers & ~1) | RaceScene.MIRROR_SKIP_BIT


## The layout hangs the same pink neon box (30 of them) over most fronts: in the race view it read as one sign repeated
## down both sides, a neon strip and not the concept's old stone street. Its MultiMeshes are switched off; the blade
## signs, the other boxes and the pictures' own shop boards stay.
const REPEATED_SIGN: String = "sign_box_nar_evi"


static func _drop_repeated_sign(track: Node) -> void:
	var spots: Array[Vector3] = []
	for node: Node in track.find_children("*" + REPEATED_SIGN + "*", "MultiMeshInstance3D", true, false):  # prop_sign_box_nar_evi_4m_<chunk>_<mesh>
		var mmi := node as MultiMeshInstance3D
		mmi.visible = false
		for j: int in mmi.multimesh.instance_count:
			spots.append(mmi.global_transform * mmi.multimesh.get_instance_transform(j).origin)
	# the sign's pink neon fill lamp (layout light 0.8 m off the box) would still tint the wall with no sign there
	for light: Node in track.find_children("neon_fill_*", "OmniLight3D", true, false):
		if _near_any((light as Node3D).global_position, spots, SIGN_LIGHT_M):
			(light as OmniLight3D).visible = false
	_drop_sign_streaks.call_deferred(track, spots)


const SIGN_LIGHT_M: float = 1.5  ## a layout neon_fill this close to a dropped sign belongs to it


static func _near_any(p: Vector3, spots: Array[Vector3], r: float) -> bool:
	for q: Vector3 in spots:
		if q.distance_to(p) < r:
			return true
	return false


## Low wet night: RoadLightFeed (added by RaceScene right after dress()) mirrors every layout neon_fill on the setts,
## the dropped signs' pink ones too (a magenta streak with nothing above it). Their sources get a zero show range, the
## feed's own "no mesh shown" test, so they are never picked.
static func _drop_sign_streaks(track: Node, spots: Array[Vector3]) -> void:
	if not is_instance_valid(track) or track.get_parent() == null:
		return
	var feed: Node = track.get_parent().get_node_or_null("RoadLightFeed")
	if feed == null:
		return
	var pos: Array = feed.get("_pos")
	var shown: Array = feed.get("_shown")
	for i: int in mini(pos.size(), shown.size()):
		var p: Vector4 = pos[i]
		if _near_any(Vector3(p.x, p.y, p.z), spots, SIGN_LIGHT_M):
			shown[i] = Vector4(p.x, p.y, p.z, 0.0)


## Kule Meydani beyond the tower GLB (paving pattern, fountain, stone benches, lamp posts are in the model): a belt of
## plane trees and cypresses round the back of the square, so the view across it ends in crowns and not in the far
## side of the loop, and planters, potted plants and cafe tables on the road half. Tower frame: -Z is the road, the
## square is 26 m in radius, y 0.15 is the paving. One MultiMesh per kind.
static func _dress_square(tower: Node3D, low_preset: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261129
	var planes: Array[Transform3D] = []
	var cypresses: Array[Transform3D] = []
	for ring: Array in [[25.2, 9, 0.0], [32.5, 10, 0.5]]:  # radius, trees over the back 220 degrees, half-step shift
		for i: int in int(ring[1]):
			var th: float = deg_to_rad(-110.0 + 220.0 * (float(i) + float(ring[2])) / float(int(ring[1]) - 1 + int(ring[2] * 2.0)))
			var at := Vector3(sin(th) * float(ring[0]), 0.1, cos(th) * float(ring[0]))
			var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.3)), at)
			if float(ring[0]) < 30.0 and i % 4 == 2:
				cypresses.append(xf)
			else:
				planes.append(xf)
	_add_trees(tower, "plane", planes, rng)
	_add_trees(tower, "cypress", cypresses, rng)
	if low_preset:
		return
	var props: Dictionary = {"planter_box": [], "potted_plant": [], "cafe_set": []}
	for k: int in 8:  # planters on the stone rays of the road half, potted plants beside the steps
		var th: float = PI + deg_to_rad(-78.75 + 22.5 * float(k))
		(props["planter_box"] as Array).append(Transform3D(Basis(Vector3.UP, th), Vector3(sin(th) * 17.8, 0.15, cos(th) * 17.8)))
		(props["potted_plant"] as Array).append(Transform3D(Basis(Vector3.UP, th), Vector3(sin(th + 0.2) * 13.7, 0.15, cos(th + 0.2) * 13.7)))
	for side: float in [-1.0, 1.0]:  # two cafe terraces either side of the fountain axis
		for j: int in 3:
			var th: float = PI + side * deg_to_rad(52.0 + 11.0 * float(j))
			(props["cafe_set"] as Array).append(Transform3D(Basis(Vector3.UP, th + rng.randf_range(-0.4, 0.4)), Vector3(sin(th) * 20.0, 0.15, cos(th) * 20.0)))
	for prop: String in props:
		var mesh: Mesh = StreetProps._mesh_of(StreetProps.DIR + prop + ".glb")
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = (props[prop] as Array).size()
		for j: int in mm.instance_count:
			mm.set_instance_transform(j, props[prop][j])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Square_" + prop
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 140.0
		tower.add_child(mmi)


static func _add_trees(tower: Node3D, species: String, xforms: Array[Transform3D], rng: RandomNumberGenerator) -> MultiMeshInstance3D:
	if xforms.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Greenery._photo_mesh(species)
	mm.instance_count = xforms.size()
	for j: int in xforms.size():
		mm.set_instance_transform(j, xforms[j])
		mm.set_instance_custom_data(j, Color(0.5 * float(rng.randi() % 2) if species == "plane" else 0.0, 0.0, 0.0, 0.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Square_" + species
	mmi.multimesh = mm
	if species == "plane":
		mmi.material_override = Greenery.tinted_photo_material(species, Greenery.PLANE_TINT_GALATA)
	tower.add_child(mmi)
	return mmi


## The coast photo runs parallel to the quay, leaving open sky straight ahead.
## Return a built-up headland across that sightline. The ferry runs at x=470
## as far as z=520. Our waterfront stays beyond z=590 on its course.
static func _add_headland(world: Node, night: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 34511
	var block := BoxMesh.new()
	block.size = Vector3.ONE
	var walls := block.surface_get_arrays(0)
	var offset := 0
	var palette := [Color("a19283"), Color("847675"), Color("b49d88"), Color("736f6c"), Color("797c7b")]
	for row in 3:
		for i in 44:
			var x := 225.0 + i * 14.0 + rng.randf_range(-3.0, 3.0)
			var z := 610.0 - maxf(0.0, x - 550.0) * 1.25 + row * 26.0 + rng.randf_range(-5.0, 5.0)
			var hill := exp(-pow((x - 675.0) / 116.0, 2.0)) + 0.5 * exp(-pow((x - 390.0) / 75.0, 2.0))
			var height := rng.randf_range(9.0, 22.0) + row * (6.0 + 21.0 * hill)
			var scale := Vector3(rng.randf_range(15.0, 21.0), height + 5.0, 28.0)
			var xf := Transform3D(Basis.from_scale(scale), Vector3(x, (height - 5.0) * 0.5, z))
			offset = _shore_part(st, offset, walls, xf, palette[rng.randi_range(0, palette.size() - 1)])
	# Original Istanbul kit, assets_src/world/kit_landmarks/build_mosque_v2.py.
	var dome := GalataDecor._mesh_of("res://assets/world/kits/landmarks/landmark_mosque_v2_lod2.glb")
	var crest := Transform3D(Basis(Vector3.UP, -2.75).scaled(Vector3.ONE * 1.75), Vector3(675, 52, 508))
	for surface in dome.get_surface_count():
		var mat := dome.surface_get_material(surface) as BaseMaterial3D
		offset = _shore_part(st, offset, dome.surface_get_arrays(surface), crest, (mat.albedo_color if mat else Color.GRAY).darkened(0.45), false)
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://world/istanbul_galata/galata_shore.gdshader")
	stone.set_shader_parameter("front", load("res://assets/world/kits/photo_fronts/galata_row_01_%s.jpg" % ("night" if night else "delit")))
	stone.set_shader_parameter("night", night)
	st.set_material(stone)
	var vista := MeshInstance3D.new()
	vista.name = "QuayHeadland"
	vista.mesh = st.commit()
	vista.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_skip_mirror(vista)
	world.add_child(vista)


## Reuse the kit normals and indices. Boxes have axis-aligned normals and the dome scales uniformly.
static func _shore_part(st: SurfaceTool, start: int, arrays: Array, xf: Transform3D, tint: Color, house: bool = true) -> int:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var color := tint.srgb_to_linear()
	color.a = 1.0 if house else 0.0
	st.set_color(color)
	for i in vertices.size():
		st.set_normal((xf.basis * normals[i]).normalized())
		st.add_vertex(xf * vertices[i])
	for idx in arrays[Mesh.ARRAY_INDEX]:
		st.add_index(start + idx)
	return start + vertices.size()
