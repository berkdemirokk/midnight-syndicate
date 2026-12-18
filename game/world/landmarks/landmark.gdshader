shader_type spatial;
// Landmark surfaces (waterfront mosque). Day: lit stone, dark glass. Night: the stone is washed warm from the
// ground up (a faked floodlight: brightest at the base, fading with height in metres) and windows and lamps glow.
// `night` is set by Landmarks.set_night; the light stays a plain albedo below the glow.

uniform vec4 base_color : source_color = vec4(0.88, 0.85, 0.79, 1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.5;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.72, 0.42, 1.0);
uniform float glow : hint_range(0.0, 20.0) = 0.0;
uniform float flood : hint_range(0.0, 4.0) = 0.0;
// 30 m (was 16): the owner reference (2026-12-07) has the minarets floodlit to the top, not dark above the roof
uniform float flood_height_m : hint_range(1.0, 40.0) = 12.0;  // with flood_floor 0.3 the minaret tops keep 30 %
uniform float night : hint_range(0.0, 1.0) = 1.0;
// night level where the floodlight wash starts: 0 = the plain linear ramp, 0.5 = sun-lit stone through sunset (mosque)
uniform float flood_start : hint_range(0.0, 0.99) = 0.0;
// Photo-based stone, projected from three sides in model space (the kit has no UVs). tex_mix 0 = flat colour.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tex_mix : hint_range(0.0, 1.0) = 0.0;
uniform float tex_tile_m : hint_range(0.25, 16.0) = 2.4;
uniform float tex_gain : hint_range(0.5, 3.0) = 1.5;  // photo albedo is mid grey; base_color tints it
// photo saturation: the CC0 sandstone photo is orange-tan; Bosphorus mosque stone is pale, off-white to honey
uniform float tex_sat : hint_range(0.0, 1.0) = 1.0;
// night albedo tint: warm-white floods (about 3000 K) on pale stone, honey not orange (lead look note 2026-12-08)
uniform vec3 night_tint = vec3(1.0, 0.8, 0.58);
// part of the flood that reaches the top: the rest falls off with height (grazing ground floods, minarets still read)
uniform float flood_floor : hint_range(0.0, 1.0) = 0.3;
// power of the baked occlusion in the flood: above 1 the window reveals, arcades and cornice undersides fall darker
uniform float flood_ao : hint_range(0.5, 4.0) = 1.0;
// Sunset bounce (rgb, linear, times the albedo; 0 = off): the light a low sun throws back off the quay, the road and the
// water. The shaded faces had the blue sky fill alone, so the mosque stood against the sunset as one dark mass. It comes
// from below: strongest low on the wall and on undersides, weaker on tops and in the baked occlusion, so the courses,
// arches and cornices read and the wall is not one even sheet. bounce_level: Landmarks.set_night (the sunset level only).
uniform vec3 bounce = vec3(0.0);
uniform float bounce_level : hint_range(0.0, 1.0) = 0.0;
uniform float bounce_height_m : hint_range(1.0, 60.0) = 10.0;  // with the 0.3 floor: 0.9 at the foot of the wall, 0.65 at 7 m, 0.4 up the minaret
// Baked ambient occlusion in the vertex colour (white when absent).
uniform float ao_strength : hint_range(0.0, 1.0) = 0.9;
// Stone courses: a thin dark joint every course_m metres of height (0 = none), so big walls are not one flat sheet.
uniform float course_m : hint_range(0.0, 4.0) = 0.0;
// Leaded lattice of the arched windows: metres between the iron bars (0 = off). Without it every window of the mosque beside
// the first race's start was one flat beige card. Panes differ a little; far away the bars melt into their mean, no shimmer.
uniform float lattice_m : hint_range(0.0, 2.0) = 0.0;
const float LATTICE_BAR = 0.085;  // half a bar, as a share of the cell

varying float height_m;
varying vec3 m_pos;
varying vec3 m_nrm;

void vertex() {
	height_m = max(VERTEX.y, 0.0);
	m_pos = VERTEX;
	m_nrm = NORMAL;
}

void fragment() {
	float joint = 1.0;
	if (course_m > 0.0) {
		joint = 1.0 - 0.22 * smoothstep(0.9, 0.98, abs(fract(height_m / course_m) - 0.5) * 2.0);
	}
	vec3 tex = vec3(1.0);
	float rough_t = 1.0;
	if (tex_mix > 0.0) {
		vec3 w = pow(abs(normalize(m_nrm)), vec3(4.0));
		w /= (w.x + w.y + w.z);
		vec3 q = m_pos / tex_tile_m;
		vec3 tx = texture(albedo_tex, q.zy).rgb;
		vec3 ty = texture(albedo_tex, q.xz).rgb;
		vec3 tz = texture(albedo_tex, q.xy).rgb;
		vec3 photo = tx * w.x + ty * w.y + tz * w.z;
		photo = mix(vec3(dot(photo, vec3(0.299, 0.587, 0.114))), photo, tex_sat);
		tex = mix(vec3(1.0), photo * tex_gain, tex_mix);
		rough_t = mix(1.0, texture(rough_tex, q.zy).r * w.x + texture(rough_tex, q.xz).r * w.y + texture(rough_tex, q.xy).r * w.z, tex_mix);
	}
	vec3 ao = mix(vec3(1.0), COLOR.rgb, ao_strength);
	float pane = 1.0;
	if (lattice_m > 0.0) {
		vec2 q = (abs(m_nrm.x) > abs(m_nrm.z) ? m_pos.zy : m_pos.xy) / lattice_m;
		vec2 w = fwidth(q);
		vec2 bar = smoothstep(vec2(0.5 - LATTICE_BAR) - w, vec2(0.5 - LATTICE_BAR) + w, abs(fract(q) - 0.5));
		float far = smoothstep(0.35, 0.9, max(w.x, w.y));
		vec2 cell = floor(q);
		float tone = mix(0.5, 1.25, fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453));
		pane = mix((1.0 - 0.94 * max(bar.x, bar.y)) * tone, 0.6, far);
	}
	ALBEDO = base_color.rgb * tex * ao * joint * pane;
	// night: warm-white floods on pale stone (was the sodium gold 1.0, 0.74, 0.42: one flat orange toy, lead 2026-12-08)
	// the floodlight wash only exists at night: at sunset (night 0.3) the sun lights the stone and shades its form
	float flood_k = clamp((night - flood_start) / (1.0 - flood_start), 0.0, 1.0);
	ALBEDO *= mix(vec3(1.0), night_tint, flood_k);
	AO = ao.r;
	ROUGHNESS = clamp(roughness * mix(1.0, rough_t * 1.3, tex_mix), 0.05, 1.0);
	METALLIC = metallic;
	float fl = flood * mix(flood_floor, 1.0, exp(-height_m / flood_height_m));  // grazing: brightest at the base
	EMISSION = glow_color.rgb * (glow * night * pane + fl * joint * pow(ao.r, flood_ao) * dot(tex, vec3(0.333)) * flood_k);
	// undersides 1, walls 0.78, tops 0.55
	EMISSION += ALBEDO * bounce * (bounce_level * mix(0.55, 1.0, 0.5 - 0.5 * normalize(m_nrm).y) * mix(0.3, 1.0, exp(-height_m / bounce_height_m)) * ao.r);
}
