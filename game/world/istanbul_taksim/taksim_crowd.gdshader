shader_type spatial;
render_mode cull_disabled;
// Taksim sidewalk crowd: animated impostor cards (taksim_crowd_atlas.png, 32 x 16 cells of 64 x 128 px; cell =
// person * 64 + frame * 8 + angle; frames 0-5 one walk stride, 6-7 idle; angle = camera seen from the person,
// 45 degree steps counter-clockwise from the person's front). Built by assets_src/world/tracks/istanbul_taksim/
// build_crowd_cards.py + pack_crowd_atlas.py. One quad per person, cylindrical billboard.
// Instance basis: +Z is the walking direction. INSTANCE_CUSTOM: r = person / 8, g = scale, b = phase 0..1,
// a = walk length in m (0 = standing). A walker slides along +Z over its length and loops; it dithers out at the ends.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tone = vec3(1.0);
uniform float fill = 0.0;
uniform vec3 fill_tint : source_color = vec3(1.0, 0.86, 0.72);
uniform float walk_speed = 1.3;    // m/s
uniform float stride_m = 1.43;     // one walk cycle (two steps) in metres
uniform float card_w = 1.0;
uniform float card_h = 2.0;

varying flat float cell_index;
varying float fade;

void vertex() {
	float s = INSTANCE_CUSTOM.g;
	float len = INSTANCE_CUSTOM.a;
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 front = normalize(vec3(MODEL_MATRIX[2].x, 0.0, MODEL_MATRIX[2].z));
	float frame = 6.0 + mod(floor(TIME / 3.0 + INSTANCE_CUSTOM.b * 7.0), 2.0);
	fade = 1.0;
	if (len > 0.0) {
		float u = fract(TIME * walk_speed / len + INSTANCE_CUSTOM.b);
		origin += front * (u - 0.5) * len;
		frame = floor(fract(u * len / stride_m + INSTANCE_CUSTOM.b * 3.0) * 6.0);
		fade = smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.92, u);
	}
	vec3 to_cam = normalize(vec3(CAMERA_POSITION_WORLD.x - origin.x, 0.0, CAMERA_POSITION_WORLD.z - origin.z));
	float ang = atan(front.z * to_cam.x - front.x * to_cam.z, dot(front, to_cam));  // about +Y, counter-clockwise
	float a = mod(floor(ang / 0.785398 + 0.5), 8.0);
	float person = floor(INSTANCE_CUSTOM.r * 8.0 + 0.5);
	cell_index = person * 64.0 + frame * 8.0 + a;
	vec3 x_axis = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x_axis, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(to_cam, 0.0), vec4(origin, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX) * mat3(x_axis, vec3(0.0, 1.0, 0.0), to_cam);
	VERTEX.x *= card_w * s;
	VERTEX.y = (VERTEX.y + 0.5) * card_h * s;  // the quad is centred: feet at y = 0
	VERTEX.z = 0.0;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	// ordered dither for the loop ends (alpha scissor, no blending)
	float d = fract(dot(floor(FRAGCOORD.xy), vec2(0.5, 0.25)) + fract(floor(FRAGCOORD.y) * 0.5) * 0.5);
	if (fade < 0.999 && d >= fade) {
		discard;
	}
	vec2 cell = vec2(mod(cell_index, 32.0), floor(cell_index / 32.0));
	vec4 c = texture(atlas, (cell + UV) / vec2(32.0, 16.0));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = c.a;
	ALBEDO = c.rgb * tone;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	EMISSION = c.rgb * fill_tint * fill;
}
