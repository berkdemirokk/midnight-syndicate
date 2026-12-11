shader_type spatial;
// Dolapdere walls: wet_facade.gdshader's rain layers (same uniforms, same meaning; DolapdereDressing copies the values
// MaterialLibrary and TimeOfDay set on the wet_facade material it replaces) plus the age of a poor workshop district:
//  - every building (hash of its origin) gets its own paint colour, age and dirt, so a street of one material is many houses;
//  - plaster falling off in patches that show the brick under it (plaster walls only);
//  - rust runs under the sills of each storey, soot and black water stains from every slab line, heavier with age;
//  - torn posters and spray tags on the ground floor (original atlas: make_dd_decals.py);
//  - parallax relief from the scan's own luminance (mortar and plaster cracks read recessed) out to relief_end_m.
// Heights for storeys, sills and posters are measured from the building's origin (Dolapdere climbs a hill).

render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;  // brick behind the plaster
uniform sampler2D decal_tex : source_color, filter_linear_mipmap_anisotropic;                  // 4x2 posters / tags

uniform float tile_m : hint_range(0.5, 20.0) = 2.0;
uniform vec3 albedo_tint : source_color = vec3(1.0);
uniform float roughness_base : hint_range(0.0, 1.0) = 0.8;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.0;
uniform float wall_darken : hint_range(0.0, 1.0) = 0.2;
uniform float wall_gloss : hint_range(0.0, 1.0) = 0.35;
uniform float wet_band_m : hint_range(0.0, 3.0) = 1.2;
uniform float wet_soft_m : hint_range(0.0, 1.0) = 0.3;
uniform float wet_darken : hint_range(0.0, 1.0) = 0.35;
uniform float wet_gloss : hint_range(0.0, 1.0) = 0.6;
uniform float storey_m : hint_range(0.5, 8.0) = 3.4;
uniform float streak_density : hint_range(0.0, 20.0) = 6.0;
uniform float streak_stretch : hint_range(0.0, 2.0) = 0.3;
uniform float streak_threshold : hint_range(0.0, 1.0) = 0.6;
uniform float streak_darken : hint_range(0.0, 1.0) = 0.2;
uniform float streak_gloss : hint_range(0.0, 1.0) = 0.4;
uniform float sill_boost : hint_range(0.0, 2.0) = 0.6;
uniform float grime : hint_range(0.0, 1.0) = 0.2;
uniform float macro_variation : hint_range(0.0, 1.0) = 0.35;
uniform float bay_variation : hint_range(0.0, 1.0) = 0.6;
uniform float contact_dark : hint_range(0.0, 1.0) = 0.45;
uniform float contact_height_m : hint_range(0.05, 3.0) = 0.9;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.6;

// Dolapdere age layers.
uniform float plaster_wall : hint_range(0.0, 1.0) = 0.0;     // 1 on plaster: per-building paint colour and plaster loss
uniform float colour_variety : hint_range(0.0, 1.0) = 0.8;   // how far a building's paint leaves the material's own tint
uniform float age_min : hint_range(0.0, 1.0) = 0.35;         // the cleanest building of the street
uniform float plaster_loss : hint_range(0.0, 1.0) = 0.85;
uniform float rust_runs : hint_range(0.0, 1.0) = 0.8;
uniform float soot : hint_range(0.0, 1.0) = 0.9;
uniform float decals : hint_range(0.0, 1.0) = 0.5;
uniform float decal_night : hint_range(0.0, 1.0) = 1.0;      // poster albedo scale (paper must not glow white under lamps)
uniform float relief_depth_m : hint_range(0.0, 0.1) = 0.03;  // 0 = off (Low)
uniform float relief_end_m : hint_range(5.0, 120.0) = 50.0;
uniform float tex_swap : hint_range(0.0, 1.0) = 0.0;   // 1: the scan turned 90 degrees (roller-shutter slats run across)
uniform float tags_only : hint_range(0.0, 1.0) = 0.0;  // 1: decals are spray tags only (shutters), every cell a chance
uniform vec3 night_wash : source_color = vec3(0.0);  // after dark: shop and bay light on the lower storeys (black walls on Low, round 2)
// 1: the road's kerb barrier (round 3: the plain 0.5 m wall filled the left of the day frame). Its UV is in metres (x down
// from the top on the road face, y along the street), so tags and grime sit by UV, not by the mesh origin (the whole road).
uniform float barrier : hint_range(0.0, 1.0) = 0.0;

