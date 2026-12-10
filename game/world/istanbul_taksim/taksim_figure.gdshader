shader_type spatial;
#include "res://world/istanbul_taksim/taksim_crowd_grade.gdshaderinc"
// Taksim 3D crowd figures (crowd_*_lod0.glb, baked vertex colours) recoloured per person by crowd_grade.
// INSTANCE_CUSTOM = four random numbers per person. feet/body_h from the mesh bounds; whole = 1 for the dress.
uniform vec3 tone = vec3(1.0);
uniform float fill = 0.0;
uniform vec3 fill_tint : source_color = vec3(1.0, 0.86, 0.72);
uniform float feet = 0.0;
uniform float body_h = 1.75;
uniform float whole = 0.0;

varying flat vec4 rnd;
varying float body_y;

void vertex() {
	rnd = INSTANCE_CUSTOM;
	body_y = (VERTEX.y - feet) / body_h;
}

void fragment() {
	vec3 c = crowd_grade(COLOR.rgb, body_y, whole, rnd);
	ALBEDO = c * tone;
	ROUGHNESS = 0.95;
	SPECULAR = 0.08;
	EMISSION = c * fill_tint * fill;
}
