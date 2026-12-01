extends "res://tests/test_case.gd"
## Real-money purchases through the mock store: success, cancel, Ask to Buy then approve, failure, duplicate
## transaction, restore, entitlements surviving a reload, old saves, the mock refused in a release build,
## the Apple event mapping, and the product contents (cosmetic / time-saver only).

const SERVICE: GDScript = preload("res://store/iap_service.gd")
const TEMP_SAVE: String = "user://test_iap_save.json"
const STARTER_PACK: String = "starter_pack"
const PAINT_PACK: String = "exclusive_paint_pack"
const VIP: String = "vip_collection"


func _open() -> Dictionary:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true)}
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	return old


func _restore(old: Dictionary) -> void:
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	var abs_path: String = ProjectSettings.globalize_path(TEMP_SAVE)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(abs_path + suffix)


## A service on a mock store with the products already loaded.
func _service() -> Array:
	var svc: Node = SERVICE.new()
	var mock := IapBackendMock.new()
	svc.use_backend(mock, true)
	svc.pump()
	return [svc, mock]


func test_products_use_store_prices() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	check(svc.status == "ready", "products loaded: %s" % svc.status)
	for sku: String in IapCatalog.skus():
		check(svc.price_text(sku).begins_with("MOCK"), "%s price comes from the store" % sku)
	var fresh: Node = SERVICE.new()
	check(fresh.price_text(STARTER_PACK) == "" and fresh.status == "idle", "no store loaded = no price shown")
	check(not fresh.can_buy(STARTER_PACK) and not fresh.store_visible(), "no backend: cannot buy, shop hidden")
	var text: String = FileAccess.get_file_as_string("res://store/iap_catalog.gd") + FileAccess.get_file_as_string("res://ui/menus/store_menu.gd")
	var rx := RegEx.create_from_string("\\$\\s?\\d|\\d\\s?(USD|TL|EUR)|₺")
	check(rx.search(text) == null, "no price literal in the shop code")
	for x: Node in [svc, fresh]:
		x.free()
	_restore(old)


func test_purchase_success_grants_and_finishes() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	var mock: IapBackendMock = s[1]
	var results: Array[String] = []
	svc.purchase_finished.connect(func(sku: String, r: String) -> void: results.append(sku + ":" + r))
	var cash: int = GameState.get_cash()
	check(svc.buy(STARTER_PACK), "buy starts")
	check(svc.busy_sku == STARTER_PACK and not svc.buy("vip_collection"), "one purchase at a time")
	svc.pump()
	check(results == [STARTER_PACK + ":ok"], "result ok: %s" % str(results))
	check(svc.is_owned(STARTER_PACK) and not svc.busy_sku, "owned, no longer busy")
	for car: String in IapCatalog.cars_of(STARTER_PACK):
		check(GameState.has_car(car) == (CarCatalog.rep_needed(car) <= GameState.get_rep()), "%s: owned only when the rep gate is met" % car)
	check(GameState.get_cash() == cash, "cash untouched")
	check(mock.finished == [IapCatalog.product_id(STARTER_PACK)], "transaction closed after the grant")
	check(not svc.buy(STARTER_PACK), "an owned product cannot be bought again")
	svc.free()
	_restore(old)


func test_cancel_failure_change_nothing() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	var mock: IapBackendMock = s[1]
	var results: Array[String] = []
	svc.purchase_finished.connect(func(_sku: String, r: String) -> void: results.append(r))
	for outcome: String in ["cancel", "fail"]:
		mock.next = outcome
		check(svc.buy(STARTER_PACK), "buy starts (%s)" % outcome)
		svc.pump()
		check(not svc.is_owned(STARTER_PACK) and svc.busy_sku.is_empty(), "%s: nothing owned, not stuck busy" % outcome)
	check(results == ["cancelled", "error"], "results: %s" % str(results))
	check(not GameState.has_car("bosfor_kivilcim") and mock.finished.is_empty(), "no car, nothing finished")
	mock.next = "ok"
	check(svc.buy(STARTER_PACK), "can buy after a cancel")
	svc.pump()
	check(svc.is_owned(STARTER_PACK), "second try works")
	svc.free()
	_restore(old)


func test_pending_then_approved() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	var mock: IapBackendMock = s[1]
	mock.next = "pending"
	check(svc.buy(PAINT_PACK), "buy starts")
	svc.pump()
	check(svc.pending_skus == [PAINT_PACK] and not svc.is_owned(PAINT_PACK), "pending: nothing granted yet")
	check(svc.extra_paints().is_empty(), "no paints while pending")
	check(not svc.buy(PAINT_PACK), "a pending product is not bought twice")
	mock.approve(IapCatalog.product_id(PAINT_PACK))
	svc.pump()
	check(svc.is_owned(PAINT_PACK) and svc.pending_skus.is_empty(), "approval grants it")
	check(svc.extra_paints().size() == IapCatalog.paints_of(PAINT_PACK).size(), "paints available")
	svc.free()
	_restore(old)


