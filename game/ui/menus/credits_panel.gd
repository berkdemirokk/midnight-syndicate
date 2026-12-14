class_name CreditsPanel
extends ScrollContainer
## Scrollable panel with the whole third-party credits file (CC BY 4.0 credit lines and CC0 notices).
## The file is the one shipped with the game, so every licence line shown here is the one the build carries.

const CREDITS_PATH: String = "res://ui/credits_third_party.txt"
const PANEL_PX: float = 440.0  ## base px; MSTheme.px() scales it on the phone layout
const TEXT_PX: int = 16

var _label: Label


static func credits_text() -> String:
	if not FileAccess.file_exists(CREDITS_PATH):
		return ""
	return FileAccess.get_file_as_string(CREDITS_PATH).strip_edges()


## Godot's MIT notice and the copyright lines of the engine's bundled libraries (the licence guide asks for both).
static func engine_licence_text() -> String:
	var out: String = "Godot Engine\n" + Engine.get_license_text().strip_edges()
	for info: Dictionary in Engine.get_copyright_info():
		for part: Dictionary in info["parts"]:
			out += "\n\n%s: %s\n%s" % [info["name"], ", ".join(part["copyright"]), part["license"]]
	return out


## Everything the panel shows: the asset credits file, then the engine licence.
static func full_text() -> String:
	return credits_text() + "\n\n" + engine_licence_text()


## The text the panel shows (empty if the file is missing).
func shown_text() -> String:
	return _label.text if _label != null else ""


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0.0, MSTheme.px(PANEL_PX))
	_label = MSTheme.make_label(full_text(), "bold", MSTheme.px(TEXT_PX), MSTheme.TEXT)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inset := MarginContainer.new()  # keeps the end of a long URL line clear of this panel's own scroll bar
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_right", MSTheme.px(28))
	inset.add_child(_label)
	add_child(inset)
