class_name StoreMenu
extends Control
## The real-money shop: five cosmetic / time-saver products, restore, terms and privacy links. Prices are the strings
## StoreKit returns (IAPService.price_text), shown only once loaded. Every button is MSTheme.button_h() tall.
## overlay = false: the header BACK goes to the main menu. overlay = true: it emits closed and frees itself.

signal closed

const MAIN_MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const PREVIEW = preload("res://ui/menus/store_preview.gd")
const BUY_W: float = 240.0
const STAGGER_MAX: int = 9
## Apple's standard licensed-application EULA: the terms link App Review expects when the app has no custom EULA.
const TERMS_URL: String = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"

@export var overlay: bool = false

var _preview: Control
var _inspect: Button
var _shop_controls: Array[Control]
var _inspecting := false
var _model: Label
var _next: Button
var _swatches: HBoxContainer
var _drive: Button
var _details: VBoxContainer
var _selected: String = "starter_pack"
static var _last_drive: Dictionary = {}  ## Return to the same offer after a test lap, once per session visit.
var _car_id: String
var _paint: Color
var _title: Label
var _vip: Label
var _back_btn: Button
var _banner: PanelContainer
var _status: Label
var _retry_btn: Button
var _restore_btn: Button
var _terms_btn: Button
var _privacy_btn: Button
var _footer: Label
var _cards: Dictionary = {}  ## sku -> {name, desc, extra, price, buy, owned}
var _message_key: String = ""  ## last purchase / restore outcome, shown in the status line
var _message_arg: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if overlay:
		var bg := ColorRect.new()
		bg.color = Color(MSTheme.BG.r, MSTheme.BG.g, MSTheme.BG.b, 0.97)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(bg)
	else:
		add_child(MenuBackdrop.new(0.0, 0.5))
		var dim := ColorRect.new()
		dim.color = Color(MSTheme.BG.r, MSTheme.BG.g, MSTheme.BG.b, 0.78)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dim)
	_build()
	IAPService.products_changed.connect(_refresh)
	IAPService.entitlements_changed.connect(_refresh)
	IAPService.purchase_finished.connect(_on_purchase_finished)
	IAPService.restore_finished.connect(_on_restore_finished)
	Settings.changed.connect(_on_settings_changed)
	if IAPService.status == "idle" or IAPService.status == "error":
		IAPService.refresh_products()
	_refresh()


func _build() -> void:
	var ins: Vector4 = MSTheme.safe_insets()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", int(ins.x + MSTheme.px(MSTheme.SP_XL)))
	margin.add_theme_constant_override("margin_top", int(MSTheme.header_bottom()))
	margin.add_theme_constant_override("margin_right", int(ins.z + MSTheme.px(MSTheme.SP_2XL)))
	margin.add_theme_constant_override("margin_bottom", int(ins.w + MSTheme.px(MSTheme.SP_M)))
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S if MSTheme.phone else MSTheme.SP_M))
	margin.add_child(col)

	# quiet status banner: loading, offline or the last purchase outcome, with RETRY beside it when offline
	_banner = PanelContainer.new()
	_banner.add_theme_stylebox_override("panel", MSTheme.card(MSTheme.tint(MSTheme.GRAPHITE_2, 0.7), MSTheme.BORDER))
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_L))
	_banner.add_child(status_row)
	_status = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.TITANIUM)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_row.add_child(_status)
	_retry_btn = _button(BUY_W)
	_retry_btn.pressed.connect(func() -> void: UiSounds.click())
	_retry_btn.pressed.connect(IAPService.refresh_products)
	status_row.add_child(_retry_btn)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_L))
	col.add_child(body)
	var sidebar := VBoxContainer.new()
	sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar.size_flags_stretch_ratio = 0.39
	body.add_child(sidebar)
	sidebar.add_child(_banner)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	sidebar.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	scroll.add_child(list)
	_details = VBoxContainer.new()
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details.size_flags_stretch_ratio = 0.61
	_details.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S))
	body.add_child(_details)
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details.add_child(stage)
	_preview = PREVIEW.new()
	stage.add_child(_preview)
	_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_model = MSTheme.make_label("", "display", MSTheme.px(MSTheme.TYPE_HEADING), MSTheme.TEXT)
	_model.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_model.position = Vector2(18, 6)
	stage.add_child(_model)
	_next = _link(_next_car)
	_next.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_next.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stage.add_child(_next)
	_swatches = HBoxContainer.new()
	_swatches.alignment = BoxContainer.ALIGNMENT_CENTER
	_swatches.add_theme_constant_override("separation", 4)
	_details.add_child(_swatches)
	var cards: Array = []
	for sku: String in IapCatalog.skus():
		var card: Control = _build_card(sku)
		list.add_child(card)
		cards.append(card)
	_drive = _button(0)
	_drive.pressed.connect(_start_drive)
	var loan_sku: String = _last_drive.get("sku", "")
	if _cards.has(loan_sku):
		_select(loan_sku, _last_drive)
	else:
		for sku: String in _cards:
			if not IAPService.has_all_contents(sku) and (IAPService.status != "ready" or IAPService.can_buy(sku)):
				_selected = sku
				break
		_select(_selected)
	_last_drive = {}

	# footer: the legal note, then restore / terms / privacy as ghost text buttons
	_footer = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
	_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_footer)
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_L))
	col.add_child(links)
	_restore_btn = _link(_on_restore)
	links.add_child(_restore_btn)
	_terms_btn = _link(OS.shell_open.bind(TERMS_URL))
	links.add_child(_terms_btn)
	_privacy_btn = _link(OS.shell_open.bind(SettingsMenu.PRIVACY_URL))
	links.add_child(_privacy_btn)

	var head: Dictionary = MSTheme.screen_header(self, "", _on_back)
	_back_btn = head["back"]
	_title = head["title"]
	_vip = MSTheme.make_label("", "tracked", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.GOLD)
	_vip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(head["right"] as Control).add_child(_vip)
	_inspect = _link(_set_inspecting.bind(true))
	(head["right"] as Control).add_child(_inspect)
	_shop_controls = [sidebar, _footer, links]
	MSTheme.stagger(cards.slice(0, STAGGER_MAX))


