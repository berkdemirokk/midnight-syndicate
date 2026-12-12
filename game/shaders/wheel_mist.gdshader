shader_type spatial;
// Tyre spray mist: a lit, camera-facing soft puff (the StandardMaterial3D particle billboard, written out) whose alpha
// fades toward the road. The plain billboard was cut by the road plane, which left a hard stair-stepped lower edge
// on the mist behind a car (Bogaz High night, 2026-12-11). No depth read (Mobile, no screen textures): road_y is set
// per frame by WheelSpray from the car height.
render_mode cull_disabled, depth_draw_never, specular_disabled, shadows_disabled;

uniform vec3 emission_floor : source_color = vec3(0.083, 0.088, 0.096);  // dim floor so the mist reads on the dark road (the old 0.3 grey x 0.1 energy)
uniform float road_y = 0.0;
uniform float edge_m = 0.4;  // height over which the puff fades in above the road

varying float v_wy;
varying float v_d;

void vertex() {
	mat4 world = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	world = world * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * world;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	vec3 wp = (world * vec4(VERTEX, 1.0)).xyz;
	v_wy = wp.y;
	v_d = length(CAMERA_POSITION_WORLD - wp);
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float puff = 1.0 - smoothstep(0.0, 1.0, r);
	float ground = smoothstep(road_y + 0.02, road_y + edge_m, v_wy);
	float near = smoothstep(3.0, 7.0, v_d);  // near the lens the mist fades out, as in rain_streak
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * puff * ground * near;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	EMISSION = emission_floor;
}
