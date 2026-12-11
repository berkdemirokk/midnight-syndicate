shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Night spill of a lit workshop bay on the wet pavement in front of it (DolapdereDressing._bays): an additive ground
// quad, UV.x across the bay 0..1, UV.y from the opening (0) out to the kerb (1), scaled by COLOR.r. No light, no draw
// beyond its cell mesh.

uniform vec3 tint : source_color = vec3(0.86, 0.95, 0.9);
uniform float strength = 1.3;

float hash_s(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float across = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
	float out_fall = pow(1.0 - UV.y, 1.6);
	// wet pavement: the pool breaks up into brighter puddle patches
	float wet = 0.65 + 0.35 * hash_s(floor(UV * vec2(6.0, 4.0)));
	ALBEDO = tint * strength * COLOR.r * across * out_fall * wet;
}
