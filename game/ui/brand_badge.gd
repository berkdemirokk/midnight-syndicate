class_name BrandBadge
extends VBoxContainer
## Two-line maker treatment: small emblem + MAKER on top, the model name big underneath ("ARDORE / Vampa").
## Missing emblem art hides the emblem; a car without a maker (police, traffic) shows its id on the model line only.

var _row: HBoxContainer
var _emblem: TextureRect
var _maker: Label
var _model: Label


## center: align both lines to the middle (main menu plate). model_kind is an MSTheme font kind.
func _init(model_px: int = 62, maker_px: int = 18, emblem_px: int = 26, center: bool = false, model_kind: String = "slant") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", MSTheme.GRID_PX)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER if center else BoxContainer.ALIGNMENT_BEGIN
	_emblem = TextureRect.new()
	_emblem.name = "Emblem"
	_emblem.custom_minimum_size = Vector2(emblem_px, emblem_px)
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_emblem.visible = false
	_row.add_child(_emblem)
	_maker = MSTheme.make_label("", "tracked", maker_px, MSTheme.TITANIUM)
	_maker.name = "Maker"
	_maker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(_maker)
	add_child(_row)
	_model = MSTheme.make_label("", model_kind, model_px, MSTheme.PEARL)
	_model.name = "Model"
	_model.clip_text = true
	if center:
		_model.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_model)


## "Italy  ·  tagline" for the maker of car_id; "" for cars without a maker.
static func tagline(car_id: String) -> String:
	var bid: String = CarBrands.brand_id(car_id)
	if bid == "" or not I18n.has_key("brand.%s.tag" % bid):
		return ""
	return "%s  ·  %s" % [I18n.t("brand.%s.country" % bid), I18n.t("brand.%s.tag" % bid)]


func model_label() -> Label:
	return _model


func set_car(car_id: String) -> void:
	var maker: String = CarBrands.brand_name(car_id)
	var tex: Texture2D = CarBrands.emblem(car_id)
	_emblem.texture = tex
	_emblem.visible = tex != null
	_maker.text = maker.to_upper()
	_row.visible = tex != null or maker != ""
	_model.text = CarBrands.model_name(car_id)
