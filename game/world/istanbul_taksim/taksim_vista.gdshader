shader_type spatial;
// Taksim vista landmarks (taksim_dressing.gd): plain stone colours with the baked vertex AO, and after dark a warm
// floodlight wash that is strongest at the foot (lamps below) and fades up the shaft. Lamp parts glow on their own.
uniform vec3 colour : source_color = vec3(0.8);
uniform float wash = 0.0;
uniform vec3 wash_tint : source_color = vec3(1.0, 0.78, 0.52);
uniform float height_m = 60.0;
uniform float lamp = 0.0;  // > 0: this surface is a lamp (gallery windows, clock faces)

varying float h;

void vertex() {
	h = clamp(VERTEX.y / height_m, 0.0, 1.0);
}

void fragment() {
	vec3 a = colour * COLOR.rgb;
	ALBEDO = a;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	EMISSION = a * wash_tint * wash * mix(1.15, 0.55, h) + colour * lamp;
}
