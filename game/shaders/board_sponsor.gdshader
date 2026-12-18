shader_type spatial;
render_mode cull_disabled;
// Sponsor boards on the barrier banner. The atlas (assets/world/kits/event_photo/sponsor_boards_atlas.jpg) holds four
// boards in cells 512 x 256, left to right: STREET EMPIRE, ISTANBUL STREET RACING, NOCTRA, BOGAZ GP. A barrier
// segment is 4 m long: each quarter of its banner carries one board, in the order that starts at INSTANCE_CUSTOM.r * 4
// (so neighbouring segments show the boards in different orders). The banner band is v 0.25 .. 0.75 of the kit UV;
// the base and cap of the barrier stay concrete grey.
uniform sampler2D boards : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 concrete = vec3(0.42, 0.42, 0.40);
uniform vec3 tone = vec3(1.0);
uniform sampler2D concrete_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float concrete_tile = 2.0;  // scan repeats per 4 m segment

varying flat float board_start;

void vertex() {
	board_start = floor(INSTANCE_CUSTOM.r * 4.0 + 0.5);
}

void fragment() {
	float along = UV.x * 4.0;
	float cell = mod(floor(along) + board_start, 4.0);
	float local_u = fract(along);
	float band_v = (UV.y - 0.25) * 2.0;
	bool in_band = band_v >= 0.0 && band_v <= 1.0;
	vec3 board = texture(boards, vec2((cell + local_u) / 4.0, clamp(band_v, 0.0, 1.0))).rgb;
	vec3 scan = texture(concrete_tex, vec2(UV.x * concrete_tile, UV.y)).rgb;
	float edge = smoothstep(0.0, 0.06, UV.y) * smoothstep(1.0, 0.94, UV.y) * smoothstep(0.0, 0.02, UV.x) * smoothstep(1.0, 0.98, UV.x);  // worn arrises
	ALBEDO = (in_band ? board : concrete * scan * mix(0.7, 1.0, edge)) * tone;
	ROUGHNESS = in_band ? 0.3 : 0.8;  // printed vinyl is glossy
	SPECULAR = in_band ? 0.6 : 0.3;
}
