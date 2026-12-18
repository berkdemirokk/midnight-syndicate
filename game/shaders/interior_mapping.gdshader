shader_type spatial;
// Interior mapping for shop windows: a room behind the glass, parallax-shifted by the view. The room is one 512 px
// atlas rendered in Blender (assets/world/interiors/*.png, assets_src/world/interiors/make_room_atlases.py) with four
// 256 px tiles (240 px face + 8 px gutter): ceiling (top-left), side wall (top-right), back wall (bottom-left), floor
// (bottom-right), in the PNG's y-down UV. See docs/art/INTERIOR_MAPPING.md for how a district lane applies it.
//
// Per vertex (same contract as storefront_glass.gdshader):
//   UV  = position on the window in 0..1 (x from the viewer's left, y from the floor)
//   UV2 = window size in metres (x wide, y high)
// The glass is black and glossy; the engine adds the reflection through Fresnel, and the shader adds the street
// reflection on top, so the window reads as glass with a lit room behind it.

uniform sampler2D room_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Room depth behind the glass, metres.
uniform float room_depth_m : hint_range(0.5, 8.0) = 2.6;
// 0 = flat (Low: one atlas read at the window UV, no ray maths), 1 = parallax room (High).
uniform float parallax : hint_range(0.0, 1.0) = 1.0;
// Night 0..1: a lit room at night; by day the room is darker than the street.
uniform float night : hint_range(0.0, 1.0) = 1.0;
uniform float day_light : hint_range(0.0, 2.0) = 0.42;
uniform float night_light : hint_range(0.0, 4.0) = 1.6;
// Lit share of the room: 0 = roller shutter down (dim), 1 = fully lit.
uniform float lit : hint_range(0.0, 1.0) = 1.0;
uniform float mirror_strength : hint_range(0.0, 1.5) = 0.85;
uniform float glass_roughness : hint_range(0.0, 1.0) = 0.08;
uniform float engine_specular : hint_range(0.0, 1.0) = 0.06;
uniform vec3 street_day : source_color = vec3(0.16, 0.15, 0.14);
uniform vec3 street_night : source_color = vec3(0.025, 0.02, 0.02);
uniform vec3 sky_day : source_color = vec3(0.55, 0.62, 0.72);
uniform vec3 sky_night : source_color = vec3(0.02, 0.025, 0.04);

varying vec3 world_pos;
varying vec3 world_n;

// Atlas quadrants in y-down UV: origin of each face's 0.5 x 0.5 tile (matches make_room_atlases.py SLOT).
const vec2 OFF_CEIL = vec2(0.0, 0.0);
const vec2 OFF_SIDE = vec2(0.5, 0.0);
const vec2 OFF_BACK = vec2(0.0, 0.5);
const vec2 OFF_FLOOR = vec2(0.5, 0.5);

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash_w(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	vec3 n = normalize(world_n);
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n));  // viewer's right on the window
	vec3 ray = normalize(world_pos - CAMERA_POSITION_WORLD);
	vec3 r = vec3(dot(ray, t), ray.y, max(dot(ray, -n), 1e-3));  // window frame: x right, y up, z into the room
	vec2 size = UV2;
	vec2 p = UV * size;
	vec2 room_uv;  // 0..1 on the face, y up
	vec2 off = OFF_BACK;
	float depth01 = 0.0;
	if (parallax > 0.5) {
		// Ray into the box: left/right walls at x = 0 and size.x, floor and ceiling at y = 0 and size.y, back at z = depth.
		float tx = r.x > 0.0 ? (size.x - p.x) / r.x : (r.x < 0.0 ? -p.x / r.x : 1e6);
		float ty = r.y > 0.0 ? (size.y - p.y) / r.y : (r.y < 0.0 ? -p.y / r.y : 1e6);
		float tz = room_depth_m / r.z;
		float th = min(min(tx, ty), tz);
		vec3 hit = vec3(p + r.xy * th, r.z * th);
		depth01 = clamp(hit.z / room_depth_m, 0.0, 1.0);
		if (th == tz) {
			room_uv = vec2(hit.x / size.x, hit.y / size.y);
			off = OFF_BACK;
		} else if (th == ty) {
			// Blender's upward camera looks toward the entrance at the top of its image.
			room_uv = vec2(hit.x / size.x, r.y > 0.0 ? 1.0 - depth01 : depth01);
			off = r.y > 0.0 ? OFF_CEIL : OFF_FLOOR;
		} else {
			// Camera rotated -90 degrees about Y. Image X is height and Y is depth.
			room_uv = vec2(hit.y / size.y, depth01);
			off = OFF_SIDE;
		}
	} else {
		room_uv = UV;
		off = OFF_BACK;
	}
	// One room per window: a hash of the window's bottom-left corner mirrors the room, so neighbours differ.
	vec3 edge = world_pos - t * p.x - vec3(0.0, p.y, 0.0);
	float h = hash_w(floor(edge * 2.0));
	if (h > 0.5 && off != OFF_SIDE) {
		room_uv.x = 1.0 - room_uv.x;
	}
	// Face tile in y-down atlas UV. Each 256 px tile holds the 240 px face inside an 8 px gutter of repeated edge pixels
	// (make_room_atlases.py GUTTER): the face coordinate 0..1 maps to pixels 8..248, so mips up to 8 px never bleed.
	vec2 face = clamp(vec2(room_uv.x, 1.0 - room_uv.y), 0.0, 1.0);
	vec2 tile = (vec2(8.0) + face * 240.0) / 256.0 * 0.5;
	// Only one atlas read in both paths (Low and High).
	vec3 room = texture(room_atlas, off + tile).rgb;
	float gain = mix(day_light, night_light, night) * mix(0.35, 1.0, lit);
	// Deeper parts of the room fall off a little, the walls already darker than the glowing back wall.
	vec3 col = room * gain * mix(1.0, 0.7, depth01 * (1.0 - night));

	// Glass: the street and sky mirror with Fresnel, as shop glass does at a grazing angle.
	vec3 refl = reflect(ray, n);
	float cos_v = clamp(dot(-ray, n), 0.0, 1.0);
	float fres = 0.04 + 0.96 * pow(1.0 - cos_v, 5.0);
	vec3 street = mix(street_day, street_night, night);
	vec3 sky = mix(sky_day, sky_night, night);
	vec3 mirror = mix(street, sky, smoothstep(0.25, 0.7, refl.y));
	col = mix(col, mirror, fres * mirror_strength);

	ALBEDO = vec3(0.0);
	METALLIC = 0.0;
	SPECULAR = engine_specular;
	ROUGHNESS = glass_roughness;
	EMISSION = col;
}
