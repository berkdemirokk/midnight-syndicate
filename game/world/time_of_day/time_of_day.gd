class_name TimeOfDay
extends RefCounted
## Time-of-day presets: DAY, SUNSET and NIGHT (docs/design/TIME_OF_DAY.md). One preset holds everything that changes
## with the light: sun, ambient, sky, fog, exposure, emissive strength of windows, neon and signs, street lamps, how wet
## the road is, rain, car fill and rim lights and headlights. NIGHT is the look the game shipped with: applying it
## changes nothing in the environment (the track's own exported values stay in charge; a track that sets night_env in
## TRACK_HOURS takes the moonlit night of _apply_night instead) and restores every material
## this class has scaled, so a night race after a day race in the same process is identical to a fresh one.
##
## Use: TimeOfDay.preset("day"). CityBuilder calls apply_environment / apply_lights / apply_materials while it builds,
## RaceScene reads the car, rain, headlight and road fields.

const DAY: String = "day"
const SUNSET: String = "sunset"
const NIGHT: String = "night"
const IDS: PackedStringArray = ["day", "sunset", "night"]
## water.gdshader defaults: the shipped night sea
const NIGHT_WATER: Dictionary = {"sky_fill": 0.0, "deep_colour": Color(0.016, 0.032, 0.040), "shallow_colour": Color(0.085, 0.130, 0.140), "far_roughness": 0.30, "swell_strength": 0.22}

const DAY_SKY: Shader = preload("res://world/time_of_day/day_sky.gdshader")
const MOON_SKY: Shader = preload("res://world/time_of_day/moon_night_sky.gdshader")
const WINDOW_SHADER: String = "res://world/materials/window_atlas.gdshader"
const WATER_SHADER: String = "res://world/materials/water.gdshader"
const NEON_SHADER: String = "res://shaders/neon.gdshader"
const DRY_CAST_NIGHT: Vector3 = Vector3(0.89, 1.01, 1.44)  ## the plain dry-road albedo cast (wet_asphalt.gdshader default)
const DRY_CAST_DAY: Vector3 = Vector3(0.96, 1.003, 1.075)  ## day dry-road albedo cast: only the scan's own warm tint (mean linear B/R 0.88), B/R 1.12; the 1.62 that also had to cancel the sun turned the shade navy
const DAY_SETT_ROUGH_MIN: float = 0.6  ## day: roughness floor of dry granite setts (A/B Taksim 2026-12-11: sun glare on 5.8 % of the road pixels -> 0.06 %)
const DAY_ROAD_BOUNCE: float = 0.8  ## day: bounce light on dry asphalt, a share of its own albedo as emission (wet_asphalt.gdshader bounce_fill): the shade has no GI and read near black
const DAY_SUN_NEUTRAL: float = 0.75  ## day: share of the sun's own warmth that dry asphalt cancels, in the direct light only (wet_asphalt.gdshader sun_neutral)
const ASPHALT_SHADER: String = "res://shaders/wet_asphalt.gdshader"
const FACADE_SHADER: String = "res://shaders/wet_facade.gdshader"
const PAVING_SHADER: String = "res://shaders/paving.gdshader"
const BASE_META: StringName = &"tod_base"
const SHADOW_BOX_NAME: String = "ShadowBox"
const SKYLINE_PREFIX: String = "M_Skyline"
## Standard materials that keep their emission whatever the hour (painted markings, tunnel stripe).
const KEEP_EMISSION: PackedStringArray = ["M_RoadPaint", "M_TunnelStripe", "M_CeilingStrip", "M_Signal_Red", "M_Aircraft_Red"]
## Light name prefixes (CityBuilder names lights "<source>_<index>").
const LAMP_PREFIXES: PackedStringArray = ["lamp_head_", "floodlight_", "wall_wash_", "string_light_", "ferry_pier_light_", "plaza_light_", "bay_crane_light_"]
## Lamp colour temperature by kind: the base colour is pulled 60 % toward it (sodium street heads, warm plaza and string bulbs, cooler floods).
const LAMP_TEMPS: Dictionary = {"lamp_head_": Color(1.0, 0.80, 0.60), "plaza_light_": Color(1.0, 0.86, 0.68), "string_light_": Color(1.0, 0.82, 0.58), "floodlight_": Color(0.82, 0.9, 1.0), "wall_wash_": Color(1.0, 0.88, 0.72)}
## ROAD TONE: the one table for how bright the asphalt is. Tune it here after looking at renders.
## hour -> preset class -> track scene file name part ("default" = every track not listed) -> LINEAR multiplier of the
## asphalt albedo (wet_asphalt.gdshader albedo_scale). 1.0 = the scan as it is (asphalt_02, mean albedo 0.114); real
## asphalt is 0.05 to 0.12. The old sRGB tint grew in the linear conversion (1.2 -> x1.52, Taksim x2.78, Maslak x3.87):
## the day road read as pale concrete.
##  * "high_medium" draws sun shadows; "low" draws none, so its whole road is sunlit and sits lower by day.
##  * sunset: never below 0.9 (0.60 read as a dark slab, CITY_TOD_AUDIT.md).
##  * night: the shipped look, equal to the old tint, but for Bogaz (see the row). Its "low" row is used on a wet night only;
##    a "low" value under the "high_medium" one doubles the sheen (road_low_night).
const ROAD_TONE: Dictionary = {
	"day": {
		# Restore lane 2 (2026-12-03, RTX 5060 Ti, tod_tracks day vs the 5beffe7b golden pairs, evidence/golden/restore2_road): the
		# 1.05 row read as pale grey concrete next to the dark grainy 5beffe7b road; 0.5 with scan_contrast 1.6 is dark asphalt
		# again with readable paint. Rejected: 0.75 / contrast 1.4 (Bogaz still grey), Low 0.45 / contrast 1.8 (no visible gain).
		# Bogaz 0.58 (final production, 2026-12-14): with the scan's olive hue pulled to grey (road_desat) 0.72 read pale, 0.64 still mid grey (108 of 255); mid-dark neutral grey.
		"high_medium": {"default": 0.5, "istanbul_bogaz": 0.58, "istanbul_taksim": 0.45, "istanbul_maslak": 0.5, "istanbul_nisantasi": 0.62},
		# 0.75 (x1.25, picked on a lavapipe Bogaz frame) washed every Low day road to pale concrete on the RTX frames
		# (gpu_verify 20261203_191912, Yildirim luma 62 -> 97). 0.5 with the day scan contrast (restore lane 2): grain, not concrete.
		# Bogaz 0.72 (round 2, 2026-12-11): the open sea-front road read charcoal next to the sunlit quay; mid-grey asphalt, still 0.082 albedo.
		"low": {"default": 0.5, "istanbul_maslak": 0.44, "istanbul_bogaz": 0.72, "istanbul_taksim": 0.45, "istanbul_dolapdere": 0.55, "istanbul_yildirim": 0.55},
	},
	# Bogaz 1.15 (final production, 2026-12-14): facing the low sun the lanes get little direct light and read charcoal.
	"sunset": {"high_medium": {"default": 1.0, "istanbul_bogaz": 1.15, "istanbul_yildirim": 1.15, "istanbul_dolapdere": 1.15, "istanbul_nisantasi": 1.15}, "low": {"default": 1.0}},
	# Bogaz Medium/High 2.5 (moonlit night_env, 2026-12-11): away from the lamps the wet road was pure black (0,0,0) under the
	# PostFx contrast, texture and lane lines lost; the lift shows the asphalt in the moonlight and deepens the lamp pools.
	# Yildirim, Nisantasi, Dolapdere 2.5 to 3 (2026-12-14, red team L-N2): same black mirror between the lamps, same cure, with the lamps'
	# glint held down (road_lamp_glint) and the stone kept in the damp parts (road_damp_albedo) in their night rows.
	# Bogaz Low 0.3185 -> 0.9: the 0.3185 answered the old flood lamps (a brown sheet); under the inverse-square lamps it left
	# the road beside the car at 7,10,17 of 255 with no grain. Still under the Medium/High row, so the Low sheen stays doubled.
	"night": {"high_medium": {"default": 1.0, "istanbul_bogaz": 2.5, "istanbul_maslak": 4.0, "istanbul_dolapdere": 3.0, "istanbul_yildirim": 3.0, "istanbul_nisantasi": 2.3, "istanbul_galata": 2.5}, "low": {"default": 1.0, "istanbul_bogaz": 0.9, "istanbul_galata": 0.8, "istanbul_nisantasi": 0.25, "istanbul_maslak": 0.6}},
}
## Painted markings (M_RoadPaint): sRGB grey per hour. Night is not listed: it keeps the authored value
## (WorldMaterialTuning.road_paint_albedo, 0.42), which by day sat at or below the asphalt, so the lines vanished.
const ROAD_PAINT: Dictionary = {"day": 0.58, "sunset": 0.58}  ## day 0.72 glared on the darker road (Bogaz A/B 2026-12-03); 0.58 is still >= 3x the asphalt
## Kerb (M_Curb): share of the tuned kerb lift per hour. Night is not listed: it keeps MaterialLibrary.KERB_TONE (0.7),
## which in sunlight made the kerb the brightest surface at street level, a white painted stripe along the road.
const KERB_TONE: Dictionary = {"day": 0.55, "sunset": 0.55}
const EVENING_BEAM: Dictionary = {"energy": 0.07, "range_m": 26.0, "cone_deg": 24.0, "edge": 1.8, "color": Color(1.0, 0.9, 0.74)}  ## the Bogaz sunset's beam: the stock one was a white night fan on the evening road
const EVENING_IRON: Color = Color(1.85, 1.72, 1.37)  ## worn steel, a little darker than the road; less blue, or the cool fill paints the covers navy
## The Low preset draws no sun shadows: the whole street is sunlit, and the fill that opens the shade on High washed it to a white
## noon. Less sun, less fill, a deeper gold and more contrast there ("low": fields for that preset only, for_track).
const EVENING_LOW: Dictionary = {"sun_color": Color(1.0, 0.80, 0.55), "sun_energy": 2.6, "ambient_energy": 1.1, "ambient_color": Color(0.66, 0.72, 0.86),
	"exposure": 1.0, "grade_contrast": 1.08, "grade_saturation": 1.06, "sett_albedo": 0.55}
## Golden hour of the narrow streets (2026-12-14): the Bogaz sunset's palette on streets that take the sun from the side. Their
## old rows put the stock orange sun (linear 1.0, 0.51, 0.18) through x1.2 saturation: burning walls, lime trees, a pink sky and
## black shade. Now: soft gold sun, blue-grey fill, a sky from cream at the horizon to a soft blue, neutral asphalt, no extra saturation.
const STREET_SUNSET_SKY: Dictionary = {"zenith_colour": Color(0.60, 0.59, 0.60), "horizon_colour": Color(0.69, 0.70, 0.72), "ground_colour": Color(0.25, 0.25, 0.28),
	"sun_colour": Color(1.0, 0.86, 0.6), "halo_energy": 0.1, "halo_power": 30.0, "band_energy": 0.0,
	"sunside_colour": Color(0.9, 0.67, 0.38), "sunside_low": Color(0.9, 0.57, 0.27), "sunside_top": Color(0.92, 0.84, 0.62),
	"sunside_amount": 0.3, "sunside_width": 1.2, "sunside_height": 0.34,
	"haze_colour": Color(0.72, 0.71, 0.70), "haze_amount": 0.2, "haze_height": 0.3,
	"cloud_cover": 0.38, "cloud_lit": Color(1.0, 0.86, 0.62), "cloud_shade": Color(0.62, 0.54, 0.58), "cloud_sun_add": 0.12}
## Evening pass (2026-12-14): the amber side of the street was not the sun but the lamp heads, which burned at their full night
## energy (18 to 36) beside the sunlit fronts. A tenth of it at sunset; the shade takes a cooler, stronger fill instead.
const STREET_SUNSET: Dictionary = {"sun_elevation_deg": 17.0, "sun_color": Color(1.0, 0.87, 0.69), "sun_energy": 2.7,
	"ambient_energy": 2.1, "ambient_sky_mix": 0.3, "ambient_color": Color(0.74, 0.76, 0.83),
	"fog_density": 0.35, "fog_color": Color(0.74, 0.75, 0.80), "fog_sky_affect": 0.08, "fog_sun_scatter": 0.15,
	"exposure": 1.2, "tonemap_white": 5.0, "grade_contrast": 1.0, "grade_saturation": 0.98, "glow_bloom": 0.03,
	"lamp_energy_scale": 0.1, "signal_light_scale": 0.2, "road_iron": EVENING_IRON, "headlights": EVENING_BEAM, "low": EVENING_LOW,
	"road_desat": 0.85, "road_dry_cast": Vector3(1.05, 1.0, 0.86), "road_sun_neutral": 1.2,
	"window_scale": 0.3, "neon_scale": 0.3, "sky": STREET_SUNSET_SKY}
