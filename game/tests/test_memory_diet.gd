extends "res://tests/test_case.gd"
## Video-memory gate (plan Track F2, ROADMAP step 3). Static: reads the project settings and the .import files, so it
## runs headless on CI. The fixed allocations are estimated from the RenderDoc hero-studio capture (desktop RTX 5060 Ti,
## evidence/renderdoc/hero_studio_kestrel_revenant_summary.json): reflection atlas 768x768, 8 mips, RGBA16F, 64 layers =
## 392.5 MB at reflection_size 256 / reflection_count 64. These are estimates for the phone, not iPhone measurements.

const ATLAS_MB_MEASURED: float = 392.5  ## RenderDoc, desktop, reflection_size 256, reflection_count 64
const ATLAS_SIZE_MEASURED: float = 256.0
const ATLAS_COUNT_MEASURED: float = 64.0
const PROBES_MAX_PER_TRACK: int = 44  ## Dolapdere layout (44 since the three-lane road, 2026-12-08); the atlas must hold every probe, or UPDATE_ONCE probes re-render
## Lead review 2026-12-07: reflection_count stays at the default 64 (48 needs a look check on the busiest track first),
## so the phone atlas is size 128 x 64 layers = 98.1 MB estimated. Lower this budget only together with the count.
const ATLAS_MB_PHONE_MAX: float = 100.0
const POS_SHADOW_PHONE_LOW_MAX: int = 1024
## Owner decision 2026-12-03 (5110e4ec): near-camera car textures stay lossless. Same list as tools/texture_diet.py.
const KEEP_LOSSLESS: PackedStringArray = [
	"res://assets/vehicles/shared/car_tyre_face.jpg",
	"res://assets/vehicles/shared/car_tyre_face_normal.png",
	"res://assets/vehicles/shared/street_pano_city_01_night.jpg",
	"res://assets/vehicles/shared/street_pano_day.jpg",
	"res://assets/vehicles/shared/street_pano_istanbul_maslak_night.jpg",
	"res://assets/vehicles/shared/street_pano_night.jpg",
	"res://assets/vehicles/shared/tail_atlas_day.jpg",
	"res://assets/vehicles/shared/tail_atlas_lit.jpg",
	"res://assets/vehicles/shared/workshop_pano.jpg",
]
const KEEP_LOSSLESS_MB_MAX: float = 90.0  ## all nine as RGBA8 with mips (85.3 MB); a race loads one panorama of them


static func _setting(key: String, mobile: bool) -> int:
	var k: String = "rendering/" + key
	if mobile and ProjectSettings.has_setting(k + ".mobile"):
		return int(ProjectSettings.get_setting(k + ".mobile"))
	return int(ProjectSettings.get_setting(k))


static func atlas_mb(mobile: bool) -> float:
	var size: float = float(_setting("reflections/reflection_atlas/reflection_size", mobile))
	var count: float = float(_setting("reflections/reflection_atlas/reflection_count", mobile))
	return ATLAS_MB_MEASURED * pow(size / ATLAS_SIZE_MEASURED, 2.0) * count / ATLAS_COUNT_MEASURED


func test_reflection_atlas_fits_the_phone_and_every_probe() -> void:
	var phone: float = atlas_mb(true)
	check(phone <= ATLAS_MB_PHONE_MAX, "phone reflection atlas %.1f MB over %.0f MB" % [phone, ATLAS_MB_PHONE_MAX])
	check(atlas_mb(false) <= ATLAS_MB_MEASURED, "desktop atlas %.1f MB is not above the 392.5 MB RenderDoc measured" % atlas_mb(false))
	var count: int = _setting("reflections/reflection_atlas/reflection_count", true)
	check(count >= PROBES_MAX_PER_TRACK, "reflection_count %d holds the %d probes of the largest track" % [count, PROBES_MAX_PER_TRACK])


