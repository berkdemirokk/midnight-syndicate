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
	svc.enabled = true  # the purchase flow itself, whatever PURCHASES_ENABLED says
	var mock := IapBackendMock.new()
	svc.use_backend(mock, true)
	svc.pump()
	return [svc, mock]


func test_mock_us_preview_does_not_depend_on_product_order() -> void:
	var mock := IapBackendMock.new()
	var expected := {"legendary_collection": "9.99", "starter_pack": "1.99", "exclusive_paint_pack": "0.99", "premium_car_collection": "4.99", "vip_collection": "2.99"}
	var ids := PackedStringArray()
	for sku: String in expected:
		ids.append(IapCatalog.product_id(sku))
	mock.request_products(ids)
	var items: Dictionary = mock.events.back()["items"]
	for sku: String in expected:
		check(items[IapCatalog.product_id(sku)]["price"] == "MOCK " + expected[sku], "wrong preview price for " + sku)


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
		check(GameState.has_car(car), "%s is in the garage the moment the pack is bought" % car)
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
	check(not GameState.has_car("arden_havoc") and mock.finished.is_empty(), "no car, nothing finished")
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
	check(svc.is_owned(VIP) and svc.has_vip(), "VIP back")
	for car: String in IapCatalog.cars_of(STARTER_PACK):
		check(GameState.has_car(car), "%s is back in the garage" % car)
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


func test_restore_keeps_previous_pack_cars_and_setup() -> void:
	var old := _open()
	var pair := _service()
	var svc: Node = pair[0]
	var mock: IapBackendMock = pair[1]
	# Four former pack cars are sold again for career cash.
	var legacy := ["bosfor_vali", "arden_ramjet", "arden_bruiser", "kestrel_marten", "kestrel_gtr", "kestrel_strike", "kestrel_vanta"]
	for id: String in legacy:
		GameState.own_car(id)
	GameState.select_car("kestrel_vanta")
	GameState.set_paint("kestrel_vanta", Color("#1e5aa0"))
	GameState.open_profile(TEMP_SAVE)
	mock.restorable = [IapCatalog.product_id(STARTER_PACK), IapCatalog.product_id("premium_car_collection"), IapCatalog.product_id("legendary_collection")]
	check(svc.restore(), "start restoring the vehicle packs")
	svc.pump()
	GameState.open_profile(TEMP_SAVE)
	var garage := CarCatalog.garage_ids()
	check(garage.size() == 15, "twelve current plus three owned cars outside the shop")
	for id: String in legacy:
		check(garage.count(id) == 1 and GameState.has_car(id), "historical grant remains owned exactly once: " + id)
		check(CarCatalog.available_ids().has(id) == (id in ["kestrel_marten", "kestrel_gtr", "kestrel_vanta", "kestrel_strike"]), "restored car visibility: " + id)
	for id: String in CarCatalog.available_ids():
		check(GameState.has_car(id) == (id not in ["noctra_meridian", "bosfor_yildirim", "noctra_titan"]), "restore respects pack contents and prior ownership: " + id)
	check(CarCatalog.race_car_id() == "kestrel_vanta" and GameState.get_setup("kestrel_vanta")["paint_color"] == "1e5aa0", "restore preserves selection and paint")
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
	for paint: Color in svc.extra_paints():
		check(GameState.set_paint(CarCatalog.STARTER, paint) and GameState.get_paint_finish(CarCatalog.STARTER) == "metallic", "VIP paint defaults to metallic")
		check(GameState.set_paint_finish(CarCatalog.STARTER, "matte"), "the player can override the finish")
	GameState.open_profile(TEMP_SAVE)
	check(GameState.get_paint_finish(CarCatalog.STARTER) == "matte", "restoring VIP does not override a saved finish")
	check(((GameState.profile["iap"] as Dictionary)["tx"] as Array).size() == 1, "transaction id survives")
	# A car wiped from the garage comes back at the next start.
	(GameState.profile["owned_cars"] as Array).erase("arden_havoc")
	svc.buy(STARTER_PACK)
	svc.pump()
	GameState.open_profile(TEMP_SAVE)
	(GameState.profile["owned_cars"] as Array).erase("arden_havoc")
	svc.reapply_entitlements()
	check(GameState.has_car("arden_havoc"), "start-up re-grants cars of owned products")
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
			check(CarCatalog.available_ids().has(str(car)) and CarCatalog.price(str(car)) > 0, "%s: %s is a real, buyable car" % [sku, car])
			check(not seen.has(car), "%s is in one pack only" % car)
			seen[car] = true
		for hex: Variant in IapCatalog.paints_of(sku):
			check(str(hex).is_valid_html_color(), "%s: paint %s is a colour" % [sku, hex])
			check(not seen.has(hex) and not GarageHud.PAINTS.has(Color(str(hex))), "%s: paint %s is sold once and is not a free one" % [sku, hex])
			seen[hex] = true
		for key: String in ["title", "desc"]:
			var k: String = str((IapCatalog.PRODUCTS[sku] as Dictionary)[key])
			check(I18n.has_key(k), "%s has text key %s" % [sku, k])
	check(IapCatalog.sku_of("com.other.app.starter_pack") == "" and IapCatalog.sku_of(IapCatalog.PREFIX + "gems") == "", "foreign ids are not ours")
	check(CarCatalog.available_ids().size() == 12, "twelve active cars")
	# The shop code has no cash, boost or random reward path.
	var src: String = FileAccess.get_file_as_string("res://store/iap_service.gd")
	check(not src.contains("add_cash") and not src.contains("randi") and not src.contains("randf"), "no cash grant, no randomness")