## Warm dusk for the canyon streets that only show a sliver of sky (Maslak, Dolapdere; round 2 2026-12-15): the grey-beige
## STREET_SUNSET_SKY read as an overcast afternoon. A gradient from a gold horizon through peach to a dusk blue overhead.
const DUSK_STREET_SKY: Dictionary = {"zenith_colour": Color(0.40, 0.42, 0.58), "horizon_colour": Color(0.97, 0.72, 0.42), "ground_colour": Color(0.25, 0.22, 0.24),
	"sun_colour": Color(1.0, 0.80, 0.52), "halo_energy": 0.25, "halo_power": 18.0, "band_energy": 0.0,
	"sunside_colour": Color(0.92, 0.62, 0.36), "sunside_low": Color(0.92, 0.52, 0.24), "sunside_top": Color(0.90, 0.72, 0.52),
	"sunside_amount": 0.6, "sunside_width": 1.5, "sunside_height": 0.5,
	"haze_colour": Color(0.96, 0.72, 0.44), "haze_amount": 0.55, "haze_height": 0.8,
	"cloud_cover": 0.3, "cloud_lit": Color(1.0, 0.78, 0.56), "cloud_shade": Color(0.58, 0.50, 0.58), "cloud_sun_add": 0.12}
## Dolapdere shows a wider strip of sky: a gold horizon under a thin haze that turns to a deep dusk blue within the first 30 degrees (round 3 2026-12-15: 0.3 haze height kept the whole strip salmon).
const DUSK_OPEN_SKY: Dictionary = {"zenith_colour": Color(0.04, 0.09, 0.46), "horizon_colour": Color(1.0, 0.62, 0.26), "ground_colour": Color(0.25, 0.22, 0.24),
	"sun_colour": Color(1.0, 0.80, 0.52), "halo_energy": 0.25, "halo_power": 18.0, "band_energy": 0.0,
	"sunside_colour": Color(0.92, 0.62, 0.36), "sunside_low": Color(0.92, 0.52, 0.24), "sunside_top": Color(0.90, 0.72, 0.52),
	"sunside_amount": 0.12, "sunside_width": 1.5, "sunside_height": 0.5,
	"haze_colour": Color(0.96, 0.70, 0.40), "haze_amount": 0.5, "haze_height": 0.1,
	"cloud_cover": 0.2, "cloud_lit": Color(1.0, 0.78, 0.56), "cloud_shade": Color(0.58, 0.50, 0.58), "cloud_sun_add": 0.12}
## Nisantasi: STREET_SUNSET with the sun turned behind the start straight (azimuth 172: 100 stood square to the street, so the
## whole boulevard lay in shade and read brown) and a brighter exposure under its tree crowns.
const NISANTASI_SUNSET: Dictionary = {"sun_elevation_deg": 21.0, "sun_azimuth_deg": 172.0, "sun_color": Color(1.0, 0.87, 0.69), "sun_energy": 3.8,
	"ambient_energy": 2.5, "ambient_sky_mix": 0.3, "ambient_color": Color(0.76, 0.77, 0.83),
	"fog_density": 0.35, "fog_color": Color(0.74, 0.75, 0.80), "fog_sky_affect": 0.08, "fog_sun_scatter": 0.15,
	"exposure": 1.42, "tonemap_white": 5.0, "grade_contrast": 1.0, "grade_saturation": 0.96, "glow_bloom": 0.03,
	"lamp_energy_scale": 0.1, "signal_light_scale": 0.2, "road_iron": EVENING_IRON, "headlights": EVENING_BEAM, "low": EVENING_LOW,
	"road_desat": 0.85, "road_dry_cast": Vector3(1.05, 1.0, 0.86), "road_sun_neutral": 1.2,
	"window_scale": 0.3, "neon_scale": 0.3, "sky": STREET_SUNSET_SKY}
## Maslak: STREET_SUNSET under its own sun height and asphalt grain; the stock orange sun and x1.2 saturation browned the glass towers.
const MASLAK_SUNSET: Dictionary = {"sun_elevation_deg": 14.0, "sun_azimuth_deg": 165.0, "sun_color": Color(1.0, 0.76, 0.5), "sun_energy": 3.2,
	"ambient_energy": 2.1, "ambient_sky_mix": 0.3, "ambient_color": Color(0.74, 0.76, 0.83),
	"fog_density": 0.35, "fog_color": Color(0.74, 0.75, 0.80), "fog_sky_affect": 0.08, "fog_sun_scatter": 0.15,
	"exposure": 1.28, "tonemap_white": 5.0, "grade_contrast": 1.02, "grade_saturation": 0.98, "glow_bloom": 0.03,
	"lamp_energy_scale": 0.1, "signal_light_scale": 0.2, "road_iron": EVENING_IRON, "headlights": EVENING_BEAM, "low": EVENING_LOW,
	"road_desat": 0.85, "road_dry_cast": Vector3(1.05, 1.0, 0.86), "road_sun_neutral": 1.2, "road_tile_scale": 0.7,
	"window_scale": 0.3, "neon_scale": 0.3, "sky": DUSK_STREET_SKY}
## Dolapdere sunset (round 2 2026-12-15): STREET_SUNSET under a lower sun from behind-right and the warm dusk sky; the beige haze had no sun, no gradient.
const DOLAPDERE_SUNSET: Dictionary = {"sun_elevation_deg": 13.0, "sun_azimuth_deg": 150.0, "sun_color": Color(1.0, 0.80, 0.60), "sun_energy": 2.9,
	"ambient_energy": 2.1, "ambient_sky_mix": 0.3, "ambient_color": Color(0.74, 0.76, 0.83),
	"fog_density": 0.35, "fog_color": Color(0.74, 0.75, 0.80), "fog_sky_affect": 0.08, "fog_sun_scatter": 0.15,
	"exposure": 1.2, "tonemap_white": 5.0, "grade_contrast": 1.0, "grade_saturation": 0.98, "glow_bloom": 0.03,
	"lamp_energy_scale": 0.1, "signal_light_scale": 0.2, "road_iron": EVENING_IRON, "headlights": EVENING_BEAM, "low": EVENING_LOW,
	"road_desat": 0.85, "road_dry_cast": Vector3(1.05, 1.0, 0.86), "road_sun_neutral": 1.2,
	"window_scale": 0.3, "neon_scale": 0.3, "sky": DUSK_OPEN_SKY}
## Taksim sunset (feel pass 2026-12-08, owner: bright and open, not a dark canyon): the sun high enough to light the street floor
## between the 25 m fronts. The setts sit darker: the old pale brown sheet carried a white blob under each lamp.
## Evening pass (2026-12-14): azimuth 100 stood square to the avenue and left both fronts and the road in shade; from behind (150) the
## sun rakes down the right-hand fronts and stands ahead on the way back. road_dry_cast: the night cast turned the setts navy.
const TAKSIM_SUNSET: Dictionary = {"sun_elevation_deg": 22.0, "sun_azimuth_deg": 150.0, "sun_color": Color(1.0, 0.87, 0.69), "sun_energy": 3.8,
	"ambient_energy": 2.4, "ambient_sky_mix": 0.3, "ambient_color": Color(0.72, 0.77, 0.88),
	"fog_density": 0.35, "fog_color": Color(0.74, 0.75, 0.80), "fog_sky_affect": 0.08, "fog_sun_scatter": 0.15,
	"exposure": 1.34, "tonemap_white": 5.0, "grade_contrast": 1.0, "grade_saturation": 1.04, "glow_bloom": 0.03,
	"lamp_energy_scale": 0.1, "signal_light_scale": 0.2, "road_iron": EVENING_IRON, "headlights": EVENING_BEAM, "low": EVENING_LOW,
	"road_dry_cast": Vector3(1.02, 1.0, 0.95), "road_sun_neutral": 0.8, "sett_albedo": 0.7, "sett_contrast": 1.2, "road_lamp_glint": 0.2, "road_lamp_rough_min": 0.45,
	"window_scale": 0.3, "neon_scale": 0.3, "sky": STREET_SUNSET_SKY}
