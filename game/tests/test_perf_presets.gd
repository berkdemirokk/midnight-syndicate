extends "res://tests/test_case.gd"
## Mobile GPU pass: per-preset shadow filter, post AA and reflection probes, and the night mirror viewport diet.
## Settings is created with its own user:// file, never the real settings.cfg.

const SETTINGS: GDScript = preload("res://core/settings.gd")
const PLANAR: GDScript = preload("res://fx/planar_reflection.gd")


func test_preset_shadow_filter_aa_and_probes() -> void:
	var low: GraphicsPreset = GraphicsPreset.build("low")
	var med: GraphicsPreset = GraphicsPreset.build("medium")
	var high: GraphicsPreset = GraphicsPreset.build("high")
	check(low.shadow_filter == RenderingServer.SHADOW_QUALITY_HARD, "low: hard directional shadow")
	check(med.shadow_filter == RenderingServer.SHADOW_QUALITY_SOFT_LOW, "medium: engine default soft shadow (unchanged)")
	check(high.shadow_filter == RenderingServer.SHADOW_QUALITY_SOFT_LOW, "high: low soft shadow")
	check(low.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "low: no post AA")
	check(med.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "medium: no post AA (FXAA unmeasured)")
	check(high.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "high: MSAA only, no post AA")
	check(high.msaa_3d == Viewport.MSAA_2X, "high MSAA unchanged at 2X")
	check(med.msaa_3d == Viewport.MSAA_2X, "medium (Balanced) MSAA 2X since 2026-12-08")
	check(low.msaa_3d == Viewport.MSAA_DISABLED, "low (Performance) stays without MSAA")
	check(not low.reflection_probes_enabled, "low: reflection probes off")
	check(med.reflection_probes_enabled and high.reflection_probes_enabled, "medium and high keep probes")
	check(is_equal_approx(low.scale_on(false), 1.0), "phone scale still waits for the device (1.0)")
	check(med.anisotropy == Viewport.ANISOTROPY_16X and high.anisotropy == Viewport.ANISOTROPY_16X, "medium and high: 16x anisotropy (road grain holds ahead of the car)")
	check(low.anisotropy == Viewport.ANISOTROPY_4X, "low: 4x anisotropy until it is measured on a phone")


func test_settings_apply_post_aa_to_viewport() -> void:
	var s: Node = SETTINGS.new()
	s.config_path = "user://test_perf_presets.cfg"
	var sv := SubViewport.new()
	add(sv)
	for id: String in ["low", "medium", "high"]:
		check(s.set_preset(id), "set_preset(%s)" % id)
		s.apply_to_viewport(sv)
		check(sv.screen_space_aa == GraphicsPreset.build(id).screen_space_aa, "%s viewport post AA" % id)
		check(sv.anisotropic_filtering_level == GraphicsPreset.build(id).anisotropy, "%s viewport anisotropy" % id)
	await cleanup([sv])
	s.free()