func _button(w: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(MSTheme.px(w), MSTheme.button_h())
	MSTheme.press_feedback(b)
	return b


## Ghost text button for the footer links: readable, no plate, not mistaken for a disabled control.
func _link(handler: Callable) -> Button:
	var b := _button(0.0)
	b.theme_type_variation = &"GhostButton"
	b.add_theme_font_override("font", MSTheme.font("bold"))
	b.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_LABEL + 2)))
	b.add_theme_color_override("font_color", MSTheme.TITANIUM)
	b.pressed.connect(func() -> void: UiSounds.click())
	b.pressed.connect(handler)
	return b


func _build_card(sku: String) -> Control:
	var tab := _button(0)
	tab.custom_minimum_size.y = MSTheme.button_h() if MSTheme.phone else MSTheme.px(104)
	tab.pressed.connect(_select.bind(sku))
	var labels := VBoxContainer.new()
	tab.add_child(labels)
	labels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	labels.offset_left = MSTheme.px(20)
	labels.offset_right = -MSTheme.px(10)
	labels.add_theme_constant_override("separation", 1)
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l := MSTheme.make_label("", "display", MSTheme.px(24), MSTheme.TEXT)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var price_l := MSTheme.make_label("", "digits", MSTheme.px(22), MSTheme.GOLD)
	var owned_l := MSTheme.make_label("", "bold", MSTheme.px(20), MSTheme.GO)
	for label: Label in [name_l, price_l, owned_l]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		labels.add_child(label)
	var detail := VBoxContainer.new()
	_details.add_child(detail)
	var desc_l := MSTheme.make_label("", "body", MSTheme.px(23), MSTheme.TEXT)
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(desc_l)
	var extra_l := MSTheme.make_label("", "body", MSTheme.px(20), MSTheme.TITANIUM)
	extra_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(extra_l)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", MSTheme.px(12))
	detail.add_child(actions)
	var buy := _button(BUY_W)
	buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy.theme_type_variation = &"PrimaryButton"
	buy.pressed.connect(_on_buy.bind(sku))
	actions.add_child(buy)
	_cards[sku] = {"tab": tab, "detail": detail, "actions": actions, "name": name_l, "desc": desc_l, "extra": extra_l, "price": price_l, "buy": buy, "owned": owned_l}
	return tab


