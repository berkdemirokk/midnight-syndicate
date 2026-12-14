shader_type spatial;
// Waterside yali and quay kit (BogazWaterfront), Mobile renderer. One shader for every kit surface:
//  - paint or stone: tint x one detail texture sample, box-projected in model space so boards and tiles follow the house
//  - clapboard laps on the walls (board_m > 0), filtered out with distance
//  - baked AO and the shutter paint from the vertex colour, eave and storey-overhang shade by height
//  - a dark wet band where the stone meets the sea (world height)
//  - night: a warm lamp wash from the promenade that fades up the wall, a cool moon fill on every face; panes glow
//    with their vertex colour (pane 1)
//  - photo 1 (LOD2): the photo elevation on UV, its own shading (no AO, boards or eave shade), the night window
//    light from its derived light picture

uniform vec3 tint : source_color = vec3(0.8);
uniform sampler2D detail_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float tile_m = 2.0;
uniform float tex_share : hint_range(0.0, 1.0) = 1.0;  // 0: flat paint
uniform float tex_colour : hint_range(0.0, 1.0) = 1.0;  // 0: the texture's luminance only, the paint keeps its hue
uniform float tex_gain = 1.0;
uniform float board_m = 0.0;  // clapboard exposure, m; 0: none
uniform float roughness_value : hint_range(0.0, 1.0) = 0.8;
uniform float eave_y = 10.75;  // kit heights (build_yali.py Z_EAVE, Z_F1)
uniform float belt_y = 3.75;
uniform float wet_y = -0.7;  // world height the wet band starts at (the water is at -1.2)
uniform float pane = 0.0;
uniform float glow = 0.0;  // pane light at night
uniform vec3 wash : source_color = vec3(1.0, 0.74, 0.5);
uniform float wash_energy = 0.0;
uniform vec3 fill = vec3(0.0);  // night sky and moon fill, linear, times the paint
// sunset: the light the low sun throws back off the quay and the water, linear, times the paint; from below (undersides
// 1, walls 0.78, roofs 0.55). The fronts that look away from the sun were near black, with black panes (0 = off)
uniform vec3 bounce = vec3(0.0);
uniform float photo = 0.0;
uniform float photo_dim = 1.0;  // night: the photo's broad white trim caught the scene lights and the house read pink-white
uniform float photo_trim_wash = 0.0;  // lamp wash on the photo's unpainted parts (trim, glass); its paint takes wash_energy
uniform sampler2D photo_tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D light_tex : source_color, filter_linear_mipmap, hint_default_black;

varying vec3 lpos;
varying vec3 lnrm;
varying float world_y;

void vertex() {
	lpos = VERTEX;
	lnrm = NORMAL;
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

// lamps stand on the promenade: strongest at their height on the landward faces, weak on the roof and at the sea
float lamp_reach(vec3 p, vec3 n) {
	return mix(1.0, 0.55, smoothstep(1.5, 10.0, p.y)) * smoothstep(-1.3, 0.3, p.y)
		* mix(0.45, 1.0, n.z * 0.5 + 0.5) * (1.0 - 0.6 * max(n.y, 0.0));
}

void fragment() {
	if (photo > 0.5) {
		vec3 tex = texture(photo_tex, UV).rgb;
		float mx = max(tex.r, max(tex.g, tex.b));
		// saturated = the clapboard paint: it takes the kit's wash so oxblood stays red; grey trim takes little, or it glows pink
		float paint = smoothstep(0.2, 0.45, (mx - min(tex.r, min(tex.g, tex.b))) / max(mx, 0.001));
		ALBEDO = tex * photo_dim;
		ROUGHNESS = roughness_value;
		EMISSION = tex * (wash * mix(photo_trim_wash, wash_energy, paint) * lamp_reach(lpos, lnrm) + fill + bounce * 0.78) + texture(light_tex, UV).rgb * glow;
	} else if (pane > 0.5) {
		ALBEDO = vec3(0.045, 0.06, 0.08);  // day: dull sky in the glass, not a black hole
		ROUGHNESS = 0.12;
		EMISSION = COLOR.rgb * glow + bounce * 0.08;  // the glass shows a little of the lit quay
	} else {
		vec3 an = abs(lnrm);
		vec3 q = lpos / tile_m;
		vec2 uv = an.y > max(an.x, an.z) ? q.xz : (an.x > an.z ? q.zy : q.xy);
		vec3 tex = texture(detail_tex, uv).rgb;
		float lum = dot(tex, vec3(0.333));
		vec3 col = tint * mix(vec3(1.0), mix(vec3(lum), tex, tex_colour) * tex_gain, tex_share) * COLOR.rgb;
		float wall = step(an.y, 0.5);
		float shade = 1.0;
		if (board_m > 0.0) {
			float b = lpos.y / board_m;
			float aa = fwidth(b);
			float lap = (1.0 - 0.45 * smoothstep(0.78, 0.9, fract(b))) * (0.95 + 0.1 * fract(sin(floor(b) * 12.9898) * 43758.5453));
			shade = mix(1.0, mix(lap, 0.93, clamp(aa * 1.5, 0.0, 1.0)), wall);
		}
		// soft shade under the eave and under the timber overhang: the far LODs have too few vertices for baked AO
		shade *= 1.0 - wall * 0.45 * (smoothstep(eave_y - 1.7, eave_y - 0.1, lpos.y) * step(lpos.y, eave_y + 0.01)
			+ smoothstep(belt_y - 0.9, belt_y - 0.1, lpos.y) * step(lpos.y, belt_y - 0.05));
		float wet = smoothstep(wet_y + 0.2, wet_y - 0.15, world_y + (lum * tex_gain - 0.35) * 0.5);
		col *= shade * mix(vec3(1.0), vec3(0.3, 0.36, 0.3), wet);
		ALBEDO = col;
		ROUGHNESS = mix(roughness_value, 0.2, wet);
		EMISSION = col * (wash * wash_energy * lamp_reach(lpos, lnrm) + fill + bounce * mix(0.55, 1.0, 0.5 - 0.5 * normalize(lnrm).y));
	}
}
