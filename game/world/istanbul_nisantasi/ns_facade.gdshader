shader_type spatial;
// Nisantasi Belle Epoque kit (assets_src/world/istanbul_nisantasi/belle_epoque): one shader for the stone, glass,
// card and impostor surfaces. Vertex colour (glTF COLOR_0) of the stone carries the bake: RGB = block tint x AO x base
// grime, A = in-ground uplight wash mask (pier feet, gone by the second floor). night: 1 night, ~0.4 sunset, 0 day.
//
// Photo layer (photo_mode > 0): CC0 photo scans (kit/textures/photo, assets_src/third_party/facade_photo_cc0) projected
// in the block's own space put real plaster and stone grain over the trim sheet's flat fill, at two scales so it does
// not tile; ground dirt and rain/soot streaks weather it. Each building hashes its origin to a plaster colour from an
// Istanbul palette and a dirt amount, so neighbours differ with no extra material or draw. Merged two-part blocks carry
// the part index in UV2.x (ns_kit._composed). High: +3 samples (two detail reads, one streak read); Low: +1.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;  // anisotropic: boutique cards and window rows are seen edge-on from the chase camera (iPhone ios-perf-2: blurred signs)
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D emission_tex : source_color, hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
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

// Shop window depth (M_ShopInterior): each window maps one quadrant of the 2x2 room-card atlas. The card is a perspective
// render of a box room whose back wall fills shop_back_frac of the frame, so a ray into a box shop_depth_m deep is
// projected back through that render camera: the room, its mannequins and shelves shift with the view instead of
// lying flat on the glass. Window size and frame come from screen derivatives, so every kit block and scale works.
uniform bool shop_room = false;
uniform float shop_depth_m = 3.0;
uniform float shop_back_frac = 0.6;
uniform vec3 shop_warm = vec3(1.0);    // interior light tint

// R plaster luminance, G stone luminance (both mean 0.5), BA detail normal XY. Linear data, not colour.
uniform sampler2D detail_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D streak_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform int photo_mode = 0;            // 0 off (glass, cards), 1 stone trim, 2 plaster wall, 3 impostor (colour only)
uniform bool photo_low = false;        // Low preset: one detail read, no streak read
uniform float detail_m = 2.4;          // metres per detail repeat; the second read is 3.3x larger and rotated
uniform float grain = 1.0;             // detail contrast
uniform float wall_lum = 0.5;          // linear luminance of the wall base colour the palette replaces
uniform float storey_m = 3.4;          // kit floor height: streaks start under each floor's sills and ledges

varying vec3 v_lp;                     // block-space position and normal (multimesh: per instance)
varying vec3 v_ln;
varying float v_up;                    // height above the block origin (street level)
varying flat vec4 v_id;                // per-building hashes: x plaster colour, y dirt, z/w offsets

