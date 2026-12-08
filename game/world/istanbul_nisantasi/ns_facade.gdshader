shader_type spatial;
// Nisantasi Belle Epoque kit (assets_src/world/istanbul_nisantasi/belle_epoque): one shader for the stone, glass,
// card and impostor surfaces. Vertex colour (glTF COLOR_0) of the stone carries the bake: RGB = block tint x AO x base
// grime, A = in-ground uplight wash mask (pier feet, gone by the second floor). night: 1 night, ~0.4 sunset, 0 day.
//
// Photo layer (ph_mode 1 wall field, 2 stone trim, 3 impostor tint; 0 = off, glass/cards): the flat CG fill of the trim
// sheet is replaced by CC0 photo grain (ambientCG scans packed by tools/facade_photo_pack.py), projected in the block's
// own space (axis aligned, so curved streets do not shear it). Each building hashes its origin once in vertex() and
// takes a plaster colour from a low-saturation Istanbul palette, a dirt amount, a plaster scan and a UV offset.
// Weathering: dirt rising from the ground (first ~1.5 m), vertical rain and soot streaks, heavier under ledges (baked AO).
// Samples on top of the sheet's own: ph_quality 1 = 3 (grain, relief, grime), 0 = 1 (grain only).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D emission_tex : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D ph_albedo : hint_default_white, filter_linear_mipmap, repeat_enable;   // R/G/B = three scans, relative luminance x0.5
uniform sampler2D ph_relief : hint_default_white, filter_linear_mipmap, repeat_enable;   // RG normal xy, B roughness
uniform sampler2D ph_grime : hint_default_white, filter_linear_mipmap, repeat_enable;    // R/G/B = stain masks, sampled stretched
uniform vec3 albedo_mul = vec3(1.0);
uniform bool use_vertex_colour = false;
uniform bool use_normal = false;
uniform bool use_orm = false;
uniform float roughness = 0.85;
uniform float metallic = 0.0;
uniform float normal_depth = 1.0;
uniform float night = 0.0;
uniform float wash_strength = 2.2;
uniform vec3 wash_colour = vec3(1.0, 0.62, 0.32);
uniform float emission_energy = 0.0;   // emission_tex x this (windows, boutique cards, impostor night map)
uniform float emission_day = 0.0;      // floor of the emission when night is 0 (lit interiors by day)
uniform float near_discard_m = 0.0;    // impostor only: nothing drawn nearer than this (far LOD picks are throttled; a
                                       // teleported camera would otherwise see a flat lit box at arm's length)
uniform int ph_mode = 0;
uniform int ph_quality = 1;
uniform float ph_scale = 1.6;          // metres per photo tile (grain)
uniform float ph_relief_depth = 1.0;
uniform vec3 ph_base = vec3(0.61, 0.49, 0.30);   // mean colour of the trim sheet / wall fill that the photo replaces
uniform float ph_grain = 0.9;          // how much of the photo grain shows (0 flat, 1 full)

varying vec3 l_pos;     // block space (metres, origin on the ground)
varying vec3 l_nrm;
varying vec4 b_id;      // building hash: x palette, y dirt amount, z scan pick / streak channel, w uv offset
varying vec3 ax_x;      // block axes in view space
varying vec3 ax_y;
varying vec3 ax_z;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	l_pos = VERTEX;
	l_nrm = NORMAL;
	vec2 q = round(MODEL_MATRIX[3].xz * 4.0);
	b_id = vec4(hash21(q), hash21(q + 17.3), hash21(q + 41.7), hash21(q + 73.1));
	ax_x = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	ax_y = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ax_z = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}

// Plaster palette, sRGB, low saturation. Cool stone greys come up more often than the warm colours, so the street
// reads grey-white stone first and painted plaster second.
vec3 plaster(float h) {
	int i = int(h * 12.0);
	if (i == 0) return vec3(0.80, 0.78, 0.73);   // off-white
	if (i == 1) return vec3(0.68, 0.69, 0.70);   // pale grey
	if (i == 2) return vec3(0.66, 0.63, 0.58);   // warm grey stone
	if (i == 3) return vec3(0.62, 0.64, 0.67);   // cool grey
	if (i == 4) return vec3(0.76, 0.63, 0.43);   // ochre
	if (i == 5) return vec3(0.73, 0.58, 0.54);   // dusty pink
	if (i == 6) return vec3(0.77, 0.74, 0.68);   // pale stone
	if (i == 7) return vec3(0.66, 0.46, 0.36);   // terracotta
	if (i == 8) return vec3(0.62, 0.67, 0.58);   // pale sage
	if (i == 9) return vec3(0.70, 0.69, 0.67);   // light warm grey
	if (i == 10) return vec3(0.82, 0.77, 0.64);  // cream
	return vec3(0.60, 0.61, 0.62);               // slate-grey stone
}

