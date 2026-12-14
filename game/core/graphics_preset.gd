class_name GraphicsPreset
extends Resource
## One graphics quality level. build() fills the values in code. Only Mobile-renderer features
## that docs/research/04-godot-mobile-rendering.md lists as supported are switched on here.

@export var id: String = "medium"
## Target 3D render scale. Applied only when scaling_confirmed_on_device is true (see effective_scale()).
@export_range(0.25, 1.0, 0.01) var scaling_3d_scale: float = 0.85
## scaling_3d_scale is "Not confirmed" for Mobile in the research file. It stays false until a
## measurement on a real iPhone sets it, as ARCHITECTURE.md requires for unconfirmed features.
@export var scaling_confirmed_on_device: bool = false
@export var msaa_3d: Viewport.MSAA = Viewport.MSAA_DISABLED
@export var glow_enabled: bool = true
@export_range(0.0, 2.0, 0.01) var glow_intensity: float = 0.6
@export var directional_shadow_size: int = 1024
## Low halves the root viewport's positional (omni/spot) shadow atlas: 4096 to 2048 on desktop, 2048 to 1024 on a phone
## (RenderDoc, hero studio: the 4096 D16 atlas was 32 MB). No race light casts an omni/spot shadow today.
@export var positional_shadow_halved: bool = false
@export_range(0.0, 1.0, 0.01) var particle_amount_scale: float = 0.7
## Soft directional shadow filter (RenderingServer.directional_soft_shadow_filter_set_quality).
@export var shadow_filter: RenderingServer.ShadowQuality = RenderingServer.SHADOW_QUALITY_SOFT_LOW
## Post AA on the 3D pass. Low uses FXAA, its only anti-aliasing: +0.03 ms GPU on Taksim night, phone profile, 1954x1080
## (RTX 5060 Ti, desktop number; msaa_ab --post, 2026-12-08). Medium and High use MSAA (docs/release/MSAA_HIGH_IPHONE.md).
@export var screen_space_aa: Viewport.ScreenSpaceAA = Viewport.SCREEN_SPACE_AA_DISABLED
## city_builder.gd builds the reflection probes at track load only when this is on.
@export var reflection_probes_enabled: bool = true
@export var rain_enabled: bool = true
## Requested dynamic resolution. Settings only enables it when scaling_confirmed_on_device is true.
@export var dynamic_resolution: bool = false
@export_range(0.25, 1.0, 0.01) var min_scaling_3d_scale: float = 0.55
## Mesh LOD error, in screen pixels, the race camera accepts (Viewport.mesh_lod_threshold; the engine default is 1).
## RaceScene sets it on its viewport; menus and the garage keep 1. Measured on Bogaz night, 10 s after GO
## (draw_breakdown knob rows, RTX 5060 Ti): 2 px saved 37k primitives on High, 4 px saved 34k on Low.
@export_range(0.5, 8.0, 0.1) var race_mesh_lod_threshold: float = 2.0
## Texture anisotropy of the 3D pass (Viewport.anisotropic_filtering_level; the engine default is 4x). At 4x the road
## mips went soft about 6 m ahead of the chase camera (1.5 m above the asphalt); 16x holds the grain to about 24 m.
## Low keeps 4x: phones start on Low and the cost there is not measured yet.
@export var anisotropy: Viewport.AnisotropicFiltering = Viewport.ANISOTROPY_16X


## phone: 1 phone build, 0 desktop, -1 (default) from is_phone_profile().
static func build(preset_id: String, phone: int = -1) -> GraphicsPreset:
	var p := GraphicsPreset.new()
	p.id = preset_id
	match preset_id:
		"low":
			p.scaling_3d_scale = 0.67
			p.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			p.glow_intensity = 0.35
			p.particle_amount_scale = 0.4
			p.reflection_probes_enabled = false
			p.shadow_filter = RenderingServer.SHADOW_QUALITY_HARD
			p.rain_enabled = false
			p.dynamic_resolution = true
			p.race_mesh_lod_threshold = 4.0
			p.anisotropy = Viewport.ANISOTROPY_4X
			p.positional_shadow_halved = true
			if phone == 1 or (phone < 0 and is_phone_profile()):
				_phone_low(p)
		"high":
			p.scaling_3d_scale = 1.0
			p.msaa_3d = Viewport.MSAA_2X
			p.glow_intensity = 0.8
			p.directional_shadow_size = 2048
			p.particle_amount_scale = 1.0
			p.shadow_filter = RenderingServer.SHADOW_QUALITY_SOFT_LOW
		_:
			# "medium" (Balanced) keeps the defaults above (engine soft shadow filter, no post AA) plus MSAA 2x: on the
			# Taksim night race-start frame it removes the stair-steps on rails, wing and rope edges for +0.7 ms GPU and
			# +38 MB VRAM on the RTX 5060 Ti at 1920x1061 (DESKTOP, docs/release/MSAA_HIGH_IPHONE.md). iPhone check: next perf tag.
			p.msaa_3d = Viewport.MSAA_2X
			if phone == 1 or (phone < 0 and is_phone_profile()):
				_phone_medium(p)
	return p