## Garage and main-menu stage: one static car, drawn at native scale with MSAA 4x on desktop Medium and High.
func test_showroom_profile_is_native_with_msaa_on_desktop() -> void:
	var s: Node = SETTINGS.new()
	s.config_path = "user://test_perf_presets.cfg"
	s.autosave = false
	var sv := SubViewport.new()
	add(sv)
	s.attach_viewport(sv)
	var desktop: bool = GraphicsPreset.is_desktop()
	for id: String in ["medium", "high"]:
		s.set_preset(id)
		s.set_showroom(true)
		var p: GraphicsPreset = GraphicsPreset.build(id)
		if desktop:
			check(is_equal_approx(sv.scaling_3d_scale, 1.0) and sv.msaa_3d == Viewport.MSAA_4X, "%s showroom: native scale and MSAA 4x (got %.2f, %d)" % [id, sv.scaling_3d_scale, sv.msaa_3d])
		else:
			check(sv.msaa_3d == p.msaa_3d, "%s showroom on a phone keeps the preset MSAA until it is measured" % id)
		s.set_showroom(false)
		check(is_equal_approx(sv.scaling_3d_scale, s.get_render_scale()) and sv.msaa_3d == p.msaa_3d, "%s: leaving the showroom restores the preset scale and MSAA" % id)
	s.set_showroom(true)
	s.set_preset("low")
	check(sv.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(sv.scaling_3d_scale, s.get_render_scale()), "low showroom keeps the low values (the weak-machine choice)")
	s.set_preset("medium")
	if desktop:
		check(is_equal_approx(sv.scaling_3d_scale, 1.0) and sv.msaa_3d == Viewport.MSAA_4X, "a preset change inside the showroom keeps the showroom profile")
	var other := SubViewport.new()
	add(other)
	s.apply_to_viewport(other)
	check(is_equal_approx(other.scaling_3d_scale, s.get_render_scale()), "apply_to_viewport on another viewport uses the preset scale")
	s.apply_showroom_to_viewport(other)
	if desktop:
		check(is_equal_approx(other.scaling_3d_scale, 1.0) and other.msaa_3d == Viewport.MSAA_4X, "apply_showroom_to_viewport lifts a stage viewport")
	s.attach_viewport(sv)
	check(not s.is_showroom(), "attaching a viewport (a race starting) ends showroom mode")
	check(is_equal_approx(sv.scaling_3d_scale, s.get_render_scale()), "and the viewport is back on the preset scale")
	await cleanup([sv, other])
	s.free()


func test_mirror_viewport_is_slim() -> void:
	var pr: Node = PLANAR.new()
	add(pr)
	await frames(2)
	var vp: SubViewport = pr.get("_vp") as SubViewport
	check(vp != null, "mirror has a SubViewport")
	if vp != null:
		check(vp.positional_shadow_atlas_size == 0, "mirror shadow atlas off")
		check(vp.msaa_3d == Viewport.MSAA_DISABLED, "mirror MSAA off")
	await cleanup([pr])


func test_mirror_environment_no_glow_linear_tonemap() -> void:
	var world := World3D.new()
	world.environment = Environment.new()
	world.environment.glow_enabled = true
	world.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	var host := SubViewport.new()
	host.world_3d = world
	add(host)
	var pr: Node = PLANAR.new()
	host.add_child(pr)
	await frames(1)
	pr.call("_make_far_environment")
	var cam: Camera3D = pr.get("_cam") as Camera3D
	check(cam != null and cam.environment != null, "mirror camera has an environment")
	if cam != null and cam.environment != null:
		check(not cam.environment.glow_enabled, "mirror environment has no glow")
		check(cam.environment.tonemap_mode == Environment.TONE_MAPPER_LINEAR, "mirror tonemap linear")
		check(is_equal_approx(cam.environment.tonemap_exposure, 1.0), "mirror exposure 1.0")
	check(world.environment.tonemap_mode == Environment.TONE_MAPPER_ACES, "main environment untouched")
	await cleanup([host])


## Track F3: Low has no floor mirror anywhere. The race mirror is High only (test_race_scene); the garage and the
## main-menu stage build the "lite" studio on Low (and the menu on every phone), which has no planar mirror.
func test_lite_studio_has_no_floor_mirror() -> void:
	var stage: GDScript = load("res://ui/showroom/showroom_stage.gd") as GDScript
	var lite := Node3D.new()
	var full := Node3D.new()
	add(lite)
	add(full)
	var built_lite: Dictionary = stage.build_studio(lite, "lite", false, false, false)
	var built_full: Dictionary = stage.build_studio(full, "full", false, false, false)
	check(built_lite["planar"] == null, "lite studio (Low) builds no planar mirror")
	check(lite.find_child("FloorMirror", true, false) == null, "no FloorMirror node under the lite studio")
	check(built_full["planar"] != null, "full studio keeps the floor mirror")
	await cleanup([lite, full])
