shader_type spatial;
// Nisantasi boulevard string lights: one camera-facing bulb per MultiMesh instance, a soft round dot brighter than 1
// so the bloom catches it. INSTANCE_CUSTOM.r is a per-bulb phase for a slow, faint shimmer.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.45);
uniform float strength = 3.0;

varying float phase;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	phase = INSTANCE_CUSTOM.r;
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float a = pow(clamp(1.0 - r, 0.0, 1.0), 1.6);
	float shimmer = 0.85 + 0.15 * sin(TIME * 1.3 + phase * 6.2832);
	ALBEDO = tint * strength * a * shimmer;
	ALPHA = 1.0;
}