## Somebody who paid gets the cars at once, at career start too, and never a car slower than the one they began with.
func test_pack_cars_open_at_once_and_beat_the_starter() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	check(GameState.get_rep() == 0, "a fresh career")
	var starter: CarSpec = load(CarCatalog.spec_path(CarCatalog.STARTER)) as CarSpec
	for sku: String in IapCatalog.PRODUCTS:
		svc.buy(sku)
		svc.pump()
		for car: String in IapCatalog.cars_of(sku):
			check(GameState.has_car(car), "%s: %s is in the garage at once" % [sku, car])
			var spec: CarSpec = load(CarCatalog.spec_path(car)) as CarSpec
			check(spec.top_speed_kmh > starter.top_speed_kmh, "%s: %s (%.0f km/h) is faster than the starter" % [sku, car, spec.top_speed_kmh])
	svc.free()
	_restore(old)


func test_mock_is_debug_only_in_files() -> void:
	var src: String = FileAccess.get_file_as_string("res://store/iap_service.gd")
	check(src.contains("mock_allowed(is_debug)") and src.contains("OS.is_debug_build()"), "mock gated by the debug flag")
	check(not FileAccess.get_file_as_string("res://export_presets.cfg").contains("iap-mock"), "no export preset passes --iap-mock")


func test_purchase_timeout_frees_the_shop() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	var mock: IapBackendMock = s[1]
	var results: Array[String] = []
	svc.purchase_finished.connect(func(_sku: String, r: String) -> void: results.append(r))
	mock.next = "hang"
	check(svc.buy(STARTER_PACK), "buy starts")
	svc.pump()
	check(svc.busy_sku == STARTER_PACK and results.is_empty(), "no answer yet: still busy")
	svc.busy_since_ms -= SERVICE.PURCHASE_TIMEOUT_MS + 1
	svc.pump()
	check(results == ["error"] and svc.busy_sku.is_empty() and svc.last_error == "timeout", "timeout frees the shop: %s" % str(results))
	check(not svc.is_owned(STARTER_PACK), "a timeout grants nothing")
	mock.next = "ok"
	check(svc.buy(STARTER_PACK), "can buy again after a timeout")
	svc.pump()
	check(svc.is_owned(STARTER_PACK), "second try works")
	svc.free()
	_restore(old)


## The shop card names the pack's cars; once bought it says they are in the garage, and the garage chip says OWNED.
func test_pack_cars_shown_in_store_and_garage() -> void:
	var old: Dictionary = _open()
	var lang: String = Settings.language
	Settings.language = "en"
	var menu := StoreMenu.new()
	var hud := GarageHud.new()
	var before: String = menu._contents_text("legendary_collection")
	for car: String in IapCatalog.cars_of("legendary_collection"):
		check(before.contains(menu._car_name(car)), "unowned card names %s: %s" % [car, before])
	var s: Array = _service()
	var svc: Node = s[0]
	svc.buy("legendary_collection")
	svc.pump()
	var text: String = menu._contents_text("legendary_collection")
	for car: String in IapCatalog.cars_of("legendary_collection"):
		check(text.contains(menu._car_name(car) + ": in your garage"), "owned card shows %s in the garage: %s" % [car, text])
		check(str(hud._status(car, false)[0]) == "OWNED", "garage chip of %s says OWNED" % car)
	Settings.language = "tr"
	check(menu._contents_text("legendary_collection").contains(": garajında"), "TR owned line")
	Settings.language = lang
	for x: Object in [menu, hud, svc]:
		x.free()
	_restore(old)


func test_error_screen_shows_no_prices() -> void:
	var menu := StoreMenu.new()
	menu._build()
	var c: Dictionary = menu._cards[STARTER_PACK]
	var status: String = IAPService.status
	for st: String in ["error", "unavailable"]:
		IAPService.status = st
		menu._refresh_card(STARTER_PACK)
		check(not (c["price"] as Label).visible and (c["price"] as Label).text == "" and not (c["buy"] as Button).visible,
			"%s: no price, no BUY" % st)
	IAPService.status = status
	menu.free()


