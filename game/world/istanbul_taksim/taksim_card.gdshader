shader_type spatial;
render_mode cull_disabled;
// Taksim dressing cards (taksim_dressing.gd): garlands across the street and flags on facade poles, one textured quad
// each, alpha scissor. glow lights the drawing after dark (garland bulbs); wave sways a hanging cloth (flags: the
// sway grows with the distance from the pole along the card's top edge).
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tone = vec3(1.0);
uniform float glow = 0.0;
uniform float fill = 0.0;
uniform float wave = 0.0;

void vertex() {
	if (wave > 0.0) {
		float hang = clamp(-VERTEX.y / 3.2, 0.0, 1.0);
		float ph = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x * 0.37;
		VERTEX.z += sin(TIME * 2.1 + VERTEX.y * 1.4 + VERTEX.x * 0.8 + ph) * wave * hang;
	}
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = c.a;
	ALBEDO = c.rgb * tone;
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	EMISSION = c.rgb * (glow + fill);
}
