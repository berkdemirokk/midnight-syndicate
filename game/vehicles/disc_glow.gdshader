shader_type spatial;
// Heat glow of a brake disc's friction ring (DiscGlow): an annulus just outboard of the disc face, behind the spokes.
// UV.x = 0 at the inner edge, 1 at the outer edge. Additive and unlit: dim red at first, orange only when very hot.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float heat = 0.0;  // 0 cold .. 1 hottest
uniform float energy = 1.0;

void fragment() {
	float t = UV.x;
	float band = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.7, 1.0, t));  // hottest mid-ring, soft edges
	vec3 col = mix(vec3(0.55, 0.05, 0.01), vec3(1.0, 0.32, 0.06), heat * heat);
	ALBEDO = col * band * heat * energy;
}
