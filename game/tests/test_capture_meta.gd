extends "res://tests/test_case.gd"
## Capture sidecars say how a frame was rendered (CaptureHarness.render_meta / render_inputs / shot_sidecar), and a frame
## from Mesa llvmpipe without GALLIVM_PERF=nopt is marked unlit: there the Mobile scene shader loses the diffuse term
## of every directional light once one of them casts shadows (evidence/cloud_lavapipe/README.md).
## No window: the builders take plain values or a SubViewport.

const RENDER_KEYS: PackedStringArray = [
	"preset", "scaling_3d_scale", "msaa_3d", "screen_space_aa", "anisotropic_filtering", "viewport_size",
	"rendering_method", "adapter", "adapter_type", "software_renderer", "gallivm_perf", "phone_profile", "showroom",
	"lighting_valid",
]
const LLVMPIPE: String = "llvmpipe (LLVM 20.1.2, 256 bits)"  ## the adapter name the cloud CPU renderer reports
const GPU: String = "NVIDIA GeForce RTX 5060 Ti"


func _src(adapter: String, gallivm: String) -> Dictionary:
	return {
		"preset": "high",
		"scaling_3d_scale": 1.0,
		"msaa_3d": Viewport.MSAA_4X,
		"screen_space_aa": Viewport.SCREEN_SPACE_AA_DISABLED,
		"anisotropic_filtering_level": Viewport.ANISOTROPY_16X,
		"viewport_size": Vector2i(1920, 1080),
		"rendering_method": "mobile",
		"adapter": adapter,
		"adapter_type": RenderingDevice.DEVICE_TYPE_CPU if adapter == LLVMPIPE else RenderingDevice.DEVICE_TYPE_DISCRETE_GPU,
		"gallivm_perf": gallivm,
		"phone_profile": false,
		"showroom": true,
	}


func test_render_meta_has_every_field_in_plain_values() -> void:
	var m: Dictionary = CaptureHarness.render_meta(_src(GPU, ""))
	for key: String in RENDER_KEYS:
		check(m.has(key), "render block has no '%s'" % key)
	check(m.size() == RENDER_KEYS.size(), "render block has %d keys, the test knows %d" % [m.size(), RENDER_KEYS.size()])
	check(m["preset"] == "high", "preset id")
	check(is_equal_approx(float(m["scaling_3d_scale"]), 1.0), "effective 3D scale")
	check(m["msaa_3d"] == 4, "MSAA as a sample count, got %s" % str(m["msaa_3d"]))
	check(m["screen_space_aa"] == "off", "screen-space AA by name, got %s" % str(m["screen_space_aa"]))
	check(m["anisotropic_filtering"] == 16, "anisotropy as a tap count, got %s" % str(m["anisotropic_filtering"]))
	check(m["viewport_size"] == [1920, 1080], "viewport size, got %s" % str(m["viewport_size"]))
	check(m["rendering_method"] == "mobile", "rendering method")
	check(m["adapter"] == GPU and m["adapter_type"] == "discrete", "adapter name and type")
	check(m["software_renderer"] == false and m["lighting_valid"] == true, "a GPU frame is lit")
	check(m["phone_profile"] == false and m["showroom"] == true, "profile switches are carried over")


func test_enums_map_to_readable_values() -> void:
	var src: Dictionary = _src(GPU, "")
	src["msaa_3d"] = Viewport.MSAA_DISABLED
	src["screen_space_aa"] = Viewport.SCREEN_SPACE_AA_SMAA
	src["anisotropic_filtering_level"] = Viewport.ANISOTROPY_4X
	src["adapter_type"] = RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	var m: Dictionary = CaptureHarness.render_meta(src)
	check(m["msaa_3d"] == 0, "MSAA off is 0")
	check(m["screen_space_aa"] == "smaa", "SMAA by name")
	check(m["anisotropic_filtering"] == 4, "4x anisotropy")
	check(m["adapter_type"] == "integrated", "integrated adapter by name")
	src["msaa_3d"] = Viewport.MSAA_2X
	src["screen_space_aa"] = Viewport.SCREEN_SPACE_AA_FXAA
	src["anisotropic_filtering_level"] = Viewport.ANISOTROPY_DISABLED
	m = CaptureHarness.render_meta(src)
	check(m["msaa_3d"] == 2 and m["screen_space_aa"] == "fxaa" and m["anisotropic_filtering"] == 0, "2x MSAA, FXAA, anisotropy off")


func test_llvmpipe_without_nopt_is_not_lit() -> void:
	var bad: Dictionary = CaptureHarness.render_meta(_src(LLVMPIPE, ""))
	check(bad["software_renderer"] == true, "llvmpipe is the software renderer")
	check(bad["lighting_valid"] == false, "llvmpipe without GALLIVM_PERF=nopt must be marked unlit")
	check(bad["adapter_type"] == "cpu", "CPU adapter by name")
	var other_flag: Dictionary = CaptureHarness.render_meta(_src(LLVMPIPE, "no_filter_hacks"))
	check(other_flag["lighting_valid"] == false, "another GALLIVM_PERF flag does not fix the shader")
	var good: Dictionary = CaptureHarness.render_meta(_src(LLVMPIPE, "nopt"))
	check(good["software_renderer"] == true and good["lighting_valid"] == true, "llvmpipe with nopt is lit")
	check(good["gallivm_perf"] == "nopt", "the GALLIVM_PERF value is recorded")
	var listed: Dictionary = CaptureHarness.render_meta(_src(LLVMPIPE, "no_filter_hacks,nopt"))
	check(listed["lighting_valid"] == true, "nopt inside a flag list counts")
	var upper: Dictionary = CaptureHarness.render_meta(_src("LLVMPIPE (LLVM 21)", ""))
	check(upper["software_renderer"] == true and upper["lighting_valid"] == false, "the adapter match ignores case")
	var gpu: Dictionary = CaptureHarness.render_meta(_src(GPU, ""))
	check(gpu["lighting_valid"] == true, "a hardware adapter needs no GALLIVM_PERF")


