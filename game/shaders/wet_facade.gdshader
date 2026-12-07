shader_type spatial;
// Wet building facades for the Mobile renderer, one pass, three texture lookups (albedo, normal, roughness).
// Walls use a world-space projection on the dominant axis of the face (box-shaped kit buildings have no
// usable UVs in metres). Albedo and roughness are pre-scaled in MaterialLibrary (wetness, wall albedo),
// so this shader only adds the rain layers:
//  (a) a wet band at the foot of the wall (darker, glossier),
//  (b) vertical rain streaks: value noise stretched along the height, lower roughness and slight darkening,
//      stronger near the bottom of each storey where sills and ledges shed water,
//  (c) grime: darker toward the bottom of each storey band.
// Storey bands are height-periodic (facade_storey_m). The streak noise is hash based: no extra texture.

render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

// Metres per texture repeat (the CC0 set's uv_tile_m).
uniform float tile_m : hint_range(0.5, 20.0) = 2.0;
// Pre-scaled colour and roughness from MaterialLibrary (dry values x wetness terms).
uniform vec3 albedo_tint : source_color = vec3(1.0);
uniform float roughness_base : hint_range(0.0, 1.0) = 0.8;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.0;

// Whole-wall wetness: the rain film darkens and glosses every metre of the wall, not only the band.
uniform float wall_darken : hint_range(0.0, 1.0) = 0.2;
uniform float wall_gloss : hint_range(0.0, 1.0) = 0.35;

uniform float wet_band_m : hint_range(0.0, 3.0) = 1.2;
uniform float wet_soft_m : hint_range(0.0, 1.0) = 0.3;
uniform float wet_darken : hint_range(0.0, 1.0) = 0.35;
uniform float wet_gloss : hint_range(0.0, 1.0) = 0.6;

uniform float storey_m : hint_range(0.5, 8.0) = 3.4;
// Streaks per metre along the wall, and the vertical noise frequency (per metre; smaller = longer streaks).
uniform float streak_density : hint_range(0.0, 20.0) = 6.0;
uniform float streak_stretch : hint_range(0.0, 2.0) = 0.3;
uniform float streak_threshold : hint_range(0.0, 1.0) = 0.6;
uniform float streak_darken : hint_range(0.0, 1.0) = 0.2;
uniform float streak_gloss : hint_range(0.0, 1.0) = 0.4;
// Extra streak strength at the foot of each storey band (under sills and ledges).
uniform float sill_boost : hint_range(0.0, 2.0) = 0.6;
// Darkening at the bottom of each storey band.
uniform float grime : hint_range(0.0, 1.0) = 0.2;

// Breaks the visible texture repeat: slow tone and warmth drift over 6-25 m, plus soot under the roofline and
// a dark contact band where the wall meets the pavement (the Mobile renderer has no ambient occlusion).
uniform float macro_variation : hint_range(0.0, 1.0) = 0.35;
uniform float bay_variation : hint_range(0.0, 1.0) = 0.6;
uniform float contact_dark : hint_range(0.0, 1.0) = 0.45;
uniform float contact_height_m : hint_range(0.05, 3.0) = 0.9;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.6;
// Street uplight: warm light from the shop fronts and lamps on the plaster, strongest at the pavement and gone by
// uplight_height_m above it (about the second floor). Black = off; CityBuilder.facade_uplight sets it at night only.
uniform vec3 uplight_color : source_color = vec3(0.0);
uniform float uplight_height_m : hint_range(1.0, 20.0) = 8.5;

varying vec3 w_pos;
varying float pav_y;  // world height of the instance origin (the pavement under a building)
varying vec3 w_nrm;
// World position and normal turned into the instance's own axes (its yaw): the kit buildings stand at any angle along
// the street, and a world-axis projection stretched a wall at 30-45 degrees and banded its bay tone every metre.
varying vec3 l_pos;
varying vec3 l_nrm;
varying vec3 ax_x;
varying vec3 ax_z;

// Cheap 2D hash, no sin(): stable on Mobile GPUs.
float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pav_y = MODEL_MATRIX[3].y;
	w_nrm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	ax_x = normalize(MODEL_MATRIX[0].xyz);
	ax_z = normalize(MODEL_MATRIX[2].xyz);
	vec3 ax_y = normalize(MODEL_MATRIX[1].xyz);
	mat3 to_local = transpose(mat3(ax_x, ax_y, ax_z));
	l_pos = to_local * w_pos;
	l_pos.y = w_pos.y;  // heights stay world heights (wet band, storeys, contact)
	l_nrm = to_local * w_nrm;
}

