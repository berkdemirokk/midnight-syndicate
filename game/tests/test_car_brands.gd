extends "res://tests/test_case.gd"
## Fictional makers (CarBrands): every catalog car has a maker and a model, the spec shows the same name, the ids are
## untouched, every maker has its emblem and wordmark, and no shown name is a real car make.

## Real makes a fictional name must never equal or contain (lower case, whole words).
const REAL_MAKES: Array[String] = ["ferrari", "lamborghini", "porsche", "bmw", "mercedes", "audi", "toyota", "nissan",
	"honda", "mazda", "subaru", "mitsubishi", "ford", "chevrolet", "dodge", "plymouth", "pontiac", "cadillac", "jaguar",
	"aston", "bentley", "rolls", "mclaren", "bugatti", "pagani", "koenigsegg", "maserati", "alfa", "lancia", "fiat",
	"renault", "peugeot", "citroen", "volkswagen", "opel", "lexus", "acura", "infiniti", "tesla", "rimac", "lotus",
	"tofas", "togg", "anadol", "hyundai", "kia", "volvo", "saab", "skoda", "seat", "cupra", "mini", "jeep", "ram"]


func test_every_catalog_car_has_a_maker_and_model() -> void:
	for c: Dictionary in CarCatalog.DEFAULT_CARS:
		var id: String = c["id"]
		check(CarBrands.MODELS.has(id), "%s has no maker" % id)
		check(CarBrands.BRANDS.has(CarBrands.brand_id(id)), "%s maker %s is unknown" % [id, CarBrands.brand_id(id)])
		check(CarBrands.model_name(id) != "" and CarBrands.model_name(id) != id, "%s has no model name" % id)


func test_spec_name_matches_brand_and_ids_are_kept() -> void:
	for id: String in CarBrands.MODELS:
		var p: String = CarCatalog.spec_path(id) if CarCatalog.info(id) != {} else "res://vehicles/specs/%s.tres" % id
		var s: CarSpec = load(p) as CarSpec
		check(s != null, "%s spec did not load" % id)
		if s != null:
			check(s.display_name == CarBrands.display_name(id), "%s spec shows %s, maker says %s" % [id, s.display_name, CarBrands.display_name(id)])
	check(CarCatalog.STARTER == "noctra_sable", "the starter id changed")


func test_seven_makers_with_emblem_and_wordmark() -> void:
	check(CarBrands.BRANDS.size() >= 6 and CarBrands.BRANDS.size() <= 8, "%d makers" % CarBrands.BRANDS.size())
	var used: Dictionary = {}
	for id: String in CarBrands.MODELS:
		used[CarBrands.brand_id(id)] = true
	for bid: String in CarBrands.BRANDS:
		check(used.has(bid), "%s sells no car" % bid)
		check(CarBrands.emblem_path(bid) != "", "%s has no emblem svg" % bid)
		check(CarBrands.wordmark_path(bid) != "", "%s has no wordmark svg" % bid)


func test_no_real_make_in_any_name() -> void:
	var names: Array[String] = []
	for bid: String in CarBrands.BRANDS:
		names.append(str(CarBrands.BRANDS[bid]["name"]))
	for id: String in CarBrands.MODELS:
		names.append(CarBrands.display_name(id))
	var seen: Dictionary = {}
	for n: String in names:
		for word: String in n.to_lower().split(" "):
			check(not REAL_MAKES.has(word), "%s contains the real make %s" % [n, word])
	for id: String in CarBrands.MODELS:
		var dn: String = CarBrands.display_name(id)
		if id == "atmaca_stock":
			continue  # the stock variant shares the model line of atmaca_modified
		check(not seen.has(dn), "%s is used twice" % dn)
		seen[dn] = true


## Every triangle corner of the surfaces called mat_name under n, in the car's space.
func _corners(n: Node, mat_name: String, to_car: Transform3D = Transform3D.IDENTITY) -> PackedVector3Array:
	var out := PackedVector3Array()
	var xf: Transform3D = to_car * (n as Node3D).transform if n is Node3D else to_car
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mesh: Mesh = (n as MeshInstance3D).mesh
		for s: int in mesh.get_surface_count():
			var m: Material = mesh.surface_get_material(s)
			if m == null or m.resource_name != mat_name:
				continue
			var a: Array = mesh.surface_get_arrays(s)
			for i: int in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
				out.append(xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i])
	for c: Node in n.get_children():
		out.append_array(_corners(c, mat_name, xf))
	return out


func test_hero_number_plates_on_lod0_and_lod1() -> void:
	# A rival is drawn at LOD1 from about 22 m: without the plate its tail had an empty black patch. The picture is 4:1 wide.
	for id: String in ["kestrel_revenant", "bosfor_yildirim", "kestrel_vanta"]:
		for lod: int in 2:
			var car: Node = (load("res://assets/vehicles/%s/%s_lod%d.glb" % [id, id, lod]) as PackedScene).instantiate()
			var pts: PackedVector3Array = _corners(car, "M_Plate")
			check(pts.size() >= 6, "%s LOD%d has no number plate" % [id, lod])
			if pts.size() >= 6:
				var box := AABB(pts[0], Vector3.ZERO)
				for p: Vector3 in pts:
					box = box.expand(p)
				check_range(box.size.x / box.size.y, 3.6, 5.0, "%s LOD%d plate width to height" % [id, lod])
			car.free()


func test_vantaro_tail_lamps_hold_no_second_emblem() -> void:
	# The source model's horned emblem was cut from the tail lamp surface and glowed under the maker's badge.
	for lod: int in 3:
		var car: Node = (load("res://assets/vehicles/kestrel_revenant/kestrel_revenant_lod%d.glb" % lod) as PackedScene).instantiate()
		var pts: PackedVector3Array = _corners(car, "M_LightRear")
		check(pts.size() >= 60, "LOD%d tail lamps are missing" % lod)
		var middle: int = 0
		for p: Vector3 in pts:
			middle += 1 if absf(p.x) < 0.3 else 0
		check(middle == 0, "LOD%d: %d lamp corners in the middle of the tail" % [lod, middle])
		car.free()


func test_rear_spot_badge_stays_on_the_panel() -> void:
	# Aurelion: a deep box printed the emblem over the deck and its louvres.
	var car: Node3D = (load(CarCatalog.scene_path("bosfor_yildirim")) as PackedScene).instantiate() as Node3D
	add(car)
	for d: Decal in CarBadge.attach(car, "bosfor_yildirim", true):
		if d.name == CarBadge.REAR_NAME:
			check(d.size.y <= 0.15, "the rear badge box is %.2f m deep" % d.size.y)
			check(d.position.y + CarBadge.SIZE_M * 0.5 < 0.45, "the rear badge sits on the panel under the exhaust tips")
	await cleanup([car] as Array[Node])