func test_duplicate_transaction_is_idempotent() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	var mock: IapBackendMock = s[1]
	var results: Array[String] = []
	svc.purchase_finished.connect(func(_sku: String, r: String) -> void: results.append(r))
	mock.next = "dup"
	check(svc.buy(STARTER_PACK), "buy starts")
	svc.pump()
	check(results == ["ok", "duplicate"], "second event is a duplicate: %s" % str(results))
	var iap: Dictionary = GameState.profile["iap"]
	check((iap["tx"] as Array).size() == 1 and (iap["products"] as Array).size() == 1, "one transaction, one product saved")
	check(mock.finished.size() == 2, "a repeated transaction is still closed")
	var cars_before: int = (GameState.profile["owned_cars"] as Array).size()
	svc.reapply_entitlements()
	check((GameState.profile["owned_cars"] as Array).size() == cars_before, "re-applying changes nothing")
	svc.free()
	_restore(old)


func test_restore_returns_products() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	var mock: IapBackendMock = s[1]
	var got: Array = []
	svc.restore_finished.connect(func(r: String, n: int) -> void: got.append([r, n]))
	mock.restorable = [IapCatalog.product_id(VIP), IapCatalog.product_id(STARTER_PACK)]
	check(svc.restore(), "restore starts")
	check(svc.restoring and not svc.restore(), "no second restore while one runs")
	svc.pump()
	check(got == [["ok", 2]], "two products restored: %s" % str(got))
	check(svc.is_owned(VIP) and svc.has_vip() and svc.locked_cars().size() == 2, "VIP back, starter cars wait for rep")
	check(not svc.restoring, "restore finished")
	got.clear()
	svc.restore()
	svc.pump()
	check(got == [["ok", 0]], "a second restore finds nothing new: %s" % str(got))
	mock.restorable = []
	svc.restore()
	svc.pump()
	check(got[1] == ["ok", 0], "empty restore completes")
	svc.free()
	_restore(old)


func test_entitlements_persist_across_reload() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	svc.buy(VIP)
	svc.pump()
	GameState.open_profile(TEMP_SAVE)  # reads the file back
	check(svc.is_owned(VIP) and svc.has_vip(), "VIP survives a reload")
	check(svc.extra_paints().size() == IapCatalog.paints_of(VIP).size(), "paints survive")
	check(((GameState.profile["iap"] as Dictionary)["tx"] as Array).size() == 1, "transaction id survives")
	# A car wiped from the garage comes back at the next start.
	(GameState.profile["owned_cars"] as Array).erase("bosfor_kivilcim")
	svc.buy(STARTER_PACK)
	svc.pump()
	GameState.open_profile(TEMP_SAVE)
	(GameState.profile["owned_cars"] as Array).erase("bosfor_kivilcim")
	svc.reapply_entitlements()
	check(GameState.has_car("bosfor_kivilcim"), "start-up re-grants cars of owned products")
	svc.free()
	_restore(old)


func test_old_and_damaged_saves() -> void:
	var old: Dictionary = _open()
	var f: FileAccess = FileAccess.open(TEMP_SAVE, FileAccess.WRITE)
	f.store_string('{"version":7,"cash":4321,"owned_cars":["noctra_sable"],"selected_car":"noctra_sable"}')
	f.close()
	GameState.open_profile(TEMP_SAVE)
	check(GameState.get_cash() == 4321, "old save loads")
	check((GameState.profile["iap"] as Dictionary) == IapCatalog.default_save(), "no iap key = empty entitlements")
	check(not GameState.iap_owns(VIP), "nothing owned")
	var bad: Dictionary = IapCatalog.sanitize({"v": 1, "products": ["vip_collection", "nope", 5, "vip_collection"], "tx": ["a", "", 3, "a"]})
	check(bad["products"] == ["vip_collection"] and bad["tx"] == ["a"], "unknown and duplicate entries dropped: %s" % str(bad))
	check(IapCatalog.sanitize("junk") == IapCatalog.default_save(), "non-dictionary = empty")
	check(not GameState.iap_record("nope", "x"), "unknown product refused")
	_restore(old)


func test_mock_disabled_in_release() -> void:
	check(SERVICE.pick(false, false, true) == "none", "release build + flag: no mock")
	check(SERVICE.pick(false, false, false) == "none", "release build: no store without the plugin")
	check(SERVICE.pick(false, true, false) == "none", "debug without the flag: no mock (tests and captures stay unchanged)")
	check(SERVICE.pick(false, true, true) == "mock", "debug + flag: mock")
	check(SERVICE.pick(true, false, true) == "apple" and SERVICE.pick(true, true, true) == "apple", "the Apple plugin always wins")
	check(not SERVICE.mock_allowed(false) and SERVICE.mock_allowed(true), "mock_allowed follows the debug flag")
	var old: Dictionary = _open()
	var svc: Node = SERVICE.new()
	check(not svc.use_backend(IapBackendMock.new(), false) and svc.backend == null, "a mock is refused when the build is release")
	svc.free()
	_restore(old)


