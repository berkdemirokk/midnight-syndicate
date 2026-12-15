class_name StoreMenu
extends Control
## The real-money shop: five cosmetic / time-saver products, restore, terms and privacy links. Prices are the strings
## StoreKit returns (IAPService.price_text), shown only once loaded. Every button is MSTheme.button_h() tall.
## overlay = false: the header BACK goes to the main menu. overlay = true: it emits closed and frees itself.

signal closed

const MAIN_MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const COLUMNS: int = 3
const BUY_W: float = 240.0
const STAGGER_MAX: int = 9
## Apple's standard licensed-application EULA: the terms link App Review expects when the app has no custom EULA.
const TERMS_URL: String = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"

@export var overlay: bool = false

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
	col.add_child(_banner)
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

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", MSTheme.px(MSTheme.SP_M))
	grid.add_theme_constant_override("v_separation", MSTheme.px(MSTheme.SP_M))
	scroll.add_child(grid)
	var cards: Array = []
	for sku: String in IapCatalog.skus():
		var card: Control = _build_card(sku)
		grid.add_child(card)
		cards.append(card)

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
	var card := PanelContainer.new()
	var sb: StyleBoxFlat = MSTheme.card(MSTheme.PANEL_BG, MSTheme.BORDER)
	sb.content_margin_left = MSTheme.px(MSTheme.SP_L)
	sb.content_margin_right = MSTheme.px(MSTheme.SP_L)
	sb.content_margin_top = MSTheme.px(MSTheme.SP_M)
	sb.content_margin_bottom = MSTheme.px(MSTheme.SP_M)
	card.add_theme_stylebox_override("panel", sb)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_FILL
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S))
	card.add_child(left)
	var name_l: Label = MSTheme.make_label("", "display", MSTheme.px(MSTheme.TYPE_HEADING if MSTheme.phone else MSTheme.TYPE_TITLE), MSTheme.TEXT)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_l.custom_minimum_size.x = MSTheme.px(240.0)
	left.add_child(name_l)
	var desc_l: Label = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.TITANIUM)
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_l.custom_minimum_size.x = MSTheme.px(240.0)
	left.add_child(desc_l)
	var extra_l: Label = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
	extra_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	extra_l.custom_minimum_size.x = MSTheme.px(240.0)
	left.add_child(extra_l)
	var fill := Control.new()  # pushes the price row to the card's foot so the grid's buttons line up
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(fill)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M))
	left.add_child(foot)
	var price_l: Label = MSTheme.make_label("", "digits", MSTheme.px(MSTheme.TYPE_HEADING), MSTheme.GOLD)
	price_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(price_l)
	var buy := _button(BUY_W)
	buy.pressed.connect(_on_buy.bind(sku))
	foot.add_child(buy)
	var owned_l: Label = MSTheme.make_label("", "tracked", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.GO)
	owned_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	owned_l.custom_minimum_size.y = MSTheme.button_h()
	owned_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(owned_l)
	_cards[sku] = {"name": name_l, "desc": desc_l, "extra": extra_l, "price": price_l, "buy": buy, "owned": owned_l}
	return card


## Repaints every state-dependent text and button from IAPService. Called on every store signal and language change.
func _refresh() -> void:
	_back_btn.text = I18n.t("common.back")
	_title.text = I18n.t("store.title")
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
	if not owned:
		var cars: Array = IapCatalog.cars_of(sku)
		var remaining: Array = cars.filter(func(id: String) -> bool: return not GameState.has_car(id))
		if remaining.size() < cars.size():
			var paints: int = IapCatalog.paints_of(sku).size()
			if remaining.is_empty() and paints > 0:
				description = I18n.t("store.only_paints") % paints
			elif remaining.size() == 1 and paints == 0:
				description = I18n.t("store.only_car") % _car_name(str(remaining[0]))
	(c["desc"] as Label).text = description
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
		buy.text = I18n.t("store.buy")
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
	return "\n".join(parts)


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
	if overlay:
		closed.emit()
		queue_free()
	else:
		Router.goto(MAIN_MENU_SCENE)