## Balanced (medium) on a phone (iPhone16,x / 17,x start here, BALANCED_MIN_IPHONE): per-pixel costs that a 460 ppi
## screen at native 3D scale (about 3 MP on an iPhone 16) pays on every lit, textured pixel come down one step. MSAA 2x
## stays (the owner's "rough image" report). Code reading, not measured on the iPhone (the perf card is still owed):
## - sun shadow filter: SOFT_LOW (4 taps) like the desktop. It was SOFT_VERY_LOW (1 tap) from 2026-12-09 to 2026-12-14: every
##   shadow edge on the road was a band of dots. Dynamic resolution below pays for the taps where a phone cannot;
## - anisotropy 16x -> 8x: fewer taps per road/facade texture lookup; 8x still holds the road grain far past 4x.
## - race 3D scale 0.85 (bilinear, the only scaler the Mobile renderer has): about 28 % fewer shaded pixels, owner decision
##   2026-12-09 after the iPhone 16 stutter report; the showroom keeps native scale (Settings._viewport_scale).
## - dynamic resolution (off until 2026-12-14) may step the race scale down to 0.7 while frames are missed, like phone Low:
##   before it the only help was ThermalGuard's whole tier drop after 20 slow seconds.
## Desktop Medium (and every desktop golden frame) keeps the values above.
static func _phone_medium(p: GraphicsPreset) -> void:
	p.shadow_filter = RenderingServer.SHADOW_QUALITY_SOFT_LOW
	p.anisotropy = Viewport.ANISOTROPY_8X
	p.scaling_3d_scale = 0.85
	p.dynamic_resolution = true
	p.min_scaling_3d_scale = 0.7
	p.scaling_confirmed_on_device = true  # owner decision, not a device measurement: undo here if the iPhone looks soft


## Low on a phone (gap audit row 13): Low asked for 0.67 and dynamic resolution, but neither applied on a phone (scale
## unconfirmed), so the cheapest tier drew more pixels than Balanced at 0.85. Owner decision 2026-12-09, like
## _phone_medium: race 3D scale 0.8, not 0.67 (the 0.67 phone-profile frames looked smeared, PROGRESS lowdist), and
## dynamic resolution may step down only to 0.7 under load. Not a device measurement: undo here if the iPhone looks soft.
const PHONE_LOW_SCALE: float = 0.8
const PHONE_LOW_DYN_FLOOR: float = 0.7


static func _phone_low(p: GraphicsPreset) -> void:
	p.scaling_3d_scale = PHONE_LOW_SCALE
	p.min_scaling_3d_scale = PHONE_LOW_DYN_FLOOR
	p.scaling_confirmed_on_device = true  # owner decision, not a device measurement


## The 3D scale the renderer uses: the preset value on desktop or once confirmed on device, else 1.0. A desktop run with
## `-- --phone-profile` renders at the phone's scale too: the budget and look captures of the phone profile showed Low at
## 0.67 (soft, smeared facades) while an iPhone draws it at 1.0.
func effective_scale() -> float:
	return scale_on(not is_phone_profile())


## Root viewport positional shadow atlas size: the platform default (atlas_size, or atlas_size.mobile on a phone), halved on Low.
func positional_shadow_atlas_size() -> int:
	var base: int = int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/positional_shadow/atlas_size"))
	return base / 2 if positional_shadow_halved else base


## Same rule with the platform given: desktop (true) or a phone build (false).
func scale_on(desktop: bool) -> float:
	return scaling_3d_scale if (scaling_confirmed_on_device or desktop) else 1.0


## True for desktop builds. Phone builds wait for a device measurement before the preset scale applies.
static func is_desktop() -> bool:
	return not (OS.has_feature("mobile") or OS.has_feature("ios") or OS.has_feature("android"))


const PHONE_PROFILE_ARG: String = "--phone-profile"
static var _phone_profile: int = -1  ## -1 = not read yet, 0 = desktop detail, 1 = phone detail


## True when the world and the cars must keep the phone detail profile (LOD distances, prop ranges, parked cars, rival
## LODs): every phone build, and a desktop run started with `-- --phone-profile`. The iPhone budgets (High 450k
## primitives / 500 draws, Low 230k / 230) are measured on the desktop GPU with that flag; without it a desktop build
## may draw more than a phone does. Render scale follows it too (effective_scale); anti-aliasing follows is_desktop().
static func is_phone_profile() -> bool:
	if _phone_profile < 0:
		_phone_profile = 1 if OS.get_cmdline_user_args().has(PHONE_PROFILE_ARG) else 0
	return _phone_profile == 1 or not is_desktop()


## Tests only: 1 forces the phone profile, 0 the desktop profile, -1 reads the command line again.
static func set_phone_profile_for_test(value: int) -> void:
	_phone_profile = value
