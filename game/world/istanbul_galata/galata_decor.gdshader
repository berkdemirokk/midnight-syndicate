shader_type spatial;
render_mode cull_disabled;
// Istanbul facade attachments (cumba, balcony, cornice, downpipe): vertex colour is the paint, the instance colour is
// the per-house wear/tint, pure blue vertex colour (linear 0,0,0.031) marks window glass. At night a share of the windows is lit (per instance).

uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform vec3 glow_tint : source_color = vec3(1.0, 0.7, 0.36);
uniform float glow_energy = 1.7;
uniform float lit_share = 0.55;

// Interpolation noise makes the position hash flicker across a single pane.
varying flat vec3 inst_pos;

float hash11(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	inst_pos = MODEL_MATRIX[3].xyz;
}

void fragment() {
	bool glass = COLOR.b > 0.015 && COLOR.r < 0.006 && COLOR.g < 0.006;
	float seed = inst_pos.x * 1.7 + inst_pos.z * 3.1 + floor(inst_pos.y * 0.31) * 17.0;
	float on = step(hash11(seed), lit_share);
	if (glass) {
		ALBEDO = vec3(0.025, 0.035, 0.045);
		ROUGHNESS = 0.08;
		METALLIC = 0.3;
		EMISSION = glow_tint * glow_energy * night * on * (0.75 + 0.25 * hash11(seed + 5.0));
	} else {
		ALBEDO = COLOR.rgb;
		ROUGHNESS = 0.82;
	}
}
