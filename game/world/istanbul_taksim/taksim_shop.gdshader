shader_type spatial;
render_mode cull_back;
// Taksim shop window (taksim_shops.gd): a deep lit room behind the glass, drawn on one quad by ray-box intersection
// (interior mapping) in the quad's own space: X along the front (0..width), Y up (0..height), the room goes to
// Z = -depth behind it. Everything is procedural and original: kind 0 is a cafe (warm plaster walls, wood wainscot,
// counter with shelves of cups and jars on the back wall, pendant lamps, dark guests at tables), kind 1 a bookshop
// (shelves of book spines on the back and side walls, a display table, warm ceiling lamps). The glass itself adds a
// fresnel sheen. Light ~2700-3000 K. night 1 after dark, ~0.4 at sunset, 0 by day (the room is then a dimmer read).
uniform int kind = 0;
uniform vec2 size_m = vec2(4.0, 2.6);
uniform float depth_m = 5.0;
uniform vec3 light_col = vec3(1.0, 0.66, 0.34);
uniform float night = 1.0;
uniform float energy_night = 1.7;
uniform float energy_day = 0.7;
// instanced (taksim_dressing.gd bay glass): a unit quad scaled here, INSTANCE_CUSTOM = (width, height, kind, -)
uniform bool instanced = false;

varying vec3 v_cam;
varying flat vec2 v_size;
varying flat float v_kind;