void fragment() {
	if (near_discard_m > 0.0 && length(VERTEX) < near_discard_m) {
		discard;
	}
	vec3 base = texture(albedo_tex, UV).rgb * albedo_mul;
	vec3 vc = vec3(1.0);
	if (use_vertex_colour) {
		vc = COLOR.rgb;
	}
	float rough = roughness;
	if (ph_mode == 3) {
		// impostor: baked diffuse stays (windows, shop bands), the wall colour follows the building's plaster
		vec3 pc = pow(plaster(b_id.x), vec3(2.2));
		base *= mix(vec3(1.0), pc / ph_base, 0.85);
		ALBEDO = base;
		ROUGHNESS = rough;
		METALLIC = metallic;
		if (use_normal) {
			NORMAL_MAP = texture(normal_tex, UV).rgb;
			NORMAL_MAP_DEPTH = normal_depth;
		}
		EMISSION = texture(emission_tex, UV).rgb * emission_energy * max(night, emission_day);
	} else if (ph_mode > 0) {
		vec3 an = abs(l_nrm);
		vec2 uvp;
		vec3 tx;
		vec3 ty;
		if (an.y > an.x && an.y > an.z) {
			uvp = l_pos.xz; tx = ax_x; ty = ax_z;
		} else if (an.x > an.z) {
			uvp = l_pos.zy; tx = ax_z; ty = ax_y;
		} else {
			uvp = l_pos.xy; tx = ax_x; ty = ax_y;
		}
		float off = b_id.w * 37.0;
		vec2 guv = uvp / ph_scale + vec2(off, off * 0.61);
		vec3 g3 = texture(ph_albedo, guv).rgb;
		float pick = b_id.z;
		float grain = (pick < 0.34) ? g3.r : ((pick < 0.67) ? g3.g : g3.b);
		grain = mix(1.0, grain * 2.0, ph_grain);
		float h = max(l_pos.y, 0.0);
		float ao = clamp(dot(vc, vec3(0.333)) * 1.25, 0.0, 1.0);   // baked block tint x AO: low = under a ledge or in a recess
		// ground dirt: darker and greyer over the first ~1.5 m
		float dirt_amt = mix(0.2, 1.0, b_id.y);
		float ground = 1.0 - smoothstep(0.0, 1.7, h);
		float soot = ground * (0.55 + 0.45 * b_id.y);
		float streak = 0.0;
		float stain = 0.0;
		float rel_r = 0.8;
		vec2 nrm_xy = vec2(0.5);
		if (ph_quality > 0) {
			// rain and soot: the stain masks stretched along y read as vertical runs, world aligned, per building offset
			vec3 gr = texture(ph_grime, vec2(uvp.x * 0.55 + off, h * 0.085 + off * 0.37)).rgb;
			float sm = (pick < 0.5) ? gr.r : gr.g;
			streak = smoothstep(0.52, 0.92, sm) * (0.35 + (1.0 - ao) * 1.7);
			stain = smoothstep(0.4, 1.0, gr.b);
			vec4 rl = texture(ph_relief, guv * 0.93 + vec2(0.37, 0.11));
			rel_r = rl.b;
			nrm_xy = rl.rg;
		}
		float dirt = clamp(soot + streak * 0.85 + stain * 0.18 * (0.4 + h * 0.1), 0.0, 1.0) * dirt_amt;
		if (ph_mode == 1) {
			vec3 pc = pow(plaster(b_id.x), vec3(2.2));
			base = pc * grain * albedo_mul;
		} else {
			// stone trim: the sheet keeps its moulding structure, the flat colour goes to a grey-white stone
			vec3 rel = texture(albedo_tex, UV).rgb / ph_base;
			float tone = mix(0.9, 1.08, b_id.y);
			vec3 sc = pow(mix(vec3(0.74, 0.73, 0.70), vec3(0.67, 0.68, 0.69), b_id.x), vec3(2.2)) * tone;
			base = sc * rel * grain * albedo_mul;
		}
		base *= mix(vec3(dot(vc, vec3(0.333))), vc, 0.25);
		float lum = dot(base, vec3(0.333));
		base = mix(base, vec3(lum) * vec3(0.55, 0.53, 0.5), dirt * 0.8);
		ALBEDO = base;
		if (use_orm) {
			vec3 orm = texture(orm_tex, UV).rgb;
			rough = orm.g;
			AO = orm.r;
			AO_LIGHT_AFFECT = 0.4;
		}
		if (ph_quality > 0) {
			rough = clamp(mix(rough, 0.55 + rel_r * 0.5, 0.6) + dirt * 0.1, 0.4, 1.0);
		}
		ROUGHNESS = rough;
		METALLIC = metallic;
		if (use_normal) {
			NORMAL_MAP = texture(normal_tex, UV).rgb;
			NORMAL_MAP_DEPTH = normal_depth;
		}
		if (ph_quality > 0) {
			vec2 d = (nrm_xy - 0.5) * 2.0 * ph_relief_depth;
			NORMAL = normalize(NORMAL + (tx * d.x + ty * d.y) * 0.9);
		}
		EMISSION = vec3(0.0);
		if (use_vertex_colour) {
			EMISSION += base * wash_colour * COLOR.a * wash_strength * night;
		}
	} else {
		if (use_vertex_colour) {
			base *= vc;
		}
		ALBEDO = base;
		ROUGHNESS = rough;
		METALLIC = metallic;
		if (use_orm) {
			vec3 orm = texture(orm_tex, UV).rgb;
			ROUGHNESS = orm.g;
			AO = orm.r;
			AO_LIGHT_AFFECT = 0.4;
		}
		if (use_normal) {
			NORMAL_MAP = texture(normal_tex, UV).rgb;
			NORMAL_MAP_DEPTH = normal_depth;
		}
		vec3 em = texture(emission_tex, UV).rgb * emission_energy * max(night, emission_day);
		if (use_vertex_colour) {
			em += base * wash_colour * COLOR.a * wash_strength * night;
		}
		EMISSION = em;
	}
}
