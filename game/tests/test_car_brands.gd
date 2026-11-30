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
	await _done()


func test_spec_name_matches_brand_and_ids_are_kept() -> void:
	for id: String in CarBrands.MODELS:
		var p: String = CarCatalog.spec_path(id) if CarCatalog.info(id) != {} else "res://vehicles/specs/%s.tres" % id
		var s: CarSpec = load(p) as CarSpec
		check(s != null, "%s spec did not load" % id)
		if s != null:
			check(s.display_name == CarBrands.display_name(id), "%s spec shows %s, maker says %s" % [id, s.display_name, CarBrands.display_name(id)])
	check(CarCatalog.STARTER == "noctra_sable", "the starter id changed")
	await _done()


func test_seven_makers_with_emblem_and_wordmark() -> void:
	check(CarBrands.BRANDS.size() >= 6 and CarBrands.BRANDS.size() <= 8, "%d makers" % CarBrands.BRANDS.size())
	var used: Dictionary = {}
	for id: String in CarBrands.MODELS:
		used[CarBrands.brand_id(id)] = true
	for bid: String in CarBrands.BRANDS:
		check(used.has(bid), "%s sells no car" % bid)
		check(CarBrands.emblem_path(bid) != "", "%s has no emblem svg" % bid)
		check(CarBrands.wordmark_path(bid) != "", "%s has no wordmark svg" % bid)
	await _done()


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
	await _done()