## Track scene file name part -> hour -> fields that differ from the shared preset (for_track; "sky" merges into sky_params).
## Bogaz day: the open sea front took the shared street-canyon haze and exposure and read washed out (gpu_verify 20261202_075736).
## Taksim day: the deep avenue left the facades and road in flat shade; a higher sun and more sky fill open it up.
const TRACK_HOURS: Dictionary = {
	# Halfway back from 0.94 / fog 0.3 / zenith 0.05,0.21,0.62 / clouds 0.3: that grade made the frame dark and dull with a
	# heavy blue sky and almost no clouds (gpu_verify 20261203_191912).
	# Bogaz feel pass (lead 2026-12-08, first race at sunset): day higher warm sun, warm fill, less haze, more saturation;
	# sunset golden, not the brown haze (fog 0.45 / grade 1.05 read muddy on the Low phone frames). road_tile_scale 0.7:
	# asphalt_02 at 4 m drew gravel-sized grain next to the car at 170-200 km/h (scan is 3 m; 2.8 m is about real size).
	# Day sky and depth (2026-12-10, GPU baseline bogaz_day_low: a plain navy-to-pale gradient, the far shore as sharp as the street):
	# a lighter zenith, a cumulus bank on the horizon, more broken cloud, fog end 1400 -> 1000 m and density 0.35 -> 0.45 so the
	# far shore and the bridge sit in haze, contrast 1.12 -> 1.18. Sun from the sea side (azimuth 130 -> 22, elevation 42 -> 38): at 130
	# it stood behind the land-side row, so on Low (no sun shadows) every front the driver sees was lit by flat sky fill alone.
	# Now the fronts take the sun and the cross faces stay in shade; exposure 1.1 -> 0.96, sun 3.5 -> 3.0 and fill 1.2 -> 1.0 hold the lit cream walls
	# (1.0 / 3.2 still speckled the white fronts with clipped texels).
	# Crisp afternoon (round 2, 2026-12-11, bogaz_day_low: flat and hazy, pale bridge, grey far mosque, charcoal road). The start
	# heading is about 83 degrees and the capture stretch runs toward +z, so azimuth 30 stands over the sea, a little behind the
	# chase camera: the land fronts take the sun, the ends that look back at the camera keep a lit cool shade. 15 put the near
	# mosque's road faces on the terminator (near black under the cooler fill, quay view), 110 put the fronts in shade.
	# Sun 2.8 -> 3.0 on fill 1.0 -> 0.9: the shade side reads. Lighter cloud bellies: 0.62 grey read as smudges under the HUD.
	# Fog 0.45 / 1000 m -> 0.3 / 1600 m: the mosque and the towers stay readable, the haze still grows with distance.
	"istanbul_bogaz": {"day": {"sett_weathering": 0.45, "exposure": 0.95, "fog_density": 0.3, "fog_aerial": 0.45, "fog_end_m": 1600.0, "grade_contrast": 1.08, "grade_saturation": 1.18, "road_vertical_streak": 1.0,
		# Final production (2026-12-14): the asphalt was green-grey noise in the low chase view. The scan's hue goes to grey, its
		# grain contrast 1.6 -> 1.3 and the sun's warmth is cancelled on the road almost entirely: neutral mid-dark asphalt.
		"road_desat": 0.85, "road_dry_cast": Vector3(0.978, 1.0, 1.03), "road_sun_neutral": 0.9, "road_scan_contrast": 1.3,
		"sun_elevation_deg": 40.0, "sun_azimuth_deg": 30.0, "sun_color": Color(1.0, 0.93, 0.82), "sun_energy": 3.0, "ambient_energy": 1.1, "ambient_color": Color(0.86, 0.89, 0.96), "road_tile_scale": 0.7,
		"sky": {"zenith_colour": Color(0.06, 0.25, 0.70), "horizon_colour": Color(0.6, 0.74, 0.9), "haze_amount": 0.5, "cloud_cover": 0.4, "cloud_shade": Color(0.74, 0.8, 0.9), "cloud_edge": 0.1, "cloud_flatten": 0.4, "cloud_scale": 2.0,
			"bank_amount": 0.9, "bank_height": 0.3, "halo_power": 110.0, "halo_energy": 0.4}},  # halo 30 / 0.5 washed a third of the sky white where the camera faces the sun (shore view)
		# Golden hour (final production, 2026-12-14). The old sunset was one pink-orange wash: an orange horizon ring and band
		# under a 20 degree halo, a saturated orange sun (sRGB 1.0, 0.74, 0.46 is linear 1.0, 0.51, 0.18) behind the camera, warm
		# fill and a warm grade on top. Now the sun stands low over the strait AHEAD of the start straight (start heading 83,
		# the straight runs toward +z: azimuth -70 is 13 degrees left of the road, elevation 8), so the chase camera sees the
		# disc and the road carries its one specular streak. Warm key, cool blue-grey fill (little sky radiance: the sky's own
		# mean is warm), a sky that is blue-violet overhead and warm only on the sun's side, neutral asphalt (hue to grey, a cast
		# that undoes the blue fill, the sun's warmth mostly cancelled in the diffuse light; the specular streak keeps it).
		# What the capture passes taught: orange mixed into blue passes through pink, and lobes that sum to 3 around the disc
		# are a white blob, so the warm sector is three stops (day_sky.gdshader sunside_*) under weak lobes; the ACES curve turns
		# any pale warm colour to cream, so the stops are deep (linear 0.79, 0.41, 0.12 reads as gold on screen).
		"sunset": {"sun_elevation_deg": 8.0, "sun_azimuth_deg": -70.0, "sun_color": Color(1.0, 0.82, 0.58), "sun_energy": 3.2,
			"ambient_energy": 1.2, "ambient_sky_mix": 0.3, "ambient_color": Color(0.64, 0.70, 0.86),
			"fog_density": 0.3, "fog_color": Color(0.70, 0.72, 0.80), "fog_sky_affect": 0.08, "fog_aerial": 0.7, "fog_sun_scatter": 0.15,
			"exposure": 1.0, "tonemap_white": 5.0, "grade_contrast": 1.08, "grade_saturation": 1.0, "glow_bloom": 0.03,
			"sett_albedo": 0.58, "sett_contrast": 1.0, "road_tile_scale": 0.7,  # setts 0.45 / 1.35 until 2026-12-14: black in the shaded street, every joint sharp at speed
			# road_specular 0.42 -> 0.12 (the Fresnel term goes with its square: about a twelfth): at 0.42 the sun's streak
			# clipped to white over 3 % of the frame; at 0.1 the lanes facing the sun lost their sheen and read navy (29, 33, 51).
			# road_sun_neutral 1.6: the shader scales it by the dry share (0.6 here), so
			# 1.0 left 40 % of the sun's orange in the sunlit lanes (R/B 1.3 beside the streak); the product is capped at 1.
			"road_desat": 0.85, "road_dry_cast": Vector3(0.97, 1.01, 0.97), "road_sun_neutral": 1.6, "road_wetness": 0.4, "road_specular": 0.12, "road_normal": 0.25,
			"road_damp_albedo": 0.55, "road_damp_rough": 0.24,
			"window_scale": 0.3, "neon_scale": 0.3,
			"headlights": {"energy": 0.07, "range_m": 26.0, "cone_deg": 24.0, "edge": 1.8, "color": Color(1.0, 0.9, 0.74)},  # a fifth of the night beam: the low sun still lights the road
			# Clouds golden with a blue-grey shade (peach over the blue read lavender), a little thinner than the stock sunset.
			"sky": {"zenith_colour": Color(0.19, 0.27, 0.56), "horizon_colour": Color(0.60, 0.67, 0.82), "ground_colour": Color(0.25, 0.25, 0.28),
				"sun_colour": Color(1.0, 0.86, 0.6), "sun_disk_cos": 0.99992, "sun_disk_energy": 20.0, "halo_energy": 0.16, "halo_power": 40.0,
				"glow_energy": 0.8, "glow_power": 420.0, "band_energy": 0.0,  # 0.35 at 700: the disc was a hard white circle cut out of the sky
				"sunside_colour": Color(0.9, 0.67, 0.38), "sunside_low": Color(0.9, 0.57, 0.27), "sunside_top": Color(0.92, 0.84, 0.62),  # 0.94 red clipped the band to 255 beside the sun
				"sunside_amount": 1.0, "sunside_width": 4.0, "sunside_height": 0.3,
				"haze_colour": Color(0.9, 0.72, 0.55), "haze_amount": 0.25, "haze_height": 0.035,
				"cloud_cover": 0.38, "cloud_lit": Color(1.0, 0.86, 0.58), "cloud_shade": Color(0.42, 0.47, 0.58), "cloud_sun_add": 0.12}},
		# Ortakoy night (concept 01_Ortakoy_Bogaz, 2026-12-10): the track's own night was an even orange wash under a flat violet sky
		# (GPU baseline bogaz_night_low). Moon ahead over the strait, cool ambient, glow_bloom 0.14 -> 0.02 (it veiled the whole
		# frame), white 1.6 so lit walls keep their colour, lamps on inverse-square decay: warm pools with dark between them.
		# Contrast 1.03, written on Low only (_apply_night): 1.09 mapped every display value under 0.04 to pure black (the Low road next
		# to the car), and with PostFx on top the Medium/High road fell to black in front of the car.
		# Moon at 12.5 degrees: at 21 it sat under the HUD's top scrim (race_hud TOP_SCRIM_PX), which drew the disc flat grey.
		# Round 2 (GPU review): moon light 0.5 -> 0.35 and near vertical (white walls read as flat pale blue sheets), fill a little
		# less blue and x1.6. Lamps: energy 3.5 -> 2.4 on 0.8 of the range (the quay paving was lit edge to edge). Low road: the baked
		# lamp pool was one 20 m brown sheet under the chase camera: half its strength on a 6.5 m radius, and the cool sky
		# sheen 0.35 -> 0.65 fills the dark between the pools (its colour is an sRGB uniform: at 0.35 it was about 0.005 linear, invisible;
		# 1.1 turned the far road pale grey-blue, a daylight road).
		"night": {"night_env": true, "sun_elevation_deg": 12.5, "sun_azimuth_deg": -60.0, "sun_color": Color(0.62, 0.74, 1.0), "sun_energy": 0.35,
			"ambient_color": Color(0.12, 0.16, 0.27), "ambient_energy": 1.6, "exposure": 1.0, "tonemap_white": 1.6, "grade_contrast": 1.03, "grade_saturation": 0.94,  # 1.06 on top of the track and PostFx grades (x1.28 in all) pushed every lit wall to orange
			"glow_threshold": 1.2, "glow_bloom": 0.02, "fog_color": Color(0.03, 0.055, 0.12), "fog_density": 0.3, "fog_aerial": 0.5, "fog_begin_m": 120.0, "fog_end_m": 1400.0,
			# Lamp pools on the road (pass 3): the inverse-square heads lit a 4 m spot each and left the lanes between them at
			# 20 of 255. Decay 1.6 and nearly the built range (17 m, still under it: the light budget was counted there) reach the far lane (about 2.3 times the light 9 m out, 1.3 times on the
			# wall 3 m behind the post); the heads are warm white (about 3300 K), not the kit's sodium orange.
			"headlights": {"energy": 0.9, "range_m": 34.0, "cone_deg": 24.0, "edge": 1.6, "pool": 2.6, "color": Color(1.0, 0.9, 0.74)},  # stock 40 a lamp over 32 degrees: a white disc on the damp road in the chase view
			"lamp_energy_scale": 2.6, "lamp_attenuation": 1.6, "lamp_range_scale": 0.95, "lamp_tint": Color(1.0, 0.85, 0.68), "lamp_pool_scale": 0.5, "lamp_pool_radius_m": 6.5, "road_sheen": 0.65,
			# Keep the quay lamps crisp in puddles but scatter them across damp aggregate.
			# Final production (2026-12-14): the road was a black mirror. The damp film keeps over half of the albedo (0.3) and is
			# rougher (0.2 -> 0.4), so the aggregate and the paint show under the lamps and reflections spread and dim; the mirror
			# 1.25 -> 0.8 is clearly dimmer than its sources, its taps also step sideways and the stones scatter it further (every
			# lit window kept a crisp outline in the road), and fewer pools hold standing water. road_lamp_glint 0.3 and
			# road_lamp_rough_min 0.4 (the film's own roughness): each lamp head drew a wide streak clipped to white, as bright
			# as the lamp itself; at 0.3 alone its core in the polished patches still clipped.
			"road_reflection": 0.8, "road_damp_reflect": 0.52, "road_reflection_smear": 0.03,
			"road_broken_film": true, "road_streak_length": 0.25, "road_streak_gain": 0.78, "road_streak_threshold": 0.5,
			"road_streak_saturation": 1.25,
			"road_damp_albedo": 0.55, "road_damp_rough": 0.4, "road_pool_bias": 0.08, "road_lamp_glint": 0.3, "road_lamp_rough_min": 0.4,
			"road_reflection_spread": 0.012, "road_reflection_grain": 0.11,
			# Fine tune (2026-12-14): the wet patches stay as they are. Between them the road is drier (film share 0.6 -> 0.44 of
			# the wet patches': rougher, lighter, 0.38 instead of 0.55 of their mirror) and its aggregate stands out (grain
			# contrast and tilt x1.4 there): a clearer step in roughness and texture between dry and wet, no more mirror.
			"road_damp_patchiness": 0.62, "road_dry_micro": 0.4,
			"road_streak_break": 0.48, "road_puddle_variety": 0.65, "road_wet_ripple": 0.5, "night_sky": {}}},
	# Istanbul nights (lead review 2026-12-07): at the default mirror (2.4) the bright shop windows and facades drew hard
	# gold bars on the wet road near the camera on High (Nisantasi, Yildirim, Dolapdere, nc_before). Maslak's 1.3/0.42
	# with a wider smear, shorter and dimmer bold streaks (length 0.6, gain 1.4 from 2.5-2.8, threshold 0.62) and
	# road_streak_break 0.85 keep soft, broken coloured streaks like the concepts, not columns (pass 3 sheet, 2026-12-08).
	# Taksim day (feel pass 2026-12-08): high warm sun down the 20 m street, warm fill, saturated grade, thinner haze.
	# Round 2 (2026-12-11): the frame read flat and pale: a lower sun models the fronts, less fill and haze, more contrast.
	# Final production (2026-12-14), the Bogaz night rules where they are a table value. Taksim: a smaller, softer, warmer
	# beam (the stock one drew a white disc on the wet setts) and saturation 1.12 -> 1.04 (the lit fronts read orange).
	# road_lamp_glint 0.25, road_lamp_rough_min 0.42, road_wet_ripple 0.5 -> 0.15 (2026-12-14): the shop lights next to the car drew one
	# clipped white streak on the wet setts and the moon a blue-white disc that the ripple cut into zebra lines (road_moon_glint 0.2).
	# road_damp_albedo 0.8: with those blobs gone the setts between the reflections were black; now the stone itself shows.
	"istanbul_taksim": {"night": {"road_lamp_glint": 0.25, "road_lamp_rough_min": 0.42, "road_moon_glint": 0.2, "road_damp_albedo": 0.8, "headlights": {"energy": 0.55, "range_m": 24.0, "cone_deg": 28.0, "edge": 1.5, "color": Color(1.0, 0.9, 0.74)}, "road_specular": 0.4, "road_streak_break": 0.85, "road_reflection": 0.55, "road_vertical_streak": 0.0, "road_damp_reflect": 0.42, "road_reflection_smear": 0.022, "exposure": 0.92, "grade_contrast": 1.12, "grade_saturation": 1.04, "road_streak_length": 0.5, "road_streak_saturation": 1.6, "road_streak_gain": 1.2, "road_streak_threshold": 0.76, "road_puddle_variety": 0.3, "road_wet_ripple": 0.15,
		# 2026-12-14: the moonlit night of Galata; before it (ambient 0.4 of the track's own night) the setts beside the car were pure black.
		"night_env": true, "sun_elevation_deg": 30.0, "sun_azimuth_deg": 180.0, "sun_color": Color(0.56, 0.66, 0.85), "sun_energy": 0.9,
		"ambient_color": Color(0.15, 0.16, 0.22), "ambient_energy": 2.4, "glow_threshold": 1.0, "fog_color": Color(0.063, 0.102, 0.18),
		"night_sky": {"zenith_colour": Color(0.02, 0.035, 0.13), "horizon_colour": Color(0.07, 0.1, 0.22), "glow_colour": Color(0.22, 0.14, 0.1), "glow_height": 0.05,
			"cloud_cover": 0.3, "cloud_dark": Color(0.1, 0.13, 0.25), "cloud_lit": Color(0.17, 0.21, 0.36), "lining_energy": 0.3}}, "day": {"sun_elevation_deg": 46.0, "sun_azimuth_deg": 150.0, "sun_color": Color(1.0, 0.88, 0.7), "sun_energy": 3.6, "ambient_energy": 1.5, "ambient_sky_mix": 0.45, "ambient_color": Color(0.82, 0.85, 0.90), "exposure": 1.06, "grade_contrast": 1.0, "grade_saturation": 1.26, "fog_color": Color(0.93, 0.88, 0.8), "fog_density": 0.2, "road_vertical_streak": 1.0, "sett_albedo": 0.36, "sett_contrast": 1.16, "sett_weathering": 0.55, "road_specular": 0.04},
		"sunset": TAKSIM_SUNSET},
	"istanbul_nisantasi": {"night": {"road_lamp_glint": 0.3, "road_lamp_rough_min": 0.4, "road_moon_glint": 0.3, "road_damp_albedo": 0.9, "headlights": {"energy": 0.45, "range_m": 24.0, "cone_deg": 26.0, "edge": 1.6, "color": Color(1.0, 0.9, 0.74)}, "road_streak_break": 0.85, "road_reflection": 1.2, "road_damp_reflect": 0.62, "road_specular": 0.5, "road_reflection_smear": 0.022, "road_streak_length": 0.6, "road_streak_saturation": 1.6, "road_streak_gain": 0.9, "road_streak_threshold": 0.76, "road_puddle_variety": 0.3, "road_wet_ripple": 0.4, "impostor_lift": 0.0, "impostor_scale": 0.62, "impostor_glow": 0.6,
		# Wet Low road (round 3, 2026-12-11, nisantasi_night_low: dry brown asphalt; concept 05 is dark wet asphalt with red and warm
		# reflections): ROAD_TONE low 0.25 (fix round, 0.4 still read brown) under the 1.0 row darkens the lamp-lit binder and doubles the sheen, the baked road lamp pools
		# (CityBuilder LampPools_*, an additive brown sheet at each kerb) drop to a third, a wetter damp film, a full specular for the lamp
		# glints and a stronger sky sheen (0.5, doubled on Low) so the dark film reads wet, not matte.
		"lamp_pool_scale": 0.35, "road_sheen": 0.5, "road_puddles": 1.5,  # fix round: standing water 1.5 (sharper streaks)
		# Night sky (fix round, 2026-12-11): the track sky read flat black-brown; concept 05 is a muted navy night with grey cloud.
		# night_env swaps in the moon sky as on Galata and Yildirim; the rest repeats the track's own night (ambient, glow, fog, moon).
		"night_env": true, "sun_elevation_deg": 30.0, "sun_azimuth_deg": 180.0, "sun_color": Color(0.56, 0.66, 0.85), "sun_energy": 0.8,
		"ambient_color": Color(0.2, 0.2, 0.25), "ambient_energy": 2.5, "glow_threshold": 1.25, "fog_color": Color(0.063, 0.102, 0.18), "fog_begin_m": 200.0, "fog_end_m": 1100.0,
		"night_sky": {"zenith_colour": Color(0.07, 0.09, 0.26), "horizon_colour": Color(0.17, 0.18, 0.34), "glow_colour": Color(0.24, 0.15, 0.12), "glow_height": 0.05,
			"cloud_cover": 0.4, "cloud_dark": Color(0.22, 0.23, 0.36), "cloud_lit": Color(0.3, 0.31, 0.45), "lining_energy": 0.3}},
		# Nisantasi day and sunset (owner after the iPhone test, 2026-12-08: bright, warm, saturated): warm afternoon sun over the
		# widened boulevard, warm-neutral fill instead of the cool one, a clear deep sky
		"day": {"road_desat": 0.85, "ambient_color": Color(0.82, 0.85, 0.90), "road_vertical_streak": 1.0, "sun_elevation_deg": 46.0, "sun_energy": 3.6,
			"sun_color": Color(1.0, 0.9, 0.74), "ambient_energy": 2.1, "ambient_sky_mix": 0.4, "exposure": 1.65, "grade_contrast": 1.03,
			"grade_saturation": 1.16, "fog_density": 0.4, "sky": {"zenith_colour": Color(0.05, 0.23, 0.7), "horizon_colour": Color(0.74, 0.82, 0.92),
				"haze_amount": 0.35, "cloud_cover": 0.32}},
		"sunset": NISANTASI_SUNSET},
	# Maslak night: the lit shop fronts on both sides turned the wet road into a full mirror under the car at 2.4
	# (tod_tracks maslak_night High, 2026-12-07); 1.6 still read as a mirror; 1.3 keeps the streaks and puddle glints, the asphalt reads again.
	# Maslak night damp road: 0.55 spread the lit-facade mirror over the whole lane as a milky sheet (before frame, 2026-12-07);
	# 0.42 (day/sunset value) keeps the mirror on the puddles and the streaks.
	# Maslak feel pass (2026-12-08): the tower canyon read dark and cool by day and at sunset on the Low phone frames;
	# a higher sun reaches the street, warm fill lifts the shaded glass, finer asphalt grain (see Bogaz).
	# Maslak art pass (2026-12-11): the Low day road read as a pale flat slab; ROAD_TONE low 0.44 (the real-asphalt floor) and
	# scan contrast 1.6 give dark grainy asphalt (1.75 and 2.0 pushed the scan's olive tint); road_specular 0.12 and ambient 1.25 (was 1.45) take the pale lift off it.
	# Round 2 (2026-12-11, maslak_day_low): the road still read pale and olive (93-100 grey, blue under red) and the glass skyline
	# hazy. A near-neutral sun and a cool fill take the olive off the asphalt, sun 3.5 -> 3.3, ambient 1.25 -> 0.95, specular 0.12 -> 0.04, exposure 1.1 and contrast 1.2 darken
	# it at the ROAD_TONE floor; a deeper zenith and thinner haze give the glass a blue sky to mirror instead of a white one.
	# Fix round: scan contrast 1.6 -> 1.4, the coarse cracks showed at full contrast (the scan's mean is above 0.10, so it also darkens a little).
	"istanbul_maslak": {"day": {"road_desat": 0.85, "sun_elevation_deg": 56.0, "sun_color": Color(1.0, 0.95, 0.88), "sun_energy": 3.3, "ambient_energy": 1.8, "ambient_color": Color(0.84, 0.87, 0.93),
		"exposure": 1.3, "grade_contrast": 1.1, "grade_saturation": 1.16, "fog_density": 0.28, "road_tile_scale": 0.7, "road_scan_contrast": 1.4, "road_specular": 0.04,
		"sky": {"zenith_colour": Color(0.04, 0.2, 0.66), "horizon_colour": Color(0.66, 0.78, 0.92), "haze_amount": 0.3, "cloud_cover": 0.3}},
		"sunset": MASLAK_SUNSET,
		# Round 3 (2026-12-11, maslak_night_low): the Low night road read dry. ROAD_TONE low 0.6 (under the Medium/High 1.0) doubles
		# the wet sheen as on Galata and darkens the wet asphalt, road_sheen 0.35 -> 0.5 lifts the film between the lamp and shop
		# streaks and road_puddles 1.5 lays more standing water (sharper streaks); sheen 0.8 with specular 1.0 turned the road pale
		# blue-grey. The longer, brighter Low streaks come from MaslakDress (road_light_gain / spread on the wet film).
		# Final production (2026-12-14): the road was a black mirror outside the beam. Mirror 1.3 -> 1.0, and the damp film
		# keeps half of the asphalt's tone and is rougher (0.3 / 0.2), so the aggregate shows between the shop streaks.
		"night": {"headlights": {"energy": 0.55, "range_m": 30.0, "cone_deg": 24.0, "edge": 1.6, "color": Color(1.0, 0.9, 0.74)}, "road_specular": 0.4, "road_streak_break": 0.85, "road_reflection": 1.0, "road_damp_albedo": 0.9, "road_damp_rough": 0.32, "road_damp_reflect": 0.42, "road_vertical_streak": 1.0, "road_streak_length": 0.6, "road_streak_saturation": 1.5, "road_streak_gain": 1.4, "road_streak_threshold": 0.62, "road_puddle_variety": 0.3, "road_wet_ripple": 0.4, "road_sheen": 1.0, "road_puddles": 1.5,
		# Final production (2026-12-14, finding L1): the track's own night left the far road pure black (median 0.6 of 255, 12 of the 73 career events).
		# The moonlit night of Galata and Bogaz lights it; the track's ambient energy (1.9) now acts on a cool moon colour and a deep navy sky.
		"night_env": true, "sun_elevation_deg": 30.0, "sun_azimuth_deg": 180.0, "sun_color": Color(0.56, 0.66, 0.85), "sun_energy": 1.0,
		"ambient_color": Color(0.17, 0.18, 0.24), "ambient_energy": 3.2, "glow_threshold": 1.2, "fog_color": Color(0.063, 0.102, 0.18),
		"night_sky": {"zenith_colour": Color(0.02, 0.035, 0.13), "horizon_colour": Color(0.07, 0.1, 0.22), "glow_colour": Color(0.22, 0.14, 0.1), "glow_height": 0.05,
			"cloud_cover": 0.3, "cloud_dark": Color(0.1, 0.13, 0.25), "cloud_lit": Color(0.17, 0.21, 0.36), "lining_energy": 0.3}}},
	# Galata night: wet cobbles that take long warm and red streaks from the lamps and the tail-lights (concept 02_Galata).
	# The cobble albedo is darker than the asphalt default (ROAD_TONE night row), the planar mirror is stronger than Maslak's
	# but not a full mirror (the lit facades on both sides), and the walls are wetter so they darken and gloss.
	# Galata day (concept pass 2026-12-11): the pale setts glared beige-white under the sun next to the car; darker, grainier granite.
	# Sunset (2026-12-14): the golden hour of the other streets. The stock orange sun and a pink sky burned the brick fronts and the cars orange.
	# Raking sunlight across the shop row, cool paving in shade and a softer skyline behind the tower.
	"istanbul_galata": {"sunset": STREET_SUNSET, "day": {"sett_albedo": 0.30, "sett_contrast": 1.08, "sett_weathering": 0.64,
		"sun_azimuth_deg": 108.0, "sun_elevation_deg": 40.0, "sun_color": Color(1.0, 0.87, 0.71),
		"grade_saturation": 0.94, "grade_contrast": 1.03, "ambient_color": Color(0.68, 0.77, 0.93),
		"ambient_energy": 1.15, "fog_begin_m": 38.0, "fog_end_m": 850.0, "fog_color": Color(0.78, 0.83, 0.89),
		"exposure": 1.01, "sky": {"cloud_cover": 0.52}}, "night": {"road_lamp_glint": 0.3, "road_lamp_rough_min": 0.4, "road_moon_glint": 0.3, "road_damp_albedo": 0.9, "road_streak_break": 0.85, "road_reflection": 1.0, "road_damp_reflect": 0.42, "road_reflection_smear": 0.022, "road_specular": 0.75, "wall_wet_if_rain": 1.3,
		# Final production (2026-12-14): a smaller, weaker, warmer beam (the stock one was a white disc on the wet setts) and
		# saturation 1.0 -> 0.92 (the lit fronts read orange). Streak gain 1.4 -> 0.7: without the disc over them the long
		# streaks of the small lights showed as thin bright lines across the setts.
		"headlights": {"energy": 0.45, "range_m": 24.0, "cone_deg": 26.0, "edge": 1.6, "color": Color(1.0, 0.9, 0.74)}, "grade_saturation": 0.92, "road_streak_length": 0.6, "road_streak_saturation": 1.6, "road_streak_gain": 0.7, "road_streak_threshold": 0.9, "road_puddle_variety": 0.3, "road_wet_ripple": 0.3,
		# Night sky (round 3, 2026-12-11, galata_night_low: a bright mid-blue sky over the tower; concept 02 is a deep blue-black night
		# with a glow only on the horizon). night_env swaps in the moon sky; the rest repeats the track's own night (ambient, glow
		# threshold, fog colour, moon colour and energy) so only the sky changes. The moon stands behind the chase camera.
		# 2026-12-14: moon 0.4 -> 0.9, ambient 0.8 -> 2.4 of a lighter blue, and the other districts' damp road: it was pure black between the lamps.
		"night_env": true, "sun_elevation_deg": 30.0, "sun_azimuth_deg": 180.0, "sun_color": Color(0.56, 0.66, 0.85), "sun_energy": 0.9,
		"ambient_color": Color(0.15, 0.16, 0.22), "ambient_energy": 2.4, "glow_threshold": 1.0, "fog_color": Color(0.063, 0.102, 0.18),
		# Fix round: the moon stands behind the camera, so every visible cloud took cloud_dark x0.55 and read as black smoke holes;
		# grey-blue cloud above the zenith value and less cover give the concept's city-lit cloud over a royal-blue night.
		"night_sky": {"zenith_colour": Color(0.02, 0.035, 0.13), "horizon_colour": Color(0.07, 0.1, 0.22), "glow_colour": Color(0.22, 0.14, 0.1), "glow_height": 0.05,  # rc-districts 2026-12-12: deep navy, was royal blue
			"cloud_cover": 0.3, "cloud_dark": Color(0.1, 0.13, 0.25), "cloud_lit": Color(0.17, 0.21, 0.36), "lining_energy": 0.3}}},
	# Dolapdere night (2026-12-08 lead merge): the hero pass grade (ambient 0.3, exposure 0.86) + the Yildirim anti-column wet settings (mirror 0.55, vertical streak off)
	# Feel-first (2026-12-08, owner after the iPhone test: open streets, not dark canyons): ambient 0.3 -> 0.42, exposure 0.86 -> 0.92 so the
	# facades read as buildings, not one black mass on the phone; the wet-road values stay as they were.
	"istanbul_dolapdere": {"night": {"road_lamp_glint": 0.2, "road_lamp_rough_min": 0.55, "road_moon_glint": 0.3, "road_damp_albedo": 0.9, "headlights": {"energy": 0.45, "range_m": 24.0, "cone_deg": 26.0, "edge": 1.6, "color": Color(1.0, 0.9, 0.74)}, "road_specular": 0.4, "exposure": 0.92, "grade_contrast": 1.1, "road_streak_break": 0.85, "road_reflection": 0.55, "road_vertical_streak": 0.0, "road_damp_reflect": 0.42, "road_reflection_smear": 0.022, "road_streak_length": 0.4, "road_streak_saturation": 1.6, "road_streak_gain": 0.25, "road_streak_threshold": 0.9, "road_puddle_variety": 0.3, "road_wet_ripple": 0.5,
		# Final production (2026-12-14, finding L1): the right half of the road was a black mirror. The moonlit night of Maslak lights it.
		"night_env": true, "sun_elevation_deg": 30.0, "sun_azimuth_deg": 180.0, "sun_color": Color(0.56, 0.66, 0.85), "sun_energy": 0.8,
		"ambient_color": Color(0.15, 0.17, 0.24), "ambient_energy": 2.8, "glow_threshold": 1.3, "fog_color": Color(0.063, 0.102, 0.18),
		"night_sky": {"zenith_colour": Color(0.02, 0.035, 0.13), "horizon_colour": Color(0.07, 0.1, 0.22), "glow_colour": Color(0.22, 0.14, 0.1), "glow_height": 0.05,
			"cloud_cover": 0.3, "cloud_dark": Color(0.1, 0.13, 0.25), "cloud_lit": Color(0.17, 0.21, 0.36), "lining_energy": 0.3}},
		# Dolapdere day was overcast (owner bar 2026-12-07); after the iPhone test (2026-12-08) the owner wants it bright, warm and
		# saturated: a warm afternoon sun high enough to reach the valley street, a clear blue sky with a warm horizon haze
		"day": {"road_desat": 0.85, "sun_energy": 3.5, "sun_elevation_deg": 44.0, "sun_color": Color(1.0, 0.88, 0.7), "ambient_energy": 2.0, "ambient_sky_mix": 0.4,
			"ambient_color": Color(0.82, 0.85, 0.90), "exposure": 1.6, "grade_contrast": 1.03, "grade_saturation": 1.15, "fog_density": 0.22, "fog_color": Color(0.6, 0.72, 0.86),  # rc-districts 2026-12-12: 0.4 fog and a warm-grey horizon read as a purple smog sky; clear blue-grey now
			"sky": {"zenith_colour": Color(0.08, 0.30, 0.70), "horizon_colour": Color(0.55, 0.70, 0.86), "cloud_cover": 0.35,
				"haze_colour": Color(0.74, 0.82, 0.9), "haze_amount": 0.22}},
		"sunset": DOLAPDERE_SUNSET},
	# Yildirim night only (final pass, 2026-12-08): the narrow street's lit shop fronts still mirrored as vertical columns on the left half (p10 sbs_night_high):
	# mirror 1.3 -> 0.55, vertical streak kernel 1.0 -> 0.0 (the round 12-tap disk: a soft glow, no columns), bold streak 0.6/1.4 -> 0.4/1.0
	"istanbul_yildirim": {"night": {"road_lamp_glint": 0.3, "road_lamp_rough_min": 0.4, "road_moon_glint": 0.3, "road_damp_albedo": 0.9, "headlights": {"energy": 0.45, "range_m": 24.0, "cone_deg": 26.0, "edge": 1.6, "color": Color(1.0, 0.9, 0.74)}, "road_streak_break": 0.85, "road_reflection": 0.55, "road_vertical_streak": 0.0, "road_damp_reflect": 0.42, "road_reflection_smear": 0.022, "road_streak_length": 0.4, "road_streak_saturation": 1.6, "road_streak_gain": 0.4, "road_streak_threshold": 0.62, "road_puddle_variety": 0.3, "road_wet_ripple": 0.5,
		# Night sky (round 3, 2026-12-11, yildirim_night_low: a purple sky; concept 07 is dusk into night). night_env swaps in the moon
		# sky, deep blue-black with a faint warm horizon; the rest repeats the track's own night (ambient, glow, fog, moon) so only the sky changes.
		"night_env": true, "sun_elevation_deg": 30.0, "sun_azimuth_deg": 180.0, "sun_color": Color(0.56, 0.66, 0.85), "sun_energy": 0.8,
		"ambient_color": Color(0.25, 0.19, 0.13), "ambient_energy": 2.6, "glow_threshold": 1.15, "fog_color": Color(0.063, 0.102, 0.18), "fog_begin_m": 120.0, "fog_end_m": 1000.0,
		# Fix round: the dark cloud (0.06 x0.55 under a tall warm glow) hung over the street as brown fire smoke; lit grey-blue cloud,
		# less cover and a lower glow keep the warm only on the horizon.
		"night_sky": {"zenith_colour": Color(0.05, 0.08, 0.25), "horizon_colour": Color(0.14, 0.14, 0.3), "glow_colour": Color(0.3, 0.16, 0.12), "glow_height": 0.05,
			"cloud_cover": 0.3, "cloud_dark": Color(0.18, 0.2, 0.34), "cloud_lit": Color(0.26, 0.27, 0.42), "lining_energy": 0.3}},
		# Yildirim day and sunset (owner after the iPhone test, 2026-12-08: feel-first, bright, warm, saturated, open): a higher warm
		# sun reaches into the three-lane street, warmer sky fill, a deeper blue zenith over a clear horizon, less haze, more colour
		"day": {"road_desat": 0.85, "sun_elevation_deg": 48.0, "sun_energy": 3.6, "sun_color": Color(1.0, 0.9, 0.74), "ambient_energy": 1.25, "ambient_sky_mix": 0.4,
			"ambient_color": Color(0.82, 0.85, 0.90), "exposure": 1.12, "grade_contrast": 1.03, "grade_saturation": 1.2, "fog_density": 0.35,
			"sky": {"zenith_colour": Color(0.04, 0.22, 0.72), "horizon_colour": Color(0.72, 0.82, 0.94), "haze_amount": 0.32, "cloud_cover": 0.3}},
		"sunset": STREET_SUNSET},
}
## Low preset, wet night, on a track that ROAD_TONE darkens (Bogaz): the sheen is doubled so the lamp pools still show.
const LOW_NIGHT_ROAD_SHEEN: float = 2.0
const SETT_REFLECTION: float = 0.45  ## granite setts (M_Cobble on the asphalt shader): share of the road mirror and puddles
const SIGN_FILL_PREFIXES: PackedStringArray = ["neon_fill_", "landmark_accent_", "bus_shelter_panel_"]

