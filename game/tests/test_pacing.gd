extends "res://tests/test_case.gd"
## Directive #056 pacing: inside a class a dearer car never has a lower rating or top speed, cash grows as mult ^ 0.6,
## a 3-star replay pays 40 percent, an owned district adds 2.5 percent, upgrades cost base * (level + 1) ^ 1.5.
const GS: GDScript = preload("res://core/game_state.gd")
const PATH: String = "user://test_pacing.json"


func _fresh() -> Node:
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))
	var gs: Node = GS.new()
	gs.open_profile(PATH)
	return gs


func test_dearer_is_better_inside_a_class() -> void:
	var cars: Array[Dictionary] = CarCatalog.DEFAULT_CARS
	for a: Dictionary in cars:
		for b: Dictionary in cars:
			if a["class"] != b["class"] or int(a["price"]) >= int(b["price"]):
				continue
			var sa: CarSpec = load(CarCatalog.spec_path(str(a["id"]))) as CarSpec
			var sb: CarSpec = load(CarCatalog.spec_path(str(b["id"]))) as CarSpec
			check(sa.top_speed_kmh <= sb.top_speed_kmh, "%s (%d) is dearer than %s (%d) but slower" % [b["id"], b["price"], a["id"], a["price"]])
			check(CarCatalog.rating(str(a["id"])) <= CarCatalog.rating(str(b["id"])), "%s (%d) is dearer than %s (%d) but rates lower" % [b["id"], b["price"], a["id"], a["price"]])


func test_cash_follows_mult_to_the_power_and_replays_pay_40_percent() -> void:
	var gs: Node = _fresh()
	var first: Dictionary = gs.record_result("syndicate_final", 200.0, 1)
	check(int(first["cash"]) == roundi(8800.0 * pow(3.0, 0.6)) and not first.has("replay"), "first clear pays 8800 x 3^0.6, got %d" % int(first["cash"]))
	var again: Dictionary = gs.record_result("syndicate_final", 200.0, 1)
	check(bool(again.get("replay", false)) and absi(int(again["cash"]) - roundi(float(first["cash"]) * 0.4)) <= 1, "a 3-star replay pays 40 percent, got %d" % int(again["cash"]))
	check(gs.win_cash("syndicate_final") == int(again["cash"]), "the select card shows the replay rate")
	var mid: Dictionary = gs.record_result("wharf_sprint", 70.0, 2)
	var better: Dictionary = gs.record_result("wharf_sprint", 70.0, 1)
	check(int(better["cash"]) == 8800 and int(mid["cash"]) == 5280, "a replay below 3 stars and the new star pay in full")
	gs.free()


func test_owned_districts_add_income() -> void:
	var gs: Node = _fresh()
	var base: int = int(gs.record_result("wharf_sprint", 70.0, 2)["cash"])
	for d: int in [1, 2, 3]:
		(gs.profile["owned_districts"] as Array).append(d)
	var r: Dictionary = gs.record_result("wharf_sprint", 70.0, 2)
	check(int(r["district_income"]) == roundi(float(base) * 0.025 * 3.0) and int(r["districts_held"]) == 3, "3 districts add 7.5 percent, got %s" % str(r))
	gs.free()


func test_upgrade_costs_grow_by_level() -> void:
	var gs: Node = _fresh()
	var last: int = 0
	for level: int in 5:
		var cost: int = gs.upgrade_cost("tires", level)
		check(cost > last, "tyre level %d costs more than the one before" % level)
		last = cost
	check(gs.upgrade_cost("engine", 4) == 8940, "engine level 5 costs 800 x 5^1.5")
	gs.free()
