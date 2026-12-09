extends "res://tests/test_case.gd"
## Signs, shop fronts and lettering stay crisp and stable on a phone (iPhone 16, TestFlight ios-perf-2: signs sparkled
## and blurred). Import settings and sampler flags only; see PR cloud/signs-textures.

## Lettering textures: VRAM compressed, mipmaps, high-quality blocks (BC7 / ASTC 4x4; ETC2 smears thin strokes).
const TEXT_TEXTURES: PackedStringArray = [
	"res://assets/world/istanbul_nisantasi/kit/textures/ns_boutique_cards.png",
	"res://assets/world/istanbul_nisantasi/banners/ns_banner.png",
	"res://assets/world/kits/photo_fronts/shop_signs.png",
]
## Fonts drawn in the world by Label3D (Taksim shop fascias, tram destination boards).
const SIGN_FONTS: PackedStringArray = ["res://assets/branding/fonts/Manrope-Bold.ttf"]


func test_lettering_textures_are_hq_with_mipmaps() -> void:
	for f: String in TEXT_TEXTURES:
		var txt: String = FileAccess.get_file_as_string(f + ".import")
		check(_param(txt, "compress/mode") == "2", "%s: VRAM compressed" % f)
		check(_param(txt, "compress/high_quality") == "true", "%s: high-quality compression" % f)
		check(_param(txt, "mipmaps/generate") == "true", "%s: mipmaps" % f)


func test_street_plaques_have_mipmaps() -> void:
	var n: int = 0
	var dir: String = "res://assets/world/kits/barcelona/textures/"
	for f: String in DirAccess.get_files_at(dir):
		if f.begins_with("plaque_") and f.ends_with(".png.import"):
			n += 1
			check(_param(FileAccess.get_file_as_string(dir + f), "mipmaps/generate") == "true", "%s: mipmaps" % f)
	check(n >= 9, "street plaques found: %d" % n)


func test_shared_cc0_textures_are_vram_compressed_with_mipmaps() -> void:
	# test_memory_diet scans assets/world and assets/vehicles only; the shared cc0 sets live in assets/textures.
	var root: String = "res://assets/textures/cc0/"
	var n: int = 0
	for sub: String in DirAccess.get_directories_at(root):
		for f: String in DirAccess.get_files_at(root + sub):
			if not f.ends_with(".import"):
				continue
			var txt: String = FileAccess.get_file_as_string(root + sub + "/" + f)
			if not txt.contains("importer=\"texture\""):
				continue
			n += 1
			check(_param(txt, "compress/mode") == "2" and _param(txt, "mipmaps/generate") == "true",
				"%s/%s: VRAM compressed with mipmaps" % [sub, f])
	check(n > 30, "cc0 textures found: %d" % n)


func test_sign_fonts_generate_mipmaps() -> void:
	for f: String in SIGN_FONTS:
		check(_param(FileAccess.get_file_as_string(f + ".import"), "generate_mipmaps") == "true", "%s: glyph atlas mipmaps" % f)


func test_sign_shaders_filter_anisotropically() -> void:
	var facade: String = (load("res://world/istanbul_nisantasi/ns_facade.gdshader") as Shader).code
	for u: String in ["albedo_tex", "emission_tex"]:
		check(_sampler_line(facade, u).contains("filter_linear_mipmap_anisotropic"), "ns_facade %s anisotropic" % u)
	var neon: String = (load("res://shaders/neon.gdshader") as Shader).code
	check(_sampler_line(neon, "mask_tex").contains("filter_linear_mipmap_anisotropic"), "neon mask_tex anisotropic")
	check(neon.contains("fwidth(UV)"), "neon eases HDR energy on sub-pixel strips")


func _sampler_line(code: String, uniform_name: String) -> String:
	for line: String in code.split("\n"):
		if line.contains("sampler2D " + uniform_name + " "):
			return line
	return ""


func _param(txt: String, key: String) -> String:
	for line: String in txt.split("\n"):
		if line.begins_with(key + "="):
			return line.substr(key.length() + 1)
	return ""
