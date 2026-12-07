class_name GalataDistrict
extends RefCounted
## Scenery of the Karakoy - Galata track beyond what CityBuilder places: the far shore, ferry and water lights across
## the strait (FarScenery without its bridge: this quay looks at open water), the tower on its square, the photo-fronted
## rows with 3D shop fronts, and the race-day dressing. RaceScene calls dress() for a track scene with TRACK_KEY.

const TRACK_KEY: String = "istanbul_galata"
## The skyline tower: on the line of sight down the street from the grid and the 10 s chase view (heading about 28 degrees
## north of east at s 1230), 500 m on (measured: camera (-93, -113) facing (0.75, -0.66) 10 s after GO), 7 degrees right of the view axis, in the clear sky between the two tram poles and the right-hand rows. 2.2 times the model: 136 m, the tower on its hill.
const SKYLINE_AT: Vector3 = Vector3(314.0, 0.0, -392.0)
const SKYLINE_YAW: float = 2.18  ## the door (local -Z) faces the road
const SKYLINE_SCALE: float = 2.2


static func dress(world: Node, track: Track, time_of_day_id: String, night: bool) -> void:
	var far := FarScenery.new()
	far.name = "FarScenery"
	far.with_bridge = false
	world.add_child(far)
	far.setup(track, time_of_day_id)
	var tower := GalataTower.new()
	tower.name = "Landmarks"
	world.add_child(tower)
	tower.setup(track)
	tower.set_night(1.0 if night else (0.6 if time_of_day_id == "sunset" else 0.0))
	_dress_square(tower, Settings.get_preset_id() == "low")
	var sky := GalataTower.new()  # the same tower on the skyline of the race-day street (far LOD, scaled up)
	sky.name = "SkylineTower"
	world.add_child(sky)
	sky.setup_skyline(SKYLINE_AT, SKYLINE_YAW, SKYLINE_SCALE)
	sky.set_night(1.0 if night else (0.6 if time_of_day_id == "sunset" else 0.0))
	var rows := GalataFronts.new()
	rows.name = "StreetFronts"
	world.add_child(rows)
	rows.setup(track, time_of_day_id)
	var decor := GalataDecor.new()  # cumba bays, balconies, string course and downpipes on the photo rows
	decor.name = "FacadeDecor"
	world.add_child(decor)
	decor.setup(track, rows, time_of_day_id, Settings.get_preset_id() == "low")
	var props := GalataProps.new()  # lanterns, awnings and climbing vines on the same house list (galata_props.gd)
	props.name = "StreetDressing"
	world.add_child(props)
	props.setup(rows, time_of_day_id, Settings.get_preset_id() == "low")
	if Settings.get_preset_id() != "low":
		var dressing := EventDressing.new()
		dressing.name = "EventDressing"
		world.add_child(dressing)
		dressing.setup(track, time_of_day_id)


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


static func _add_trees(tower: Node3D, species: String, xforms: Array[Transform3D], rng: RandomNumberGenerator) -> void:
	if xforms.is_empty():
		return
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
	tower.add_child(mmi)