vec4 hash4(vec3 p) {
	vec4 q = fract(vec4(p.xzyx) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

void vertex() {
	v_lp = VERTEX;
	v_ln = NORMAL;
	v_up = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;
	vec3 org = MODEL_MATRIX[3].xyz + MODEL_MATRIX[0].xyz * UV2.x * 11.0;
	v_id = hash4(floor(org * 2.0) + 0.5);
}

vec3 to_linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

// Istanbul render colours, sRGB, all low saturation: ochre, dusty pink, warm pale grey, off-white, faded terracotta,
// pale sage, sand, pale blue-grey.
vec3 plaster(float h) {
	int i = int(h * 8.0);
	vec3 c = i == 0 ? vec3(0.83, 0.72, 0.56) : i == 1 ? vec3(0.84, 0.70, 0.65) : i == 2 ? vec3(0.79, 0.77, 0.73) :
			i == 3 ? vec3(0.90, 0.87, 0.80) : i == 4 ? vec3(0.78, 0.60, 0.50) : i == 5 ? vec3(0.76, 0.78, 0.68) :
			i == 6 ? vec3(0.85, 0.80, 0.71) : vec3(0.75, 0.78, 0.79);
	return to_linear(c);
}

float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

void fragment() {
	if (near_discard_m > 0.0 && length(VERTEX) < near_discard_m) {
		discard;
	}
	vec2 suv = UV;
	float room_shade = 1.0;
	if (shop_room) {
		vec2 du1 = dFdx(UV);
		vec2 du2 = dFdy(UV);
		vec3 dp1 = dFdx(VERTEX);
		vec3 dp2 = dFdy(VERTEX);
		float det = du1.x * du2.y - du2.x * du1.y;
		if (abs(det) > 1e-12) {
			mat2 inv = inverse(mat2(du1, du2));
			vec3 pu = dp1 * inv[0][0] + dp2 * inv[0][1];   // metres per UV unit along u and v (v down the card)
			vec3 pv = dp1 * inv[1][0] + dp2 * inv[1][1];
			vec2 half_m = vec2(length(pu), length(pv)) * 0.25;   // one window = 0.5 UV
			vec3 d = -VIEW;
			vec3 dn = vec3(dot(d, normalize(pu)) / half_m.x, dot(d, normalize(pv)) / half_m.y, max(dot(d, -normalize(NORMAL)), 1e-3) / shop_depth_m);
			vec2 q = floor(UV * 2.0);
			vec2 l = fract(UV * 2.0) * 2.0 - 1.0;
			vec3 tw = (sign(dn) - vec3(l, 0.0)) / dn;
			float t = min(min(tw.x, tw.y), tw.z);
			vec3 hit = vec3(l, 0.0) + dn * t;
			vec2 img = clamp(0.5 + hit.xy * 0.5 / (1.0 + hit.z * (1.0 / shop_back_frac - 1.0)), 0.004, 0.996);
			suv = (q + img) * 0.5;
			room_shade = mix(1.0, 0.72, hit.z);   // the far room dimmer than the shop floor behind the glass
			// reveal: the stone jamb throws a soft shadow on the first 10 % inside the frame, so the glass sits back in the wall
			room_shade *= mix(0.45, 1.0, smoothstep(0.98, 0.86, max(abs(l.x), abs(l.y))));
		}
	}
	vec3 tex = textureGrad(albedo_tex, suv, dFdx(UV), dFdy(UV)).rgb;
	vec3 base = tex * albedo_mul;
	if (use_vertex_colour) {
		base *= COLOR.rgb;
	}
	float rough = roughness;
	float ao = 1.0;
	if (use_orm) {
		vec3 orm = texture(orm_tex, UV).rgb;
		rough = orm.g;
		ao = orm.r;
	}
	vec3 nmap = use_normal ? texture(normal_tex, UV).rgb : vec3(0.5, 0.5, 1.0);
	float dirt = mix(0.2, 1.0, v_id.y);
	if (photo_mode == 3) {
		// impostor: the baked picture is the cream stone; take it to this building's plaster colour, weathered
		base = mix(base, luma(base) * plaster(v_id.x) / wall_lum, 0.65) * (1.0 - 0.18 * dirt);
	} else if (photo_mode > 0) {
		vec3 an = abs(v_ln);
		vec2 uv = an.y > max(an.x, an.z) ? v_lp.xz : vec2(an.x > an.z ? v_lp.z : v_lp.x, -v_lp.y);
		uv += v_id.zw * 17.0;
		vec4 d = texture(detail_tex, uv / detail_m);
		float g = photo_mode == 2 ? d.r : d.g;
		float streak = 0.0;
		if (!photo_low) {
			vec4 d2 = texture(detail_tex, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv / (detail_m * 3.3) + 0.37);
			g = g * 0.6 + (photo_mode == 2 ? d2.r : d2.g) * 0.4;
			g = 0.5 + (g - 0.5) * 1.35;   // the average of two reads is flatter than either
			d.ba = mix(d.ba, d2.ba, 0.35);
			// streaks hang from each floor line, faded in under the ledge so the repeat leaves no seam
			float fv = fract((v_up - 0.6) / storey_m);
			float s = texture(streak_tex, vec2(uv.x / 5.5 + v_id.z, 1.0 - fv)).r;
			streak = s * smoothstep(1.0, 0.82, fv) * smoothstep(1.5, 4.0, v_up) * (an.y > 0.6 ? 0.0 : 1.0);
		}
		float k = clamp(1.0 + (g - 0.5) * 2.0 * grain * (photo_mode == 2 ? 0.85 : 2.4), 0.35, 1.6);
		if (photo_mode == 2) {
			// the palette colour at the scan's brightness; the bake's AO and grime stay, its block tint goes
			base = plaster(v_id.x) * (luma(tex) / wall_lum) * (use_vertex_colour ? luma(COLOR.rgb) : 1.0) * albedo_mul;
		} else {
			// stone: the trim sheet's yellow fill becomes pale limestone, a slight warm/cool cast per building
			base = mix(base, luma(base) * vec3(1.07, 1.0, 0.88), 0.45) * mix(vec3(0.96, 0.98, 1.03), vec3(1.04, 1.0, 0.95), v_id.x);
		}
		base *= k;
		rough = clamp(rough + (0.5 - g) * 0.35 + 0.04, 0.3, 1.0);
		nmap.xy = clamp(nmap.xy + (d.ba - 0.5) * (photo_mode == 2 ? 0.7 : 1.1), 0.0, 1.0);
		// weathering: soot and splash dirt rising from the pavement, streaks under ledges
		float foot = 1.0 - smoothstep(0.1, 1.6, v_up + (g - 0.5) * 0.8);
		vec3 grime = vec3(luma(base)) * vec3(0.62, 0.6, 0.57);
		base = mix(base, grime, foot * 0.65 * dirt);
		base *= 1.0 - 0.7 * streak * dirt;
		rough = mix(rough, 1.0, foot * 0.3 * dirt);
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = metallic;
	if (use_orm) {
		AO = ao;
		AO_LIGHT_AFFECT = 0.4;
	}
	if (use_normal || photo_mode == 1 || photo_mode == 2) {
		NORMAL_MAP = nmap;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	vec3 em = textureGrad(emission_tex, suv, dFdx(UV), dFdy(UV)).rgb * emission_energy * max(night, emission_day);
	if (shop_room) {
		em *= shop_warm * room_shade;
	}
	if (use_vertex_colour) {
		em += base * wash_colour * COLOR.a * wash_strength * night;
	}
	EMISSION = em;
}