func _select(sku: String, loan: Dictionary = {}) -> void:
	if _inspecting:
		return
	_selected = sku
	for key: String in _cards:
		var c: Dictionary = _cards[key]
		c.detail.visible = key == sku
		var style := MSTheme.edged(MSTheme.GRAPHITE_3, MSTheme.ACCENT, 7) if key == sku else MSTheme.card(MSTheme.GRAPHITE_2, MSTheme.BORDER)
		for state: String in ["normal", "hover", "pressed"]:
			c.tab.add_theme_stylebox_override(state, style)
	var actions: HBoxContainer = _cards[sku].actions
	if _drive.get_parent() != null:
		_drive.get_parent().remove_child(_drive)
	actions.add_child(_drive)
	actions.move_child(_drive, 0)
	var cars := IapCatalog.cars_of(sku)
	_car_id = GameState.get_selected_car() if cars.is_empty() else str(cars[0])
	# When one car was earned on track, preview the car the pack still unlocks.
	for id: String in cars:
		if not GameState.has_car(id):
			_car_id = id
			break
	if cars.has(loan.get("car", "")):
		_car_id = loan["car"]
	_next.visible = cars.size() > 1
	_drive.visible = not IapCatalog.is_city_pack(sku)
	_preview.visible = _drive.visible
	_model.visible = _drive.visible
	for child: Node in _swatches.get_children():
		_swatches.remove_child(child)
		child.queue_free()
	var paints := IapCatalog.paints_of(sku)
	_swatches.visible = not paints.is_empty()
	for hex: String in paints:
		var chip := _button(0)
		chip.custom_minimum_size = Vector2.ONE * MSTheme.button_h()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.pressed.connect(_paint_car.bind(Color(hex)))
		_swatches.add_child(chip)
	var initial := Color(paints[0]) if not paints.is_empty() else Color("E8ECF1")
	_paint_car(loan.get("paint", initial))
	if _inspect != null:
		_inspect.visible = _preview.visible


func _set_inspecting(active: bool) -> void:
	_inspecting = active
	for control: Control in _shop_controls:
		control.visible = not active
	_cards[_selected].actions.visible = not active
	_refresh()
	(_back_btn if active else _inspect).grab_focus()


func _next_car() -> void:
	var cars := IapCatalog.cars_of(_selected)
	_car_id = str(cars[(cars.find(_car_id) + 1) % cars.size()])
	_paint_car(_paint)


func _paint_car(paint: Color) -> void:
	_paint = paint
	var paints := IapCatalog.paints_of(_selected)
	for i: int in paints.size():
		var chip := _swatches.get_child(i) as Button
		var color := Color(paints[i])
		var style := MSTheme.card(color, MSTheme.TEXT, 5 if color == paint else 0)
		style.set_content_margin_all(0)
		style.set_expand_margin_all(-MSTheme.button_h() * 0.17)
		for state: String in ["normal", "hover", "pressed"]:
			chip.add_theme_stylebox_override(state, style)
		chip.tooltip_text = I18n.t("store.paint_pick") % (i + 1)
	_model.text = _car_name(_car_id)
	if _preview.visible:
		_preview.set_car(_car_id, paint)


func _start_drive() -> void:
	if IAPService.restoring or not IAPService.busy_sku.is_empty():
		return
	var cfg := RaceConfig.store_drive(_car_id, _paint)
	if cfg != null:
		_last_drive = {"sku": _selected, "car": _car_id, "paint": _paint}
		Router.goto(LoadingScreen.SCENE, LoadingScreen.params_for("res://race/race_scene.tscn", {RaceScene.CONFIG_PARAM: cfg}))


## Repaints every state-dependent text and button from IAPService. Called on every store signal and language change.
func _refresh() -> void:
	_back_btn.text = I18n.t("common.back")
	_title.text = I18n.t(IapCatalog.def_of(_selected).title) if _inspecting else I18n.t("store.title")
	_inspect.text = I18n.t("store.inspect")
	_inspect.visible = _preview.visible and not _inspecting
	_inspect.disabled = IAPService.restoring or not IAPService.busy_sku.is_empty()
	_drive.text = I18n.t("store.drive")
	_drive.disabled = IAPService.restoring or not IAPService.busy_sku.is_empty()
	_next.text = I18n.t("store.next_car") + "  ›"
	_vip.text = ("★ " + I18n.t("store.vip_badge")) if IAPService.has_vip() else ""
	_footer.text = I18n.t("store.footer")
	_restore_btn.text = I18n.t("store.restore")
	_restore_btn.disabled = not IAPService.can_restore()
	_terms_btn.text = I18n.t("store.terms")
	_privacy_btn.text = I18n.t("settings.privacy")
	_retry_btn.text = I18n.t("store.retry")
	_retry_btn.visible = IAPService.status == "error" or IAPService.status == "unavailable" \
			or (IAPService.status == "ready" and IAPService.has_missing_products())
	_retry_btn.disabled = IAPService.restoring or not IAPService.busy_sku.is_empty()
	for sku: String in _cards:
		_refresh_card(sku)
	_status.text = _status_text()
	_banner.visible = not _status.text.is_empty()


