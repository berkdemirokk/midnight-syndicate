shader_type spatial;
// Wet asphalt for the Mobile renderer. No SSR: the wet look comes from roughness, darkening,
// rain ripple normals in puddles and an optional mirrored-camera texture (planar_reflection).
// Vertex colour: R = puddle mask (1 = standing water), G = wear (1 = racing groove).
// UV is world XZ in metres, so the texture scale is the same on every road piece.

render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D planar_reflection : source_color, filter_linear_mipmap, repeat_disable;
// Baked contact AO of the road. White = no AO. Two layouts:
//  * world map (assets_src/pipeline/bake_road_ao_world.py): a top-down image over the road's XZ rect, sampled from the
//    fragment's world position; ao_world_rect = (x0, z0, 1/size_x, 1/size_z), set when z > 0. Chunking, UV layers and
//    mesh splitting cannot break it (BLOCKERS B35: the UV2 atlas made a per-triangle checkerboard);
//  * legacy UV2 atlas (bake_road_ao.py), used while ao_world_rect.z is 0.
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec4 ao_world_rect = vec4(0.0);

// One texture tile per this many metres.
uniform float tile_metres : hint_range(0.5, 20.0) = 4.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
// Scales how much of the vertex puddle mask becomes standing water.
uniform float puddle_level : hint_range(0.0, 1.0) = 0.5;
// Rain makes the ripples stronger and the damp sheen a little rougher.
uniform float rain_intensity : hint_range(0.0, 1.0) = 0.0;
// Colour cast only (white = none). Not for brightness: a source_color value is converted from sRGB to linear, so a
// 1.2 multiplier written here became x1.52.
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Brightness of the asphalt, linear (a float is not colour-converted). 1 = the scan as it is. Set per hour, preset and
// track by TimeOfDay.ROAD_TONE.
uniform float albedo_scale : hint_range(0.0, 4.0) = 1.0;
// 0 = off. Set by PlanarReflection when it is attached and turned on.
uniform float planar_enabled : hint_range(0.0, 1.0) = 0.0;
// World -> mirror-camera clip space (projection * view of the mirror camera). Set by PlanarReflection.
uniform mat4 planar_vp;
// The mirror texture is tonemapped (lights clip at 1), so the reflection is boosted to read as light.
uniform float reflection_strength : hint_range(0.0, 6.0) = 1.8;
// Streak step in mirror-texture UV: how far bright lights stretch toward the viewer. Larger = longer light streaks.
uniform float reflection_smear : hint_range(0.0, 0.05) = 0.007;
// Blur radius (mirror-texture UV) at roughness 0.33; scales with the road's own roughness, so a puddle stays sharp and
// damp asphalt scatters the reflection into a soft glow.
uniform float reflection_blur_x : hint_range(0.0, 0.05) = 0.011;
// Length of the vertical streak kernel of the mirror, 0 = none (per track). Puddles stay short whatever this is.
uniform float vertical_streak : hint_range(0.0, 2.0) = 1.0;
// Reflected luminance above which a light stretches into a vertical streak. Dim facades blur but do not streak.
uniform float reflection_streak_threshold : hint_range(0.0, 2.0) = 0.8;
// How far the asphalt grain pushes the reflection around on damp (not flooded) road.
uniform float reflection_grain : hint_range(0.0, 0.1) = 0.022;
// Share of the mirror that damp asphalt shows compared with standing water.
uniform float damp_reflectivity : hint_range(0.0, 1.0) = 0.42;
// Luminance band of the mirror image that a damp (non-puddle) patch still reflects: below lo nothing, above hi all.
// Anti-tiling second read (turned 37 deg). Off for patterned stone (setts would cross at two angles).
uniform float anti_tile : hint_range(0.0, 1.0) = 1.0;
uniform float damp_light_lo : hint_range(0.0, 1.0) = 0.4;
uniform float damp_light_hi : hint_range(0.0, 1.0) = 1.0;
// Daylight wear: macro tone, repair patches, drain grates, oil band and surface grain. 0 = flat.
uniform float sett_weathering : hint_range(0.0, 1.0) = 0.0;
uniform float dry_detail : hint_range(0.0, 1.0) = 1.0;
// Road surface detail in the road mesh's own UV (U across from the left edge, V along the lap, metres; build_road.py):
// long repair trenches, skid-mark pairs bending across the lane, crack networks in tired patches, worn lane arrows and
// grime in the gutter band of the puddle mask. Procedural: no texture, no extra draw, the same on Low. 0 = off (setts).
uniform float surface_detail : hint_range(0.0, 1.0) = 0.0;
// Share of the stock specular (0.5), set per hour by TimeOfDay.road_specular.
uniform float specular_scale : hint_range(0.0, 1.0) = 1.0;
// Mirror colour: share of the reflection's saturation kept (1 = as the mirror sees it; neon sheets read less orange).
uniform float reflection_saturation : hint_range(0.0, 1.0) = 0.85;
// Damp road mirrors in metre-scale patches instead of one even sheet (0 = even).
uniform float damp_patchiness : hint_range(0.0, 1.0) = 0.45;
// How much the baked contact AO darkens the road (kerbs, wall bases). 0 = off.
uniform float ao_strength : hint_range(0.0, 1.0) = 0.8;
// Share of the normal map and grain tilt kept. TimeOfDay lowers it at sunset: the 6 degree sun glints on every
// tilted texel and a dry road read as a rippled orange water sheet (CITY_TOD_AUDIT.md).
uniform float normal_strength : hint_range(0.0, 1.0) = 1.0;
// Linear contrast of the scan around its mean (0.10), set per hour by TimeOfDay.road_scan_contrast. 1 = the scan as it is.
// By day the cleaned asphalt_02 read as flat grey concrete (golden pairs vs 5beffe7b); night keeps 1.
uniform float scan_contrast : hint_range(0.0, 3.0) = 1.0;