func test_render_inputs_read_the_viewport_and_the_profiles() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(640, 360)
	add(sv)
	sv.scaling_3d_scale = 0.85
	sv.msaa_3d = Viewport.MSAA_4X
	sv.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	sv.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
	GraphicsPreset.set_phone_profile_for_test(1)
	var phone: Dictionary = CaptureHarness.render_meta(CaptureHarness.render_inputs(sv))
	GraphicsPreset.set_phone_profile_for_test(0)
	var desk: Dictionary = CaptureHarness.render_meta(CaptureHarness.render_inputs(sv))
	GraphicsPreset.set_phone_profile_for_test(-1)
	# A marker value proves the variable is really read (it is empty in a normal test run). Restored at once.
	var env_before: String = OS.get_environment("GALLIVM_PERF")
	OS.set_environment("GALLIVM_PERF", "nopt,capture_meta_test")
	var marked: Dictionary = CaptureHarness.render_meta(CaptureHarness.render_inputs(sv))
	if env_before.is_empty():
		OS.unset_environment("GALLIVM_PERF")
	else:
		OS.set_environment("GALLIVM_PERF", env_before)
	check(marked["gallivm_perf"] == "nopt,capture_meta_test", "GALLIVM_PERF is read from the environment, got '%s'" % str(marked["gallivm_perf"]))
	check(phone["phone_profile"] == true, "the forced phone profile is recorded")
	check(desk["phone_profile"] == (not GraphicsPreset.is_desktop()), "the desktop profile is recorded on a desktop build")
	check(is_equal_approx(float(desk["scaling_3d_scale"]), 0.85), "viewport 3D scale, got %s" % str(desk["scaling_3d_scale"]))
	check(desk["msaa_3d"] == 4 and desk["anisotropic_filtering"] == 16, "viewport MSAA and anisotropy")
	check(desk["viewport_size"] == [640, 360], "viewport size, got %s" % str(desk["viewport_size"]))
	check(desk["preset"] == Settings.get_preset_id(), "preset id comes from Settings")
	check(desk["showroom"] == Settings.is_showroom(), "showroom profile comes from Settings")
	check(desk["gallivm_perf"] == OS.get_environment("GALLIVM_PERF"), "GALLIVM_PERF comes from the environment")
	check(desk["adapter"] == RenderingServer.get_video_adapter_name(), "adapter name comes from the RenderingServer")
	var software: bool = String(desk["adapter"]).to_lower().contains("llvmpipe")
	check(desk["lighting_valid"] == (not software or String(desk["gallivm_perf"]).contains("nopt")), "the rule runs on the live values too")
	await cleanup([sv])


func test_shot_sidecar_carries_the_render_block_and_survives_json() -> void:
	var render: Dictionary = CaptureHarness.render_meta(_src(LLVMPIPE, ""))
	var perf: Dictionary = {"frame_ms_avg": 1.5, "adapter": LLVMPIPE}
	var side: Dictionary = CaptureHarness.shot_sidecar("garage", "overview", "/tmp/overview.png", Vector2i(960, 540), Vector2(0.01234, 0.98765), render, perf)
	for key: String in ["scenario", "name", "png", "preset", "image_size", "luma_min", "luma_max", "render", "perf"]:
		check(side.has(key), "sidecar has no '%s'" % key)
	check(side["preset"] == "high", "top-level preset stays for the tools that read older sidecars")
	check(side["image_size"] == [960, 540], "image size")
	check(is_equal_approx(float(side["luma_min"]), 0.012) and is_equal_approx(float(side["luma_max"]), 0.988), "luma range is rounded to 0.001")
	var parsed: Variant = JSON.parse_string(JSON.stringify(side, "  "))
	check(parsed is Dictionary, "the sidecar is valid JSON")
	if parsed is Dictionary:
		var r: Dictionary = (parsed as Dictionary).get("render", {})
		for key: String in RENDER_KEYS:
			check(r.has(key), "written render block has no '%s'" % key)
		check(r.get("lighting_valid") == false and r.get("software_renderer") == true, "the unlit mark is in the written file")
		check(int(r.get("msaa_3d", -1)) == 4 and int(r.get("anisotropic_filtering", -1)) == 16, "numbers survive the file")


func test_capture_swallows_real_device_input() -> void:
	var key := InputEventKey.new()
	var pad := InputEventJoypadButton.new()
	check(CaptureHarness.is_stray_device_event(key), "a key press is real-device input")
	check(CaptureHarness.is_stray_device_event(pad), "a gamepad button is real-device input")
	check(not CaptureHarness.is_stray_device_event(InputEventAction.new()), "scripted actions pass")
