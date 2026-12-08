class_name PursuitSelect
extends Control
## Pursuit run select, opened from the main menu. Lists the open pursuit runs (EventCatalog rows with "pursuit" and
## "open"), one button each, and starts the picked run through Router with its RaceConfig. Tests swap nav for a recorder.

const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const EDGE_PX: float = 96.0
const EDGE_Y_PX: float = 56.0
const ROW_W: float = 640.0
const ROW_W_CARD: float = 920.0  ## run cards: name, place, time of day, goal, reward multiplier
const ROW_GAP_PX: float = 14.0
const TITLE_PX: int = 56
const SUB_PX: int = 18
const TOUCH_H: float = 88.0  ## touch target of each run row, the same size as the main menu buttons on a phone

var nav: Callable = Router.goto  ## scene change; tests swap in a recorder
var _list: VBoxContainer
var _back: Button


## Ids of the open pursuit runs, in catalog order. Pure data, so tests and the menu agree.
static func run_ids() -> Array[String]:
	var out: Array[String] = []
	for ev: Dictionary in EventCatalog.EVENTS:
		if bool(ev.get("pursuit", false)) and bool(ev.get("open", false)):
			out.append(str(ev["id"]))
	return out


func _ready() -> void:
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackdrop.new(0.0, 0.7))
	var ins: Vector4 = MSTheme.safe_insets()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(ins.x + EDGE_PX))
	margin.add_theme_constant_override("margin_top", int(ins.y + EDGE_Y_PX))
	margin.add_theme_constant_override("margin_right", int(ins.z + EDGE_PX))
	margin.add_theme_constant_override("margin_bottom", int(ins.w + EDGE_Y_PX))
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	margin.add_child(col)
	col.add_child(MSTheme.make_label(I18n.t("pursuit.select.title"), "display", MSTheme.px(TITLE_PX), MSTheme.TEXT))
	col.add_child(MSTheme.make_label(I18n.t("pursuit.select.sub"), "tracked", MSTheme.px(SUB_PX), MSTheme.STEEL))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", int(ROW_GAP_PX))
	_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	scroll.add_child(_list)
	for id: String in run_ids():
		var b := Button.new()
		b.name = "Run_" + id
		b.custom_minimum_size = Vector2(MSTheme.px(ROW_W_CARD), maxf(TOUCH_H, MSTheme.button_h()) * 1.15)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not GameState.is_event_unlocked(id)
		_fill_card(b, id)
		b.set_meta("event_id", id)
		b.pressed.connect(func() -> void: UiSounds.click())
		b.pressed.connect(start_run.bind(id))
		_list.add_child(b)
	_back = Button.new()
	_back.name = "Back"
	_back.custom_minimum_size = Vector2(ROW_W, maxf(TOUCH_H, MSTheme.button_h()))
	_back.text = I18n.t("common.back")
	_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # the run rows' width, not the whole screen
	_back.pressed.connect(func() -> void: UiSounds.back())
	_back.pressed.connect(back)
	col.add_child(_back)
	if _list.get_child_count() > 0:
		(_list.get_child(0) as Button).grab_focus()
	else:
		_back.grab_focus()


## STREET EMPIRE run card: the name in the UI face, a meta line (place, time of day, goal) and the reward
## multiplier on the right in gold. The labels ignore the mouse, so the button underneath takes the press.
func _fill_card(b: Button, id: String) -> void:
	var ev: Dictionary = EventCatalog.find(id)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = MSTheme.px(24)
	row.offset_right = -MSTheme.px(24)
	b.add_child(row)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var name_l: Label = MSTheme.make_label(I18n.t(EventCatalog.name_key(id)), "bold", MSTheme.px(22), MSTheme.PEARL)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_l)
	var goal: String = I18n.t("pursuit.goal.escape")
	if ev.has("survive_s"):
		goal = I18n.t("pursuit.goal.survive") % [int(ev["survive_s"]) / 60, int(ev["survive_s"]) % 60]
	var meta: String = "%s  ·  %s  ·  %s" % [I18n.t("place." + str(ev.get("place", "ortakoy"))), I18n.t("tod." + str(ev.get("tod", "night"))), goal]
	var best: float = GameState.best_time(id)
	if best > 0.0:  # the player's best finish on this run, as the career screen shows it
		meta += "  ·  %s %s" % [I18n.t("event.best"), RaceHUD.fmt_time(best)]
	var meta_l: Label = MSTheme.make_label(meta, "tracked", MSTheme.px(13), MSTheme.STEEL)
	meta_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(meta_l)
	# The multiplier stands under a small REWARD caption, so "x3.00" reads as the payout multiplier.
	var mult_l: Label = MSTheme.make_label("x%.2f" % EventCatalog.reward_multiplier(id), "display", MSTheme.px(30), MSTheme.GOLD)
	mult_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var reward_caption: Label = MSTheme.make_label(I18n.t("pursuit.reward"), "tracked", MSTheme.px(12), MSTheme.STEEL)
	reward_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var reward := VBoxContainer.new()
	reward.alignment = BoxContainer.ALIGNMENT_CENTER
	reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reward.add_child(reward_caption)
	reward.add_child(mult_l)
	row.add_child(reward)


## Starts one pursuit run through Router with its config (no config for a locked run).
func start_run(id: String) -> void:
	if not GameState.is_event_unlocked(id):
		return
	nav.call(EventSelect.RACE_SCENE, {RaceScene.CONFIG_PARAM: EventCatalog.config_for(id)})


func back() -> void:
	nav.call(MENU_SCENE, {})
