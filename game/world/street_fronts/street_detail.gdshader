shader_type spatial;
// Roofscape and podium detail for the photo rows (StreetDetail): vertex colour is the paint of the
// Blender kit pieces; pure blue vertex colour (linear 0, 0, 0.2) marks window glass, which glows at
// night with a per-window chance. One material for a whole cell's merged geometry.

uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform vec3 glow_tint : source_color = vec3(1.0, 0.72, 0.38);
uniform float glow_energy = 1.6;
uniform float lit_share = 0.5;

varying vec3 world_pos;

float hash11(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	bool glass = COLOR.b > 0.015 && COLOR.r < 0.006 && COLOR.g < 0.006;
	if (glass) {
		float seed = world_pos.x * 1.7 + world_pos.z * 3.1 + floor(world_pos.y * 0.31) * 17.0;
		float on = step(hash11(seed), lit_share);
		ALBEDO = vec3(0.025, 0.035, 0.045);
		ROUGHNESS = 0.08;
		METALLIC = 0.3;
		EMISSION = glow_tint * glow_energy * night * on * (0.75 + 0.25 * hash11(seed + 5.0));
	} else {
		ALBEDO = COLOR.rgb;
		ROUGHNESS = 0.85;
	}
}
