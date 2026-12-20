extends "res://devtools/capture_scenario.gd"
## The real-money shop on the debug-only mock store: loaded (prices are the mock's strings, not real ones), three products
## bought at career start (OWNED, VIP badge, a success message, the legendary cars in the garage at once), and the
## store-offline error state. Desktop and iPhone sizes, TR and EN. Then the garage on the phone with a pack car
## (OWNED, no cash price). Runs on a temporary save.

const SCENE: String = "res://ui/menus/store_menu.tscn"
const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_ui_store_save.json"
const SETTLE_FRAMES: int = 20
const DESKTOP: Vector2i = Vector2i(1920, 1080)
const PHONE: Vector2i = Vector2i(2556, 1179)
const PACK_CAR: String = "kestrel_revenant"


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	IAPService.enabled = true
	# --store-layout captures only the matching render profile, without the garage.
	var focused: bool = OS.get_cmdline_user_args().has("--store-layout")
	var inspect: bool = OS.get_cmdline_user_args().has("--store-inspect")
	if inspect:
		await _inspect_packs()
	elif not focused or not GraphicsPreset.is_phone_profile():
		await _states("desktop", DESKTOP)
	if not inspect and (not focused or GraphicsPreset.is_phone_profile()):
		MSTheme.set_phone(true)
		await _states("iphone", PHONE)
	if not inspect and not focused:
		await _garage()
	MSTheme.set_phone(false)
	IAPService.enabled = IAPService.PURCHASES_ENABLED
	_set_lang("en")
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))


## Capture the in-game pack contents without connecting a price or purchase backend.
func _inspect_packs() -> void:
	var phone := GraphicsPreset.is_phone_profile()
	MSTheme.set_phone(phone)
	var size := PHONE if phone else DESKTOP
	cap.set_size(size.x, size.y)
	_set_lang("en" if phone else "tr")
	var shop := await cap.load_scene(SCENE) as StoreMenu
	await cap.wait_frames(SETTLE_FRAMES)
	for sku: String in IapCatalog.PRODUCTS:
		shop._cards[sku].tab.pressed.emit()
		shop._inspect.pressed.emit()
		await cap.wait_frames(SETTLE_FRAMES)
		await cap.shot(("iphone_" if phone else "desktop_") + sku)
		shop._on_back()


func _set_lang(lang: String) -> void:
	Settings.language = lang
	Settings.changed.emit(Settings.SECTION_GENERAL)


func _states(prefix: String, size: Vector2i) -> void:
	GameState.reset_profile()
	Settings.language = "en"
	var mock := IapBackendMock.new()
	IAPService.pending_skus.clear()
	IAPService.use_backend(mock, true)
	IAPService.pump()
	cap.set_size(size.x, size.y)
	var menu: Node = await cap.load_scene(SCENE)
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_loaded_en" % prefix)
	_set_lang("tr")
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_loaded_tr" % prefix)
	var shop := menu as StoreMenu
	shop._cards["premium_car_collection"].tab.pressed.emit()
	shop._next.pressed.emit()
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_premium_tr" % prefix)
	# Check both axles from the other side, after the preview's initial single-frame redraw.
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative.x = shop._preview.size.x * 0.375
	shop._preview._gui_input(drag)
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_premium_side_tr" % prefix)
	drag.relative.x *= -1
	shop._preview._gui_input(drag)
	shop._cards["exclusive_paint_pack"].tab.pressed.emit()
	(shop._swatches.get_child(2) as Button).pressed.emit()
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_paint_tr" % prefix)
	shop._cards["starter_pack"].tab.pressed.emit()
	GameState.own_car("noctra_azure")
	IAPService.refresh_products()
	var items: Dictionary = mock.events[0]["items"]
	items.erase(IapCatalog.product_id("starter_pack"))
	items[IapCatalog.product_id("premium_car_collection")]["price"] = "₺129,99"
	IAPService.pump()
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_partial_tr" % prefix)
	GameState.own_car("arden_havoc")
	GameState.own_car(PACK_CAR)
	GameState.own_car("kestrel_apex")
	(menu as StoreMenu)._retry_btn.pressed.emit()
	IAPService.pump()
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_remaining_tr" % prefix)
	_set_lang("en")
	for sku: String in ["starter_pack", "legendary_collection", "vip_collection"]:
		IAPService.buy(sku)
		IAPService.pump()
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_owned_en" % prefix)
	# scroll to the legendary card: its car is in the garage
	var scroll: ScrollContainer = menu.find_children("*", "ScrollContainer", true, false)[0]
	var card: Control = scroll.get_child(0).get_child(IapCatalog.skus().find("legendary_collection")) as Control
	shop._cards["legendary_collection"].tab.pressed.emit()
	scroll.ensure_control_visible(card)
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_legendary_en" % prefix)
	_set_lang("tr")
	await cap.wait_frames(SETTLE_FRAMES)
	scroll.ensure_control_visible(card)  # the longer TR footer shrinks the list: scroll again
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_legendary_tr" % prefix)
	_set_lang("en")
	var broken := IapBackendMock.new()
	broken.products_fail = true
	IAPService.use_backend(broken, true)
	IAPService.pump()
	cap.set_size(size.x, size.y)
	await cap.load_scene(SCENE)
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("%s_error_en" % prefix)


## Phone garage on a legendary pack car, EN and TR. The pack is bought on a fresh profile (rep 0).
func _garage() -> void:
	GameState.reset_profile()
	IAPService.use_backend(IapBackendMock.new(), true)
	IAPService.pump()
	IAPService.buy("legendary_collection")
	IAPService.pump()
	for lang: String in ["en", "tr"]:
		Settings.language = lang
		cap.set_size(PHONE.x, PHONE.y)
		var g: Variant = await cap.load_scene(GARAGE)
		await cap.wait_frames(40)
		for i: int in CarCatalog.available_ids().size():
			if g.car_id == PACK_CAR:
				break
			g.step_car(1)
		await cap.wait_frames(40)
		g.orbit.touch()
		await cap.shot("iphone_garage_pack_car_%s" % lang)
