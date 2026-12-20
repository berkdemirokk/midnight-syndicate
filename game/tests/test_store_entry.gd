extends "res://tests/test_case.gd"
## Owner decision 2026-12-15: the game sells one-time purchases. The shop is reached from the main menu only, with one
## STORE button on the phone and on the desktop layout, and only where a store exists: a build without the StoreKit plugin
## (every desktop build) shows no shop button and cannot start a purchase.

const PROFILE: String = "user://test_store_entry.json"


func test_one_store_button_only_with_a_store() -> void:
	check(IAPService.PURCHASES_ENABLED, "purchases are switched on")
	var saved: Dictionary = {"path": GameState.save_path, "backend": IAPService.backend, "status": IAPService.status, "enabled": IAPService.enabled}
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	IAPService.enabled = true
	for with_store: bool in [false, true]:
		IAPService.backend = null
		IAPService.status = "unavailable"
		if with_store:
			IAPService.use_backend(IapBackendMock.new(), true)  # what a device build with the StoreKit plugin installs
			IAPService.pump()
		for sku: String in IapCatalog.skus():
			check(IAPService.can_buy(sku) == with_store, "%s can be bought: %s" % [sku, with_store])
		for phone: bool in [true, false]:  # phone = the iOS layout
			MSTheme.set_phone(phone)
			var menu: Control = add((load("res://ui/menus/main_menu.tscn") as PackedScene).instantiate()) as Control
			menu.set("nav", func(_p: String, _q: Dictionary = {}) -> void: pass)
			await frames(3)
			var shops: int = 0
			for b: Node in menu.find_children("*", "Button", true, false):
				if (b as Button).text == I18n.t("menu.store") and (b as Button).visible:
					shops += 1
			check(shops == (1 if with_store else 0), "main menu (%s, store %s): %d shop buttons" % ["phone" if phone else "desktop", with_store, shops])
			await cleanup([menu])
		MSTheme.set_phone(false)
	await _check_store_cards()
	# No other screen can start a purchase.
	for path: String in ["res://ui/garage/garage_hud.gd", "res://ui/garage/garage.gd", "res://ui/menus/results_screen.gd", "res://ui/menus/pause_menu.gd", "res://ui/menus/event_select.gd", "res://ui/menus/settings_menu.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		check(not src.contains("store_menu") and not src.contains("IAPService.buy"), "%s can open a purchase" % path)
	IAPService.backend = saved["backend"]
	IAPService.status = saved["status"]
	IAPService.enabled = saved["enabled"]
	IAPService.set_process(IAPService.backend != null)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(str(saved["path"]))


func _check_store_cards() -> void:
	var mock := IapBackendMock.new()
	IAPService.use_backend(mock, true)
	var items: Dictionary = mock.events[0]["items"]
	items.erase(IapCatalog.product_id("starter_pack"))
	items[IapCatalog.product_id("premium_car_collection")]["price"] = "₺129,99"
	IAPService.pump()
	GameState.own_car("noctra_azure")
	var menu := add(StoreMenu.new()) as StoreMenu
	await frames(3)
	var starter: Dictionary = menu._cards["starter_pack"]
	var premium: Dictionary = menu._cards["premium_car_collection"]
	check(menu._selected == "premium_car_collection", "first available pack is selected when Starter has no price")
	var before := GameState.profile.duplicate(true)
	premium.tab.pressed.emit()
	check(menu._next.visible and menu._car_id == "kestrel_apex", "preview opens the remaining Premium car")
	menu._inspect.pressed.emit()
	menu._refresh()
	check(menu._title.text == premium.name.text and not premium.buy.is_visible_in_tree(), "expanded showroom shows pack without checkout")
	premium.buy.pressed.emit()
	check(IAPService.busy_sku.is_empty() and mock.events.is_empty(), "expanded preview cannot purchase")
	menu._next.pressed.emit()
	check(menu._car_id == "noctra_azure", "the individually earned car is still available to preview")
	menu._on_back()
	check(premium.buy.is_visible_in_tree() and menu._car_id == "noctra_azure", "back returns to the same selection")
	menu._next.pressed.emit()
	check(menu._car_id == "kestrel_apex", "preview cycles to locked car")
	menu._cards["exclusive_paint_pack"].tab.pressed.emit()
	(menu._swatches.get_child(2) as Button).pressed.emit()
	check(menu._paint == Color("D6336C") and menu._car_id == GameState.get_selected_car(), "preview paint on selected car")
	premium.buy.pressed.emit()
	check(GameState.profile == before and mock.events.is_empty() and IAPService.busy_sku.is_empty(), "preview cannot buy or change garage")
	starter.tab.pressed.emit()
	check(menu._retry_btn.is_visible_in_tree(), "partial catalog offers retry")
	check(not starter.buy.visible and not starter.price.visible, "missing SKU has no price or purchase action")
	check(starter.owned.visible and starter.owned.text == I18n.t("store.unavailable"), "missing price is explained on the card")
	check(premium.price.text == "₺129,99" and not premium.buy.disabled, "localized price remains available")
	var earned: String = I18n.t("store.car_open") % menu._car_name("noctra_azure")
	check(premium.extra.text.contains(earned), "individually earned car marked before purchase")
	check(premium.desc.text == I18n.t("store.only_car") % menu._car_name("kestrel_apex"), "only the missing Premium car unlocks")
	check(starter.desc.text == I18n.t("store.starter.desc"), "unearned Starter shows the complete offer")
	GameState.own_car("arden_havoc")
	GameState.own_car("kestrel_revenant")
	GameState.own_car("kestrel_apex")
	menu._retry_btn.pressed.emit()
	check(not premium.price.visible, "refresh hides stale prices")
	IAPService.pump()
	check(not menu._banner.visible and starter.buy.visible and not starter.buy.disabled, "retry restores missing product")
	check(premium.owned.visible and not premium.buy.visible and not premium.price.visible, "all cars earned hides purchase")
	premium.tab.pressed.emit()
	check(menu._car_id == "noctra_azure", "complete pack opens the first car in catalog order")
	starter.tab.pressed.emit()
	check(premium.desc.text == I18n.t("store.premium.desc"), "completed Premium no longer offers the missing car")
	check(starter.desc.text == I18n.t("store.only_paints") % 2, "earned Wildfire leaves only two paints")
	var legendary: Dictionary = menu._cards["legendary_collection"]
	check(legendary.buy.visible and legendary.desc.text == I18n.t("store.only_paints") % 3, "earned Vantaro leaves only three paints")
	menu._restore_btn.pressed.emit()
	check(menu._restore_btn.disabled and starter.buy.disabled, "restore locks actions immediately")
	var completion: Dictionary = mock.events.pop_back()
	IAPService.busy_since_ms -= IAPService.PURCHASE_TIMEOUT_MS + 1
	IAPService.pump()
	check(menu._restore_btn.disabled and not starter.buy.disabled, "timeout unlocks only purchases until restore ends")
	check(menu._message_key == "store.restore_timeout", "explain how to recover when restore is locked")
	mock.events.append(completion)
	IAPService.pump()
	check(not menu._restore_btn.disabled, "late completion unlocks restore")
	await cleanup([menu])
	StoreMenu._last_drive = {"sku": "vip_collection", "car": CarCatalog.STARTER, "paint": Color("7A0019")}
	var after_drive := add(StoreMenu.new()) as StoreMenu
	await frames(2)
	check(after_drive._selected == "vip_collection" and after_drive._paint == Color("7A0019"), "return to the tested colour and pack")
	check(StoreMenu._last_drive.is_empty() and mock.events.is_empty() and IAPService.busy_sku.is_empty(), "reopen once, never start a purchase")
	await cleanup([after_drive])