func test_partial_catalog_and_earned_cars() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	var mock: IapBackendMock = s[1]
	var items: Dictionary = {IapCatalog.product_id(VIP): {"price": "12,99 TL"},
		IapCatalog.product_id(PAINT_PACK): {"price": "  "}}
	mock.events.append({"type": "products", "result": "ok", "items": items})
	svc.pump()
	check(svc.status == "ready" and svc.can_buy(VIP), "priced product remains available")
	check(not svc.can_buy(PAINT_PACK) and svc.price_text(PAINT_PACK) == "", "blank price disables purchase")
	check(not svc.can_buy(STARTER_PACK) and svc.has_missing_products(), "missing product permits retry")
	svc.refresh_products()
	svc.pump()
	var premium: String = "premium_car_collection"
	GameState.own_car("noctra_azure")
	check(svc.can_buy(premium), "one remaining car")
	GameState.own_car("kestrel_apex")
	check(not svc.can_buy(premium) and not svc.is_owned(premium), "no sale when all cars earned")
	GameState.own_car("arden_havoc")
	check(svc.can_buy(STARTER_PACK), "starter still adds paint")
	svc.free()
	_restore(old)


func test_restore_timeout_and_late_answer() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	var mock: IapBackendMock = s[1]
	var got: Array = []
	svc.restore_finished.connect(func(r: String, n: int) -> void: got.append([r, n]))
	mock.restorable = [IapCatalog.product_id(VIP)]
	svc.restore()
	var late: Array = mock.events.duplicate()
	mock.events.clear()
	svc.busy_since_ms -= SERVICE.PURCHASE_TIMEOUT_MS + 1
	svc.pump()
	check(got == [["error", 0]] and svc.can_buy(VIP), "restore timeout unlocks store")
	check(not svc.restore() and mock.events.is_empty(), "no overlapping retry without restore request ids")
	mock.events.append_array(late)
	svc.pump()
	check(svc.is_owned(VIP) and got.size() == 1, "late grant without false success notice")
	check(svc.restore(), "retry after original completion")
	svc.pump()
	check(got == [["error", 0], ["ok", 0]], "only new completion reports retry")
	svc.free()
	_restore(old)


func test_save_failure_keeps_purchase_and_restore_open() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	var mock: IapBackendMock = s[1]
	var results: Array = []
	svc.purchase_finished.connect(func(_sku: String, r: String) -> void: results.append(r))
	svc.restore_finished.connect(func(r: String, _n: int) -> void: results.append(r))
	GameState.save_path = "user://no_such_dir_iap/x.json"
	svc.buy(STARTER_PACK)
	var retry: Dictionary = mock.events[0]
	svc.pump()
	mock.restorable = [IapCatalog.product_id(VIP)]
	svc.restore()
	svc.pump()
	check(mock.finished.is_empty() and results == ["error", "error"], "unwritten transactions remain open")
	check(not svc.is_owned(STARTER_PACK) and not svc.is_owned(VIP) and not GameState.has_car("arden_havoc"), "no transient grants")
	GameState.save_path = TEMP_SAVE
	mock.events.append(retry)
	svc.pump()
	svc.restore()
	svc.pump()
	GameState.open_profile(TEMP_SAVE)
	check(svc.is_owned(STARTER_PACK) and svc.is_owned(VIP) and mock.finished.size() == 2, "redelivery persists both grants")
	GameState.save_path = "user://no_such_dir_iap/x.json"
	mock.restorable = [IapCatalog.product_id(STARTER_PACK)]
	svc.restore()
	svc.pump()
	check(results.back() == "error" and mock.finished.size() == 2, "new restore id must persist even for an owned pack")
	svc.free()
	_restore(old)


func test_product_timeout_releases_retry() -> void:
	var old: Dictionary = _open()
	var s: Array = _service()
	var svc: Node = s[0]
	var mock: IapBackendMock = s[1]
	svc.refresh_products()
	mock.events.clear()
	var states: Array = []
	svc.products_changed.connect(func() -> void: states.append(svc.status))
	svc._products_since_ms -= SERVICE.PRODUCT_TIMEOUT_MS + 1
	svc.pump()
	check(states == ["error"] and not svc.can_buy(VIP), "timed-out product query notifies retry UI")
	svc.refresh_products()
	svc.pump()
	check(svc.can_buy(VIP), "retry loads the catalog")
	svc.free()
	_restore(old)


func test_apple_rejects_invalid_prices() -> void:
	var pid: String = IapCatalog.product_id(VIP)
	for price: Variant in [null, 4.5, {}, false]:
		var event: Dictionary = IapBackendApple.map_event({"type": "product_info", "result": "ok",
			"ids": [pid], "localized_prices": [price]})
		check(event["items"][pid]["price"] == "", "invalid Apple price must not be converted to display text")
