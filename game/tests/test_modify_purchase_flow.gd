extends "res://tests/test_case.gd"
## Upgrade (modify) purchase flow: a bought level charges the exact price, raises the level and changes the tuned spec,
## survives a reopen from disk, and is refused without cash or at the max level.
## Runs on a temporary profile through a private GameState instance: the player's save is never touched.

const GS: GDScript = preload("res://core/game_state.gd")
const PATH: String = "user://test_modify_purchase_flow.json"


func _fresh() -> Node:
	_wipe()
	var gs: Node = GS.new()
	gs.open_profile(PATH)
	return gs


func _wipe() -> void:
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))


func _engine_force(gs: Node, car: String) -> float:
	var spec: CarSpec = load(CarCatalog.spec_path(car)) as CarSpec
	return GarageStats.tuned_spec(spec, gs.get_setup(car)["upgrades"]).engine_force


func test_upgrade_charges_price_and_changes_spec() -> void:
	var gs: Node = _fresh()
	var car: String = CarCatalog.STARTER
	check(gs.has_car(car), "fresh profile owns the starter car")
	var cash_before: int = gs.get_cash()
	var level_before: int = gs.get_upgrade_level(car, "engine")
	var price: int = gs.upgrade_cost("engine", level_before)
	var force_before: float = _engine_force(gs, car)
	check(gs.upgrade(car, "engine"), "upgrade is accepted with enough cash")
	check(gs.get_cash() == cash_before - price, "cash drops by exactly the price (%d - %d expected)" % [gs.get_cash(), cash_before - price])
	check(gs.get_upgrade_level(car, "engine") == level_before + 1, "level goes up by 1")
	check(_engine_force(gs, car) > force_before, "tuned engine force rises after the upgrade")
	gs.free()
	_wipe()


func test_upgrade_survives_reopen() -> void:
	var gs: Node = _fresh()
	var car: String = CarCatalog.STARTER
	check(gs.upgrade(car, "engine"), "upgrade is accepted")
	var cash: int = gs.get_cash()
	var level: int = gs.get_upgrade_level(car, "engine")
	var reopened: Node = GS.new()
	reopened.open_profile(PATH)
	check(reopened.get_cash() == cash, "cash survives reopen (%d expected, got %d)" % [cash, reopened.get_cash()])
	check(reopened.get_upgrade_level(car, "engine") == level, "level survives reopen")
	reopened.free()
	gs.free()
	_wipe()


func test_upgrade_refused_without_cash() -> void:
	var gs: Node = _fresh()
	var car: String = CarCatalog.STARTER
	var price: int = gs.upgrade_cost("engine", gs.get_upgrade_level(car, "engine"))
	check(gs.spend_cash(gs.get_cash() - (price - 1)), "test setup leaves one coin short of the next price")
	var cash_before: int = gs.get_cash()
	var level_before: int = gs.get_upgrade_level(car, "engine")
	check(not gs.upgrade(car, "engine"), "upgrade is refused when cash is below the price")
	check(gs.get_cash() == cash_before, "cash unchanged after the refusal")
	check(gs.get_upgrade_level(car, "engine") == level_before, "level unchanged after the refusal")
	gs.free()
	_wipe()


func test_upgrade_refused_at_max_level() -> void:
	var gs: Node = _fresh()
	var car: String = CarCatalog.STARTER
	gs.add_cash(1000000)
	for i: int in GS.MAX_UPGRADE_LEVEL:
		check(gs.upgrade(car, "engine"), "upgrade %d of %d is accepted" % [i + 1, GS.MAX_UPGRADE_LEVEL])
	check(gs.get_upgrade_level(car, "engine") == GS.MAX_UPGRADE_LEVEL, "engine reaches the max level")
	var cash_before: int = gs.get_cash()
	check(not gs.upgrade(car, "engine"), "upgrade is refused at the max level")
	check(gs.get_cash() == cash_before, "cash unchanged at the max level")
	check(gs.get_upgrade_level(car, "engine") == GS.MAX_UPGRADE_LEVEL, "level stays at the max")
	gs.free()
	_wipe()