func test_largest_track_probe_count_is_the_known_one() -> void:
	var worst: int = 0
	for dir: String in DirAccess.get_directories_at("res://assets/world"):
		var path: String = "res://assets/world/%s/%s_layout.json" % [dir, dir]
		if not FileAccess.file_exists(path):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary:
			worst = maxi(worst, ((d as Dictionary).get("reflection_probes", []) as Array).size())
	check(worst > 0 and worst <= PROBES_MAX_PER_TRACK, "largest track has %d probes (atlas sized for %d)" % [worst, PROBES_MAX_PER_TRACK])


func test_low_halves_the_positional_shadow_atlas() -> void:
	var low: GraphicsPreset = GraphicsPreset.build("low")
	var med: GraphicsPreset = GraphicsPreset.build("medium")
	var base: int = int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/positional_shadow/atlas_size"))
	check(low.positional_shadow_atlas_size() == base / 2, "Low: %d, half of %d" % [low.positional_shadow_atlas_size(), base])
	check(med.positional_shadow_atlas_size() == base, "Medium keeps the platform default %d" % base)
	check(_setting("lights_and_shadows/positional_shadow/atlas_size", true) / 2 <= POS_SHADOW_PHONE_LOW_MAX,
		"phone Low positional atlas %d over %d" % [_setting("lights_and_shadows/positional_shadow/atlas_size", true) / 2, POS_SHADOW_PHONE_LOW_MAX])
	check(low.directional_shadow_size <= _setting("lights_and_shadows/directional_shadow/size", true), "Low directional shadow within the phone default")


func test_settings_put_the_positional_atlas_on_the_root_window_only() -> void:
	var s: Node = load("res://core/settings.gd").new()
	s.config_path = "user://test_memory_diet.cfg"
	s.autosave = false
	var win := Window.new()
	var sv := SubViewport.new()
	s.set_preset("low")
	s.apply_to_viewport(win)
	s.apply_to_viewport(sv)
	check(win.positional_shadow_atlas_size == GraphicsPreset.build("low").positional_shadow_atlas_size(), "Low root atlas halved")
	check(sv.positional_shadow_atlas_size == 2048, "sub-viewport atlas untouched (%d)" % sv.positional_shadow_atlas_size)
	s.set_preset("high")
	s.apply_to_viewport(win)
	check(win.positional_shadow_atlas_size == GraphicsPreset.build("high").positional_shadow_atlas_size(), "High root atlas back to the default")
	win.free()
	sv.free()
	s.free()


func test_no_lossless_texture_in_3d_folders() -> void:
	var lossless: PackedStringArray = []
	for dir: String in ["res://assets/vehicles", "res://assets/world"]:
		_collect_lossless(dir, lossless)
	var extra: PackedStringArray = []
	for f: String in lossless:
		if not f in KEEP_LOSSLESS:
			extra.append(f)
	check(extra.is_empty(), "%d lossless 3D texture(s), run py -3.10 tools/texture_diet.py --apply: %s" % [extra.size(), ", ".join(extra.slice(0, 8))])


func test_kept_lossless_set_stays_small() -> void:
	var mb: float = 0.0
	for f: String in KEEP_LOSSLESS:
		var tex: Texture2D = load(f) as Texture2D
		check(tex != null, "%s loads" % f)
		if tex != null:
			mb += float(tex.get_width() * tex.get_height() * 4) * 4.0 / 3.0 / 1048576.0
	check(mb <= KEEP_LOSSLESS_MB_MAX, "kept lossless set %.1f MB over %.0f MB" % [mb, KEEP_LOSSLESS_MB_MAX])


static func _collect_lossless(dir: String, out: PackedStringArray) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		_collect_lossless(dir + "/" + sub, out)
	for f: String in DirAccess.get_files_at(dir):
		if not f.ends_with(".import"):
			continue
		var txt: String = FileAccess.get_file_as_string(dir + "/" + f)
		if txt.contains("importer=\"texture\"") and txt.contains("compress/mode=0"):
			out.append(dir + "/" + f.trim_suffix(".import"))