// Cheap stand-in for the planar mirror (Low preset, night): a cool dusk-sky sheen in patches, strongest at grazing angles.
// No light, no texture read: the Low road reads as wet asphalt instead of black. 0 = off. Set by TimeOfDay.road_sheen.
uniform float sheen_strength : hint_range(0.0, 2.0) = 0.0;
uniform vec3 sheen_color : source_color = vec3(0.115, 0.12, 0.13);  // was 0.09, 0.11, 0.16: the tonemapper's toe steepens a tint, the near-black road read blue
// Above 0 = the Low preset's wet night without a mirror (RaceScene sets it with the street picture). The picture is not
// read any more: its lamps, windows and moon are not where this road's are, so every streak it drew had no light above it
// (Bogaz Low, 2026-12-11). The real lamps streak through their own highlight on the smooth film instead.
uniform sampler2D pano_reflection : source_color, filter_linear_mipmap, repeat_enable;
uniform float pano_strength : hint_range(0.0, 4.0) = 0.0;
// Long highlight streak of the planar mirror (0 = off, per track at night): six more taps further down the mirror image,
// only where a tap is a light. A light is judged by its brightest channel, not luminance: a clipped red or blue neon has a
// luminance of 0.1-0.3 and never reached the luminance threshold or the damp light gate, so only white lamps streaked.
// The streak keeps its colour (streak_saturation > 1 deepens it), bypasses reflection_saturation and has a soft shoulder,
// so it does not burn to white.
uniform float streak_length : hint_range(0.0, 1.0) = 0.0;
uniform float streak_saturation : hint_range(0.0, 2.0) = 1.0;
// Bold streak (pass 2, 0 = off: the streak joins the mirror as in pass 1). The long streak is added to EMISSION on its own,
// not through the pool mask: damp asphalt between the pools kept 5 % of the mirror, so the streaks only showed in pools.
// Twelve taps over a longer reach, a saturation-aware threshold (a saturated light streaks from streak_threshold, a pale
// one only from 0.85: lit beige facades do not sheet), and a hue-keeping cap on the brightest channel instead of a white clip.
uniform bool broken_film = false;
uniform float streak_gain : hint_range(0.0, 8.0) = 0.0;
uniform float streak_threshold : hint_range(0.0, 1.0) = 0.8;
uniform float streak_cap : hint_range(0.5, 4.0) = 1.3;
// Break-up of the mirror and the bold streak (0 = off, per track at night): 1 m noise cells cut the long mirror columns
// into short soft dashes, and the road nearest the camera (under 3-16 m) keeps less of the mirror. The hard gold bars of
// the lit shop fronts on Yildirim, Dolapdere and Nisantasi read as glass, not wet asphalt (lead review 2026-12-07).
uniform float streak_break : hint_range(0.0, 1.0) = 0.0;
// Near guard (0 = off; Taksim sets it): the mirror's streaks have a fixed length on screen, so a lit shop front a few
// metres from a low camera (spot, crash or replay views) mirrored as gold bars from the kerb to the bottom of the frame.
// Within this many metres of the camera, longer when the eye is low, the bold and the short streak fade out and the
// mirror is capped harder; the chase view's mid-distance streaks stay.
uniform float near_guard_m : hint_range(0.0, 60.0) = 0.0;
// Puddle mask variety of the mirror pools (0 = the round 3 m pools): pools stretched along the street diagonal, sizes varied
// by a 11 m noise, plus a sparse set of larger 7 m pools.
uniform float puddle_variety : hint_range(0.0, 1.0) = 0.0;
// Mild slow ripple of the wet surface without rain (0 = off): breaks the mirror a little, fades before it aliases.
uniform float wet_ripple : hint_range(0.0, 1.0) = 0.0;
// Low wet night, no mirror: up to 12 real light sources in view (RoadLightFeed writes them every frame). Each draws a
// highlight stretched along the view, sitting below its source: xyz = world position, w = source radius m; colour rgb
// linear, a = brightness. 0 lights = off (day, High, every other path).
uniform vec4 road_light_pos[12];
uniform vec4 road_light_col[12];
uniform int road_light_count = 0;
// Microfacet slope spread of the wet film: the vertical length of a streak (its width is this times the view cosine).
uniform float road_light_spread : hint_range(0.0, 0.3) = 0.04;
uniform float road_light_gain : hint_range(0.0, 8.0) = 1.0;

// Albedo cast of dry asphalt (not setts), same brightness as the plain scan. It cancels the warm sun, but it multiplies the
// ambient too: the full-strength 0.89/1.01/1.44 turned every building-shaded patch navy by day (Maslak shade B/R 1.42, cast off
// 0.83; 2026-12-11 A/B). TimeOfDay.dry_road_cast() sets it per hour: day = half-strength of this sun's own warmth, sunset and night keep this value.
uniform vec3 dry_cast = vec3(0.89, 1.01, 1.44);
// Roughness floor of the DRY surface (0 = off; setts by day). The scan's setts are smooth enough to throw the low sun back as a
// gold sheet and the blue sky as a pale sheen at a grazing angle ("wet polished plastic", Taksim day, referee 2026-12-11).
// Wet stone keeps the authored roughness.
uniform float dry_rough_min : hint_range(0.0, 1.0) = 0.0;
// Share of a directional light's own colour that dry asphalt (not setts) cancels, 0 = off. Direct light only: the ambient is
// left alone. An albedo cast cannot do this: it also multiplies the shade, and the full 0.89/1.01/1.44 cast made every
// building-shaded patch navy by day (Maslak shade B/R 1.42) while a weaker one left the sunlit road khaki (A/B 2026-12-11).
uniform float sun_neutral : hint_range(0.0, 1.0) = 0.0;
// Bounce light of the dry street (rgb, linear; 0 = off): the sunlit walls and ground throw light into the shade, which the
// renderer has no GI for, so building-shaded asphalt sat near black (Maslak and Nisantasi shade 26 of 255, A/B 2026-12-11).
// Added as emission times the albedo, so it follows the road's own tone and the baked contact AO. By day only.
uniform vec3 bounce_fill = vec3(0.0);
// Share of the scan's own hue pulled to grey, before dry_cast (0 = the scan as it is). The scan is olive: under a neutral
// day light it read as green-grey noise, under a low sun as orange (Bogaz, 2026-12-14).
uniform float albedo_desat : hint_range(0.0, 1.0) = 0.0;
// The damp film: the share of the albedo it keeps and its roughness. 0.3 / 0.2 is the shipped wet night (near black and
// glossy: with the mirror on top the road read as black glass). A track that wants damp asphalt raises both.
uniform float damp_albedo : hint_range(0.0, 1.0) = 0.3;
uniform float damp_rough : hint_range(0.05, 1.0) = 0.2;
// Added to the mirror pool thresholds: fewer and smaller patches of standing water (0 = the shipped pools).
uniform float pool_bias : hint_range(-0.3, 0.3) = 0.0;
// Sideways reach of the mirror's blur taps, in mirror UV (0 = the shipped vertical-only kernel). A rough damp film scatters
// across the view too: with vertical taps alone every lit window kept its crisp outline in the road.
uniform float reflection_spread : hint_range(0.0, 0.05) = 0.0;
// Share of the specular highlight that lamps (every light but the sun or moon) leave on the road, 1 = the engine's own.
// Also the share of the Low preset's own lamp streaks (the road_light path below).
// On a rougher damp film a strong lamp head draws a wide streak that clips to white, as bright as the lamp itself.
uniform float lamp_glint : hint_range(0.0, 1.0) = 1.0;
// Lowest roughness the lamps' highlight is drawn with (0 = the surface's own). The polished patches and the pools gave each
// lamp a mirror-sharp core that stayed at the clip point however small its share.
uniform float lamp_rough_min : hint_range(0.0, 1.0) = 0.0;
// The same for the moon's highlight on a wet road (1 = the engine's own). Under 1 the moon also takes lamp_rough_min: on the wet
// setts it stood as one blue-white disc next to the car, cut into zebra rings by the ripple (Taksim night, 2026-12-14).
uniform float moon_glint : hint_range(0.0, 1.0) = 1.0;
// Extra micro texture of the drier patches of a damp road (0 = off): the scan's grain contrast and the grain tilt are raised
// by this share where the wet-patch noise is dry. The wet patches and the pools keep their film as it is.
uniform float dry_micro : hint_range(0.0, 1.0) = 0.0;

