extends Control
## STREET EMPIRE loading card: graphite studio, the wordmark, LOADING and a red rule. Router shows it inside its fade
## (scene loads are synchronous, so the card is what the player sees while the next scene loads). Static by design:
## nothing animates while the main thread is blocked. Each time it shows it carries one of the race loading screen's
## driving tips, so the wait teaches something (D1 2026-12-07 #16). Captured by devtools/scenarios/ui_loading_card.gd.

const RULE_W: float = 220.0
const TIP_PX: float = 22.0
const TIP_W: float = 900.0

var tip_index: int = -1  ## -1 = a new random tip each time the card shows; set for captures and tests
var _tip: Label


func _init() -> void:
	name = "LoadingCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var back := MenuBackdrop.new(0.0, 0.9)
	add_child(back)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.add_theme_constant_override("separation", 28)
	add_child(col)
	var logo := Logotype.new(0.9 if not MSTheme.phone else 1.0, false)
	logo.name = "Logo"
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(logo)
	var bar := ColorRect.new()
	bar.color = MSTheme.RED
	bar.custom_minimum_size = Vector2(RULE_W, 3.0)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar)
	var cap: Label = MSTheme.make_label(I18n.t("common.loading"), "tracked", MSTheme.px(14), MSTheme.STEEL)
	cap.name = "Caption"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cap)
	_tip = MSTheme.make_label("", "tracked", MSTheme.px(TIP_PX), MSTheme.MUTED, false)
	_tip.name = "Tip"
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(minf(MSTheme.px(TIP_W), get_viewport_rect().size.x * 0.8), 0.0)
	_tip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_tip)
	show_tip()


## Puts a tip on the card: tip_index when set, else a random one. The router calls nothing: showing the card does it.
func show_tip() -> void:
	if _tip == null:
		return
	var keys: Array[String] = LoadingScreen.tip_keys()
	var i: int = tip_index if tip_index >= 0 else randi() % keys.size()
	_tip.text = I18n.t(keys[i % keys.size()])


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		show_tip()
