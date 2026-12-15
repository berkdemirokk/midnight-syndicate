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