// Speed streak (2026-12-14): 0 = off, 1 = full at about 200 km/h. RaceScene writes it, and only when it changes. The second read
// of the scan turns into a read in road space (mesh UV) that is stretched STREAK_STRETCH times along the lap, and the first
// read goes to a soft mip: the grain turns into streaks along the road, as in a camera with a 1/60 s shutter. The same texture
// reads as at rest. Lane paint is its own mesh and stays sharp.
uniform float speed_streak : hint_range(0.0, 1.0) = 0.0;
const float STREAK_STRETCH = 60.0;

varying vec3 world_pos;

// Cheap 2D hash, no sin(): stable on Mobile GPUs.
float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Smooth value noise in [0,1] for the daylight variation.
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0)), f.x), f.y);
}

// One layer of rain ripples: hashed cells, each with one expanding ring. Returns the
// normal offset (xy) for the layer at scale p. The ring fades to zero at the cell border and
// at its own centre, so neighbouring cells do not cut the rings (that cut was the sparkle).
vec2 ripple_offset(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = hash12(cell);
	float phase = fract(t * (0.5 + 0.5 * h) + h);
	vec2 centre = (vec2(hash12(cell + 7.1), hash12(cell + 3.7)) - 0.5) * 0.4;
	vec2 d = f - centre;
	float dist = length(d);
	float r = phase * 0.45;
	float x = (dist - r) * 14.0;
	// Ring profile: derivative of a damped sine, fades out as the ring grows.
	float g = cos(x) * exp(-abs(dist - r) * 8.0) * (1.0 - phase);
	float edge = 1.0 - smoothstep(0.3, 0.5, max(abs(f.x), abs(f.y)));
	float core = smoothstep(0.0, 0.04, dist);
	return normalize(d + vec2(1e-4)) * g * edge * core * 0.12;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz / tile_metres;
	float puddle = clamp(COLOR.r * puddle_level * 2.0, 0.0, 1.0) * wetness;
	float wear = COLOR.g;

	// the streak is strongest next to the car and keeps a share far out, where perspective hides the grain anyway
	float eye_m = length(world_pos - CAMERA_POSITION_WORLD);
	// Setts (anti_tile 0) take half of it and keep their joints: at full strength the rows of stones turned into long brown
	// planks in Taksim and in the Bosphorus back street (2026-12-14; 0.75 on the 17 cm stones still did).
	float rush = speed_streak * mix(0.5, 1.0, anti_tile);
	float spd = rush * mix(1.0, 0.6, smoothstep(12.0, 45.0, eye_m));
	float soft = 3.0 * spd;  // mip bias of the plain reads

	vec4 alb = texture(albedo_tex, uv, soft);
	vec3 base_n = texture(normal_tex, uv, soft).rgb;
	float base_r = texture(roughness_tex, uv, soft).r;

	// Daylight detail in world metres, so it never tiles visibly.
	vec2 wp = world_pos.xz;
	// Low preset, wet night (no mirror; RaceScene sets pano_strength).
	bool low_wet = planar_enabled < 0.5 && pano_strength > 0.0;
	if (low_wet) {
		// a few shallow pools: the mirror has its own pool mask, without it the road had standing water only where the mesh paints it
		puddle = max(puddle, smoothstep(0.66, 0.78, vnoise(wp / 3.2) * 0.6 + vnoise(wp / 1.1 + 7.0) * 0.4) * wetness);
	}
	// Anti-tiling: a second read of the scan, turned 37 degrees, 2.3 times finer and shifted, blended in everywhere (35 to
	// 65 % in 6.5 m world patches): the two grids never line up, so the tile does not repeat down the road, and the stones
	// next to the car are fine aggregate, not gravel. Albedo and roughness only (the normal would need its xy turned back too).
	vec2 uv_b = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 2.3 + vec2(0.31, 0.67);
	float tb = (0.35 + 0.3 * smoothstep(0.3, 0.7, vnoise(wp / 6.5 + 17.0))) * anti_tile;
	// Speed: the second read fades out, changes to the stretched road-space read at zero weight and fades in again.
	if (rush > 0.2) {
		uv_b = vec2(UV.x, UV.y / STREAK_STRETCH) * 0.8 / tile_metres;
		tb = smoothstep(0.2, 1.0, rush) * spd / rush * 0.85;
	} else {
		tb *= 1.0 - rush / 0.2;
	}
	alb.rgb = mix(alb.rgb, texture(albedo_tex, uv_b).rgb, tb);
	base_r = mix(base_r, texture(roughness_tex, uv_b).r, tb);
	// Wet patches in world metres: shared by the damp darkening and the mirror amount.
	float wet_raw = vnoise(wp / 7.0) * 0.65 + vnoise(wp / 2.2) * 0.35;
	float wet_noise = smoothstep(0.38, 0.62, wet_raw);
	float micro = 1.0 + dry_micro * (1.0 - wet_noise);
	// two reads blended at tb keep sqrt(tb^2 + (1 - tb)^2) of the grain contrast (0.71 at an even mix): put it back
	// Dry asphalt next to the camera: the full contrast read as salt and pepper at the bottom of every day frame (2026-12-14), so
	// it is calmer within about 20 m; a streak is an average along the road, so it is fainter than the grain it comes from.
	float calm = mix(1.0, mix(0.6, 1.0, smoothstep(6.0, 24.0, eye_m)), (1.0 - wetness) * anti_tile);
	float grain_gain = scan_contrast * micro * inversesqrt(tb * tb + (1.0 - tb) * (1.0 - tb)) * mix(calm, 0.22, spd);
	alb.rgb = max(mix(vec3(0.10), alb.rgb, grain_gain), vec3(0.0));
	// Dry asphalt (not setts) leans cool: the warm sun (linear 1.0, 0.79, 0.54) turned the neutral scan yellow-brown by day.
	alb.rgb = mix(alb.rgb, vec3(dot(alb.rgb, vec3(0.2126, 0.7152, 0.0722))), albedo_desat);
	alb.rgb *= mix(vec3(1.0), dry_cast, (1.0 - wetness) * anti_tile);
	// Metres per pixel: procedural detail finer than about two pixels has no mip level and crawls/sparkles while the
	// car moves (owner report "the road slides"). Each fine term fades out before it aliases.
	float px = length(fwidth(wp));
	float aa_grain = (1.0 - smoothstep(0.02, 0.06, px)) * (1.0 - spd) * calm;  // 0.14 m grain normal
	float aa_bars = 1.0 - smoothstep(0.01, 0.04, px);   // 0.11 m grate bars
	float aa_rubber = 1.0 - smoothstep(0.08, 0.2, px);  // 0.4 m rubber noise
	// Wet roads (night, rain) keep the mirror look: the dry detail fades with wetness.
	float dd = dry_detail * (1.0 - 0.6 * wetness);
	float macro = vnoise(wp / 14.0) * 0.6 + vnoise(wp / 4.5) * 0.3 + vnoise(wp / 1.3) * 0.1 - 0.5;
	float tone = 1.0 + macro * 0.24 * dd;
	// speed: soft bands a hand wide and several metres long carry the streak where the fine ones are too thin to see
	tone += (vnoise(UV * vec2(5.0, 0.22)) - 0.5) * 0.18 * spd * (1.0 - smoothstep(0.08, 0.2, px));
	// Repair patches: one hashed rectangle per 8 m cell, about a third of the cells, tone shifted.
	vec2 pc = wp / 8.0;
	vec2 pcell = floor(pc);
	vec2 pl = fract(pc) - 0.5 - (vec2(hash12(pcell + 2.3), hash12(pcell + 9.1)) - 0.5) * 0.4;
	vec2 psz = vec2(0.14, 0.1) + vec2(hash12(pcell + 4.4), hash12(pcell + 6.6)) * 0.22;
	vec2 pe = 1.0 - smoothstep(psz, psz + 0.02, abs(pl));
	float patch = step(hash12(pcell), 0.3) * pe.x * pe.y * dd;
	tone *= 1.0 + (hash12(pcell + 11.0) - 0.5) * 0.18 * patch;
	// Drain grates: about one per 24 m cell, random turn, dark disc with bars and a rim.
	vec2 gcell = floor(wp / 24.0);
	vec2 gd = (fract(wp / 24.0) - 0.5) * 24.0 - (vec2(hash12(gcell + 17.0), hash12(gcell + 19.0)) - 0.5) * 14.0;
	float ga = hash12(gcell + 23.0) * 6.2832;
	vec2 gq = mat2(vec2(cos(ga), sin(ga)), vec2(-sin(ga), cos(ga))) * gd;
	float gl = length(gd);
	float disc = 1.0 - smoothstep(0.36, 0.40, gl);
	float rim = smoothstep(0.34, 0.38, gl) * (1.0 - smoothstep(0.42, 0.46, gl));
	float bars = mix(0.5, max(smoothstep(0.35, 0.5, abs(fract(gq.x * 9.0) - 0.5)), smoothstep(0.35, 0.5, abs(fract(gq.y * 9.0) - 0.5))), aa_bars);
	float grate = step(hash12(gcell + 29.0), 0.15) * dd;
	tone *= 1.0 - grate * (disc * (0.55 - 0.3 * bars) + 0.3 * rim);
	float sd = surface_detail * dd;
	float rough_add = 0.0;
	float paint = 0.0;
	if (sd > 0.0) {
		vec2 ruv = UV;
		// repair trench: half of the 70 m cells, 0.7-1.3 m wide, 15-45 m long, darker and smoother fresh asphalt
		float tc = floor(ruv.y / 70.0);
		float tv = ruv.y - tc * 70.0 - hash12(vec2(tc, 3.1)) * 40.0;
		float tw = 0.35 + hash12(vec2(tc, 9.9)) * 0.3;
		float trench = step(hash12(vec2(tc, 1.7)), 0.5) * step(0.0, tv) * step(tv, 15.0 + hash12(vec2(tc, 5.3)) * 30.0)
			* (1.0 - smoothstep(tw, tw + 0.03, abs(ruv.x - (1.0 + hash12(vec2(tc, 7.7)) * 9.0))));
		tone *= 1.0 - 0.28 * trench * sd;
		rough_add -= 0.12 * trench;
		// skid marks: a tyre pair 1.6 m apart in 60 % of the 45 m cells, bending across the lane, fading in and out
		float kc = floor(ruv.y / 45.0);
		float kf = (ruv.y - kc * 45.0 - hash12(vec2(kc, 11.0)) * 15.0) / (12.0 + hash12(vec2(kc, 13.0)) * 18.0);
		float ku = 2.0 + hash12(vec2(kc, 17.0)) * 8.0 + (hash12(vec2(kc, 19.0)) - 0.5) * 3.0 * kf * kf;
		float kd = min(abs(ruv.x - ku - 0.8), abs(ruv.x - ku + 0.8));
		float skid = step(hash12(vec2(kc, 23.0)), 0.6) * step(0.0, kf) * step(kf, 1.0) * (1.0 - smoothstep(0.08, 0.13, kd))
			* sin(clamp(kf, 0.0, 1.0) * 3.1416) * (0.55 + 0.45 * vnoise(ruv * vec2(3.0, 0.4)));
		tone *= 1.0 - 0.45 * skid * sd;
		rough_add -= 0.1 * skid;
		// cracks: edges of a 1.6 m Worley cell pattern inside 9 m patches of tired asphalt, faded out before they alias
		float aa_crack = 1.0 - smoothstep(0.015, 0.05, px);
		float tired = smoothstep(0.55, 0.7, vnoise(wp / 9.0 + 3.0));
		if (aa_crack * tired > 0.0) {
			vec2 cp = wp / 1.6;
			vec2 ci = floor(cp);
			vec2 cf = fract(cp);
			float d1 = 8.0;
			float d2 = 8.0;
			for (int y = -1; y <= 1; y++) {
				for (int x = -1; x <= 1; x++) {
					vec2 g = vec2(float(x), float(y));
					float d = length(g + vec2(hash12(ci + g), hash12(ci + g + 19.1)) - cf);
					d2 = d < d1 ? d1 : min(d2, d);
					d1 = min(d1, d);
				}
			}
			float crack = (1.0 - smoothstep(0.008, 0.026, d2 - d1)) * tired * aa_crack * (1.0 - spd);
			// broken into short hairlines: the closed 1.6 m polygons read as a drawn net by day (2026-12-14)
			crack *= smoothstep(0.45, 0.7, vnoise(wp * 1.1 + 23.0));
			tone *= 1.0 - 0.28 * crack * sd;
			rough_add += 0.1 * crack;
		}
		// worn lane arrow every 160 m, 3 m in from the left edge, pointing along the lap
		vec2 al = vec2(ruv.x - 3.0, ruv.y - floor(ruv.y / 160.0) * 160.0 - 20.0);
		float shaft = (1.0 - smoothstep(0.12, 0.14, abs(al.x))) * step(0.0, al.y) * step(al.y, 2.6);
		float head = step(2.6, al.y) * step(al.y, 3.8) * (1.0 - smoothstep(0.0, 0.03, abs(al.x) - 0.45 * (3.8 - al.y)));
		paint = max(shaft, head) * smoothstep(0.25, 0.55, vnoise(wp * 2.2 + 5.0)) * 0.85;
		// gutter grime: the edge band of the puddle mask (and the puddle sites) collect dark dirt
		float grime = smoothstep(0.45, 0.7, COLOR.r) * (0.7 + 0.3 * vnoise(wp * 1.3));
		tone *= 1.0 - 0.3 * grime * sd;
	}

	// Damp asphalt: darker, a little glossy. Groove: darker and smoother.
	float damp = wetness * mix(1.0 - damp_patchiness * 0.9, 1.0, wet_noise) * (1.0 - puddle * 0.5);
	vec3 col = alb.rgb * tint.rgb * albedo_scale * mix(1.0, damp_albedo, damp);
	// Rubber laid on the racing groove (was a 7 % tint: invisible) and oil stains in the lanes.
	float rubber = wear * (0.27 + 0.14 * mix(0.5, vnoise(wp * 2.5), aa_rubber)) * dd;
	float oil = smoothstep(0.64, 0.82, vnoise(wp / 3.1 + 40.0)) * dd;
	// The scan repeats every 1.2 m. Break it up with the existing moisture field and baked racing groove.
	col *= 1.0 + sett_weathering * (0.38 * (0.5 - wet_noise) - 0.55 * wear);
	col *= tone * (1.0 - rubber) * (1.0 - 0.13 * oil);
	col *= mix(vec3(1.0), vec3(0.96, 0.97, 1.02), patch);
	col *= mix(1.0, 0.72, wear * wetness);
	col = mix(col, vec3(0.42) * tint.rgb * albedo_scale, paint * sd);
	col = mix(col, col * 0.15, puddle);

	// Low wet night: the lamps' own highlights carry the wet look, so the film is smoother and even (0.15: a defined streak
	// about as wide as its lamp's glow), and the grain breaks it into glints instead of the metre-wide roughness blotches
	// that smeared every highlight into a soft blob.
	float rough = mix(base_r, low_wet ? 0.15 : damp_rough, damp);
	if (broken_film && planar_enabled > 0.5) {
		rough = mix(mix(0.77, 0.42, wet_noise), 0.17, puddle);
	} else {
		rough = mix(rough, 0.08, puddle);
	}
	rough *= mix(1.0, 0.6, wear * wetness);
	rough *= (1.0 - 0.18 * rubber * 4.0) * (1.0 - 0.3 * oil);  // polished rubber and oil are smoother than the stone
	// Damp road breaks up in world metres: a 2.6 m and a 0.9 m noise make it rough in patches, so the mirror breaks
	// into streaks instead of one even sheet. Puddles (puddle) and dry road are not touched.
	float breakup = vnoise(wp / 2.6) * 0.65 + vnoise(wp / 0.9) * 0.35;
	rough = mix(rough, clamp(rough + (breakup - 0.5) * (low_wet ? 0.12 : 0.4), 0.05, 1.0), damp * (1.0 - puddle));
	// Dry road: roughness follows the macro tone and the polished racing groove, so the low sun shows patches, not a flat sheet.
	rough = clamp(rough + macro * 0.18 * dd - wear * 0.08 * dd, 0.05, 1.0);
	rough = clamp(rough + rough_add * sd + paint * sd * 0.2, 0.05, 1.0);

	// World-space normal for a flat road: texture x -> world X, texture y -> world Z, up = Y.
	// Puddles flatten it to up and carry ripples.
	vec2 tn = base_n.xy * 2.0 - 1.0;
	vec2 cn = vec2(0.0);
	if (low_wet) {
		// at driving distance the scan's normal map is mipped flat, and a flat film drew every lamp as one even bar: a second
		// read three times coarser keeps a tilt the highlight breaks on (the mirrored elevation moves by twice the tilt)
		cn = texture(normal_tex, uv * 0.33 + vec2(0.43, 0.11)).xy * 2.0 - 1.0;
		tn += cn * 0.6;
	}
	float grain_k = (low_wet ? 0.8 : 0.5) * normal_strength * micro * (1.0 - 0.6 * spd) * calm;
	vec3 wn = normalize(vec3(tn.x * grain_k, 1.0, tn.y * grain_k));
	// Damp asphalt keeps its grain: that grain is what breaks the mirror into wet glitter.
	// Only standing water goes flat.
	wn = normalize(mix(wn, vec3(0.0, 1.0, 0.0), clamp(puddle + damp * (low_wet ? 0.1 : 0.3), 0.0, 1.0)));
	// Fine grain tilt: the low sun shows it as a fine speckle on dry road.
	vec2 gr = vec2(vnoise(wp * 7.0 + vec2(0.5, 0.0)) - vnoise(wp * 7.0 - vec2(0.5, 0.0)), vnoise(wp * 7.0 + vec2(0.0, 0.5)) - vnoise(wp * 7.0 - vec2(0.0, 0.5)));
	wn = normalize(wn + vec3(gr.x, 0.0, gr.y) * 0.35 * dd * normal_strength * micro * (1.0 - puddle) * aa_grain);
	if (puddle > 0.001) {
		float t = TIME * (0.8 + 1.2 * rain_intensity);
		vec2 r1 = ripple_offset(world_pos.xz * 1.5, t);
		vec2 r2 = ripple_offset(world_pos.xz * 2.7 + 0.37, t * 1.31);
		vec2 rip = (r1 + r2) * rain_intensity * puddle;
		wn = normalize(wn + vec3(rip.x, 0.0, rip.y));
	}

	if (wet_ripple > 0.0 && wetness > 0.0) {
		float tt = TIME * 0.35;
		vec2 rp = wp * 1.7;
		vec2 rg = vec2(vnoise(rp + vec2(0.5, 0.0) + tt) - vnoise(rp - vec2(0.5, 0.0) + tt),
			vnoise(rp + vec2(0.0, 0.5) - tt) - vnoise(rp - vec2(0.0, 0.5) - tt));
		float aa_rip = 1.0 - smoothstep(0.05, 0.15, px);
		wn = normalize(wn + vec3(rg.x, 0.0, rg.y) * 0.06 * wet_ripple * wetness * aa_rip);
	}

	vec2 ao_uv = ao_world_rect.z > 0.0 ? (world_pos.xz - ao_world_rect.xy) * ao_world_rect.zw : UV2;
	float ao = mix(1.0, texture(ao_tex, ao_uv).r, ao_strength);
	ALBEDO = col * ao;
	ROUGHNESS = mix(max(rough, dry_rough_min), rough, wetness);
	// Specular is left on: real lamp lights give long GGX streaks on the low-roughness puddles.
	SPECULAR = 0.5 * specular_scale;
	METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	if (planar_enabled > 0.5) {
		// Project this road point into the mirror camera: the texel it hits is the reflected scene
		// seen from the mirrored viewpoint.
		vec4 c = planar_vp * vec4(world_pos, 1.0);
		vec2 suv = c.xy / c.w * 0.5 + 0.5;
		suv.y = 1.0 - suv.y;
		// Grain breaks the mirror on damp asphalt; puddles stay almost clean.
		// A stone tilted along the view moves its reflection up or down the mirror, one tilted across it moves it sideways
		// far less: the grain spreads each light into a vertical streak of glints (world-anchored, mip-filtered normal),
		// not a sideways shear. Was wn.xz in world axes, isotropic.
		vec2 along = normalize(world_pos.xz - CAMERA_POSITION_WORLD.xz + vec2(1e-4));
		vec2 tilt = vec2(dot(wn.xz, vec2(-along.y, along.x)) * 0.6, dot(wn.xz, along) * 3.0);
		suv += tilt * mix(reflection_grain, reflection_grain * 0.12, puddle);
		// Vertical streak kernel: 5 taps down the mirror image, length from the road's roughness. Damp asphalt stretches
		// lights toward the viewer (long vertical streaks); a puddle is nearly a clean mirror (short kernel). Fixed taps,
		// no screen-space jitter (screen-anchored grain made the road look like it slides).
		float blur_r = reflection_blur_x * clamp(rough * 7.0, 0.35, 2.5);
		float texel_v = 1.0 / float(max(textureSize(planar_reflection, 0).y, 1));
		vec3 refl = vec3(0.0);
		float wsum = 0.0;
		if (vertical_streak > 0.0) {
			float vert = blur_r * vertical_streak * mix(2.4, 0.45, puddle);
			// Tap step at most 2 mirror texels, so bilinear filtering joins the taps: 5 taps about 15 texels apart printed
			// every small light as a ladder of stacked copies (Bogaz High night, 2026-12-11).
			float vstep = min(vert * 0.25, 2.0 * texel_v);
			float hstep = 0.25 * reflection_spread * mix(1.0, 0.25, puddle);  // standing water keeps its outline
			for (int i = -4; i <= 4; i++) {
				float w = 1.0 - 0.15 * float(abs(i));
				// (i * 2 + 16) % 9 visits 0..8 once each: nine sideways steps in an order unrelated to the vertical one, same nine reads
				refl += texture(planar_reflection, suv + vec2(float((i * 2 + 16) % 9 - 4) * hstep, float(i) * vstep)).rgb * w;
				wsum += w;
			}
		} else {
			// vertical_streak 0 (a track that asks for it): the previous 12-tap golden-angle disk, not an unblurred mirror.
			for (int i = 0; i < 12; i++) {
				float fi = float(i) + 0.5;
				float a = fi * 2.39996;
				float rr = sqrt(fi / 12.0);
				vec2 o = vec2(cos(a), sin(a) * 1.8) * rr * blur_r;
				float w = 1.0 - 0.5 * rr;  // soft edge: outer taps count less, no ring
				refl += texture(planar_reflection, suv + o).rgb * w;
				wsum += w;
			}
		}
		refl /= wsum;
		// Dim facades: the blurred mirror below a luminance knee is pulled down, so the street reads as dark asphalt with
		// lights on it, not a milky sheet.
		refl *= mix(0.3, 1.0, smoothstep(0.12, 0.5, dot(refl, vec3(0.2126, 0.7152, 0.0722))));
		// Streak: three taps down the mirror image, one step apart. The step is at least one mirror texel, so the taps
		// read as a continuous line, not stepped ghost copies (the Taksim blocks). Added only where the tap is a light above
		// the threshold, so lamps and neon stretch toward the viewer and the dim street does not.
		float smear = max(reflection_smear * mix(1.0, 0.45, puddle), texel_v);
		float sstep = min(smear, 2.0 * texel_v);  // the 3 light-streak taps join under bilinear filtering, no stepped copies
		vec3 streak = vec3(0.0);
		vec3 lstreak = vec3(0.0);
		// Taps 1-3: the light streak, one smear step apart. Taps 4-9 (streak_length > 0): the long highlight streak, further
		// down at a longer step, one texture read site for both.
		bool bold = streak_gain > 0.0;
		float lstep = bold ? max(min(smear * (4.0 + 20.0 * streak_length), 0.35) * 0.75 / 12.0, texel_v) : max(smear * (2.0 + 6.0 * streak_length), texel_v);
		int n_taps = streak_length > 0.0 ? (bold ? 15 : 9) : 3;
		// Bold taps start at a phase hashed per 12 cm of road (world-anchored, not screen: no sliding grain), so a small light
		// fills its streak instead of printing stepped copies one tap apart. Fades to a fixed phase where the cells alias.
		float lphase = 0.0;
		for (int j = 1; j <= n_taps; j++) {
			float off = j <= 3 ? float(j) * sstep : 3.0 * smear + (float(j - 3) + lphase) * lstep;
			// One read a tap; the phase is fixed (a per-cell hash read as speckle, R4-LIG-03).
			vec3 t = texture(planar_reflection, suv + vec2(0.0, off)).rgb;
			if (j <= 3) {
				float tl = dot(t, vec3(0.2126, 0.7152, 0.0722));
				streak += t * smoothstep(reflection_streak_threshold, reflection_streak_threshold + 0.2, tl) * (0.5 - float(j) * 0.1);
			} else {
				float tm = max(t.r, max(t.g, t.b));
				if (bold) {
					float sat = (tm - min(t.r, min(t.g, t.b))) / max(tm, 1e-4);
					// tail lights: deep red is dim in the tonemapped mirror, so it streaks from a lower level and a little stronger
					float red = smoothstep(0.4, 0.8, (t.r - max(t.g, t.b)) / max(tm, 1e-4));
					float thr = mix(mix(0.85, streak_threshold, smoothstep(0.25, 0.6, sat)), streak_threshold * 0.65, red);
					lstreak += t * smoothstep(thr, thr + 0.12, tm) * (1.0 - float(j - 3) / 13.0) * (1.0 + 0.8 * red);
				} else {
					lstreak += t * smoothstep(reflection_streak_threshold, reflection_streak_threshold + 0.15, tm) * (1.0 - float(j - 3) / 7.0);
				}
			}
		}
		float guard = 1.0;
		if (near_guard_m > 0.0) {
			float eye_h = max(CAMERA_POSITION_WORLD.y - world_pos.y, 0.3);
			float reach = near_guard_m * clamp(1.6 / eye_h, 1.0, 3.0);
			guard = smoothstep(reach * 0.35, reach, length(world_pos - CAMERA_POSITION_WORLD));
		}
		refl += streak * guard;
		if (streak_length > 0.0 && bold) {
			lstreak *= 0.16;  // 12 taps, falloff weights sum to about 6.5: a lone bright light still reads at full gain
			float bl = dot(lstreak, vec3(0.2126, 0.7152, 0.0722));
			lstreak = max(mix(vec3(bl), lstreak, streak_saturation), vec3(0.0));
		} else if (streak_length > 0.0) {
			lstreak *= streak_length * 0.5 * mix(1.0, 0.4, puddle);
			float ll = dot(lstreak, vec3(0.2126, 0.7152, 0.0722));
			lstreak = max(mix(vec3(ll), lstreak, streak_saturation), vec3(0.0));
			lstreak /= (1.0 + ll * 0.6);
		}
		float rl = dot(refl, vec3(0.2126, 0.7152, 0.0722));
		// Damp asphalt is rough: only lights survive in its reflection, the lit facades between them do not. Without this
		// gate the whole shop band mirrored as an orange-violet sheet under the car (tod_tracks city/maslak/bogaz night,
		// 2026-12-07). Puddles stay a full mirror.
		float light_gate = mix(smoothstep(damp_light_lo, damp_light_hi, rl), 1.0, puddle);
		refl = mix(vec3(rl), refl, reflection_saturation);
		refl /= (1.0 + rl * 0.35);  // soft shoulder: clipped windows stay bright without a blown sheet
		refl *= light_gate;
		if (!bold) {
			refl += lstreak;  // highlight-only already: not gated, not desaturated
		}
		float ndv = clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0);
		float fres = 0.04 + 0.96 * pow(1.0 - ndv, 5.0);
		// Puddle mask: the mirror shows in pools (vertex puddle or a sharp 3 m noise pattern); damp asphalt between them stays dark.
		vec2 pw = mix(wp, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wp * vec2(0.5, 1.2), puddle_variety);
		float pthr = 0.56 + pool_bias + (vnoise(wp / 11.0 + 9.0) - 0.5) * 0.16 * puddle_variety;
		float pn = vnoise(pw / 3.2) * 0.6 + vnoise(pw / 1.1) * 0.4;
		float big = smoothstep(0.66 + pool_bias, 0.72 + pool_bias, vnoise(wp / 7.5 + 31.0)) * puddle_variety;
		float pool = max(max(puddle, smoothstep(pthr, pthr + 0.08, pn)), big);
		float amount = mix(damp_reflectivity * mix(1.0 - damp_patchiness, 1.0, wet_noise), 1.0, puddle) * wetness * mix(0.12, 1.0, pool);
		float brk = 1.0;
		// Reuse the road grain for both the reflected image and its light trails.
		float film = 1.0;
		if (broken_film) {
			float grit = dot(gr, vec2(0.65, 0.35)) * aa_grain;
			film = mix(0.09, 1.0, smoothstep(0.24, 0.72, breakup + grit + 0.18 * wet_noise));
			film *= mix(1.0, 0.38, smoothstep(0.42, 0.78, rough));
		}
		float near = smoothstep(3.0, 16.0, length(world_pos - CAMERA_POSITION_WORLD));
		if (streak_break > 0.0) {
			float cell = smoothstep(0.32, 0.68, vnoise(wp / 0.9 + 17.0)) * 0.7 + vnoise(wp / 0.35 + 5.0) * 0.3;
			brk = mix(1.0, mix(0.2, 1.0, cell) * mix(0.25, 1.0, near), streak_break);
			// the pools too: spared, they carried the long mirror columns on their own (pass 2 sheet, 2026-12-08)
			amount *= mix(1.0, mix(0.45, 1.0, smoothstep(0.4, 0.75, vnoise(wp / 0.6 + 41.0))), streak_break * pool);
		}
		brk *= film;
		EMISSION = refl * fres * amount * reflection_strength * ao * brk;
		if (streak_break > 0.0) {
			// near the camera a bright shop front still mirrored as one blown pool at the kerb (Yildirim pass 4): cap its
			// brightest channel there, keep the hue; far streaks keep their full range
			float near_cap = mix(0.25, 3.0, smoothstep(3.0, 25.0, length(world_pos - CAMERA_POSITION_WORLD)));  // batch 6: 0.45 over 3-16 m still left kerb bars
			near_cap = min(near_cap, mix(0.12, 3.0, guard));
			float em = max(EMISSION.r, max(EMISSION.g, EMISSION.b));
			EMISSION *= near_cap / max(em, near_cap);
		}
		if (bold) {
			float fs = 0.3 + 0.7 * pow(1.0 - ndv, 3.0);
			vec3 bs = lstreak * streak_gain * fs * wetness * mix(0.55, 1.0, pool) * ao * brk * guard;
			float bm = max(bs.r, max(bs.g, bs.b));
			EMISSION += bs * (streak_cap / max(bm, streak_cap));  // cap the brightest channel, keep the hue
		}
	} else if (sheen_strength > 0.0 || pano_strength > 0.0) {
		// No mirror: the wet film shows the night sky, more at grazing angles. No texture read.
		float ndv2 = clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0);
		// Low wet night: the curve is turned round. Far out the renderer's own ambient reflection lights the film; next to the
		// car nothing did (the albedo is near zero), and the ACES toe with the Low night contrast grade maps anything under
		// about 0.011 to pure black: no grain to see. The sheen fills that near field; 0.03 shows as about 27 of 255 (quay, 2026-12-11).
		float fz = pow(1.0 - ndv2, 3.0);
		float f2 = low_wet ? mix(1.85, 1.2, fz) : mix(0.25, 1.0, fz);
		// drier patches are matte and show less sky (soft edge: the hard wet_noise threshold drew square patches here)
		float patchy = mix(1.0, mix(1.0 - damp_patchiness, 1.0, smoothstep(0.3, 0.7, wet_raw)), wetness);
		// the scan's stones glint, the binder between them does not, with the contrast doubled: the aggregate stays readable
		// on a near-black road. 2.98 = 1 / (3 x the scan's mean 0.112)
		float glint = clamp(1.0 + (dot(alb.rgb, vec3(2.98)) - 1.0) * 2.0, 0.25, 3.0);
		// Low: the coarse grain too, a facet tilted toward the eye shows more sky (the fine scan is mipped flat a few metres out)
		vec3 to_eye = normalize(CAMERA_POSITION_WORLD - world_pos);
		glint *= clamp(1.0 + dot(cn, to_eye.xz) * 4.0, 0.3, 2.5);
		// standing water: a smooth mirror, darker than the damp grain next to the car and about twice as bright far out
		float film = mix(f2 * patchy * glint, 0.6 + 1.6 * pow(1.0 - ndv2, 4.0), puddle);
		// a dry night road keeps half of the sheen
		EMISSION = sheen_color * sheen_strength * film * (0.5 + 0.5 * wetness) * ao;
		if (low_wet && road_light_count > 0) {
			// Mirror of each light on the wet film. A facet tilted across the view moves the reflection by 2 x tilt x the
			// view cosine, one tilted along it by 2 x tilt: at a grazing view the lobe is long in depth and narrow sideways,
			// the vertical streak of a wet street. The grain tilts the facet (half strength), so a streak wobbles, never scatters.
			vec3 v = normalize(world_pos - CAMERA_POSITION_WORLD);
			vec3 sn = normalize(mix(vec3(0.0, 1.0, 0.0), wn, 0.5));
			vec3 rv = reflect(v, sn);
			vec3 across = normalize(cross(v, vec3(0.0, 1.0, 0.0)));
			vec3 along = cross(across, rv);
			float cos_v = clamp(dot(-v, sn), 0.0, 1.0);
			// rough patches spread and dim the streak, standing water sharpens it
			float spread = road_light_spread * mix(clamp(rough / 0.15, 0.6, 2.5), 0.35, puddle);
			float sv = spread * 3.0;
			float sa = sv * max(cos_v, 0.06) * 0.5;  // narrower than the plain microfacet ratio: the defined streak of the concept, not a soft oval
			vec3 acc = vec3(0.0);
			for (int i = 0; i < min(road_light_count, 12); i++) {
				vec3 to_l = road_light_pos[i].xyz - world_pos;
				float dist = max(length(to_l), 0.5);
				vec3 dl = to_l / dist - rv;
				float ang = road_light_pos[i].w / dist;  // angular radius of the source
				// a source a few metres off (a tail lamp) mirrors at a steep view where the lobe is round: squeeze it sideways
				// and stretch it along, so it stays a short streak, not a red disc behind the car
				float nf = clamp(dist / 12.0, 0.0, 1.0);
				float sai = sa * mix(0.3, 1.0, nf);
				float svi = sv * mix(2.0, 1.0, nf);
				float wa2 = ang * ang * mix(0.4, 1.0, nf) + sai * sai;
				float wv2 = ang * ang + svi * svi;
				float da = dot(dl, across);
				float dv = dot(dl, along);
				// disc convolved with the slope lobe: the peak keeps the source's share of the lobe's solid angle
				float g = exp(-da * da / wa2 - dv * dv / wv2);
				g = g * g * (3.0 - 2.0 * g);  // flatter core, steeper flanks: a defined streak edge, not an airbrushed falloff
				acc += road_light_col[i].rgb * road_light_col[i].a * g * (ang * ang / sqrt(wa2 * wv2));
			}
			float fres_l = 0.04 + 0.96 * pow(1.0 - cos_v, 5.0);
			// the stones glint and the binder does not, and a thresholded noise cuts the streak into broken dashes with gaps (the
			// concept's flecked light lines, not an airbrushed bar). Cells grow with distance so the cut never shimmers below a pixel.
			float cd = length(world_pos - CAMERA_POSITION_WORLD);
			float nb = mix(vnoise(wp / 0.45 + 23.0), vnoise(wp / 2.2 + 61.0), smoothstep(10.0, 30.0, cd));
			float cut = mix(0.55, smoothstep(0.42, 0.56, nb), 1.0 - smoothstep(50.0, 110.0, cd));
			float fleck = step(0.9, hash12(floor(wp / 0.07))) * (1.0 - smoothstep(5.0, 14.0, cd));  // near sparkle only: no far aliasing
			float brk_l = mix(clamp(glint, 0.5, 1.6) * (mix(0.08, 1.8, cut) + fleck * 2.0), 1.0, puddle * 0.5);
			EMISSION += acc * road_light_gain * lamp_glint * fres_l * brk_l * mix(patchy, 1.0, puddle) * wetness * ao;  // lamp_glint: the Low road's lamp streaks take the track's share too
		}
	}
	EMISSION += ALBEDO * bounce_fill * (1.0 - wetness);
}