func test_apple_event_mapping() -> void:
	var m: Callable = IapBackendApple.map_event
	var pid: String = IapCatalog.product_id(STARTER_PACK)
	var info: Dictionary = m.call({"type": "product_info", "result": "ok", "ids": PackedStringArray([pid]),
		"localized_prices": PackedStringArray(["12,99 TL"]), "titles": PackedStringArray(["T"]), "descriptions": PackedStringArray(["D"])})
	check(info["result"] == "ok" and (info["items"] as Dictionary)[pid]["price"] == "12,99 TL", "product info keeps the store's price text")
	check(m.call({"type": "product_info", "result": "error", "error": "x"})["result"] == "error", "product error")
	check(m.call({"type": "purchase", "result": "ok", "product_id": pid, "transaction_id": "t1"})["transaction_id"] == "t1", "purchase ok")
	check(m.call({"type": "purchase", "result": "deferred", "product_id": pid})["result"] == "pending", "Ask to Buy = pending")
	check(m.call({"type": "purchase", "result": "error", "product_id": pid, "error_code": 2})["result"] == "cancelled", "SKErrorPaymentCancelled = cancelled")
	check(m.call({"type": "purchase", "result": "error", "product_id": pid, "error_code": 0, "error": "e"})["result"] == "error", "other error")
	check(m.call({"type": "purchase", "result": "progress", "product_id": pid}).is_empty(), "progress is ignored")
	check(m.call({"type": "restore", "result": "ok", "product_id": pid, "transaction_id": "r1"})["product_id"] == pid, "restore ok")
	check(m.call({"type": "restore", "result": "completed"})["result"] == "completed", "restore completed")
	check(not IapBackendApple.available(), "no StoreKit singleton on desktop")


func test_products_are_cosmetic_or_time_savers() -> void:
	check(IapCatalog.skus().size() == 5, "five products")
	var seen: Dictionary = {}
	for sku: String in IapCatalog.skus():
		check(IapCatalog.sku_of(IapCatalog.product_id(sku)) == sku, "%s id round trip" % sku)
		check(IapCatalog.product_id(sku).begins_with("com.berkdemirok.midnightsyndicate."), "%s id prefix" % sku)
		for car: Variant in IapCatalog.cars_of(sku):
			check(CarCatalog.is_available(str(car)) and CarCatalog.price(str(car)) > 0, "%s: %s is a real, buyable car" % [sku, car])
			check(not seen.has(car), "%s is in one pack only" % car)
			seen[car] = true
		for hex: Variant in IapCatalog.paints_of(sku):
			check(str(hex).is_valid_html_color(), "%s: paint %s is a colour" % [sku, hex])
		for key: String in ["title", "desc"]:
			var k: String = str((IapCatalog.PRODUCTS[sku] as Dictionary)[key])
			check(I18n.has_key(k), "%s has text key %s" % [sku, k])
	check(IapCatalog.sku_of("com.other.app.starter_pack") == "" and IapCatalog.sku_of(IapCatalog.PREFIX + "gems") == "", "foreign ids are not ours")
	check(CarCatalog.available_ids().size() == 30, "30 cars stay 30")
	# The shop code has no cash, boost or random reward path.
	var src: String = FileAccess.get_file_as_string("res://store/iap_service.gd")
	check(not src.contains("add_cash") and not src.contains("randi") and not src.contains("randf"), "no cash grant, no randomness")


func test_pack_cars_keep_the_rep_gate() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	svc.buy("legendary_collection")
	svc.pump()
	check(svc.is_owned("legendary_collection"), "pack owned")
	for car: String in IapCatalog.cars_of("legendary_collection"):
		check(not GameState.has_car(car), "%s is not in the garage at career start" % car)
	check(svc.locked_cars().size() == 3, "three supercars owned but locked")
	GameState.add_rep(1000)
	svc.reapply_entitlements()
	check(GameState.has_car("noctra_titan") and not GameState.has_car("kestrel_apex"), "opens exactly at its rep (1000), not before")
	check(svc.locked_cars().size() == 2, "two still locked")
	GameState.add_rep(700)
	svc.reapply_entitlements()
	check(svc.locked_cars().is_empty() and GameState.has_car("kestrel_apex"), "all open once rep allows")
	svc.free()
	_restore(old)


func test_mock_is_debug_only_in_files() -> void:
	var src: String = FileAccess.get_file_as_string("res://store/iap_service.gd")
	check(src.contains("mock_allowed(is_debug)") and src.contains("OS.is_debug_build()"), "mock gated by the debug flag")
	check(not FileAccess.get_file_as_string("res://export_presets.cfg").contains("iap-mock"), "no export preset passes --iap-mock")
