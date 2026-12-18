shader_type spatial;
// Bogaz strait water, Mobile renderer, no screen or depth reads, no light loop (unshaded: the look is all in here).
// BogazWaterfront puts it on the track's water meshes.
//  - ripples at two scales (chop and swell slope maps), each tile growing with distance and faster still at a
//    grazing view, where a screen row covers metres of water: far water keeps long thin dashes, with no tile repeat
//    and no per-pixel noise that would flicker at speed
//  - the mirror image is analytic: sky gradient, or the far hills where the mirrored ray stays under their crest;
//    fresnel leaves the dark water body near the eye
//  - sun or moon glitter on the facets that mirror it
//  - night light streaks: for each listed light (bridge, mosques) a column under the light toward the eye, broken
//    into dashes by the ripples; a row of far-shore lamps of mixed width, length and brightness. A near building
//    (blocker) hides the far lights behind it, so no streak is drawn under the quay mosque; the water at its foot
//    mirrors its own lit wall instead.

render_mode unshaded, depth_draw_opaque, cull_back;

const int STREAKS = 7;

uniform vec3 deep_colour : source_color = vec3(0.02, 0.09, 0.13);  // the water body, seen looking down
uniform vec3 zenith_colour : source_color = vec3(0.14, 0.44, 1.0);
uniform vec3 horizon_colour : source_color = vec3(0.62, 0.80, 1.0);
uniform vec3 shore_colour : source_color = vec3(0.16, 0.22, 0.2);  // mirror image of the far hills
uniform float shore_x = 652.0;  // far shore: world x of the water line
uniform float shore_back_m = 420.0;  // its crest lies this far behind the water line
uniform float shore_top_m = 200.0;
uniform vec3 shore_base_colour : source_color = vec3(0.4, 0.37, 0.33);  // mirror image of the town at the foot of the hills
uniform float shore_base_mix : hint_range(0.0, 1.0) = 0.0;  // its share; 0: the whole hill mirrors as shore_colour

uniform sampler2D swell_tex : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D chop_tex : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float chop_tile_m : hint_range(0.5, 20.0) = 4.0;  // tile at 6 m from the eye; it doubles with the distance
uniform float swell_ratio : hint_range(1.0, 12.0) = 4.7;  // swell tile over chop tile
uniform vec2 swell_scroll = vec2(0.010, 0.004);
uniform vec2 chop_scroll = vec2(-0.030, 0.018);
uniform float swell_strength : hint_range(0.0, 2.0) = 0.12;
uniform float chop_strength : hint_range(0.0, 2.0) = 0.26;
uniform float far_calm : hint_range(0.0, 1.0) = 0.4;  // share of the ripple shading left beyond 250 m
uniform float ripple_lod : hint_range(0.0, 4.0) = 2.0;  // fixed mip of the slope maps: 1 is finer and noisier
uniform float far_stretch : hint_range(0.0, 0.05) = 0.012;  // tile growth at a grazing view: tiles per (distance squared over eye height)
uniform float octave_turn = 0.0;  // each distance octave is turned and shifted by this much more (rad): the octaves never line up into a visible repeat
uniform float patch_m = 0.0;  // wind patches (calm slicks, rough lanes) about this big, m; 0: none
uniform float patch_calm : hint_range(0.0, 1.0) = 1.0;  // ripple share left in the calmest slick

uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);  // world, toward the sun or the moon
uniform vec3 sun_colour = vec3(0.0);  // linear, with its energy
uniform float sun_sharp = 300.0;

