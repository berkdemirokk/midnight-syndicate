extends SceneTree
## Renders the brand SVGs straight from the files (Image.load_svg_from_string) into review PNGs.
## godot --headless --path game -s <abs path>/render_sheets.gd   (writes docs/design/brands/*.png)

const BG := Color("0E0F12")
const IDS := ["ardore", "ashcombe", "gallatin", "shinryu", "marigny", "vossberg", "lodos"]
var base: String = ProjectSettings.globalize_path("res://").path_join("../")


func _svg(path: String, scale: float) -> Image:
	var img := Image.new()
	var err := img.load_svg_from_string(FileAccess.get_file_as_string(path), scale)
	if err != OK:
		push_error("SVG load failed %s" % path)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _fit(path: String, w: int, h: int) -> Image:
	var probe := _svg(path, 1.0)
	var s := minf(float(w) / probe.get_width(), float(h) / probe.get_height())
	return _svg(path, s)


func _put(dst: Image, src: Image, x: int, y: int) -> void:
	dst.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(x, y))


func _init() -> void:
	var dir := base.path_join("game/assets/branding/brands/")
	var outd := base.path_join("docs/design/brands/")
	DirAccess.make_dir_recursive_absolute(outd)
	var all := Image.create(1760, 960, false, Image.FORMAT_RGBA8)
	all.fill(BG)
	var i := 0
	for id in IDS:
		var em := dir + "%s_emblem.svg" % id
		var wm := dir + "%s_wordmark.svg" % id
		var sheet := Image.create(1600, 1000, false, Image.FORMAT_RGBA8)
		sheet.fill(BG)
		_put(sheet, _svg(em, 1.0), 90, 120)
		var w := _fit(wm, 800, 240)
		_put(sheet, w, 760, 140)
		# readability strip: 32 / 64 / 128 px
		var x := 760
		for sz in [32, 64, 128, 256]:
			var e := _fit(em, sz, sz)
			_put(sheet, e, x, 520)
			x += sz + 40
		# sizes check on light chip too
		var chip := Image.create(300, 160, false, Image.FORMAT_RGBA8)
		chip.fill(Color("D8D6D0"))
		_put(chip, _fit(em, 128, 128), 16, 16)
		_put(chip, _fit(em, 48, 48), 170, 16)
		_put(chip, _fit(em, 32, 32), 230, 16)
		_put(sheet, chip, 760, 780)
		sheet.save_png(outd + "%s_sheet.png" % id)
		var cx := 40 + (i % 4) * 430
		var cy := 40 + (i / 4) * 460
		_put(all, _fit(em, 300, 300), cx + 50, cy)
		var w2 := _fit(wm, 380, 90)
		_put(all, w2, cx + 190 - w2.get_width() / 2, cy + 330)
		i += 1
	all.save_png(outd + "all_brands.png")
	# size checks 64 / 256 / 1024 for every svg (must load without error)
	for id in IDS:
		for kind in ["emblem", "wordmark"]:
			for sz in [64, 256, 1024]:
				var im := _fit(dir + "%s_%s.svg" % [id, kind], sz, sz)
				if im.get_width() < 1 or im.is_invisible():
					push_error("%s %s @%d empty" % [id, kind, sz])
	print("sheets done")
	quit()