var id: String = NIGHT
var label: String = "Night"

# --- sun ---
var sun_elevation_deg: float = 40.0
var sun_azimuth_deg: float = 215.0  ## relative to the direction of travel at the start: 0 = sun dead ahead, 180 = dead behind
var sun_color: Color = Color.WHITE
var sun_energy: float = 1.0
var sun_shadows: bool = true  ## still off on the Low preset
var shadow_max_distance_m: float = 70.0
# --- ambient, sky, fog, grading ---
var ambient_energy: float = 1.0  ## ambient light from the sky radiance
var reflection_energy: float = 1.0
var ambient_sky_mix: float = 1.0  ## share of the ambient that comes from the sky; the rest is ambient_color
var ambient_color: Color = Color.WHITE
var sky_params: Dictionary = {}  ## day_sky.gdshader uniforms
var fog_color: Color = Color("#A9BED6")
var fog_begin_m: float = 220.0
var fog_end_m: float = 1200.0
var fog_sky_affect: float = 0.4
var exposure: float = 1.0
var tonemap_white: float = 1.0  ## ACES white point; 1.0 (night) clips sunlit cream walls and dome tips to flat white by day
var glow_bloom: float = -1.0  ## below 0 keeps the track value (Bogaz 0.14 veils a daylight frame)
var fog_density: float = -1.0  ## depth fog maximum; below 0 keeps the track value (0.01: no aerial depth at all)
var fog_aerial: float = 0.0  ## fog takes the sky colour toward the view direction
var fog_sun_scatter: float = 0.0
var grade_contrast: float = 1.0  ## Environment adjustments; 1 and 1 = off (night: untouched)
var grade_saturation: float = 1.0
var glow_scale: float = 1.0  ## multiplies the graphics preset's glow intensity
var glow_threshold: float = 1.3
# --- night look, only for a track that sets night_env in TRACK_HOURS (every other night keeps the track's own environment) ---
var night_env: bool = false  ## night: write this preset's ambient, tone, glow, fog, moon light and the moon sky (sun_* fields are the moon)
var night_sky: Dictionary = {}  ## moon_night_sky.gdshader uniforms
var lamp_energy_scale: float = 1.0  ## street lamp heads: energy multiplier
var signal_light_scale: float = 1.0  ## traffic light glow (traffic_light_*): energy multiplier (sunset: it painted the wall beside it red)
var lamp_attenuation: float = -1.0  ## street lamp heads: distance decay (2 = inverse square: a pool, not a flood); below 0 keeps the built value
var lamp_range_scale: float = 1.0  ## street lamp heads: multiplies the built range
var lamp_tint: Color = Color(0.0, 0.0, 0.0, 0.0)  ## street lamp heads: light colour of a track that asks for one (alpha 0 = the kit colour pulled toward LAMP_TEMPS)
var lamp_pool_scale: float = 1.0  ## baked lamp pools of the Low/Medium night road (CityBuilder LampPools_*): strength multiplier
var lamp_pool_radius_m: float = -1.0  ## their falloff radius; below 0 keeps the built value
# --- emissive strength, 1 = as authored for night ---
var window_scale: float = 1.0
var neon_scale: float = 0.65  ## night: tamed from the authored 1.0 (round 2 fix pass: the signs read cyberpunk)
var skyline_scale: float = 1.0
var impostor_glow: float = -1.0  ## lit-window energy of the far impostor atlas; negative = follow window_scale (sunset: far towers must not show night grids)
var skyline_brighten: float = 1.0  ## multiplies the far skyline card tint (day: pale hazy towers instead of black cut-outs)
var pane_albedo_scale: float = 1.0  ## multiplies the window pane albedo (day: lighter, sky-blue glass)
var pane_reflect: float = 0.0  ## day: extra metallic on panes so they mirror the sky
var glass_sky_reflect: float = -1.0  ## window_atlas glass_reflect for this hour; below 0 keeps the authored (night) value
var sun_world: Vector3 = Vector3.UP  ## world sun vector for the glass sun glint; the track sets it before apply_materials
var crown_scale: float = 1.0  ## LED crown strips on tall towers (LedCrowns): 0 hides them
var impostor_desat: float = 0.0  ## far-building impostors: share of the tint pulled to grey (sunlit flat boxes read as solid colour blocks)
var impostor_scale: float = 1.0  ## brightness of the impostor tint
var container_albedo: float = 1.0  ## shipping containers and red newspaper boxes (saturated flat red blows out under a strong sun)
var pane_std_albedo: float = 1.0  ## Istanbul tracks: M_WindowAtlas is a StandardMaterial3D; this lightens its dark glass
var parked_albedo: float = 1.0  ## parked car paint: albedo multiplier (night paints are muted and dark)
var std_specular: float = 1.0  ## multiplies the specular of non-metal standard materials (dry day walls must not mirror the sky: they read navy blue)
var parked_metal: float = 1.0  ## parked car paint: metallic multiplier (a metallic dark paint mirrors the sky as flat grey)
# --- street lights ---
var lamps_on: bool = true
var sign_light_scale: float = 0.3  ## energy of the omni fills that sit under neon signs
# --- road ---
var road_wetness: float = 1.0  ## multiplies the asphalt material's wetness (night: as authored)
var road_puddles: float = 1.0
var road_albedo_scale: float = 1.0  ## linear asphalt albedo multiplier: ROAD_TONE for this hour, preset class and track (for_track and apply_materials name the track)
var road_low_night: bool = false  ## Low preset, wet night, and ROAD_TONE darkens this track: the sheen is doubled
var impostor_lift: float = 0.1  ## sky-blue fill on far impostor towers so their shaded side is not pure black (day overrides to 0)
var road_specular: float = 0.75  ## asphalt specular, a share of the stock 0.5. Set per hour on its own: std_specular is a wall value and left the dry road with none. Night 0.75: at 1 stacked lamp highlights read as a white glass sheet
var road_scan_contrast: float = 1.0  ## wet_asphalt scan_contrast: linear contrast of the asphalt scan around its mean 0.10 (day lifts it)
var road_tile_scale: float = 1.0  ## asphalt tile_metres multiplier (grain size); per track in TRACK_HOURS
var sett_weathering: float = 0.0
var sett_albedo: float = 1.0  ## granite setts (M_Cobble) albedo_scale; per track in TRACK_HOURS (Taksim day: the light setts washed to white)
var sett_contrast: float = 1.0  ## granite setts scan_contrast around 0.10; per track in TRACK_HOURS
var road_iron: Color = Color.WHITE  ## manhole covers and gully grates (M_Manhole, M_Grate): albedo multiplier. At sunset the night iron (sRGB 0.07) read as black holes in the road
var road_normal: float = 1.0 ## absolute asphalt normal-map / grain strength (sunset: the low sun glints on every tilted texel)
var road_sheen: float = 0.35 ## night: fake dusk-sky sheen of the road where there is no planar mirror (Low); day and sunset set 0
## Wet-road planar mirror (wet_asphalt reflection_strength, damp_reflectivity, reflection_smear), absolute per hour.
## Night keeps the 5beffe7b (2026-11-29) values: the 1.8 / 0.42 / 0.007 of round 3 dulled the Bosphorus night road
## (evidence/golden/pairs/tod_tracks_bogaz_night_high.jpg). Day and sunset keep the round-3 values.
var road_reflection: float = 2.4
var road_damp_reflect: float = 0.55
var road_reflection_smear: float = 0.012
var road_streak_length: float = 0.0  ## wet_asphalt streak_length: long colour-keeping highlight streak of the mirror (High night). Per track in TRACK_HOURS
var road_streak_saturation: float = 1.0
var road_puddle_variety: float = 0.0  ## wet_asphalt puddle_variety: stretched, size-varied mirror pools
var road_broken_film: bool = false
var road_streak_gain: float = 0.0  ## wet_asphalt streak_gain: bold long streak on its own emission term (0 = pass-1 streak)
var road_streak_threshold: float = 0.8
var road_surface_detail: float = 1.0  ## wet_asphalt surface_detail: trenches, skid marks, cracks, arrows, gutter grime (setts: 0)
var road_streak_break: float = 0.0  ## wet_asphalt streak_break: noise break-up and near-camera fade of the mirror and the bold streak (Istanbul nights)
var road_wet_ripple: float = 0.0  ## wet_asphalt wet_ripple: mild slow ripple of the wet surface without rain
var road_vertical_streak: float = 1.0  ## wet_asphalt vertical_streak: length of the mirror's vertical streak kernel; 0 = the old 12-tap disk. Per track in TRACK_HOURS
var road_desat: float = 0.0  ## wet_asphalt albedo_desat: share of the scan's own hue pulled to grey. Per track in TRACK_HOURS (Bogaz: the olive scan read green-grey by day)
var road_dry_cast: Vector3 = Vector3.ZERO  ## wet_asphalt dry_cast of this track and hour; zero keeps the rule of dry_road_cast()
var road_sun_neutral: float = -1.0  ## wet_asphalt sun_neutral; below 0 keeps the rule (DAY_SUN_NEUTRAL by day, none otherwise)
var road_damp_albedo: float = 0.3  ## wet_asphalt damp_albedo: share of the albedo the damp film keeps (0.3 under the mirror read as black glass on the Bogaz night)
var road_damp_rough: float = 0.2  ## wet_asphalt damp_rough: roughness of the damp film (higher: wider, dimmer highlights and reflections)
var road_pool_bias: float = 0.0  ## wet_asphalt pool_bias: fewer and smaller mirror pools
var road_lamp_rough_min: float = 0.0  ## wet_asphalt lamp_rough_min: lowest roughness of the lamps' highlight on the road (0 = the surface's own)
var road_lamp_glint: float = 1.0  ## wet_asphalt lamp_glint: share of the lamps' specular highlight on the road (1 = the engine's own)
var road_moon_glint: float = 1.0  ## wet_asphalt moon_glint: the same share for the moon (the directional light)
var road_reflection_spread: float = 0.0  ## wet_asphalt reflection_spread: sideways blur of the mirror (0 = vertical taps only)
var road_damp_patchiness: float = 0.45  ## wet_asphalt damp_patchiness (0.45 = the shader's own): how much drier the dry patches of a damp road are than its wet ones (film, gloss and mirror share)
var road_dry_micro: float = 0.0  ## wet_asphalt dry_micro: extra grain contrast and grain tilt in those drier patches
var headlights: Dictionary = {}  ## the cars' beam on this track at this hour (Headlights reads it with track_headlights): energy (share of the stock beam), range_m, cone_deg, edge, color; empty = the stock beam
var road_reflection_grain: float = -1.0  ## wet_asphalt reflection_grain: how far the stones' tilt scatters the mirror; below 0 keeps the built value
var wall_wet: float = 1.0  ## multiplies the wet facade film (darkening, gloss, streaks)
var road_mirror: bool = true  ## the planar mirror of the wet road (High only)
var rain: bool = true
# --- cars ---
var headlights_on: bool = true
var car_fill_scale: float = 1.0
var car_rim_scale: float = 1.0
var car_fill_color: Color = Color(0, 0, 0, 0)  ## alpha 0 = the RaceConfig colour
var car_rim_color: Color = Color(0, 0, 0, 0)
var water: Dictionary = {}  ## water.gdshader uniforms for this hour (absolute values; night = the shader defaults)
var car_reflection: float = 0.55  ## strength of the street panorama pass on the car paint
var car_reflection_highlight: float = 0.0
var car_sun_glare: float = 0.0  ## knee of the sun's highlight on the car paint (car_paint.gdshader sun_glare); 0 = the engine's plain lobes (night: the lamps keep their crisp highlights)
var audio_wetness: float = 1.0