// Direct light, the engine's own model (Burley diffuse, Schlick-GGX specular) written out, so that the sun alone can be
// neutralised on dry asphalt (sun_neutral). Every other light, and the sun with sun_neutral 0, shades as the built-in does.
void light() {
	float rg = ROUGHNESS;
	float cnl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float cnv = max(dot(NORMAL, VIEW), 1e-4);
	vec3 h = normalize(VIEW + LIGHT);
	float clh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float fd90m1 = 2.0 * clh * clh * rg - 0.5;
	float fdv = 1.0 + fd90m1 * pow(1.0 - cnv, 5.0);
	float fdl = 1.0 + fd90m1 * pow(1.0 - cnl, 5.0);
	vec3 lc = LIGHT_COLOR * ATTENUATION;
	vec3 diff = lc * (fdv * fdl * cnl / PI);
	float k = min(sun_neutral * (1.0 - wetness) * anti_tile, 1.0);
	if (LIGHT_IS_DIRECTIONAL && k > 0.0) {
		float ll = dot(LIGHT_COLOR, vec3(0.2126, 0.7152, 0.0722));
		vec3 f = pow(vec3(ll) / max(LIGHT_COLOR, vec3(1e-3)), vec3(k));
		diff *= f * ll / max(dot(LIGHT_COLOR * f, vec3(0.2126, 0.7152, 0.0722)), 1e-4);
	}
	DIFFUSE_LIGHT += diff;
	if (rg > 0.0) {
		float rs = LIGHT_IS_DIRECTIONAL && moon_glint >= 1.0 ? rg : max(rg, lamp_rough_min);
		float a = rs * rs;
		float a2 = a * a;
		float cnh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float d = cnh * cnh * (a2 - 1.0) + 1.0;
		float dd = a2 / (PI * d * d);
		float g = 0.5 / mix(2.0 * cnl * cnv, cnl + cnv, a);
		float sp = 0.5 * specular_scale;
		float f0 = 0.16 * sp * sp;
		float f90 = clamp(f0 * 49.5, 0.0, 1.0);
		float fr = f0 + (f90 - f0) * pow(1.0 - clh, 5.0);
		SPECULAR_LIGHT += cnl * dd * g * fr * lc * SPECULAR_AMOUNT * (LIGHT_IS_DIRECTIONAL ? moon_glint : lamp_glint);
	}
}
