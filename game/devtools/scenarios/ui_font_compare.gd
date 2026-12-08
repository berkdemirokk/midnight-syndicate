extends "res://devtools/capture_scenario.gd"
## Font pair comparison (owner order 2026-12-07): the same main menu, garage and race HUD under the shipped pair and
## three OFL candidates, at 1920x1080 and on the phone profile (2556x1179), in Turkish so ş ğ ı İ ç ö ü show.
## Candidate files are read from --fontdir=<folder> at run time, so nothing unshipped enters the project.
## Shots: <pair>_<screen>_<size>.png.

const HudMock = preload("res://devtools/scenarios/ui_hud_mock.gd")
const MockRace = preload("res://devtools/scenarios/ui_mock_race.gd")
const PROFILE: String = "user://capture_ui_font_compare.json"
const SETTLE: int = 40
const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2556, 1179)]
const PHONE_INSET: Vector4 = Vector4(177.0, 0.0, 177.0, 63.0)
## pair id -> role -> [file, wght for a variable file or 0]
const PAIRS: Dictionary = {
	"p1_saira_inter": {
		"display": ["sairaextracondensed__SairaExtraCondensed-ExtraBold.ttf", 0],
		"ui_medium": ["inter__Inter[opsz,wght].ttf", 500],
		"ui_bold": ["inter__Inter[opsz,wght].ttf", 700],
		"ui_heavy": ["inter__Inter[opsz,wght].ttf", 800],
	},
	"p2_barlow": {
		"display": ["barlowcondensed__BarlowCondensed-ExtraBold.ttf", 0],
		"ui_medium": ["barlow__Barlow-Medium.ttf", 0],
		"ui_bold": ["barlow__Barlow-SemiBold.ttf", 0],
		"ui_heavy": ["barlow__Barlow-Bold.ttf", 0],
	},
	"p3_chakra_inter": {
		"display": ["chakrapetch__ChakraPetch-Bold.ttf", 0],
		"ui_medium": ["inter__Inter[opsz,wght].ttf", 500],
		"ui_bold": ["inter__Inter[opsz,wght].ttf", 700],
		"ui_heavy": ["inter__Inter[opsz,wght].ttf", 800],
	},
}


func run() -> void:
	var dir: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--fontdir="):
			dir = a.trim_prefix("--fontdir=")
	var autosave: bool = Settings.autosave
	Settings.autosave = false
	var saved_lang: String = Settings.language
	Settings.set_language("tr")
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	GameState.add_cash(40000)
	var backdrop: Node = MockRace.make_backdrop()
	tree.root.add_child(backdrop)
	var hud_mock = HudMock.new()
	hud_mock.cap = cap
	hud_mock.tree = tree
	var sets: Dictionary = {"p0_current": {}}
	for id: String in PAIRS:
		sets[id] = _load_pair(dir, PAIRS[id])
	for id: String in sets:
		MSTheme.use_fonts(sets[id])
		for size: Vector2i in SIZES:
			var phone: bool = size.x > 2000
			MSTheme.set_phone(phone)
			MSTheme.use_fonts(sets[id])  # set_phone drops the theme only; fonts stay cached per pair
			MSTheme.safe_override = PHONE_INSET if phone else Vector4.ZERO
			cap.set_size(size.x, size.y)
			await cap.wait_frames(6)
			var tag: String = "%s_%dx%d" % [id, size.x, size.y]
			await cap.load_scene("res://ui/menus/main_menu.tscn")
			await cap.wait_seconds(3.2)
			await cap.shot("%s_main" % tag)
			backdrop.visible = false
			var g: Variant = await cap.load_scene("res://ui/garage/garage.tscn")
			await cap.wait_seconds(1.3)
			g.get_hud().set_active_page("upgrades")
			await cap.wait_frames(SETTLE)
			g.orbit.touch()
			await cap.shot("%s_garage" % tag)
			backdrop.visible = true
			var race = await hud_mock._build()
			await cap.wait_frames(SETTLE)
			for f: int in 30:
				race.race_time += 1.0 / 60.0
				await cap.wait_frames(1)
			await cap.shot("%s_hud" % tag)
	MSTheme.use_fonts({})
	MSTheme.safe_override = Vector4.ZERO
	MSTheme.set_phone(false)
	Settings.set_language(saved_lang)
	Settings.autosave = autosave
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## Role -> Font for one pair. Variable files get a weight; the display face falls back to the UI heavy face for
## glyphs it lacks (₺ in Saira ExtraCondensed).
static func _load_pair(dir: String, pair: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var files: Dictionary = {}
	for role: String in pair:
		var file: String = str(pair[role][0])
		if not files.has(file):
			var ff := FontFile.new()
			ff.load_dynamic_font(dir.path_join(file))
			files[file] = ff
		var f: Font = files[file]
		var w: int = int(pair[role][1])
		if w > 0:
			var v := FontVariation.new()
			v.base_font = f
			v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
			f = v
		out[role] = f
	var heavy: Font = out["ui_heavy"]
	var disp: Font = out["display"]
	if disp is FontFile and heavy != disp:
		(disp as FontFile).fallbacks = [heavy]
	return out