## weather "wet" or "dry" overrides the hour's own weather (rain, road, walls, audio); "" keeps the preset's.
static func preset(preset_id: String, weather: String = "") -> TimeOfDay:
	var t := TimeOfDay.new()
	match preset_id:
		DAY:
			t._make_day()
		SUNSET:
			t._make_sunset()
		_:
			pass  # night: the field defaults above are the shipped look
	if weather == "wet" or weather == "dry":
		t.set_weather(weather == "wet")
	t._resolve_road_tone("")
	return t


## Rain and everything that goes with it, set together: a dry night must not keep a wet road, and a wet sunset must not rain on a dry road.
func set_weather(wet: bool) -> void:
	rain = wet
	road_wetness = 1.0 if wet else 0.0
	road_puddles = 1.0 if wet else 0.0
	wall_wet = 1.0 if wet else 0.1
	road_mirror = wet and is_night()  # the planar mirror turned a wet sunset into a pink sky channel
	audio_wetness = 1.0 if wet else 0.1


## Applies this track's TRACK_HOURS entry for the hour and its ROAD_TONE value (scene_path: the track scene file).
## Returns self for chaining.
func for_track(scene_path: String) -> TimeOfDay:
	for part: String in TRACK_HOURS:
		if not scene_path.contains(part):
			continue
		var o: Dictionary = (TRACK_HOURS[part] as Dictionary).get(id, {})
		for k: String in o:
			if k == "sky":
				sky_params.merge(o[k], true)
			elif k == "low":
				continue  # after the row itself, below
			elif k == "wall_wet_if_rain":  # wet facades only on a rainy hour (rain is set by preset() before this runs)
				if rain:
					wall_wet = float(o[k])
			else:
				set(k, o[k])
		if Settings.get_preset_id() == "low":
			for k: String in o.get("low", {}):
				set(k, o["low"][k])
	_resolve_road_tone(scene_path)
	return self


