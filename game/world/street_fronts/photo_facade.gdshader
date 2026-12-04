shader_type spatial;
render_mode cull_disabled;
// Photo-textured row-house front: the albedo is a straight-on facade picture, the night picture of the same facade is
// its glow map (lit windows and shop fronts), scaled by `night`. Vertex alpha 1 = textured street face, 0.5 = roof,
// 0 = plain side wall, back wall, gable or eave in the vertex colour (same surface, one draw call a row). With
// textured_walls (Istanbul rows) walls and roofs take plaster and tile from their metre UVs, walls darker at the foot.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D night_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wall_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool textured_walls = false;
uniform float relief = 0.0;  // 0 when no relief map is set
uniform float night = 0.0;
uniform vec3 tint = vec3(1.0);
uniform float wall_saturation = 0.3;  // the CC0 clay plaster is ochre: most of its hue goes; brick keeps its own
uniform float wall_gain = 2.6;
// Lit windows at night show a room behind the glass (interior mapping, cheap form): the night picture is sampled again
// one room depth behind the facade along the view ray, inside the lit-window mask, so lamps and walls inside shift with
// the view instead of glowing as a flat poster. Near rows only (fades out by interior_end_m). uv_per_m is set per picture.
uniform vec2 uv_per_m = vec2(0.0);
uniform float room_depth_m = 2.6;
uniform float interior_end_m = 45.0;

// Dressed side and back walls (wall_fx, Bogaz rows): the blank party walls of a row get a repeat-free brick (a second read
// of the scan at another scale, blended in patches), a tone per house, rain drips, storey string courses with a shadow under
// each, an eave shadow, and a window grid computed in metres: stone surrounds and sills, reveal shadow, lit rooms with
// curtains and a mullion cross, dark glass that catches the street lamps, closed timber shutters, a few balconies, doors and
// roller shutters on the ground floor. Pure arithmetic: no extra texture, no geometry, no light. Features fade out into the
// wall tone once a window is under about three pixels, so nothing crawls at distance.
uniform float wall_fx : hint_range(0.0, 1.0) = 0.0;
uniform float wall_uv_m = 1.5;   // metres per wall texture repeat (the house mesh UV scale)
uniform float half_w = 2.7;      // half the house width: the side wall's distance to the street face is uv.x * wall_uv_m -/+ half_w
uniform float wall_top_m = 14.4; // eave height
uniform float storey_y0 = 3.17;  // top of the shop band
uniform float storey_h = 2.8;
uniform float lit_share : hint_range(0.0, 1.0) = 0.4;  // share of the windows with a light on after dark

varying vec3 m_pos;
varying vec3 m_nrm;
varying flat float row_id;

varying float wall_height;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 1 inside the box (centre c, half size hs), one pixel of smooth edge.
float box(vec2 p, vec2 c, vec2 hs, float aa) {
	vec2 d = abs(p - c) - hs;
	return 1.0 - smoothstep(-aa, aa, max(d.x, d.y));
}