varying vec3 w_pos;
varying vec3 w_nrm;
varying vec3 l_pos;
varying vec3 l_nrm;
varying vec3 ax_x;
varying vec3 ax_z;
varying vec3 b_id;  // x: building seed, y: age 0..1, z: origin height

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

// Istanbul back-street paint: washed ochre, faded rose, pale green, sky grey-blue, cream, dirty terracotta, lilac grey.
vec3 paint(float h) {
	int i = int(floor(h * 7.0));
	if (i == 0) return vec3(1.18, 0.98, 0.70);
	if (i == 1) return vec3(1.12, 0.86, 0.84);
	if (i == 2) return vec3(0.90, 1.04, 0.88);
	if (i == 3) return vec3(0.86, 0.95, 1.10);
	if (i == 4) return vec3(1.08, 1.04, 0.92);
	if (i == 5) return vec3(1.16, 0.82, 0.66);
	return vec3(0.96, 0.92, 1.02);
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	ax_x = normalize(MODEL_MATRIX[0].xyz);
	ax_z = normalize(MODEL_MATRIX[2].xyz);
	vec3 ax_y = normalize(MODEL_MATRIX[1].xyz);
	mat3 to_local = transpose(mat3(ax_x, ax_y, ax_z));
	l_pos = to_local * w_pos;
	l_pos.y = w_pos.y;
	l_nrm = to_local * w_nrm;
	vec3 o = MODEL_MATRIX[3].xyz;
	float seed = hash12(floor(o.xz * 0.5) + 0.37);
	b_id = vec3(seed, mix(age_min, 1.0, hash12(floor(o.xz * 0.5) + 11.1)), o.y);
}

