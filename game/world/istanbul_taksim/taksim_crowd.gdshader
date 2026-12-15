shader_type spatial;
render_mode cull_disabled;
#include "res://world/istanbul_taksim/taksim_crowd_grade.gdshaderinc"
// Pavement people of Taksim, Nisantasi and Yildirim: photo cards (taksim_crowd_atlas.png, 8 x 4 cells of 256 x 512 px:
// front view of person k in cell k, back view in cell 16 + k; build_crowd_variants.py). One quad per person, cylindrical
// billboard. Until 2026-12-14 the atlas held rendered low-poly figures, which read as faceless mannequins beside the road;
// the race is watched standing, so a walker's slide and stride frames are gone with them.
// Instance basis: +Z is the person's front. INSTANCE_CUSTOM: g = scale, b = random 0..1, a = walk length (placement only).
// The person comes from the instance's place in the batch: sixteen neighbours in a row are sixteen different people.
// crowd_hash (the shared crowd_grade include) gives each a slightly different light.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform bool side_order = false; // Taksim counts the two sidewalks independently in custom.r
uniform vec3 tone = vec3(1.0);
uniform float fill = 0.0;
uniform float lift = 0.0;  // flat light a card takes in the dusk: a black coat is a black cut-out against a lit cafe (PavementCrowd; Taksim keeps 0)
uniform vec3 fill_tint : source_color = vec3(1.0, 0.86, 0.72);
uniform float card_w = 0.875;  // metres: a cell at 1.75 m tall
uniform float card_h = 1.75;
uniform float photo_gain = 0.8;  // the photographs are studio-lit: at 1 pale jeans and shoes burnt out under the noon sun

varying flat float cell_index;
varying flat float light_k;

void vertex() {
	float s = INSTANCE_CUSTOM.g;
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 front = normalize(vec3(MODEL_MATRIX[2].x, 0.0, MODEL_MATRIX[2].z));
	vec3 to_cam = normalize(vec3(CAMERA_POSITION_WORLD.x - origin.x, 0.0, CAMERA_POSITION_WORLD.z - origin.z));
	int id = int(INSTANCE_ID);
	float person = side_order ? round(INSTANCE_CUSTOM.r * 16.0) : float((id * 7 + (id / 16) * 5) % 16);
	cell_index = person + (dot(front, to_cam) >= 0.0 ? 0.0 : 16.0);
	light_k = photo_gain * mix(0.82, 1.08, crowd_hash(float(id) * 7.7 + INSTANCE_CUSTOM.b * 3.0));
	vec3 x_axis = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x_axis, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(to_cam, 0.0), vec4(origin, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX) * mat3(x_axis, vec3(0.0, 1.0, 0.0), to_cam);
	VERTEX.x *= card_w * s;
	VERTEX.y = (VERTEX.y + 0.5) * card_h * s;  // the quad is centred: feet at y = 0
	VERTEX.z = 0.0;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 cell = vec2(mod(cell_index, 8.0), floor(cell_index / 8.0));
	vec4 c = texture(atlas, (cell + UV) / vec2(8.0, 4.0));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = c.a;
	vec3 g = c.rgb * light_k;
	ALBEDO = g * tone;
	ROUGHNESS = 0.95;
	SPECULAR = 0.08;
	EMISSION = g * fill_tint * fill + fill_tint * lift;
}
