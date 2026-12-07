extends "res://tests/test_case.gd"
## Owner decision 2026-12-07: 1.0 ships free, no in-app purchase, on every build. Even when a StoreKit backend exists
## (simulated here with the mock, standing in for the iOS plugin) the main menu has no shop button, no purchase can
## start, a city for sale shows no buy button, and nothing outside the main menu opens the store screen.

const PROFILE: String = "user://test_free_build.json"


func test_no_store_entry_even_with_a_store_backend() -> void:
	check(not IAPService.PURCHASES_ENABLED and not IAPService.enabled, "1.0 ships with purchases disabled")
	var saved_path: String = GameState.save_path
	var saved_backend: IapBackend = IAPService.backend
	var saved_status: String = IAPService.status
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	IAPService.use_backend(IapBackendMock.new(), true)  # what a device build with the StoreKit plugin would install
	IAPService.pump()
	check(not IAPService.store_visible(), "the shop is hidden with a store backend present")
	for sku: String in IapCatalog.skus():
		check(not IAPService.can_buy(sku) and not IAPService.buy(sku), "%s cannot be bought" % sku)
	for phone: bool in [true, false]:  # phone = the iOS layout
		MSTheme.set_phone(phone)
		var menu: Control = add((load("res://ui/menus/main_menu.tscn") as PackedScene).instantiate()) as Control
		menu.set("nav", func(_p: String, _q: Dictionary = {}) -> void: pass)
		await frames(3)
		for b: Node in menu.find_children("*", "Button", true, false):
			check((b as Button).text != I18n.t("menu.store"), "main menu (%s) shows a shop button" % ("phone" if phone else "desktop"))
		await cleanup([menu])
	MSTheme.set_phone(false)
	# A city for sale (Barcelona flipped to available in memory only) shows no buy button and pressing does nothing.
	CityCatalog.reload()
	(CityCatalog.manifest("barcelona") as Dictionary)["availability"] = CityCatalog.AVAILABLE
	if CityCatalog.is_purchasable("barcelona"):
		var s: CitySelect = add((load(CitySelect.SCENE) as PackedScene).instantiate()) as CitySelect
		s.nav = func(_p: String, _q: Dictionary = {}) -> void: pass
		await frames(2)
		s.select("barcelona")
		var action: Button = s.find_child("Action", true, false) as Button
		check(action != null and not action.visible, "a city for sale has no buy button")
		await cleanup([s])
	CityCatalog.reload()
	# Only the main menu references the store screen, and only behind store_visible().
	for path: String in ["res://ui/garage/garage_hud.gd", "res://ui/garage/garage.gd", "res://ui/menus/results_screen.gd", "res://ui/menus/pause_menu.gd", "res://ui/menus/event_select.gd", "res://ui/menus/settings_menu.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		check(not src.contains("store_menu") and not src.contains("IAPService.buy"), "%s can open a purchase" % path)
	IAPService.backend = saved_backend
	IAPService.status = saved_status
	IAPService.set_process(saved_backend != null)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(saved_path)