void fragment() {
	vec3 n = normalize(l_nrm);
	vec2 uv;
	vec3 t;
	vec3 b;
	bool wall = true;
	if (abs(n.y) > max(abs(n.x), abs(n.z))) {
		uv = vec2(l_pos.x, l_pos.z) / tile_m;
		t = ax_x;
		b = ax_z;
		wall = false;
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
	float seed = b_id.x;
	float age = b_id.y;
	float ry = w_pos.y - b_id.z;  // height above the building's origin
	float along = uv.x * tile_m;
	if (barrier > 0.5) {
		ry = 0.5 - UV.x;
		along = -UV.y;
	}
	vec3 to_cam = CAMERA_POSITION_WORLD - w_pos;
	float dist = length(to_cam);

	// parallax: two steps on the scan's luminance (dark mortar and cracks sit deeper), faded out by relief_end_m
	float rel = relief_depth_m * (1.0 - smoothstep(relief_end_m * 0.6, relief_end_m, dist));
	if (rel > 0.0005) {
		vec3 v = to_cam / dist;
		vec3 vt = vec3(dot(v, t), dot(v, b), max(dot(v, n), 0.25));
		vec2 dir = (vt.xy / vt.z) * (rel / tile_m);
		float h0 = dot(texture(albedo_tex, uv).rgb, vec3(0.33));
		uv += dir * (h0 - 0.5);
		float h1 = dot(texture(albedo_tex, uv).rgb, vec3(0.33));
		uv += dir * (h1 - h0) * 0.5;
	}

	vec2 tuv = tex_swap > 0.5 ? uv.yx : uv;
	vec4 alb = texture(albedo_tex, tuv);
	vec3 nt = texture(normal_tex, tuv).xyz * 2.0 - 1.0;
	if (tex_swap > 0.5) nt.xy = nt.yx;
	nt.xy *= normal_strength;
	float rough = roughness_base * texture(roughness_tex, tuv).r;

	float wet = 1.0 - smoothstep(wet_band_m - wet_soft_m, wet_band_m + wet_soft_m, w_pos.y);
	float ca = along * streak_density;
	float cx = floor(ca);
	float ys = w_pos.y * streak_stretch;
	float cy = floor(ys);
	float sn = mix(hash12(vec2(cx, cy)), hash12(vec2(cx, cy + 1.0)), smoothstep(0.0, 1.0, fract(ys)));
	float across = smoothstep(0.0, 0.6, 1.0 - abs(fract(ca) - 0.5) * 2.0);
	float streak = smoothstep(streak_threshold, 0.95, sn) * across;
	float storey = floor(ry / storey_m);
	float sy = fract(ry / storey_m);
	streak *= 1.0 + sill_boost * (1.0 - smoothstep(0.0, 0.3, sy));
	float grime_term = pow(1.0 - sy, 3.0) * grime * (0.6 + 0.8 * age);

	vec3 base = alb.rgb;
	// this building's paint over the material tint (plaster), or a darker / redder brick batch
	vec3 own = plaster_wall > 0.5 ? paint(seed) : mix(vec3(0.70, 0.68, 0.70), vec3(1.18, 1.0, 0.88), seed);
	vec3 tint = albedo_tint * mix(vec3(1.0), own, colour_variety);
	vec3 col = tint * base;

	// plaster loss: ragged patches, more near the ground and the corners of age, showing brick
	if (plaster_wall > 0.5 && wall) {
		vec2 pp = vec2(along, ry);
		float pn = vnoise(pp * 0.9 + seed * 37.0) * 0.65 + vnoise(pp * 3.1 + seed * 11.0) * 0.35;
		float want = plaster_loss * age * (0.55 + 0.45 * (1.0 - smoothstep(0.0, 4.0, ry)));
		float lost = smoothstep(1.0 - want * 0.55, 1.0 - want * 0.55 + 0.04, pn);
		float rim = smoothstep(1.0 - want * 0.55 - 0.05, 1.0 - want * 0.55, pn) - lost;
		vec3 brick = texture(under_tex, pp / 1.8).rgb * vec3(0.95, 0.80, 0.72);
		col = mix(col, brick, lost);
		col *= 1.0 - 0.35 * rim;  // dark broken edge of the plaster
		nt.xy = mix(nt.xy, nt.xy * 1.8, lost);
	}

	float dark = clamp(1.0 - wall_darken - wet_darken * wet - streak_darken * streak - grime_term, 0.2, 1.0);
	col *= dark;

	vec2 mp = vec2(along, w_pos.y);
	float m1 = vnoise(mp / 13.0) * 0.6 + vnoise(mp / 4.3 + 17.0) * 0.4;
	col *= mix(1.0, 0.72 + 0.56 * m1, macro_variation);
	col = mix(col, col * vec3(1.06, 1.0, 0.92), macro_variation * (vnoise(mp / 21.0 + 5.0) - 0.5));
	col *= mix(1.0, 0.8 + 0.4 * seed, bay_variation * 0.5);

	if (wall) {
		// rust runs: a source under some sills of each storey, a thin orange-brown run widening and fading downward
		float cw = 0.9;
		float cell = floor(along / cw);
		float hr = hash12(vec2(cell, storey + seed * 91.0));
		float src = storey * storey_m + storey_m * 0.38;  // below the window sill of this storey
		float dn = (src - ry);
		float len = 0.6 + 2.2 * hash12(vec2(cell + 3.0, storey));
		float xo = 0.2 + 0.6 * hash12(vec2(cell, storey + 7.0));
		float dx = abs(fract(along / cw) - xo) * cw;
		float wdt = 0.07 + 0.12 * (dn / len);  // reads at 20-40 m: a 3 cm run vanished in the mip
		float run = step(hr, rust_runs * age * 0.5) * step(0.0, dn) * (1.0 - smoothstep(0.0, len, dn))
			* (1.0 - smoothstep(wdt * 0.5, wdt, dx));
		run *= 0.6 + 0.4 * vnoise(vec2(along * 9.0, ry * 3.0));
		col = mix(col, col * vec3(0.55, 0.30, 0.16) + vec3(0.06, 0.025, 0.0), clamp(run, 0.0, 1.0) * 0.9);

		// soot and black water stains hanging from every slab line, longer on old houses
		float sx = along * 1.1;
		float sc = floor(sx);
		float sh = hash12(vec2(sc, storey + 31.0));
		float slen = (0.8 + 2.2 * sh) * age;
		float from_top = (storey + 1.0) * storey_m - ry;
		float drip = smoothstep(0.25, 0.6, sh) * (1.0 - smoothstep(0.0, slen + 0.01, from_top))
			* smoothstep(0.0, 0.35, 1.0 - abs(fract(sx) - 0.5) * 2.0);
		float smog = soot * age * (0.2 + 0.3 * smoothstep(3.0, 14.0, ry)) * (0.5 + 0.5 * vnoise(mp / 3.0 + 41.0));
		col *= 1.0 - clamp(soot * 0.75 * drip + smog, 0.0, 0.8);
		rough = mix(rough, rough * 0.7, drip * soot);

		// posters and tags on the ground floor piers
		float dw = 1.5;
		float dc = floor(along / dw);
		float dh = hash12(vec2(dc, seed * 53.0));
		if (dh < decals * age && ry < 3.2) {
			float pick = tags_only > 0.5 ? 4.0 + floor(hash12(vec2(dc, 5.0)) * 4.0) : floor(hash12(vec2(dc, 5.0)) * 8.0);
			float sz = 0.9 + 0.5 * hash12(vec2(dc, 9.0));
			float x0 = (dw - sz) * hash12(vec2(dc, 13.0));
			float y0 = 0.45 + 0.9 * hash12(vec2(dc, 17.0));
			if (pick >= 4.0) { sz *= 1.25; y0 = 0.25 + 0.4 * hash12(vec2(dc, 19.0)); }  // tags sit low and spread
			if (barrier > 0.5) { sz = 0.5 + 0.2 * hash12(vec2(dc, 9.0)); y0 = -0.08 + 0.06 * hash12(vec2(dc, 17.0)); }  // tags and flyers fill the 0.5 m wall, cut by its edges (at 0.3-0.44 m they read as specks)
			vec2 q = vec2((along - dc * dw - x0) / sz, 1.0 - (ry - y0) / sz);
			if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
				vec2 cellq = vec2(mod(pick, 4.0), floor(pick / 4.0));
				vec4 d = texture(decal_tex, (cellq + q) / vec2(4.0, 2.0));
				// sun-faded, rain-washed: desaturate and darken, tags keep more colour than paper
				float l = dot(d.rgb, vec3(0.3, 0.55, 0.15));
				vec3 dcol = mix(vec3(l), d.rgb, pick >= 4.0 ? 0.8 : 0.55) * (pick >= 4.0 ? 0.7 : 0.62) * decal_night;
				float a = d.a * (0.75 + 0.25 * vnoise(q * 6.0 + dc));
				col = mix(col, dcol * dark, a);
				rough = mix(rough, pick >= 4.0 ? 0.45 : 0.9, a);
				nt.xy *= 1.0 - 0.7 * a;
			}
		}
	}

	float contact = 1.0 - smoothstep(0.0, contact_height_m, w_pos.y + 0.6 * vnoise(vec2(along * 0.7, 3.0)));
	col *= 1.0 - contact_dark * contact * contact;
	vec3 wn = normalize(t * nt.x + b * nt.y + n * nt.z);
	ALBEDO = col * mix(vec3(1.0), COLOR.rgb, ao_strength);
	EMISSION = col * night_wash * mix(1.0, 0.3, smoothstep(1.0, 8.0, ry)) * (wall ? 1.0 : 0.0);  // no extra light, no extra draw
	AO = mix(1.0, COLOR.r, ao_strength);

	rough *= (1.0 - wall_gloss) * (1.0 - wet_gloss * wet);
	rough -= streak_gloss * streak;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = mix(0.12, 0.5, clamp(wall_gloss * 2.0 + wet, 0.0, 1.0));
	NORMAL = normalize(mat3(VIEW_MATRIX) * wn);
}