vec3 dress_wall(vec3 base, vec3 nl, vec3 mp, vec2 uv, float px, out vec3 emit, out float glass) {
	emit = vec3(0.0);
	glass = 0.0;
	bool side = abs(nl.x) > 0.7;
	float sgn = nl.x > 0.0 ? 1.0 : -1.0;
	float along = side ? uv.x * wall_uv_m - sgn * half_w : mp.x;
	float y = mp.y;
	float hid = side ? hash12(vec2(floor(mp.x * 4.0 + 0.5), sgn)) : hash12(vec2(floor(mp.x / (2.0 * half_w) + 0.5), 7.0));
	hid = fract(hid + row_id);
	vec3 col = base * (0.95 + 0.25 * smoothstep(0.5, 1.6, night)) * (0.8 + 0.4 * fract(hid * 7.31)) * mix(vec3(1.0), vec3(1.1, 1.0, 0.86), fract(hid * 3.17));
	float drip = smoothstep(0.6, 0.92, vnoise(vec2(along * 2.7 + hid * 40.0, y * 0.25)));
	col *= 1.0 - 0.3 * drip * smoothstep(1.0, 6.0, y);
	col *= 0.82 + 0.36 * vnoise(vec2(along, y) / 2.3 + hid * 20.0);
	float aa = max(px, 0.004);
	float fade = 1.0 - smoothstep(0.18, 0.5, px);
	vec3 dressed = col;
	// storey string courses: a light band on each slab line, a shadow under it
	float sy = y - storey_y0;
	float fy = sy - floor(sy / storey_h) * storey_h;
	float k = floor(sy / storey_h);
	float to_slab = min(fy, storey_h - fy);
	if (sy > -0.2 && y < wall_top_m - 0.2) {
		dressed *= 1.0 + 0.32 * (1.0 - smoothstep(0.07, 0.07 + aa, to_slab));
		dressed *= 1.0 - 0.3 * smoothstep(storey_h - 0.36, storey_h - 0.08, fy) * (1.0 - smoothstep(storey_h - 0.08, storey_h, fy));
	}
	// shadow under the eave
	dressed *= 1.0 - 0.5 * smoothstep(wall_top_m - 1.1, wall_top_m, y) * (1.0 - step(wall_top_m, y));
	float pitch = 2.4;
	float cx = floor(along / pitch);
	float lx = along - (cx + 0.5) * pitch;
	float ch = hash12(vec2(cx + hid * 131.0, k * 3.0 + 5.0));
	float ch2 = hash12(vec2(ch * 91.7 + 3.1, cx + k * 7.0 + hid * 17.0));
	float ch3 = hash12(vec2(ch2 * 53.3 + 1.7, cx * 3.0 + k));
	if (sy >= 0.0 && y < wall_top_m - 0.3 && ch > 0.26) {
		vec2 p = vec2(lx, fy);
		vec2 wc = vec2(0.0, 1.45);
		bool shut = ch3 < 0.2;
		bool lit = !shut && ch2 < lit_share;
		bool balc = ch3 > 0.88 && k >= 1.0;
		float sur = box(p, vec2(0.0, 1.5), vec2(0.62, 0.88), aa);   // stone surround and hood
		float hole = box(p, wc, vec2(0.46, 0.76), aa);
		float inner = clamp((fy - 0.69) / 1.52, 0.0, 1.0);          // 0 sill .. 1 lintel
		vec3 stone = base * vec3(1.9, 1.8, 1.6);
		vec3 w = dressed;
		w = mix(w, stone, sur);
		float sill = box(p, vec2(0.0, 0.6), vec2(0.7, 0.05), aa);
		w = mix(w, stone * 1.2, sill);
		w *= 1.0 - 0.45 * box(p, vec2(0.0, 0.42), vec2(0.62, 0.13), aa) * (1.0 - sill);   // shadow under the sill
		// the pane: dark glass, or a lit room behind it
		vec3 pane = vec3(0.02, 0.026, 0.04);
		float cur = 0.7 + 0.3 * smoothstep(0.2, 0.8, abs(fract(lx * 4.0 + ch * 6.0) - 0.5) * 2.0);
		vec3 room = vec3(1.0, 0.5, 0.18) * 0.62 * (0.55 + 0.7 * (1.0 - inner)) * cur * (0.65 + 0.7 * ch2);
		float frame = max(1.0 - smoothstep(0.012, 0.012 + aa, abs(lx)), 1.0 - smoothstep(0.012, 0.012 + aa, abs(inner - 0.7) * 1.52));
		float edge = max(1.0 - smoothstep(0.0, 0.05, 0.46 - abs(lx)), 1.0 - smoothstep(0.0, 0.05, 0.76 - abs(fy - 1.45)));  // frame ring
		float fr = max(frame, edge);
		vec3 fcol = base * vec3(1.5, 1.45, 1.35);
		vec3 glass_col = lit ? vec3(0.02) : pane;
		vec3 pane_col = mix(glass_col, fcol, fr);
		if (shut) {
			float slat = 0.55 + 0.45 * smoothstep(0.3, 0.7, abs(fract(fy * 14.0) - 0.5) * 2.0);
			float gap = 1.0 - smoothstep(0.01, 0.01 + aa, abs(lx));
			pane_col = vec3(0.07, 0.085, 0.06) * slat * (1.0 - 0.7 * gap) * (1.0 + 0.5 * ch2);
		}
		w = mix(w, pane_col, hole);
		// reveal: the lintel shades the top of the opening, the jamb its side
		w *= 1.0 - hole * (0.55 * smoothstep(0.78, 1.0, inner) + 0.25 * (1.0 - smoothstep(0.0, 0.1, 0.46 + lx)));
		if (balc) {
			float slab = box(p, vec2(0.0, 0.55), vec2(0.95, 0.075), aa);
			float bars = (1.0 - smoothstep(0.012, 0.012 + aa * 0.8, abs(fract(lx / 0.13 + 0.5) - 0.5) * 0.13));
			float rail = box(p, vec2(0.0, 1.08), vec2(0.93, 0.5), aa) * max(bars, 1.0 - smoothstep(0.015, 0.015 + aa, abs(fy - 1.56)));
			w = mix(w, base * 0.9, slab);
			w = mix(w, vec3(0.025, 0.027, 0.03), rail * 0.9);
			w *= 1.0 - 0.4 * box(p, vec2(0.0, 0.38), vec2(0.95, 0.15), aa) * (1.0 - slab);
		}
		float lit_m = (lit ? 1.0 : 0.0) * hole * (1.0 - fr);
		glass = hole * (1.0 - fr) * (shut ? 0.0 : 1.0);
		dressed = w;
		emit = room * lit_m * fade + vec3(0.016, 0.024, 0.042) * hole * (1.0 - fr) * (lit ? 0.0 : 1.0) * (shut ? 0.0 : 1.0) * (0.4 + 0.6 * inner) * fade;
		// a little warm light spills on the wall around a lit room
		emit += (lit ? 1.0 : 0.0) * vec3(1.0, 0.55, 0.25) * 0.06 * sur * (1.0 - hole) * fade;
	}
	if (sy < 0.0 && ch > 0.3) {
		// ground floor: a timber door in a stone surround, or a roller shutter
		vec2 p = vec2(lx, y);
		if (ch3 < 0.55) {
			float sur = box(p, vec2(0.0, 1.15), vec2(0.66, 1.15), aa);
			float door = box(p, vec2(0.0, 1.0), vec2(0.5, 1.0), aa);
			vec3 w = mix(dressed, base * vec3(1.35, 1.3, 1.2), sur);
			w = mix(w, vec3(0.045, 0.03, 0.022) * (0.7 + 0.6 * ch2), door);
			dressed = w;
		} else {
			float sur = box(p, vec2(0.0, 1.35), vec2(1.0, 0.85), aa);
			float rib = 0.6 + 0.4 * smoothstep(0.3, 0.7, abs(fract(y * 9.0) - 0.5) * 2.0);
			dressed = mix(dressed, vec3(0.1, 0.1, 0.105) * rib, sur);
		}
	}
	return mix(col, dressed, fade);
}
void vertex() {
	wall_height = VERTEX.y;
	m_pos = VERTEX;
	m_nrm = NORMAL;
	row_id = hash12(floor(MODEL_MATRIX[3].xz * 0.5));
}