## The "headlights" entry of a track's hour row, {} when it has none (Headlights: the race keeps the plain preset).
static func track_headlights(scene_path: String, hour: String) -> Dictionary:
	for part: String in TRACK_HOURS:
		if scene_path.contains(part):
			return ((TRACK_HOURS[part] as Dictionary).get(hour, {}) as Dictionary).get("headlights", {})
	return {}


## ROAD_TONE value for an hour, a preset class and a track scene path ("" = the default track).
static func road_tone(hour: String, low: bool, scene_path: String = "") -> float:
	var row: Dictionary = (ROAD_TONE.get(hour, ROAD_TONE[NIGHT]) as Dictionary)["low" if low else "high_medium"]
	for part: String in row:
		if part != "default" and scene_path.contains(part):
			return float(row[part])
	return float(row["default"])


## Sets road_albedo_scale and road_low_night from ROAD_TONE for this hour, the current graphics preset and the track.
func _resolve_road_tone(scene_path: String) -> void:
	# Night: the "low" row is the wet road without a planar mirror; a dry night has no such sheet and keeps the other row.
	var low: bool = Settings.get_preset_id() == "low" and (not is_night() or road_wetness > 0.0)
	road_albedo_scale = road_tone(id, low, scene_path)
	road_low_night = is_night() and low and road_albedo_scale < road_tone(id, false, scene_path)


static func is_valid(preset_id: String) -> bool:
	return IDS.has(preset_id)


func is_night() -> bool:
	return id == NIGHT


## Unit vector from the ground toward the sun; heading_deg is the compass heading of the start direction (atan2(x, z)). 
func sun_vector(heading_deg: float = 0.0) -> Vector3:
	var e: float = deg_to_rad(sun_elevation_deg)
	var a: float = deg_to_rad(heading_deg + sun_azimuth_deg)
	return Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)).normalized()


func _make_day() -> void:
	id = DAY
	label = "Day"
	sun_elevation_deg = 34.0  # afternoon: long shadows across the road instead of flat noon (was 44)
	sun_azimuth_deg = 130.0  # behind the start grid on the land side: the mosque and the faces the driver looks at are lit
	sun_color = Color(1.0, 0.92, 0.80)
	sun_energy = 3.3  # sun/ambient ratio up for contrast (was 3.0 against ambient 1.15); 3.6 clipped the Bogaz barrier wall
	ambient_energy = 0.95  # sky fill: with baked AO the shaded street fronts need it, or they read near black
	ambient_sky_mix = 0.3
	ambient_color = Color(0.78, 0.83, 0.95)  # sky fill: a little cool, not blue paint
	reflection_energy = 1.0
	sky_params = {
		# hazy Bosphorus horizon, a deep but not candy zenith; the ground half is street-dark so the cars' lower
		# body, rims and tyres stop mirroring a light blue-grey "ground" (it was 0.52, 0.60, 0.70)
		"zenith_colour": Color(0.07, 0.25, 0.70), "horizon_colour": Color(0.62, 0.75, 0.91),
		"ground_colour": Color(0.27, 0.255, 0.235), "sun_colour": Color(1.0, 0.96, 0.88),
		"sun_disk_energy": 9.0, "halo_energy": 0.5, "halo_power": 30.0,
		"band_energy": 0.0, "cloud_cover": 0.38,
		"cloud_lit": Color(1.0, 0.995, 0.98), "cloud_shade": Color(0.72, 0.80, 0.92),
		"haze_colour": Color(0.86, 0.88, 0.90), "haze_amount": 0.55, "haze_height": 0.10,  # pale warm haze on the horizon
	}
	fog_color = Color(0.80, 0.84, 0.90)
	fog_begin_m = 60.0
	fog_end_m = 1400.0
	fog_sky_affect = 0.08  # the haze sits on the far shore, not on the sky (0.25 washed the sky white)
	fog_density = 0.6  # aerial depth: the bridge and far shore recede instead of staying as sharp as the street
	fog_aerial = 0.6
	fog_sun_scatter = 0.1  # low: the day fill and car rim are directional lights too and add their own lobes
	exposure = 1.08  # with white 6 (ACES midtones about 0.8 of white 1); 0.8 at white 1 clipped the walls anyway
	tonemap_white = 6.0
	glow_bloom = 0.0
	grade_contrast = 1.08  # the haze and white 6 flatten the frame; arcade-bright colour like the reference frames
	grade_saturation = 1.08
	glow_scale = 0.35
	glow_threshold = 2.2
	window_scale = 0.0
	neon_scale = 0.18
	skyline_scale = 0.0
	skyline_brighten = 2.0  # the haze now lifts the far cards itself
	pane_albedo_scale = 4.0
	pane_reflect = -0.2
	glass_sky_reflect = 0.75
	crown_scale = 0.0
	impostor_desat = 0.5
	impostor_scale = 0.8
	container_albedo = 0.6
	std_specular = 0.3
	parked_albedo = 1.25  # 2.2 clipped white and silver cars to flat white
	parked_metal = 0.45
	lamps_on = false
	sign_light_scale = 0.0
	signal_light_scale = 0.06  # a red signal painted the whole glass front beside it red in full sun (Maslak, 2026-12-15); the lens stays lit
	impostor_lift = 0.0
	# 0.75 mirrored the blue sky over the whole dry road: a blue-violet, rippled plastic sheet that hid the scan (gpu_verify
	# 20261203_191912, Taksim road 22,23,32 -> 44,43,59). 0.3 is the value those frames were good at.
	road_specular = 0.3
	road_scan_contrast = 1.6  # the dark day row alone read flat; the contrast brings the scan's grain back (5beffe7b look)
	road_wetness = 0.0  # dry by day: 0.12 kept a damp sky sheen on the whole road
	road_puddles = 0.0
	road_sheen = 0.0
	road_reflection = 1.8
	road_damp_reflect = 0.42
	road_reflection_smear = 0.007
	wall_wet = 0.1
	road_mirror = false
	rain = false
	headlights_on = false
	car_fill_scale = 0.6
	car_rim_scale = 1.2  # the chase-view car separates from the road (0.3 left the rim light effectively off)
	car_fill_color = Color(1.0, 0.95, 0.88)  # neutral-warm: the cool fill painted the rims, tyres and arches blue
	car_rim_color = Color(1.0, 0.92, 0.82)
	audio_wetness = 0.1
	car_reflection = 0.32  # the Ortakoy street reads in the clearcoat (0.16 was a uniform wash)
	car_reflection_highlight = 0.35
	car_sun_glare = 0.5  # the sun mirrored in a flat bonnet was one clipped white sheet (Aurelion, Lumessa: car34 close-up); 0.7 and 0.4 were looked at
	water = {"sky_fill": 0.12, "deep_colour": Color(0.008, 0.035, 0.050), "shallow_colour": Color(0.045, 0.105, 0.125),
		"far_roughness": 0.30, "swell_strength": 0.30}


