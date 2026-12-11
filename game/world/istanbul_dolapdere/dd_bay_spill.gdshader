shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Night spill of a lit workshop bay on the wet pavement in front of it (DolapdereDressing._bays): an additive ground
// quad, UV.x across the quad 0..1, UV.y from the opening (0) out past the kerb (1), scaled by COLOR.r. UV2 = (bay width m,
// quad width m). The concept's pool is hard: the light through the opening throws a bright trapezoid with crisp sides
// that fans a little as it leaves the bay, brightest at the sill, with wet patches that flare. No light, no extra draw.

uniform vec3 tint : source_color = vec3(0.86, 0.95, 0.9);
uniform float strength = 0.6;  // peak well under clip: at 1.5 the pools were flat white slabs (round 2 review)
uniform float fan = 0.1;  // extra half width per unit of UV.y, as a share of the bay width
uniform float edge = 0.09;  // side softness, share of the quad width: a crisp pool, not a painted edge

float hash_s(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_s(i), hash_s(i + vec2(1.0, 0.0)), f.x), mix(hash_s(i + vec2(0.0, 1.0)), hash_s(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float share = UV2.x > 0.0 ? UV2.x / UV2.y : 0.85;  // bay width over quad width
	float half_w = 0.5 * share * (1.0 + fan * UV.y);
	float across = 1.0 - smoothstep(half_w - edge, half_w + edge * 0.5, abs(UV.x - 0.5));
	// brightest at the sill, about a third left past the kerb barrier (UV.y about 0.5) where the race camera sees it
	float out_fall = pow(1.0 - UV.y, 1.4);
	// wet pavement: puddle patches flare, dry crowns stay dull
	float wet = 0.45 + 0.75 * smoothstep(0.4, 0.75, vn(UV * vec2(7.0, 5.0) + COLOR.g * 13.0));
	ALBEDO = tint * strength * COLOR.r * across * out_fall * wet;
}