void fragment() {
	float face = step(0.75, COLOR.a);
	float roof = step(0.25, COLOR.a) - face;
	float wall = 1.0 - step(0.25, COLOR.a);
	vec3 photo = texture(albedo_tex, UV).rgb;
	vec3 plain = COLOR.rgb;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = relief * face;
	vec3 wall_emit = vec3(0.0);
	float wall_glass = 0.0;
	if (textured_walls && face < 0.5) {
		if (roof > 0.5) {
			plain = COLOR.rgb * texture(roof_tex, UV).rgb * 2.2;
			NORMAL_MAP = vec3(0.5, 0.5, 1.0);
		} else {
			float grime = mix(0.6, 1.0, smoothstep(0.0, 2.5, wall_height));  // grime and shade at the foot of a wall
			// the CC0 clay plaster is ochre: keep its grain, take most of its hue out so the vertex colour sets the paint
			vec3 wt = texture(wall_tex, UV).rgb;
			vec3 wnm = texture(wall_nrm, UV).rgb;
			if (wall_fx > 0.5) {
				// repeat-free brick: a second read at another scale where a slow noise says so (narrow blend, no ghosting)
				float kb = smoothstep(0.46, 0.54, vnoise(UV * wall_uv_m / 3.7 + 11.0));
				vec2 uvb = UV * 0.618 + vec2(0.37, 0.21);
				wt = mix(wt, texture(wall_tex, uvb).rgb, kb);
				wnm = mix(wnm, texture(wall_nrm, uvb).rgb, kb);
			}
			wt = mix(vec3(dot(wt, vec3(0.2126, 0.7152, 0.0722))), wt, wall_saturation);
			plain = COLOR.rgb * wt * wall_gain * grime;
			NORMAL_MAP = wnm;
			NORMAL_MAP_DEPTH = 0.8;
			vec3 nl = normalize(m_nrm);
			if (wall_fx > 0.5 && (abs(nl.x) > 0.7 || nl.z > 0.7)) {
				float px = length(fwidth(vec2(UV.x * wall_uv_m, m_pos.y)));
				plain = dress_wall(plain, nl, m_pos, UV, px, wall_emit, wall_glass);
			}
		}
	}
	ALBEDO = (face * photo + (1.0 - face) * plain) * tint;
	// dark glass and shop windows catch the sky at grazing angles; the lum band is linear, about sRGB 0.12 to 0.25
	float lum = dot(photo, vec3(0.2126, 0.7152, 0.0722));
	float glass = face * (1.0 - smoothstep(0.012, 0.05, lum)) * clamp(1.0 - night * 0.5, 0.0, 1.0);
	ROUGHNESS = mix(mix(0.85, 0.3, glass), 0.12, wall_glass);
	SPECULAR = mix(mix(0.2, 0.5, glass), 0.8, wall_glass);
	// the glow only on the street face (roofs never glow); plain walls get a faint warm lift after dark, or the steps between rows read as black holes
	vec3 glow = texture(night_tex, UV).rgb;
	if (night > 0.0 && face > 0.5 && uv_per_m.x > 0.0) {
		float near = 1.0 - smoothstep(interior_end_m * 0.6, interior_end_m, -VERTEX.z);
		if (near > 0.0) {
			vec3 vts = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), dot(VIEW, NORMAL));  // toward the camera, tangent space
			vec2 offset = -vts.xy / max(vts.z, 0.2) * room_depth_m * uv_per_m;
			float window = smoothstep(0.06, 0.22, dot(glow, vec3(0.2126, 0.7152, 0.0722)));
			vec3 back = texture(night_tex, UV + offset).rgb;
			float back_lit = smoothstep(0.06, 0.22, dot(back, vec3(0.2126, 0.7152, 0.0722)));
			vec3 room = mix(glow * 0.3, back * 1.15, back_lit);  // the far wall where the ray lands in a lit room, dim side wall elsewhere
			glow = mix(glow, room, window * near);
		}
	}
	EMISSION = glow * night * face + plain * vec3(1.0, 0.8, 0.6) * wall * night * 0.08 + wall_emit * night;  // plain keeps the brick and concrete grain after dark
}