void vertex() {
	v_size = size_m;
	v_kind = float(kind);
	if (instanced) {
		v_size = INSTANCE_CUSTOM.xy;
		v_kind = INSTANCE_CUSTOM.z;
		VERTEX.xy *= v_size;
	}
	v_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float h1(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 to_lin(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

// soft step for thin stripes, widened by the screen footprint so far shelves do not shimmer
float band(float x, float a, float b, float fw) {
	return smoothstep(a - fw, a + fw, x) * (1.0 - smoothstep(b - fw, b + fw, x));
}

// book spines on a wall point (u along the wall, y up): shelf boards every 0.4 m, spines of hashed width and colour
vec3 books(float u, float y, float fw) {
	float row = floor((y - 0.15) / 0.4);
	float fy = fract((y - 0.15) / 0.4);
	vec3 wood = to_lin(vec3(0.26, 0.15, 0.08));
	if (y < 0.15 || row > 5.0) {
		return wood * 0.6;
	}
	float board = 1.0 - smoothstep(0.06 - fw * 2.5, 0.06 + fw * 2.5, fy);
	float spine_w = 0.045;
	float k = floor(u / spine_w + row * 7.3);
	float hk = h1(vec2(k, row));
	float top = 0.62 + 0.3 * h1(vec2(k * 1.7, row + 3.0));
	vec3 pal[6] = vec3[6](vec3(0.45, 0.08, 0.06), vec3(0.1, 0.25, 0.16), vec3(0.09, 0.12, 0.3), vec3(0.62, 0.45, 0.16),
			vec3(0.78, 0.72, 0.58), vec3(0.3, 0.12, 0.2));
	vec3 c = to_lin(pal[int(hk * 6.0)]) * (0.75 + 0.35 * h1(vec2(k, 9.0)));
	float gap = band(fract(u / spine_w + row * 7.3), 0.0, 0.08, fw * 8.0);
	float in_book = step(fy, top) * (1.0 - gap * 0.8);
	vec3 shelf_back = wood * 0.35;
	return mix(mix(shelf_back, c, in_book), wood, board);
}

void fragment() {
	vec2 sz = v_size;
	int kd = int(v_kind + 0.5);
	vec3 p = vec3(UV.x * sz.x, (1.0 - UV.y) * sz.y, 0.0);
	vec3 d = normalize(p - v_cam);
	if (d.z > -0.001) {
		d.z = -0.001;
	}
	// nearest wall the ray reaches: back (z = -depth), sides (x = 0 / width), floor (y = 0), ceiling (y = height)
	float tb = (-depth_m - p.z) / d.z;
	float tx = d.x > 0.0 ? (sz.x - p.x) / d.x : (d.x < 0.0 ? -p.x / d.x : 1e6);
	float ty = d.y > 0.0 ? (sz.y + 0.35 - p.y) / d.y : (d.y < 0.0 ? -p.y / d.y : 1e6);  // ceiling a little above the opening
	float t = min(tb, min(tx, ty));
	vec3 q = p + d * t;
	float fw = max(fwidth(t) * 0.08, 0.004);
	float dep = clamp(-q.z / depth_m, 0.0, 1.0);
	vec3 col;
	float lamp = 0.0;
	vec3 plaster = to_lin(kd == 0 ? vec3(0.8, 0.7, 0.56) : vec3(0.62, 0.52, 0.4));  // cafe: pale warm plaster, the light gives the colour
	vec3 wood = to_lin(vec3(0.3, 0.17, 0.09));
	if (t == ty && d.y > 0.0) {
		// ceiling: dark boards, pendant / ceiling lamps on a 1.4 m grid
		col = to_lin(vec3(0.2, 0.13, 0.08));
		vec2 g = vec2(q.x - sz.x * 0.5, q.z + 0.9);
		vec2 cell = vec2(fract(g.x / 1.4 + 0.5) - 0.5, fract(g.y / 1.6 + 0.5) - 0.5);
		lamp = 1.0 - smoothstep(0.05, 0.11, length(cell * vec2(1.4, 1.6)));
	} else if (t == ty) {
		// floor: cafe warm tiles in a checker, bookshop boards; tables leave soft dark pools
		if (kd == 0) {
			float ch = mod(floor(q.x / 0.4) + floor(q.z / 0.4), 2.0);
			col = to_lin(mix(vec3(0.42, 0.26, 0.16), vec3(0.62, 0.5, 0.36), ch));
			vec2 tc = vec2(fract(q.x / 1.5) - 0.5, fract(q.z / 1.7) - 0.5);
			col *= mix(0.35, 1.0, smoothstep(0.12, 0.3, length(tc)));
		} else {
			col = wood * (0.8 + 0.3 * h1(vec2(floor(q.x / 0.18), 1.0)));
			float table = band(q.x, sz.x * 0.3, sz.x * 0.7, 0.05) * band(-q.z, 1.2, 2.2, 0.05);
			col *= 1.0 - 0.6 * table;
		}
	} else if (t == tb) {
		// back wall
		float u = q.x;
		if (kd == 0) {
			col = mix(wood, plaster, step(1.05, q.y));
			// counter: dark front with a brass top line, shelves of cups and jars above, a mirror strip
			float counter = band(u, sz.x * 0.15, sz.x * 0.85, fw) * step(q.y, 1.1);
			col = mix(col, to_lin(vec3(0.12, 0.06, 0.03)), counter);
			col = mix(col, to_lin(vec3(0.9, 0.65, 0.3)), band(q.y, 1.06, 1.11, fw) * band(u, sz.x * 0.15, sz.x * 0.85, fw));
			for (int r = 0; r < 3; r++) {
				float sy = 1.45 + float(r) * 0.42;
				col = mix(col, wood * 0.7, band(q.y, sy, sy + 0.04, fw));
				float k = floor(u / 0.16);
				float jar = band(fract(u / 0.16), 0.2, 0.75, fw * 6.0) * band(q.y, sy + 0.04, sy + 0.18 + 0.1 * h1(vec2(k, float(r))), fw)
						* step(0.3, h1(vec2(k, float(r) + 5.0)));
				col = mix(col, to_lin(mix(vec3(0.85, 0.8, 0.7), vec3(0.6, 0.3, 0.12), h1(vec2(k, 2.0)))), jar);
			}
			lamp = band(q.y, 2.62, 2.66, fw) * 0.6;  // a warm strip over the shelves
		} else {
			col = books(u, q.y, fw);
		}
	} else {
		// side walls
		float u = -q.z;
		if (kd == 0) {
			// back bar along the side wall (seen first from the street at a slant): dark wood wainscot, a smoked mirror
			// with three glass shelves of lit bottles, brass sconces between the bays; flat plaster read as one peach slab
			col = mix(wood, plaster, step(2.45, q.y));
			col = mix(col, to_lin(vec3(0.16, 0.1, 0.06)), band(q.y, 1.05, 2.45, fw));
			col = mix(col, to_lin(vec3(0.85, 0.62, 0.3)), band(q.y, 1.02, 1.07, fw));
			float bay = fract(u / 1.6);
			for (int r = 0; r < 3; r++) {
				float sy = 1.3 + float(r) * 0.38;
				col = mix(col, wood * 0.8, band(q.y, sy, sy + 0.03, fw) * band(bay, 0.12, 0.88, fw));
				// bottles of hashed girth, height and glass (amber, green, clear, dark red), each with a neck: one width,
				// one height and one bright colour read from the street as a grid of yellow ticks
				float k = floor(u / 0.11);
				float hb = h1(vec2(k, float(r) + 11.0));
				float hw = 0.1 + 0.17 * h1(vec2(k, float(r) + 23.0));
				float bh = 0.12 + 0.17 * h1(vec2(k, float(r) + 31.0));
				float fu = fract(u / 0.11) - 0.5 + 0.12 * (h1(vec2(k, float(r) + 41.0)) - 0.5);
				float y0 = sy + 0.03;
				float body = band(fu, -hw, hw, fw * 9.0) * band(q.y, y0, y0 + bh * 0.66, fw);
				float neck = band(fu, -hw * 0.32, hw * 0.32, fw * 9.0) * band(q.y, y0 + bh * 0.66, y0 + bh, fw);
				float bottle = max(body, neck) * band(bay, 0.12, 0.88, fw) * step(0.25, hb);
				vec3 glass[4] = vec3[4](vec3(0.55, 0.3, 0.08), vec3(0.12, 0.28, 0.12), vec3(0.62, 0.6, 0.52), vec3(0.32, 0.07, 0.05));
				col = mix(col, to_lin(glass[int(h1(vec2(k, float(r) + 53.0)) * 3.99)]), bottle);
				lamp += body * 0.035 * (1.0 - smoothstep(0.0, hw, abs(fu)));  // a faint back-lit core, not a lit tick
			}
			lamp += 1.0 - smoothstep(0.03, 0.07, length(vec2((bay - 0.5) * 1.6, q.y - 2.2) * vec2(1.0, 0.8)));  // sconce
			col *= 1.0 + 0.8 * (1.0 - smoothstep(0.0, 0.6, length(vec2((bay - 0.5) * 1.6, q.y - 2.2))));  // sconce pool
		} else {
			col = books(u, q.y, fw);
		}
	}
	// guests (cafe) / browsers (bookshop): dark figures standing or seated, cut out against the room
	for (int i = 0; i < 3; i++) {
		float fz = 1.3 + float(i) * 1.1;
		float tz = (-fz - p.z) / d.z;
		if (tz < t) {
			vec3 f = p + d * tz;
			float fx = sz.x * (0.22 + 0.29 * float(i)) + 0.25 * sin(float(i) * 3.7);
			float hgt = (kd == 0 && i != 1) ? 1.25 : 1.68;
			float body = band(f.x, fx - 0.2, fx + 0.2, fw) * band(f.y, 0.0, hgt - 0.24, fw);
			float head = 1.0 - smoothstep(0.1, 0.12, length(vec2(f.x - fx, f.y - hgt + 0.11)));
			float table = kd == 0 && i != 1 ? band(f.x, fx + 0.15, fx + 0.75, fw) * band(f.y, 0.7, 0.76, fw) : 0.0;
			float a = max(max(body, head), table);
			col = mix(col, to_lin(vec3(0.03, 0.025, 0.025)), a);
			if (a > 0.5) {
				lamp = 0.0;
			}
		}
	}
	// pendant lamps hanging in the room (both kinds): bright warm globes on a cord, the hot points of a lit shop
	for (int i = 0; i < 2; i++) {
		float pz = 0.9 + float(i) * 1.5;
		float tp = (-pz - p.z) / d.z;
		if (tp < t) {
			vec3 f = p + d * tp;
			vec2 c = vec2(sz.x * (0.3 + 0.4 * float(i)), sz.y - 0.35);
			float r = length(f.xy - c);
			float globe = 1.0 - smoothstep(0.09, 0.11 + fw, r);
			float cord = band(f.x, c.x - 0.008, c.x + 0.008, fw) * step(c.y, f.y);
			col = mix(col, to_lin(vec3(0.05, 0.04, 0.03)), cord);
			lamp = max(lamp, globe * 1.2);
			col *= 1.0 + 1.5 * (1.0 - smoothstep(0.1, 0.5, r));  // halo on what is behind it
		}
	}
	// light: brightest near the glass and under the lamps, falling off into the room
	float shade = mix(1.0, 0.45, dep);
	float e = mix(energy_day, energy_night, night);
	vec3 lit = col * light_col * shade + light_col * lamp * 3.0;
	ALBEDO = col * 0.08;
	EMISSION = lit * e;
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	// the glass: a fresnel sheen that picks up the street lights
	SPECULAR = 0.5 + 0.4 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
}