func _make_sunset() -> void:
	id = SUNSET
	label = "Sunset"
	sun_elevation_deg = 13.0  # golden hour (round 4): was 6, which left the street canyon in blue shade and read as night
	sun_azimuth_deg = 100.0  # from behind and to the side: the faces the driver looks at are lit gold, the sky ahead keeps the glow
	sun_color = Color(1.0, 0.74, 0.46)
	sun_energy = 3.0
	ambient_energy = 1.2
	ambient_sky_mix = 0.4
	ambient_color = Color(0.60, 0.55, 0.58)  # warm-neutral fill, not the blue-violet shade of round 3
	reflection_energy = 1.0
	sky_params = {
		"zenith_colour": Color(0.12, 0.26, 0.58), "horizon_colour": Color(0.98, 0.70, 0.44),
		"ground_colour": Color(0.30, 0.22, 0.18), "sun_colour": Color(1.0, 0.70, 0.38),
		"sun_disk_energy": 10.0, "halo_energy": 1.8, "halo_power": 10.0,
		"band_colour": Color(1.0, 0.66, 0.30), "band_energy": 0.8, "band_height": 0.2, "band_spread": 1.15,  # natural golden hour: an orange band over a blue sky, not a pink wash across it
		"haze_colour": Color(1.0, 0.72, 0.45), "haze_amount": 0.6, "haze_height": 0.07,  # gold haze line, hotter toward the sun
		"cloud_cover": 0.42, "cloud_lit": Color(1.0, 0.78, 0.58), "cloud_shade": Color(0.52, 0.45, 0.52),
	}
	fog_color = Color(0.88, 0.67, 0.50)
	fog_begin_m = 140.0
	fog_end_m = 1250.0
	fog_sky_affect = 0.4
	fog_density = 0.45  # warm haze: the far shore grades into the golden sky
	fog_aerial = 0.6
	fog_sun_scatter = 0.3
	exposure = 1.0
	tonemap_white = 4.0  # a lit cream wall must not clip (round 3 day grade rule: no more luma >= 250 pixels than before)
	glow_bloom = 0.06
	grade_contrast = 1.06
	grade_saturation = 1.05
	glow_scale = 0.7
	glow_threshold = 1.6
	window_scale = 0.45
	neon_scale = 0.35
	skyline_scale = 0.2
	impostor_glow = 0.04
	skyline_brighten = 2.2  # far towers catch the gold light instead of standing as dark cut-outs
	pane_albedo_scale = 5.0
	pane_reflect = 0.3
	glass_sky_reflect = 0.8
	crown_scale = 0.0
	impostor_desat = 0.45
	impostor_scale = 1.1
	container_albedo = 0.4
	pane_std_albedo = 2.6
	std_specular = 0.4
	parked_albedo = 1.15
	parked_metal = 0.55
	lamps_on = true
	sign_light_scale = 0.2
	road_specular = 0.4  # kept (was std_specular 0.4 x 1): the low sun already turned this road into an orange water sheet once, see road_normal
	road_wetness = 0.2  # light damp only: 0.6/0.5 read as an orange water sheet (CITY_TOD_AUDIT.md)
	road_puddles = 0.1
	impostor_lift = 0.2
	road_sheen = 0.0
	road_reflection = 1.8
	road_damp_reflect = 0.42
	road_reflection_smear = 0.007
	road_normal = 0.1  # the normal ripple is not scaled by wetness: it rippled the whole road under a low sun
	wall_wet = 0.3
	road_mirror = false  # the planar mirror turned the whole road into a pink sky channel and broke the primitive budget
	rain = false
	headlights_on = true
	car_fill_scale = 0.7
	car_rim_scale = 0.8
	car_fill_color = Color(1.0, 0.88, 0.8)
	car_rim_color = Color(1.0, 0.7, 0.5)
	audio_wetness = 0.5
	car_reflection = 0.3
	car_sun_glare = 0.5  # the low sun clipped to a white patch on the haunch in the chase view
	water = {"sky_fill": 0.15, "deep_colour": Color(0.016, 0.032, 0.040), "shallow_colour": Color(0.085, 0.130, 0.140),
		"far_roughness": 0.30, "swell_strength": 0.22}


## Environment, sky and the sun. NIGHT leaves everything the builder made untouched. sun is the builder's directional
## light (the moon at night): it becomes the sun with the one directional shadow.
func apply_environment(env: Environment, sun: DirectionalLight3D, heading_deg: float = 0.0) -> void:
	if is_night():
		if night_env:
			_apply_night(env, sun, heading_deg)
		return
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = DAY_SKY
	sky_mat.set_shader_parameter("sun_dir", sun_vector(heading_deg))
	sun_world = sun_vector(heading_deg)
	for k: String in sky_params:
		sky_mat.set_shader_parameter(k, sky_params[k])
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = ambient_sky_mix
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_light_color = fog_color
	env.fog_depth_begin = fog_begin_m
	env.fog_depth_end = fog_end_m
	env.fog_sky_affect = fog_sky_affect
	env.glow_hdr_threshold = glow_threshold
	env.tonemap_exposure = exposure
	env.tonemap_white = tonemap_white
	if glow_bloom >= 0.0:
		env.glow_bloom = glow_bloom
	if fog_density >= 0.0:
		env.fog_density = fog_density
	env.fog_aerial_perspective = fog_aerial
	env.fog_sun_scatter = fog_sun_scatter
	env.adjustment_enabled = grade_contrast != 1.0 or grade_saturation != 1.0
	env.adjustment_contrast = grade_contrast
	env.adjustment_saturation = grade_saturation
	sun.name = "Sun"
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.basis = Basis.looking_at(-sun_vector(heading_deg), Vector3.UP)
	var low: bool = Settings.get_preset_id() == "low"
	sun.shadow_enabled = sun_shadows and not low
	# two splits: the near one (12 % of the range, about 8 m) gives the hero car a crisp shadow, the far one the street
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.12
	sun.directional_shadow_blend_splits = false
	sun.directional_shadow_max_distance = shadow_max_distance_m
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.5


## Moonlit night of a night_env track: cool ambient, true darks, glow on emitters only, depth haze, the moon sky and a
## cool moon light from the moon's side. Ambient stays a flat colour (the builder's source), so the sky costs no radiance work.
func _apply_night(env: Environment, moon: DirectionalLight3D, heading_deg: float) -> void:
	var md: Vector3 = sun_vector(heading_deg)
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = MOON_SKY
	sky_mat.set_shader_parameter("moon_dir", md)
	for k: String in night_sky:
		sky_mat.set_shader_parameter(k, night_sky[k])
	if env.sky == null:
		env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	env.tonemap_exposure = exposure
	env.tonemap_white = tonemap_white
	env.glow_hdr_threshold = glow_threshold
	if glow_bloom >= 0.0:
		env.glow_bloom = glow_bloom
	env.fog_light_color = fog_color
	env.fog_depth_begin = fog_begin_m
	env.fog_depth_end = fog_end_m
	if fog_density >= 0.0:
		env.fog_density = fog_density
	env.fog_aerial_perspective = fog_aerial
	# PostFx (hidden on Low) adds its own night contrast: both stages together crushed the wet road to black
	var contrast: float = grade_contrast if Settings.get_preset_id() == "low" else 1.0
	env.adjustment_enabled = contrast != 1.0 or grade_saturation != 1.0
	env.adjustment_contrast = contrast
	env.adjustment_saturation = grade_saturation
	moon.light_color = sun_color
	moon.light_energy = sun_energy
	# near vertical, leaning to the moon: skylight for the road, paving, roofs and car tops; walls take a third of it (at
	# md + 0.6 up it washed every white front the moon faces pale blue)
	moon.basis = Basis.looking_at(-(md * 0.35 + Vector3.UP).normalized(), Vector3.UP)


## After Settings.apply_to_environment (which writes the graphics preset's glow): scales that glow for this hour.
func apply_after_settings(env: Environment) -> void:
	if is_night():
		return
	env.glow_intensity *= glow_scale


## Street lamps, floodlights and string lights on or off; the fills under neon signs dim. Tunnel strips stay on.
func apply_lights(lighting: Node) -> void:
	for n: Node in lighting.get_children():
		var l: Light3D = n as Light3D
		if l == null:
			continue
		var nm: String = String(l.name)
		if not l.has_meta(BASE_META):
			l.set_meta(BASE_META, l.light_energy)
		var base: float = float(l.get_meta(BASE_META))
		if _has_prefix(nm, LAMP_PREFIXES):
			l.visible = lamps_on
			if not l.has_meta(&"tod_color"):
				l.set_meta(&"tod_color", l.light_color)
			for pre: String in LAMP_TEMPS:
				if nm.begins_with(pre):
					l.light_color = (l.get_meta(&"tod_color") as Color).lerp(LAMP_TEMPS[pre], 0.4)
			if nm.begins_with("lamp_head_"):
				if not l.has_meta(&"tod_decay"):
					l.set_meta(&"tod_decay", l.get_param(Light3D.PARAM_ATTENUATION))
					l.set_meta(&"tod_range", l.get_param(Light3D.PARAM_RANGE))
				l.set_param(Light3D.PARAM_RANGE, float(l.get_meta(&"tod_range")) * lamp_range_scale)
				l.light_energy = base * lamp_energy_scale
				if lamp_tint.a > 0.0:
					l.light_color = Color(lamp_tint.r, lamp_tint.g, lamp_tint.b)
				l.set_param(Light3D.PARAM_ATTENUATION, lamp_attenuation if lamp_attenuation >= 0.0 else float(l.get_meta(&"tod_decay")))
		elif nm.begins_with("traffic_light_"):
			l.light_energy = base * signal_light_scale
		elif _has_prefix(nm, SIGN_FILL_PREFIXES):
			l.light_energy = base * sign_light_scale
			l.visible = sign_light_scale > 0.001


## Sun shadows are paid per caster (a caster is drawn again in the shadow pass), so only what shows a shadow keeps casting:
## buildings and props near the road. Road surface, ground, water, decals and every far LOD stop casting.
func apply_shadow_casters(root: Node) -> void:
	if is_night():
		return
	var first_row: Node = root.get_node_or_null("FirstRow")
	if first_row != null:
		for b: Node in first_row.get_children():
			_building_shadow_box(b)
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n as GeometryInstance3D
		if _is_non_caster(gi, root):
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# day only: ground shade strips and the warm bounce fill (DayBounce), built once the buildings exist
	var track: Track = root.get_parent() as Track
	if id == DAY and track != null:
		DayBounce.build(root, track, sun_world)


## A building casts its sun shadow from its LOD2 box (10 triangles, one draw) instead of LOD0 (3500 triangles, 14 draws):
## a shadows-only copy of LOD2 with no visibility range, while every real LOD stops casting. The shadow of a boxy
## tower is its box. Buildings without a LOD2 keep casting from their real meshes.
static func _building_shadow_box(building: Node) -> void:
	var lod2: MeshInstance3D = building.find_child("LOD2", true, false) as MeshInstance3D
	if lod2 == null or lod2.mesh == null:
		return
	var box: MeshInstance3D = lod2.duplicate() as MeshInstance3D
	box.name = SHADOW_BOX_NAME
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	box.visibility_range_begin = 0.0
	box.visibility_range_end = 0.0
	box.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	lod2.get_parent().add_child(box)
	for m: Node in building.find_children("*", "MeshInstance3D", true, false):
		if m != box:
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _under(n: Node, root: Node, names: PackedStringArray) -> bool:
	var cur: Node = n
	while cur != null and cur != root:
		if names.has(String(cur.name)):
			return true
		cur = cur.get_parent()
	return false


static func _is_non_caster(gi: GeometryInstance3D, root: Node) -> bool:
	var nm: String = String(gi.name)
	if nm.begins_with("ground") or nm.begins_with("water_") or nm.begins_with("decals_") or nm.begins_with("markings_"):
		return true
	if nm in ["LOD1", "LOD2"] or nm.contains("_LOD2") or nm.contains("_far_"):
		return true
	return _under(gi, root, PackedStringArray(["Road", "SecondRow", "LOD2_Batches"]))


## Walks every mesh under root once and scales window and sign glow, wetness and the pane glass for this hour.
## Materials are shared and static: the first scaling stores the authored value in meta, so any hour (night included)
## sets them from that, never from an earlier hour's result.
func apply_materials(root: Node) -> void:
	var seen: Dictionary = {}
	_resolve_road_tone(root.scene_file_path)  # again here: the graphics preset may have changed since preset()
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		if n.name == "LedCrowns":
			_tune_crowns(n as MultiMeshInstance3D, seen)
			continue
		if n is MultiMeshInstance3D and String(n.name).begins_with("Parked_paint_"):
			_tune_parked_paint((n as MultiMeshInstance3D).material_override)
		if n is MultiMeshInstance3D and String(n.name).begins_with("LampPools_"):
			_tune_lamp_pool((n as MultiMeshInstance3D).material_override as ShaderMaterial)
		var mats: Array[Material] = []
		if n is MeshInstance3D:
			var mi: MeshInstance3D = n
			if mi.material_override != null:
				mats.append(mi.material_override)
			if mi.mesh != null:
				for s: int in mi.mesh.get_surface_count():
					var m: Material = mi.get_surface_override_material(s)
					if m == null:
						m = mi.mesh.surface_get_material(s)
					if m != null:
						mats.append(m)
		elif n is MultiMeshInstance3D:
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			if mm != null and mm.mesh != null:
				for s: int in mm.mesh.get_surface_count():
					var m2: Material = mm.mesh.surface_get_material(s)
					if m2 != null:
						mats.append(m2)
		for m: Material in mats:
			if not seen.has(m):
				seen[m] = true
				tune_material(m)


## LED crowns: one emissive box material. Hidden when crown_scale is 0, else scaled from the authored energy; the generic
## neon scaling must not touch it, so it goes into seen.
func _tune_crowns(mmi: MultiMeshInstance3D, seen: Dictionary) -> void:
	mmi.visible = crown_scale > 0.001
	if mmi.multimesh == null or mmi.multimesh.mesh == null:
		return
	var st: StandardMaterial3D = mmi.multimesh.mesh.surface_get_material(0) as StandardMaterial3D
	if st == null:
		return
	seen[st] = true
	if not st.has_meta(BASE_META):
		st.set_meta(BASE_META, st.emission_energy_multiplier)
	st.emission_energy_multiplier = float(st.get_meta(BASE_META)) * crown_scale


## Baked lamp pools under the street lamps (glow_pool.gdshader on CityBuilder's LampPools_*): strength and falloff radius for this hour.
func _tune_lamp_pool(sm: ShaderMaterial) -> void:
	if sm == null:
		return
	_scale_param(sm, "strength", lamp_pool_scale)
	var built: Variant = _base_param(sm, "radius_m")
	if built != null:
		sm.set_shader_parameter("radius_m", lamp_pool_radius_m if lamp_pool_radius_m > 0.0 else float(built))


