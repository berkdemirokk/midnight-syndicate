shader_type spatial;
#include "res://world/istanbul_taksim/taksim_crowd_grade.gdshaderinc"
// Animated crowd walkers (walker_*.glb: crowd figures skinned to the CC0 UAL skeleton). Same clothing grade as the
// Taksim 3D figures, so walkers and standing people share one palette; per-walker random numbers come from an instance
// uniform (a skinned mesh is not a MultiMesh, so there is no INSTANCE_CUSTOM).
uniform vec3 tone = vec3(1.0);
uniform float fill = 0.0;
uniform float lift = 0.0;  // flat light in the dusk, as PavementCrowd's cards: a black coat is a black cut-out against a lit cafe
uniform vec3 fill_tint : source_color = vec3(1.0, 0.86, 0.72);
uniform float feet = 0.0;
uniform float body_h = 1.83;
uniform float whole = 0.0;
instance uniform vec4 rnd = vec4(0.5);

varying float body_y;

void vertex() {
	body_y = (VERTEX.y - feet) / body_h;  // VERTEX is already skinned: a lifted foot shifts a few cm in the grade bands, invisible at crowd range
}

void fragment() {
	vec3 c = crowd_grade(COLOR.rgb, body_y, whole, rnd);
	ALBEDO = c * tone;
	ROUGHNESS = 0.95;
	SPECULAR = 0.08;
	EMISSION = c * fill_tint * fill + fill_tint * lift;
}