func _refresh_card(sku: String) -> void:
	var c: Dictionary = _cards[sku]
	var def: Dictionary = IapCatalog.def_of(sku)
	(c["name"] as Label).text = I18n.t(str(def["title"]))
	(c["extra"] as Label).text = _contents_text(sku)
	var owned: bool = IAPService.has_all_contents(sku)
	var description: String = I18n.t(str(def["desc"]))
	var cars: Array = IapCatalog.cars_of(sku)
	if not owned:
		var remaining: Array = cars.filter(func(id: String) -> bool: return not GameState.has_car(id))
		if remaining.size() < cars.size():
			var paints: int = IapCatalog.paints_of(sku).size()
			if remaining.is_empty() and paints > 0:
				description = I18n.t("store.only_paints") % paints
			elif remaining.size() == 1 and paints == 0:
				description = I18n.t("store.only_car") % _car_name(str(remaining[0]))
	(c["desc"] as Label).text = description
	c.extra.visible = cars.size() > 1 or (cars.size() == 1 and GameState.has_car(str(cars[0])))
	var pending: bool = IAPService.pending_skus.has(sku)
	var price: String = IAPService.price_text(sku)
	var price_l: Label = c["price"]
	var priced: bool = not owned and IAPService.status == "ready" and not price.strip_edges().is_empty()
	price_l.text = price if priced else ""
	price_l.visible = priced
	var buy: Button = c["buy"]
	buy.visible = priced
	if pending:
		buy.text = I18n.t("store.pending")
	elif IAPService.busy_sku == sku:
		buy.text = I18n.t("store.working")
	else:
		buy.text = I18n.t("store.buy") + "   " + price
	buy.disabled = not IAPService.can_buy(sku)
	var owned_l: Label = c["owned"]
	owned_l.visible = owned or (not priced and IAPService.status == "ready")
	owned_l.add_theme_color_override("font_color", MSTheme.GO if owned else MSTheme.TITANIUM)
	owned_l.text = "✓ " + I18n.t("store.owned") if owned else I18n.t("store.unavailable")


func _contents_text(sku: String) -> String:
	var parts: PackedStringArray = []
	var cars: Array = IapCatalog.cars_of(sku)
	for id: Variant in cars:
		parts.append(I18n.t("store.car_open") % _car_name(str(id)) if GameState.has_car(str(id)) else _car_name(str(id)))
	return "   ·   ".join(parts)


## One name for a car in every screen: the maker's brand and model ("Ardore Vampa"), else the spec's own
## display name, else the id. Same rule as RecordsScreen.car_name.
func _car_name(id: String) -> String:
	if CarBrands.brand_id(id) != "":
		return CarBrands.display_name(id)
	var path: String = CarCatalog.spec_path(id)
	if ResourceLoader.exists(path):
		var spec: Resource = load(path)
		if spec != null and spec.get("display_name") != null:
			return str(spec.get("display_name"))
	return id


func _status_text() -> String:
	if IAPService.restoring:
		return I18n.t("store.working")
	match IAPService.status:
		"loading", "idle":
			return I18n.t("store.loading")
		"error", "unavailable":
			return I18n.t("store.error")
	var partial: String = I18n.t("store.partial") if IAPService.has_missing_products() else ""
	if _message_key.is_empty():
		return partial
	var t: String = I18n.t(_message_key)
	var outcome: String = t % _message_arg if _message_arg >= 0 else t
	return outcome if partial.is_empty() else outcome + " " + partial


func _on_buy(sku: String) -> void:
	if _inspecting or sku != _selected:
		return
	UiSounds.click()
	_message_key = ""
	if IAPService.buy(sku):
		_refresh()


func _on_purchase_finished(_sku: String, result: String) -> void:
	_message_key = "store.purchase_" + result
	_message_arg = -1
	_refresh()


func _on_restore() -> void:
	if IAPService.restore():
		_refresh()


func _on_restore_finished(result: String, count: int) -> void:
	if result != "ok":
		_message_key = "store.restore_error" if IAPService.can_restore() else "store.restore_timeout"
		_message_arg = -1
	elif count > 0:
		_message_key = "store.restore_done"
		_message_arg = count
	else:
		_message_key = "store.restore_none"
		_message_arg = -1
	_refresh()


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GENERAL:
		_refresh()


func _on_back() -> void:
	if _inspecting:
		_set_inspecting(false)
		return
	if overlay:
		closed.emit()
		queue_free()
	else:
		Router.goto(MAIN_MENU_SCENE)