void fragment() {
	vec3 n = normalize(l_nrm);
	vec2 uv;
	vec3 t;
	vec3 b;
	if (abs(n.y) > max(abs(n.x), abs(n.z))) {
		// Ledges and tops: project on the ground plane.
		uv = vec2(l_pos.x, l_pos.z) / tile_m;
		t = ax_x;
		b = ax_z;
	} else if (abs(n.x) > abs(n.z)) {
		uv = vec2(l_pos.z, l_pos.y) / tile_m;
		t = ax_z;
		b = vec3(0.0, 1.0, 0.0);
	} else {
		uv = vec2(l_pos.x, l_pos.y) / tile_m;
		t = ax_x;
		b = vec3(0.0, 1.0, 0.0);
	}
	n = normalize(w_nrm);

	vec4 alb = texture(albedo_tex, uv);
	vec3 nt = texture(normal_tex, uv).xyz * 2.0 - 1.0;
	nt.xy *= normal_strength;
	vec3 wn = normalize(t * nt.x + b * nt.y + n * nt.z);
	float rough = roughness_base * texture(roughness_tex, uv).r;

	// (a) wet band: 1 at the ground, fading out over wet_soft_m above wet_band_m.
	float wet = 1.0 - smoothstep(wet_band_m - wet_soft_m, wet_band_m + wet_soft_m, w_pos.y);

	// (b) rain streaks along the wall. The along-wall coordinate is uv.x, in metres via tile_m.
	// Two hashes instead of value noise: one column per cell across the wall, blended vertically.
	float along = uv.x * tile_m;
	float ca = along * streak_density;
	float cx = floor(ca);
	float ys = w_pos.y * streak_stretch;
	float cy = floor(ys);
	float sn = mix(hash12(vec2(cx, cy)), hash12(vec2(cx, cy + 1.0)), smoothstep(0.0, 1.0, fract(ys)));
	float across = smoothstep(0.0, 0.6, 1.0 - abs(fract(ca) - 0.5) * 2.0);
	float streak = smoothstep(streak_threshold, 0.95, sn) * across;
	float sy = fract(w_pos.y / storey_m);  // 0 at the slab, 1 at the next slab
	streak *= 1.0 + sill_boost * (1.0 - smoothstep(0.0, 0.3, sy));

	// (c) grime at the foot of each storey band.
	float grime_term = pow(1.0 - sy, 3.0) * grime;

	float dark = clamp(1.0 - wall_darken - wet_darken * wet - streak_darken * streak - grime_term, 0.2, 1.0);
	vec3 col = albedo_tint * alb.rgb * dark;
	// macro variation in metres along the wall and up it
	vec2 mp = vec2(uv.x * tile_m, w_pos.y);
	float m1 = vnoise(mp / 13.0) * 0.6 + vnoise(mp / 4.3 + 17.0) * 0.4;
	col *= mix(1.0, 0.72 + 0.56 * m1, macro_variation);
	col = mix(col, col * vec3(1.06, 1.0, 0.92), macro_variation * (vnoise(mp / 21.0 + 5.0) - 0.5));
	// bay variation: every ~11 m stretch of wall (about one building) gets its own tone and warmth, so a street of one
	// material does not read as one painted slab. Walls are axis aligned, so the hash also keeps the two axes apart.
	float bay = hash12(vec2(floor(along / 11.0), floor(l_pos.x + l_pos.z - along) * 0.37));
	col *= mix(1.0, 0.8 + 0.4 * bay, bay_variation);
	col = mix(col, col * vec3(1.1, 1.0, 0.86), bay_variation * clamp((bay - 0.5) * 2.0, -1.0, 1.0));
	// contact band at the pavement and grime creeping up from it
	float contact = 1.0 - smoothstep(0.0, contact_height_m, w_pos.y + 0.6 * vnoise(vec2(uv.x * tile_m * 0.7, 3.0)));
	col *= 1.0 - contact_dark * contact * contact;
	// Baked ambient occlusion in the vertex colour (white when the mesh has none): the Mobile renderer has no SSAO.
	ALBEDO = col * mix(vec3(1.0), COLOR.rgb, ao_strength);
	AO = mix(1.0, COLOR.r, ao_strength);
	float up = 1.0 - smoothstep(0.0, uplight_height_m, w_pos.y - pav_y - 0.4);
	EMISSION = uplight_color * alb.rgb * (up * up) * (0.6 + 0.4 * dark);

	rough *= (1.0 - wall_gloss) * (1.0 - wet_gloss * wet);
	rough -= streak_gloss * streak;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	// Dry plaster and timber barely mirror the sky: at the default 0.5 a shaded wall seen along the street turned navy blue.
	SPECULAR = mix(0.12, 0.5, clamp(wall_gloss * 2.0 + wet, 0.0, 1.0));
	NORMAL = normalize(mat3(VIEW_MATRIX) * wn);
}
