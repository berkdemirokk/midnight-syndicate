extends "res://devtools/capture_scenario.gd"
## The real-money shop on the debug-only mock store: loaded (prices are the mock's strings, not real ones), two products
## bought (OWNED, VIP badge, a success message), and the store-offline error state. Desktop and iPhone sizes, TR and EN.

const SCENE: String = "res://ui/menus/store_menu.tscn"
const SETTLE_FRAMES: int = 20
const DESKTOP: Vector2i = Vector2i(1920, 1080)
const PHONE: Vector2i = Vector2i(2796, 1290)


func run() -> void:
	GameState.reset_profile()
	await _states("desktop", DESKTOP)
	MSTheme.set_phone(true)
	await _states("iphone", PHONE)
	MSTheme.set_phone(false)
	GameState.reset_profile()


func _states(prefix: String, size: Vector2i) -> void:
	Settings.language = "en"
	var mock := IapBackendMock.new()
	IAPService.pending_skus.clear()
	IAPService.use_backend(mock, true)
	IAPService.pump()
	cap.set_size(size.x, size.y)
	await cap.load_scene(SCENE)
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_loaded_en" % prefix)
	Settings.language = "tr"
	Settings.changed.emit(Settings.SECTION_GENERAL)
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_loaded_tr" % prefix)
	Settings.language = "en"
	Settings.changed.emit(Settings.SECTION_GENERAL)
	for sku: String in ["starter_pack", "vip_collection"]:
		IAPService.buy(sku)
		IAPService.pump()
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_owned_en" % prefix)
	var broken := IapBackendMock.new()
	broken.products_fail = true
	IAPService.use_backend(broken, true)
	IAPService.pump()
	cap.set_size(size.x, size.y)
	await cap.load_scene(SCENE)
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_error_en" % prefix)
	GameState.reset_profile()