uniform vec4 streak_pos[STREAKS];  // xyz: the light, world metres; w: its radius, m (a wide source, a wide streak)
uniform vec4 streak_col[STREAKS];  // rgb: linear colour of its mirror image
uniform float streak_energy = 0.0;  // 0 by day: the streak code is skipped
uniform float streak_slope : hint_range(0.0, 0.5) = 0.12;  // RMS ripple slope the streaks see: their length
uniform float streak_sharp : hint_range(0.01, 0.3) = 0.06;  // slope tolerance of one glint: lower is more broken
uniform float streak_width : hint_range(0.0005, 0.05) = 0.004;  // half width of a point light's streak, radians at the eye
uniform float streak_wobble : hint_range(0.0, 0.2) = 0.03;  // sideways wobble per unit of ripple slope
uniform vec3 blocker = vec3(0.0, 0.0, -1.0);  // near building that hides far lights: world x, z, radius m (below 0: none)
uniform vec3 blocker_glow = vec3(0.0);  // mirror image of its lit wall, linear
uniform float blocker_top_m = 16.0;
uniform float shore_step_m = 6.0;
uniform vec3 shore_gold = vec3(1.1, 0.55, 0.16);
uniform vec3 shore_white = vec3(0.75, 0.66, 0.5);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 decode_slope(vec4 t) {
	return t.rg * 2.0 - 1.0;
}

