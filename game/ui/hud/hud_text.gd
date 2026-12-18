class_name HudText
extends RefCounted
## One shaped line of text painted from a parent CanvasItem's _draw (no Label node).
## Why: Godot only batches glyph quads that share one atlas texture and are adjacent in draw order. A Label with an
## outline draws outline then fill, so a column of outlined Labels costs two draw calls each. HudText.paint draws every
## outline first, then every fill, with items sorted by pixel size, so a whole screen costs two draws per distinct size
## (one per size when nothing is outlined). Glyphs of one font file and size share an atlas, so sort_for_batching
## groups items by size, then font file: interleaved faces of one size would split the batch at every change.

## A little heavier than the menu text outline: HUD type sits on a moving, often bright, 3D scene.
const OUTLINE_PX: int = MSTheme.HUD_OUTLINE_PX + 1
const OUTLINE_COL: Color = Color(0.0, 0.0, 0.0, 0.7)

var text: String = ""
var size_px: int = 18
var color: Color = MSTheme.TEXT
var outlined: bool = false
var visible: bool = true
var pos: Vector2 = Vector2.ZERO  ## top-left of the line box, in the painting item's local space
var modulate: Color = Color.WHITE
var scale: float = 1.0  ## about pivot
var pivot: Vector2 = Vector2.ZERO

var _line: TextLine = TextLine.new()
var _font: Font
var atlas_key: int = 0  ## the font file behind the face: items with the same size and key share a glyph atlas


func _init(kind: String = "digits", px: int = 18, col: Color = MSTheme.TEXT, outline: bool = false) -> void:
	_font = MSTheme.font(kind)
	var base: Font = (_font as FontVariation).base_font if _font is FontVariation else _font
	# one variable file at two weights is two glyph atlases: the weight is part of the key
	var coords: Dictionary = (_font as FontVariation).variation_opentype if _font is FontVariation else {}
	atlas_key = hash([base.get_instance_id(), coords]) if base != null else 0
	size_px = px
	color = col
	outlined = outline


## Returns true when the text changed (and the line was reshaped).
func set_text(t: String) -> bool:
	if t == text and _line.get_size().x > 0.0:
		return false
	text = t
	_line.clear()
	_line.add_string(t, _font, size_px)
	return true


func width() -> float:
	return _line.get_size().x


func height() -> float:
	return _font.get_height(size_px)


## Sorts in place for paint(): by size, then font file, scaled items (own transform) last in their group.
static func sort_for_batching(items: Array[HudText]) -> void:
	items.sort_custom(func(a: HudText, b: HudText) -> bool:
		if a.size_px != b.size_px:
			return a.size_px < b.size_px
		if a.atlas_key != b.atlas_key:
			return a.atlas_key < b.atlas_key
		return a.scale == 1.0 and b.scale != 1.0)


## Paints all items: outlines first, then fills. Items must already be in sort_for_batching order.
## Returns the glyph batches it drew: one per run of items sharing outline pass, size and font file, plus one per
## scaled item (its transform splits the batch). That is the text share of the HUD draw count.
static func paint(ci: CanvasItem, items: Array[HudText]) -> int:
	var rid: RID = ci.get_canvas_item()
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)  # one reset; a transform change per item would split the glyph batch
	var runs: int = 0
	var prev: Vector3i = Vector3i(-1, -1, -1)
	for outline: bool in [true, false]:
		for item: HudText in items:
			if not item.visible or item.text == "" or (outline and not item.outlined):
				continue
			var key := Vector3i(int(outline), item.size_px, item.atlas_key)
			if key != prev or item.scale != 1.0:
				runs += 1
			prev = Vector3i(-1, -1, -1) if item.scale != 1.0 else key
			item._draw_pass(ci, rid, outline)
	return runs


func _draw_pass(ci: CanvasItem, rid: RID, outline: bool) -> void:
	var scaled: bool = scale != 1.0
	if scaled:
		ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(scale, scale), 0.0, pivot - pivot * scale))
	if outline:
		_line.draw_outline(rid, pos, OUTLINE_PX, OUTLINE_COL * modulate)
	else:
		_line.draw(rid, pos, color * modulate)
	if scaled:
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