## Parked car paint (material_override of the Parked_paint_* MultiMeshes): lighter and less mirror-like in daylight.
func _tune_parked_paint(m: Material) -> void:
	var st: StandardMaterial3D = m as StandardMaterial3D
	if st == null:
		return
	if not st.has_meta(BASE_META):
		st.set_meta(BASE_META, {"c": st.albedo_color, "m": st.metallic})
	var b: Dictionary = st.get_meta(BASE_META)
	var c: Color = b["c"]
	var k: float = parked_albedo
	st.albedo_color = c if k == 1.0 else Color(clampf(c.r * k, 0.0, 1.0), clampf(c.g * k, 0.0, 1.0), clampf(c.b * k, 0.0, 1.0), c.a)
	st.metallic = float(b["m"]) * parked_metal


## Albedo cast of dry asphalt (wet_asphalt.gdshader dry_cast). Night and sunset keep the authored 0.89/1.01/1.44. By day it only
## undoes the scan's own warm tint: an albedo cast also multiplies the shade, so the 1.62 cast that had to cancel the sun as well
## made building shade navy (Maslak B/R 1.42), and half of it left the sunlit road khaki. The sun's warmth is cancelled in the
## direct light only (sun_neutral, DAY_SUN_NEUTRAL).
func dry_road_cast() -> Vector3:
	if road_dry_cast != Vector3.ZERO:
		return road_dry_cast
	return DRY_CAST_NIGHT if id != DAY else DRY_CAST_DAY


## One material, set for this hour from its authored values.
func tune_material(m: Material) -> void:
	if m is ShaderMaterial:
		var sm: ShaderMaterial = m
		if sm.shader == null:
			return
		match sm.shader.resource_path:
			WINDOW_SHADER:
				_tune_window(sm)
			NEON_SHADER:
				if not _keeps_emission(sm.resource_name):
					_scale_param(sm, "energy", neon_scale)
			WATER_SHADER:
				if sky_params.has("zenith_colour"):
					sm.set_shader_parameter("zenith_colour", sky_params["zenith_colour"])
					sm.set_shader_parameter("horizon_colour", sky_params["horizon_colour"])
				# absolute values every hour, so night returns to the shader defaults after a day race
				var w: Dictionary = water if not water.is_empty() else NIGHT_WATER
				for k: String in w:
					sm.set_shader_parameter(k, w[k])
			ASPHALT_SHADER:
				_scale_param(sm, "wetness", road_wetness)
				_scale_param(sm, "puddle_level", road_puddles * (SETT_REFLECTION if sm.resource_name == "M_Cobble" else 1.0))
				_scale_param(sm, "rain_intensity", 1.0 if rain else 0.0)
				var setts: bool = sm.resource_name == "M_Cobble"  # granite setts: own tone, half the asphalt grain (the old StandardMaterial normal_scale 0.5)
				sm.set_shader_parameter("normal_strength", road_normal * (0.5 if setts else 1.0))
				sm.set_shader_parameter("scan_contrast", sett_contrast if setts else road_scan_contrast)
				if not setts:
					_scale_param(sm, "tile_metres", road_tile_scale)
				sm.set_shader_parameter("sheen_strength", _sheen_arg(road_sheen) * (LOW_NIGHT_ROAD_SHEEN if road_low_night else 1.0))
				# A plain float, not the source_color tint: Godot converts a Color from sRGB to linear, so 1.2 became x1.52.
				sm.set_shader_parameter("albedo_scale", sett_albedo if setts else road_albedo_scale)
				_scale_param(sm, "specular_scale", road_specular)
				sm.set_shader_parameter("dry_cast", dry_road_cast())
				sm.set_shader_parameter("sun_neutral", road_sun_neutral if road_sun_neutral >= 0.0 else (DAY_SUN_NEUTRAL if id == DAY else 0.0))
				sm.set_shader_parameter("albedo_desat", sett_weathering if setts else road_desat)
				sm.set_shader_parameter("sett_weathering", sett_weathering if setts else 0.0)
				sm.set_shader_parameter("damp_albedo", road_damp_albedo)
				sm.set_shader_parameter("damp_rough", road_damp_rough)
				sm.set_shader_parameter("pool_bias", road_pool_bias)
				sm.set_shader_parameter("reflection_spread", road_reflection_spread)
				sm.set_shader_parameter("lamp_glint", road_lamp_glint)
				sm.set_shader_parameter("lamp_rough_min", road_lamp_rough_min)
				sm.set_shader_parameter("moon_glint", road_moon_glint)
				sm.set_shader_parameter("damp_patchiness", road_damp_patchiness)
				sm.set_shader_parameter("dry_micro", road_dry_micro)
				if road_reflection_grain >= 0.0:
					sm.set_shader_parameter("reflection_grain", road_reflection_grain)
				sm.set_shader_parameter("bounce_fill", Vector3.ONE * (DAY_ROAD_BOUNCE if id == DAY else 0.0))
				sm.set_shader_parameter("dry_rough_min", DAY_SETT_ROUGH_MIN if setts and id == DAY else 0.0)
				# setts drain into their joints: a full asphalt mirror turned the Galata lane into a white sheet (city_quality r3)
				sm.set_shader_parameter("reflection_strength", road_reflection * (SETT_REFLECTION if setts else 1.0))
				sm.set_shader_parameter("damp_reflectivity", road_damp_reflect)
				sm.set_shader_parameter("reflection_smear", road_reflection_smear)
				sm.set_shader_parameter("vertical_streak", road_vertical_streak)
				sm.set_shader_parameter("streak_length", road_streak_length)
				sm.set_shader_parameter("streak_saturation", road_streak_saturation)
				sm.set_shader_parameter("puddle_variety", road_puddle_variety)
				sm.set_shader_parameter("wet_ripple", road_wet_ripple)
				sm.set_shader_parameter("surface_detail", 0.0 if setts else road_surface_detail)
				sm.set_shader_parameter("broken_film", road_broken_film)
				sm.set_shader_parameter("streak_gain", road_streak_gain)
				sm.set_shader_parameter("streak_threshold", road_streak_threshold)
				sm.set_shader_parameter("streak_break", road_streak_break)
			PAVING_SHADER:
				_scale_param(sm, "specular_scale", std_specular)
				_scale_param(sm, "wetness", road_wetness)
				var kerb: Variant = _base_param(sm, "base_colour") if sm.resource_name == "M_Curb" else null
				if kerb is Color:  # MaterialLibrary always sets it; a bare paving material has none to scale
					var f: float = float(KERB_TONE.get(id, MaterialLibrary.KERB_TONE)) / MaterialLibrary.KERB_TONE
					sm.set_shader_parameter("base_colour", Color(kerb.r * f, kerb.g * f, kerb.b * f, kerb.a))
			FACADE_SHADER:
				for k: String in ["wall_darken", "wall_gloss", "wet_darken", "wet_gloss", "streak_darken", "streak_gloss", "grime"]:
					_scale_param(sm, k, wall_wet)
	elif m is StandardMaterial3D:
		var st: StandardMaterial3D = m
		var k: float = -1.0
		var iron: bool = st.resource_name == "M_Manhole" or st.resource_name == "M_Grate"
		if st.resource_name.begins_with("M_Container_") or st.resource_name == "M_Metal_Red":
			k = container_albedo
		elif st.resource_name == "M_WindowAtlas":
			k = pane_std_albedo
		elif iron:
			k = 1.5 if st.resource_name == "M_Grate" and road_iron != Color.WHITE else 1.0  # the grates are authored darker
		if k >= 0.0:
			if not st.has_meta(&"tod_albedo"):
				st.set_meta(&"tod_albedo", st.albedo_color)
			var cc: Color = st.get_meta(&"tod_albedo")
			if iron:
				cc = Color(cc.r * road_iron.r, cc.g * road_iron.g, cc.b * road_iron.b, cc.a)
			st.albedo_color = Color(clampf(cc.r * k, 0.0, 1.0), clampf(cc.g * k, 0.0, 1.0), clampf(cc.b * k, 0.0, 1.0), cc.a)
		if st.resource_name == "M_RoadPaint":
			_tune_road_paint(st)
		if st.metallic < 0.1 and st.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			if not st.has_meta(&"tod_specular"):
				st.set_meta(&"tod_specular", st.metallic_specular)
			st.metallic_specular = float(st.get_meta(&"tod_specular")) * std_specular
		if st.emission_enabled and not _keeps_emission(st.resource_name):
			if not st.has_meta(BASE_META):
				st.set_meta(BASE_META, st.emission_energy_multiplier)
			st.emission_energy_multiplier = float(st.get_meta(BASE_META)) * neon_scale


func _tune_window(sm: ShaderMaterial) -> void:
	var skyline: bool = sm.resource_name.begins_with(SKYLINE_PREFIX)
	var glow: float = skyline_scale if skyline else window_scale
	if sm.resource_name == "M_ImpostorAtlas" and impostor_glow >= 0.0:
		glow = impostor_glow
	_scale_param(sm, "glow_energy", glow)
	if sm.resource_name == "M_ShopInterior":
		# The lit room behind shop glass is a night look: by day its dim interior_day_light painted over the shop picture
		# and every shop row read as dark empty glass.
		_scale_param(sm, "interior_strength", 1.0 if id == NIGHT else (0.5 if id == "sunset" else 0.0))
	if sm.resource_name == "M_ImpostorAtlas":
		var it: Variant = _base_param(sm, "tint")
		var ic: Color = it if it is Color else Color.WHITE
		sm.set_shader_parameter("shade_lift", impostor_lift)
		sm.set_shader_parameter("day_glass", clampf(1.0 - window_scale / 0.45, 0.0, 1.0))  # window_scale: 0 by day, 0.3 to 0.45 at sunset, 1 at night
		var g: float = ic.get_luminance()
		var v3: Vector3 = Vector3(ic.r, ic.g, ic.b).lerp(Vector3(g, g, g), impostor_desat) * impostor_scale
		sm.set_shader_parameter("tint", Color(v3.x, v3.y, v3.z, ic.a))
	if skyline:
		sm.set_shader_parameter("day_glass", clampf(1.0 - skyline_scale / 0.2, 0.0, 1.0))  # skyline_scale: 0 by day, 0.2 at sunset
		var tint: Variant = _base_param(sm, "tint")
		if tint is Color:
			var c: Color = tint
			sm.set_shader_parameter("tint", Color(c.r * skyline_brighten, c.g * skyline_brighten, c.b * skyline_brighten, c.a))
		elif tint is Vector3:
			sm.set_shader_parameter("tint", (tint as Vector3) * skyline_brighten)
	elif sm.resource_name == "M_WindowAtlas":
		_scale_param(sm, "albedo_scale", pane_albedo_scale)
		# The glass mirrors this hour's sky (analytic, in the shader); night keeps the authored dim reflection.
		var base_reflect: Variant = _base_param(sm, "glass_reflect")
		if glass_sky_reflect >= 0.0 and sky_params.has("zenith_colour"):
			sm.set_shader_parameter("glass_reflect", glass_sky_reflect)
			sm.set_shader_parameter("sky_zenith", sky_params["zenith_colour"])
			sm.set_shader_parameter("sky_horizon", sky_params["horizon_colour"])
			sm.set_shader_parameter("sun_dir", sun_world)
			sm.set_shader_parameter("sun_colour", sun_color)
		elif base_reflect != null:
			sm.set_shader_parameter("glass_reflect", float(base_reflect))
			sm.set_shader_parameter("sky_zenith", Color(0.02, 0.035, 0.085))
			sm.set_shader_parameter("sky_horizon", Color(0.10, 0.08, 0.20))
			sm.set_shader_parameter("sun_colour", Color(0.0, 0.0, 0.0))
		var mv: Variant = _base_param(sm, "metallic_value")
		if mv != null:
			sm.set_shader_parameter("metallic_value", clampf(float(mv) + pane_reflect, 0.0, 1.0))


## Stores the authored value of a shader parameter on first use and returns it.
func _base_param(sm: ShaderMaterial, param: String) -> Variant:
	var key: StringName = StringName("tod_" + param)
	if not sm.has_meta(key):
		sm.set_meta(key, {"v": sm.get_shader_parameter(param)})  # boxed: set_meta(null) would erase the key
	return (sm.get_meta(key) as Dictionary)["v"]


## Capture tuning only: `-- --sheen=0` gives the before frames of CITY_TOD_AUDIT.md, other values try a strength.
static func _sheen_arg(default_value: float) -> float:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--sheen="):
			return float(a.trim_prefix("--sheen="))
	return default_value


func _scale_param(sm: ShaderMaterial, param: String, factor: float) -> void:
	var base: Variant = _base_param(sm, param)
	if base == null:
		return
	sm.set_shader_parameter(param, float(base) * factor)


## Painted markings: the authored colour scaled so its brightest channel is this hour's ROAD_PAINT grey (the slight
## warmth stays). An hour that is not listed (night) gets the authored colour back.
func _tune_road_paint(st: StandardMaterial3D) -> void:
	if not st.has_meta(&"tod_albedo"):
		st.set_meta(&"tod_albedo", st.albedo_color)
	var c: Color = st.get_meta(&"tod_albedo")
	var grey: float = float(ROAD_PAINT.get(id, -1.0))
	var top: float = maxf(c.r, maxf(c.g, c.b))
	if grey < 0.0 or top <= 0.0:
		st.albedo_color = c
		return
	var f: float = grey / top
	st.albedo_color = Color(c.r * f, c.g * f, c.b * f, c.a)


static func _keeps_emission(mat_name: String) -> bool:
	return _has_prefix(mat_name, KEEP_EMISSION)


static func _has_prefix(nm: String, prefixes: PackedStringArray) -> bool:
	for p: String in prefixes:
		if nm.begins_with(p):
			return true
	return false
