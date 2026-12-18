shader_type spatial;
// Grit, leaves and puffs of dust over the road (fx/road_flecks.gd). Every card gets a fixed spot in a box_m square that repeats over
// the world, so it stands still while the car drives through; smeared along the car's direction, faded at the rim of the
// square, close to the lens and over the car itself. The cards from wake_from on are the dust the rear tyres drag along:
// they leave each tyre, drift back in the car's wake, widen and fade.
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float box_m = 26.0;
uniform float amount = 0.0;
uniform float smear_m = 0.3;
uniform vec3 wake_tint : source_color = vec3(0.7, 0.66, 0.6);
uniform int wake_from = 150;
uniform vec3 tint : source_color = vec3(0.62, 0.55, 0.45);

const float GROUND_M = -0.5;  // road under the car origin
const float WAKE_RATE = 2.2;  // 1/s: a puff lives about half a second
varying float v_alpha;
varying vec3 v_shade;
varying vec2 v_streamer;  // x = 1 on the wake, y = its own phase

float h1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 car = MODEL_MATRIX[3].xyz;
	vec3 fwd = -normalize(MODEL_MATRIX[2].xyz);
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec2 rel = mod(vec2(h1(id + 1.0), h1(id + 37.0)) * box_m - car.xz, box_m) - 0.5 * box_m;
	float high = 0.04 + 1.1 * pow(h1(id + 71.0), 2.5);  // most of them low over the road
	vec3 p = car + vec3(rel.x, -(up.x * rel.x + up.z * rel.y) / max(up.y, 0.3) + GROUND_M + high, rel.y);
	float kind = h1(id + 113.0);
	float leaf = step(0.54, kind) * step(kind, 0.78);
	float puff = step(0.78, kind);
	float wide = mix(mix(0.02, 0.07, leaf), 0.3, puff) * (0.7 + 0.6 * h1(id + 151.0));
	vec3 to_cam = CAMERA_POSITION_WORLD - p;
	vec3 side = normalize(cross(fwd, to_cam) + vec3(0.0001));
	VERTEX = p + fwd * (UV.x - 0.5) * (wide + smear_m * (1.0 + 4.0 * puff - 0.45 * leaf)) + side * (UV.y - 0.5) * wide;
	float lateral = abs(dot(p - car, MODEL_MATRIX[0].xyz));
	v_alpha = amount * smoothstep(1.6, 4.0, length(to_cam)) * (1.0 - smoothstep(0.36, 0.5, length(rel) / box_m))
			* smoothstep(1.0, 1.5, lateral) * mix(mix(0.7, 0.9, leaf), 0.12, puff);
	v_streamer = vec2(0.0);
	v_shade = mix(vec3(1.0), vec3(0.52, 0.4, 0.26), leaf) * (0.8 + 0.4 * h1(id + 197.0));
	if (INSTANCE_ID >= wake_from) {
		float t = fract(TIME * WAKE_RATE + h1(id));
		float turn = id + floor(TIME * WAKE_RATE + h1(id));  // a new puff each time round
		float s = sign(h1(id + 11.0) - 0.5);
		vec3 right = normalize(MODEL_MATRIX[0].xyz);
		p = car - fwd * (1.5 + 3.2 * t) + right * s * (0.72 + (h1(turn) - 0.5) * (0.4 + 1.6 * t))
				+ up * (GROUND_M + 0.08 + 0.3 * t);
		to_cam = CAMERA_POSITION_WORLD - p;
		side = normalize(cross(fwd, to_cam) + vec3(0.0001));
		VERTEX = p + fwd * (UV.x - 0.5) * (0.7 + 1.1 * t) + side * (UV.y - 0.5) * (0.3 + 0.7 * t);
		// Nitro stretches passing grit, but cannot increase the spray behind the tyres.
		v_alpha = min(amount, 1.0) * (0.024 + 0.092 * h1(turn + 5.0)) * sin(PI * t) * smoothstep(0.6, 2.0, length(to_cam));
		v_streamer = vec2(1.0, h1(turn + 23.0) * 6.28);
	}
}

void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	ALBEDO = mix(tint * v_shade, wake_tint, v_streamer.x);
	float strands = 0.55 + 0.3 * sin(UV.y * 13.0 + v_streamer.y) + 0.15 * sin(UV.y * 31.0 + UV.x * 4.0 + v_streamer.y * 3.0);
	ALPHA = v_alpha * (1.0 - q.x * q.x) * (1.0 - q.y * q.y) * mix(1.0, strands, v_streamer.x);
}
