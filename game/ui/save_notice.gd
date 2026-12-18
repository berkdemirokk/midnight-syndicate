extends CanvasLayer
## "Progress could not be saved" notice (GameState.save_failed): a small top-centre label over everything, no input,
## gone after HOLD_S. Frees itself.

const HOLD_S: float = 5.0


func _ready() -> void:
	layer = 120
	name = "SaveNotice"
	var l: Label = MSTheme.make_label(I18n.t("save.failed"), "bold", MSTheme.px(22), MSTheme.PEARL, true)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.offset_top = MSTheme.px(24)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_stylebox_override("normal", MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE, 0.92), MSTheme.WARNING))
	add_child(l)
	var tw: Tween = create_tween()
	tw.tween_interval(HOLD_S)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)
