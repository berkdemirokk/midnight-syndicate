shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
// Ceiling fixtures (tubes, chains, lamps, beams): flat emissive or dark, faded out under the HUD text blocks so no light
// bar ever strikes through a tab label. BoardGuard sets the four rects (viewport px: x0, y0, x1, y1) every 0.1 s.

uniform vec4 base_color : source_color = vec4(1.0);
uniform float energy = 1.0;
uniform vec4 r0 = vec4(0.0);
uniform vec4 r1 = vec4(0.0);
uniform vec4 r2 = vec4(0.0);
uniform vec4 r3 = vec4(0.0);
uniform float fade_px = 36.0;

float keep(vec4 r, vec2 p) {
	if (r.z <= r.x) {
		return 1.0;
	}
	vec2 d = max(max(r.xy - p, p - r.zw), vec2(0.0));
	return smoothstep(0.0, fade_px, length(d));
}

void fragment() {
	vec2 p = FRAGCOORD.xy;
	float a = keep(r0, p) * keep(r1, p) * keep(r2, p) * keep(r3, p);
	ALBEDO = base_color.rgb * energy;
	ALPHA = a;
}