mat2 turn(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// Streak of the light at l (radius w, extra half width base) seen from e on the water at p, whose ripple slope is s.
float glint(vec3 p, vec3 e, vec3 l, float w, float base, vec2 s) {
	vec2 to_eye = normalize(e.xz - p.xz);
	vec2 across = vec2(to_eye.y, -to_eye.x);
	vec2 to_light = l.xz - e.xz;
	float reach = length(to_light);
	vec2 dir = to_light / reach;
	float off = dot(dir, across) + dot(s, across) * streak_wobble;  // sine of the angle off the eye-light line
	float width = base + w / reach;
	vec3 h = normalize(e - p) + normalize(l - p);
	float miss = dot(-h.xz, to_eye) / max(h.y, 0.001) - dot(s, to_eye);  // slope the facet lacks to mirror l into e
	// the blocker stands between this water and a light behind it
	vec2 to_block = blocker.xy - p.xz;
	float along = dot(to_block, dir);
	float beside = length(to_block - dir * along);
	float hidden = step(0.0, blocker.z) * step(0.0, along) * step(blocker.z * 0.5, dot(l.xz - blocker.xy, dir))
		* (1.0 - smoothstep(abs(blocker.z) * 0.75, abs(blocker.z) + 0.001, beside));
	return exp(-off * off / (width * width) - miss * miss / (2.0 * streak_sharp * streak_sharp)) * (1.0 - hidden);
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 to_eye = eye - world_pos;
	float dist = length(to_eye);
	vec3 v = to_eye / dist;
	// Fixed mip, tile growing with distance (two octaves blended): at a grazing view the mip chain of a fixed tile
	// goes flat, and the far water with it. A screen row there spans dist * dist / height metres, so the tile grows
	// with that too, or each row would hit a random texel.
	float oct = log2(max(max(dist / 6.0, dist * dist * far_stretch / max(abs(to_eye.y), 0.5)), 1.0));
	float f = fract(oct);
	float tile = chop_tile_m * exp2(floor(oct));
	vec2 drift = chop_scroll * TIME;
	// octave k is turned by k * octave_turn and shifted by 0.6 k * octave_turn tiles, so octave k + 1 at f = 0 is the same sample as at f = 1
	float k0 = floor(oct);
	vec2 rip = mix(decode_slope(textureLod(chop_tex, turn(k0 * octave_turn) * p / tile + drift + k0 * octave_turn * 0.6, ripple_lod)),
		decode_slope(textureLod(chop_tex, turn((k0 + 1.0) * octave_turn) * p / (tile * 2.0) + drift + (k0 + 1.0) * octave_turn * 0.6, ripple_lod)), f);
	float big = tile * swell_ratio;
	vec2 roll = swell_scroll * TIME;
	vec2 swl = mix(decode_slope(textureLod(swell_tex, turn(-0.7 * k0 * octave_turn) * p.yx / big + roll + k0 * octave_turn, ripple_lod)),
		decode_slope(textureLod(swell_tex, turn(-0.7 * (k0 + 1.0) * octave_turn) * p.yx / (big * 2.0) + roll + (k0 + 1.0) * octave_turn, ripple_lod)), f);
	vec2 slope = (rip * chop_strength + swl * swell_strength) * mix(1.0, far_calm, smoothstep(30.0, 250.0, dist));
	if (patch_m > 0.0) {
		// wind patches: two big slow fields (the swell map at a few hundred metres, crossed) mark calm slicks and rough lanes
		vec2 w1 = decode_slope(textureLod(swell_tex, p / patch_m + roll * 0.1, 4.0));
		vec2 w2 = decode_slope(textureLod(swell_tex, turn(1.1) * p / (patch_m * 0.43) + 0.5, 4.0));
		slope *= mix(patch_calm, 1.0, smoothstep(-0.35, 0.35, w1.x + 0.6 * w2.y));
	}
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 r = reflect(-v, n);

	float fres = 0.02 + 0.98 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	float up = abs(r.y);  // a facet that mirrors below the horizon shows the next wave: fold it up
	vec3 mirror = mix(horizon_colour, zenith_colour, sqrt(up));
	// far hills: the mirrored ray is still under the crest when it gets there
	float rise = up * (shore_x + shore_back_m - world_pos.x) / max(r.x, 0.001);
	float hill = step(0.0, r.x) * (1.0 - smoothstep(0.55, 1.0, rise / shore_top_m));
	vec3 hill_col = mix(shore_colour, shore_base_colour, shore_base_mix * (1.0 - smoothstep(0.08, 0.4, rise / shore_top_m)));
	mirror = mix(mirror, hill_col, hill);
	// the blocker's own wall: the mirrored ray runs into it below its top
	vec2 to_wall = blocker.xy - p;
	float t_wall = dot(to_wall, r.xz) / max(dot(r.xz, r.xz), 0.0001);
	mirror = mix(mirror, blocker_glow, step(0.0, blocker.z) * step(0.0, t_wall) * (1.0 - smoothstep(0.6, 1.0, up * t_wall / blocker_top_m))
		* (1.0 - smoothstep(abs(blocker.z) * 0.45, abs(blocker.z) * 0.7, length(to_wall - r.xz * t_wall))));
	vec3 col = mix(deep_colour, mirror, fres);
	col += sun_colour * pow(max(dot(r, sun_dir), 0.0), sun_sharp);

	if (streak_energy > 0.0) {
		vec2 srip = rip * (streak_slope / 0.42);
		vec3 sum = vec3(0.0);
		for (int i = 0; i < STREAKS; i++) {
			sum += streak_col[i].rgb * glint(world_pos, eye, streak_pos[i].xyz, streak_pos[i].w, streak_width, srip);
		}
		// Far-shore lamps: the lamp of the row cell the eye-to-fragment ray runs into. Each has its own width,
		// brightness and length (a tail that dies toward the eye), and the lamps come in clusters.
		float run = world_pos.x - eye.x;
		if (run > 1.0) {
			float k = (shore_x - eye.x) / run;
			float z_hit = eye.z + (world_pos.z - eye.z) * k;
			float cell = floor(z_hit / shore_step_m);
			float h1 = hash(cell);
			float h2 = hash(cell + 7.3);
			vec3 lamp = vec3(shore_x + 20.0 * h1, 5.0 + 28.0 * h2, (cell + 0.15 + 0.7 * hash(cell + 3.1)) * shore_step_m);
			float lit = step(0.42 + 0.3 * sin(cell * 0.23), hash(cell + 1.7));
			float flat_m = length(world_pos.xz - eye.xz);
			float down = (eye.y - world_pos.y) / flat_m * (1.0 - 1.0 / k);  // how far below the shore line, as a slope at the eye
			float tail = smoothstep(0.0, 0.0015, down - 0.004 * h1) * exp(-down / mix(0.008, 0.09, h2 * h2));
			sum += mix(shore_gold, shore_white, step(0.75, h1)) * (0.5 + 1.6 * hash(cell + 5.9)) * lit * tail
				* glint(world_pos, eye, lamp, 0.3 + 2.4 * h2, 0.0012, srip);
		}
		col += sum * streak_energy;
	}
	ALBEDO = col;
}
