shader_type spatial;
// Nisantasi pavement after the concept (docs/art/refs_local/districts/05_Nisantasi.png): large honed marble slabs in a
// running bond, a dark granite band every few rows along the street and a granite border course, soft grey veins.
// Same uniforms as paving.gdshader (M_Paving), so TimeOfDay's tod_* metadata keeps scaling it by the hour.
// The slab grid follows the street: ns_boulevard sets the per-instance street yaw (grid_yaw) of each pavement chunk.

render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 base_colour : source_color = vec4(0.66, 0.63, 0.58, 1.0);
uniform float stone_m : hint_range(0.2, 2.0) = 0.8;
uniform float joints : hint_range(0.0, 1.0) = 1.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.7;
uniform float specular_scale : hint_range(0.0, 1.0) = 1.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform vec4 granite_colour : source_color = vec4(0.13, 0.13, 0.14, 1.0);
uniform int band_every = 4;            // rows of slabs between two granite bands (0: no bands, plain slabs)
uniform float polish = 0.32;           // honed marble roughness when dry
uniform float tone_spread = 0.26;      // slab-to-slab value range; night widens it so the stone reads polished, not a pale slab
uniform float vein_depth = 0.55;
instance uniform float grid_yaw = 0.0; // street direction of this chunk, radians (atan2 of the tangent's x, z)

varying vec3 world_pos;
varying vec3 world_nrm;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = normalize(world_nrm);
	bool top = abs(wn.y) > 0.5;
	vec2 uv = top ? world_pos.xz : (abs(wn.x) > abs(wn.z) ? world_pos.zy : world_pos.xy);
	if (top) {
		// a = across the street, b = along it
		float c = cos(grid_yaw);
		float s = sin(grid_yaw);
		uv = vec2(uv.x * c - uv.y * s, uv.x * s + uv.y * c);
	}
	// slabs twice as long along the street as across, every other row shifted half a slab
	vec2 size = vec2(stone_m, stone_m * 2.0);
	vec2 sc = uv / size;
	sc.y += 0.5 * mod(floor(sc.x), 2.0);
	vec2 cell = floor(sc);
	vec2 f = fract(sc);
	float h = hash12(cell);
	vec2 jm = min(f, 1.0 - f) * size;
	float j = min(jm.x, jm.y);
	float joint = (1.0 - smoothstep(0.004, 0.016, j)) * joints;

	// granite: a band every band_every rows across the street (one slab wide), and a scatter of dark inlays
	float granite = 0.0;
	if (top && band_every > 0) {
		granite = step(mod(cell.x, float(band_every)), 0.5);
	}
	// veins: a warped noise ridge, sparse and soft, its direction per slab
	vec2 vu = uv * 1.6 + vec2(h * 13.0, h * 7.0);
	float w = vnoise(vu * 0.7) * 3.0;
	float vein = 1.0 - smoothstep(0.0, 0.06, abs(fract(vu.x * 0.55 + vu.y * 0.3 * (h - 0.5) + w) - 0.5) - 0.44);
	vein *= 0.6 + 0.4 * vnoise(vu * 3.0);

	float tone = 1.0 - 0.5 * tone_spread + tone_spread * hash12(cell + 7.0);  // slab to slab: the race camera must read the slab grid
	float cloud = 0.93 + 0.12 * vnoise(uv * 0.9 + h * 5.0);
	vec3 marble = base_colour.rgb * tone * cloud;
	marble = mix(marble, marble * vec3(0.62, 0.62, 0.64), vein * vein_depth);
	vec3 gran = granite_colour.rgb * (0.85 + 0.3 * vnoise(uv * 30.0)) * (0.9 + 0.2 * hash12(cell + 3.0));
	vec3 col = mix(marble, gran, granite);
	// dirt from the street and the shoes: slow macro grime, a touch more at the joints
	col *= 0.92 + 0.1 * vnoise(uv / 7.0);
	col = mix(col, col * 0.35, joint);

	col *= mix(1.0, 0.7, wetness * (0.5 + 0.5 * joint));
	ALBEDO = col;
	float r = mix(mix(polish, polish * 0.7, granite), 0.12, wetness);
	ROUGHNESS = clamp(r + joint * 0.3 + vein * 0.05, 0.0, 1.0);
	SPECULAR = 0.5 * specular_scale;
	METALLIC = 0.0;
}
