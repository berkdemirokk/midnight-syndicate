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
uniform bool matte_end_walls = false; // opt in on shadowless daylight presets only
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
// 0: Istanbul rows (render, timber, round arches, shutters, cumba). 1: modern brick rows (City 01): the brick scan stays,
// flat window heads, no timber, no shutters, no bay windows.
uniform float wall_style : hint_range(0.0, 1.0) = 0.0;
// Curtain-wall towers (Maslak): the dark-to-mid panes of the picture become smooth glass that mirrors the sky.
uniform float glass_reflect : hint_range(0.0, 1.0) = 0.0;
uniform float wall_uv_m = 1.5;   // metres per wall texture repeat (the house mesh UV scale)
uniform float half_w = 2.7;      // half the house width: the side wall's distance to the street face is uv.x * wall_uv_m -/+ half_w
uniform float wall_top_m = 14.4; // eave height
uniform float storey_y0 = 3.17;  // top of the shop band
uniform float storey_h = 2.8;
uniform float lit_share : hint_range(0.0, 1.0) = 0.4;  // share of the windows with a light on after dark

// Illuminated shop signs (Storefront fascia, vertex alpha 0.8): the board is a row of sign_tex (UV2 = position on the board), lit as an emissive sign after dark.
uniform sampler2D sign_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sign_rows = 12.0;
uniform float sign_gain = 1.7;
// Street light on the lower storeys at night: the day picture lit warm from the shop windows and lamps, strongest at shop height, gone under the roof.
uniform vec3 street_wash : source_color = vec3(0.0);
uniform float wall_max = 99.0;  // brightest channel of a wall's albedo (PhotoFronts sets 0.5 at sunset)
uniform vec3 sun_to = vec3(0.0, 1.0, 0.0);  // toward the sun, world (PhotoFronts)
uniform float sun_wall_cut = 0.0;  // share of a wall's albedo a wall squarely facing the sun gives up (sunset only)
uniform float day_cool = 0.0;  // day: warm photo interiors (lit lobbies) read as daylit rooms, share 0..1 (Maslak)
uniform float wall_fill = 0.0;  // Day and sunset: sky and street bounce on the party walls; they face away from the low sun and read as black slabs
uniform float wash_fall_m = 9.0;
uniform float wash_floor = 0.03;  // share of the wash that reaches the eaves
// Finishing of the whole night light of the wall, set per track (BogazWaterfront._tune_fronts); the defaults change nothing.
// emit_warmth below 1 pulls the light's hue toward emit_white (linear, a warm white): the night pictures and the street wash
// are sodium orange. Signs keep their own colours.
uniform float emit_gain = 1.0;
uniform float emit_warmth : hint_range(0.0, 1.0) = 1.0;
uniform vec3 emit_white = vec3(1.0, 0.8, 0.58);
uniform float upper_wall_glow : hint_range(0.0, 1.0) = 0.4;  // night glow of the unlit upper wall, share of the photo's
// PBR set of a picture (build_facade_pbr.py, Ortakoy rows): R roughness, G window-opening mask (0.55 + 0.45 x the height
// in the opening), B baked shade under eaves, bays and window heads. The openings are drawn recess_m behind the wall: the
// glass shifts with the view and the far jamb and the head show as a shaded reveal, darker toward the glass (near rows
// only). A balcony parapet (vertex green 0) is the picture's own railing cut out by B (0 iron, 1 open): the wall behind
// shows 0.6 m back between the scrolls, and far off the card reads as the picture does. pbr 0 = no set: nothing here runs.
uniform sampler2D pbr_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float pbr : hint_range(0.0, 1.0) = 0.0;
uniform float recess_m = 0.14;
uniform float recess_end_m = 60.0;
// Lit rooms behind the PBR openings after dark: the view ray goes room_depth_m into the room and the opening mask says
// where it lands: back wall (lit from the ceiling lamp, darker furniture at its foot), ceiling (the lamp's hot spot halfway
// in), floor or a side wall (darker toward the back). Curtains hang at the sides of some windows. Near rows only.
uniform float room_end_m = 60.0;  // not past recess_end_m: the view ray is only set up that far
// Hanging blade signs (vertex alpha 0.9): a 4 x 4 grid of square boards, the cell is the sign row.
uniform sampler2D blade_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

varying vec3 m_pos;
varying flat float is_sign;
varying flat float is_blade;
varying flat float sign_row;
varying vec2 sign_uv;
varying vec3 m_nrm;
varying flat float row_id;
varying flat float house_id;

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

// One number per house (UV2.x, set by PhotoFronts per placed house) seeds every choice below, so no two neighbours repeat:
// the wall (brick, painted rend in an Istanbul palette, or timber boards), the window module (pitch, width, height, round
// arch or flat head), shutters, bay windows (cumba), balconies, how many rooms are lit and in which colour, the cornice and
// the ground floor (a lit shop with a fascia sign and awning, or a door and a roller shutter).
float hk(float id, float k) {
	return hash12(vec2(id * 91.7 + k * 13.1, k * 3.7 + 1.3));
}

vec3 render_palette(float t) {
	if (t < 0.2) return vec3(0.42, 0.27, 0.12);   // ochre
	if (t < 0.38) return vec3(0.40, 0.16, 0.09);  // terracotta
	if (t < 0.56) return vec3(0.55, 0.46, 0.32);  // cream
	if (t < 0.7) return vec3(0.23, 0.28, 0.24);   // sage
	if (t < 0.86) return vec3(0.19, 0.24, 0.31);  // blue grey
	return vec3(0.24, 0.07, 0.06);                // ox blood
}

vec3 wood_palette(float t) {
	if (t < 0.4) return vec3(0.2, 0.1, 0.05);     // yali ochre brown
	if (t < 0.7) return vec3(0.17, 0.045, 0.035); // deep red
	return vec3(0.1, 0.14, 0.15);                 // painted blue grey
}

vec3 sign_palette(float t) {
	if (t < 0.25) return vec3(0.55, 0.04, 0.03);
	if (t < 0.5) return vec3(0.03, 0.3, 0.1);
	if (t < 0.75) return vec3(0.03, 0.07, 0.34);
	return vec3(0.62, 0.42, 0.05);
}

// signed distance of a window opening: a flat head, or a round arch
float wsdf(vec2 p, vec2 c, float hw, float hh, float arch) {
	vec2 q = p - c;
	float dx = abs(q.x);
	float d_rect = max(dx - hw, abs(q.y) - hh);
	float cyc = hh - hw;
	float d_arch = q.y > cyc ? length(vec2(dx, q.y - cyc)) - hw : max(dx - hw, -q.y - hh);
	return mix(d_rect, d_arch, arch);
}

float cov(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

vec3 dress_wall(vec3 base, vec3 nl, vec3 mp, vec2 uv, float px, float hid, out vec3 emit, out float glass) {
	emit = vec3(0.0);
	glass = 0.0;
	bool side = abs(nl.x) > 0.7;
	float sgn = nl.x > 0.0 ? 1.0 : -1.0;
	float along = side ? uv.x * wall_uv_m - sgn * half_w : mp.x;
	float y = mp.y;
	float aa = max(px, 0.004);
	float fade = 1.0 - smoothstep(0.18, 0.5, px);

	// the house: wall material and the window module
	float sty = hk(hid, 1.0);
	bool timber = sty > 0.8;
	bool rend = sty > 0.42 && !timber;
	float pal_t = hk(hid, 2.0);
	vec3 pal = rend ? render_palette(pal_t) : wood_palette(pal_t);
	float pitch = 2.0 + 0.4 * floor(hk(hid, 3.0) * 4.0);
	float hw = 0.34 + 0.18 * hk(hid, 4.0);
	float hh = 0.6 + 0.2 * hk(hid, 5.0);
	float arch = step(0.55, hk(hid, 6.0));
	float shutters = step(0.4, hk(hid, 7.0));
	vec3 shut_col = hk(hid, 8.0) < 0.4 ? vec3(0.03, 0.06, 0.04) : (hk(hid, 8.0) < 0.75 ? vec3(0.06, 0.035, 0.02) : vec3(0.05, 0.07, 0.11));
	float cumba_h = step(0.45, hk(hid, 9.0));
	float lit_mul = mix(0.6, 2.1, hk(hid, 10.0));
	float shop_h = step(0.35, hk(hid, 11.0));
	vec3 sign_col = sign_palette(hk(hid, 12.0));
	float awning = step(0.6, hk(hid, 13.0));
	float room_cool = step(0.88, hk(hid, 14.0));
	if (wall_style > 0.5) {
		timber = false;
		rend = false;
		arch = 0.0;
		shutters = 0.0;
		cumba_h = 0.0;
		room_cool = step(0.7, hk(hid, 14.0));  // office and flat lighting: more cool rooms than in the old quarter
	}

	vec3 col0 = base;
	vec3 trim_col = base * vec3(1.9, 1.8, 1.6);
	float lum = clamp(dot(base, vec3(0.333)) * 3.0, 0.55, 1.4);
	if (rend) {
		col0 = pal * lum * (0.9 + 0.2 * vnoise(vec2(along, y) * 1.4 + hid * 30.0));
		trim_col = pal * 1.7 + 0.05;
	} else if (timber) {
		float bd = fract(along / 0.2);
		float line = smoothstep(0.0, 0.07, bd) * smoothstep(1.0, 0.93, bd);
		col0 = pal * (0.5 + 0.5 * line) * (0.8 + 0.4 * hash12(vec2(floor(along / 0.2), hid * 40.0))) * lum;
		trim_col = pal * 2.4 + 0.06;
	}
	float hv = fract(hid * 997.0);
	vec3 col = col0 * (0.95 + 0.25 * smoothstep(0.5, 1.6, night)) * (0.8 + 0.4 * fract(hv * 7.31));
	float drip = smoothstep(0.6, 0.92, vnoise(vec2(along * 2.7 + hv * 40.0, y * 0.25)));
	col *= 1.0 - 0.3 * drip * smoothstep(1.0, 6.0, y);
	col *= 0.82 + 0.36 * vnoise(vec2(along, y) / 2.3 + hv * 20.0);
	vec3 dressed = col;
	if (fade <= 0.001) {
		return col;  // under three pixels a window is gone anyway: skip the whole dressing
	}

	// storey string courses: a light band on each slab line, a shadow under it
	float sy = y - storey_y0;
	float fy = sy - floor(sy / storey_h) * storey_h;
	float k = floor(sy / storey_h);
	float to_slab = min(fy, storey_h - fy);
	if (sy > -0.2 && y < wall_top_m - 0.5) {
		dressed *= 1.0 + 0.32 * (1.0 - smoothstep(0.07, 0.07 + aa, to_slab));
		dressed *= 1.0 - 0.3 * smoothstep(storey_h - 0.36, storey_h - 0.08, fy) * (1.0 - smoothstep(storey_h - 0.08, storey_h, fy));
	}
	// cornice: a stone band with dentils under the eave, and the shadow it throws
	float ct = wall_top_m - y;
	if (ct > 0.0 && ct < 0.5) {
		float dent = ct > 0.2 && ct < 0.36 ? 0.55 + 0.45 * step(0.5, fract(along * 6.0)) : 1.0;
		dressed = mix(dressed, trim_col * 0.9 * dent, 0.9);
		dressed *= 1.0 + 0.35 * (1.0 - smoothstep(0.0, 0.05 + aa, abs(ct - 0.5)));
	}
	dressed *= 1.0 - 0.5 * smoothstep(wall_top_m - 1.3, wall_top_m - 0.5, y) * (1.0 - step(wall_top_m - 0.5, y));

	float cx = floor(along / pitch);
	float lx = along - (cx + 0.5) * pitch;
	float ch = hash12(vec2(cx + hid * 131.0, k * 3.0 + 5.0));
	float ch2 = hash12(vec2(ch * 91.7 + 3.1, cx + k * 7.0 + hid * 17.0));
	float ch3 = hash12(vec2(ch2 * 53.3 + 1.7, cx * 3.0 + k));
	if (sy >= 0.0 && y < wall_top_m - 0.5 && ch > 0.2) {
		vec2 p = vec2(lx, fy);
		float hh_k = k >= 3.0 ? hh * 0.86 : hh;  // the top floor sits lower under the eave
		vec2 wc = vec2(0.0, 0.69 + hh_k);
		bool shut = ch3 < 0.14;
		bool open_sh = !shut && shutters > 0.5 && ch3 < 0.5;
		float lit_p = clamp(lit_share * lit_mul * mix(0.4, 1.0, clamp((night - 0.3) / 0.7, 0.0, 1.0)), 0.0, 0.95);  // sunset: a few warm rooms, not every window on
		bool lit = !shut && ch2 < lit_p;
		bool cum = !shut && cumba_h > 0.5 && ch3 > 0.72 && ch3 < 0.84 && k >= 1.0;
		bool balc = !cum && ch3 > 0.9 && k >= 1.0;
		vec3 room_c = room_cool > 0.5 ? vec3(0.5, 0.7, 1.0) : mix(vec3(1.0, 0.5, 0.18), vec3(1.0, 0.78, 0.45), fract(ch2 * 11.3));
		vec3 w = dressed;
		if (cum) {
			// bay window (cumba): a timber box on corbels, three lit panes, side facets in shade, a small roof
			float bx = box(p, vec2(0.0, 1.35), vec2(1.0, 0.95), aa);
			float facet = abs(lx) > 0.6 ? 0.55 : 1.0;
			float boards = 0.65 + 0.35 * smoothstep(0.1, 0.4, abs(fract(along / 0.16) - 0.5) * 2.0);
			vec3 wood = (rend || timber ? pal * 0.9 : vec3(0.18, 0.1, 0.055)) * facet * boards * (1.0 + 0.4 * lum);
			float pane = box(p, vec2(0.0, 1.45), vec2(0.82, 0.64), aa);
			float mull = max(1.0 - smoothstep(0.014, 0.014 + aa, min(abs(lx - 0.27), abs(lx + 0.27))), 1.0 - smoothstep(0.014, 0.014 + aa, abs(fy - 1.62)));
			float pane_in = pane * (1.0 - mull);
			float shade_in = 1.0 - 0.4 * smoothstep(0.6, 0.0, abs(lx));
			w = mix(w, wood, bx);
			w = mix(w, lit ? vec3(0.03) : vec3(0.02, 0.026, 0.04), pane_in);
			w = mix(w, trim_col * 0.5, box(p, vec2(0.0, 0.42), vec2(0.95, 0.07), aa) * (1.0 - bx * 0.0));
			w = mix(w, trim_col, box(p, vec2(0.0, 2.34), vec2(1.06, 0.05), aa));
			float cor = box(vec2(abs(lx) - 0.7, fy), vec2(0.0, 0.22), vec2(0.08, 0.2), aa);
			w = mix(w, wood * 0.5, cor);
			w *= 1.0 - 0.35 * box(p, vec2(0.0, 0.15), vec2(1.0, 0.14), aa) * (1.0 - bx);
			emit = room_c * 0.62 * shade_in * (lit ? 1.0 : 0.0) * pane_in * fade * (0.65 + 0.7 * ch2);
			glass = pane_in * (lit ? 0.0 : 1.0);
			dressed = w;
		} else {
			float sur_d = wsdf(p, wc + vec2(0.0, 0.05), hw + 0.16, hh_k + 0.12, arch);
			float sur = cov(sur_d, aa);
			float hole_d = wsdf(p, wc, hw, hh_k, arch);
			float hole = cov(hole_d, aa);
			float inner = clamp((fy - (wc.y - hh_k)) / (2.0 * hh_k), 0.0, 1.0);
			w = mix(w, trim_col, sur * (timber ? 0.6 : 1.0));
			float sill = box(p, vec2(0.0, wc.y - hh_k - 0.09), vec2(hw + 0.24, 0.05), aa);
			w = mix(w, trim_col * 1.2, sill);
			w *= 1.0 - 0.45 * box(p, vec2(0.0, wc.y - hh_k - 0.25), vec2(hw + 0.16, 0.13), aa) * (1.0 - sill);
			vec3 pane = vec3(0.02, 0.026, 0.04) * (0.55 + 1.3 * ch3) * (ch2 > 0.86 ? 2.6 : 1.0);  // every pane its own darkness, a few with a pale blind
			float cur = 0.7 + 0.3 * smoothstep(0.2, 0.8, abs(fract(lx * 4.0 + ch * 6.0) - 0.5) * 2.0);
			vec3 room = room_c * 0.62 * (0.55 + 0.7 * (1.0 - inner)) * cur * (0.65 + 0.7 * ch2);
			float frame = max(1.0 - smoothstep(0.012, 0.012 + aa, abs(lx)), 1.0 - smoothstep(0.012, 0.012 + aa, abs(inner - 0.7) * 2.0 * hh_k));
			float edge = 1.0 - smoothstep(0.0, 0.05, -hole_d);
			float fr = max(frame, edge);
			vec3 fcol = base * vec3(1.5, 1.45, 1.35) + (rend ? pal * 0.4 : vec3(0.0));
			vec3 glass_col = lit ? vec3(0.02) : pane;
			vec3 pane_col = mix(glass_col, fcol, fr);
			if (shut) {
				float slat = 0.55 + 0.45 * smoothstep(0.3, 0.7, abs(fract(fy * 14.0) - 0.5) * 2.0);
				float gap = 1.0 - smoothstep(0.01, 0.01 + aa, abs(lx));
				pane_col = shut_col * 1.4 * slat * (1.0 - 0.7 * gap) * (1.0 + 0.5 * ch2);
			}
			w = mix(w, pane_col, hole);
			w *= 1.0 - hole * (0.55 * smoothstep(0.78, 1.0, inner) + 0.25 * (1.0 - smoothstep(0.0, 0.1, hw + lx)));
			if (open_sh) {
				// folded-back shutters either side of the opening: louvred timber in the house's colour
				vec2 sc = vec2(abs(lx) - (hw + 0.2), fy);
				float sh = box(sc, vec2(0.0, wc.y), vec2(0.15, hh_k), aa);
				float slat = 0.5 + 0.5 * smoothstep(0.3, 0.7, abs(fract(fy * 12.0) - 0.5) * 2.0);
				w = mix(w, shut_col * 1.6 * slat, sh * (1.0 - hole));
			}
			if (balc) {
				float bw = hw + 0.5;
				float slab = box(p, vec2(0.0, 0.55), vec2(bw, 0.075), aa);
				float bars = (1.0 - smoothstep(0.012, 0.012 + aa * 0.8, abs(fract(lx / 0.13 + 0.5) - 0.5) * 0.13));
				float rail = box(p, vec2(0.0, 1.08), vec2(bw - 0.02, 0.5), aa) * max(bars, 1.0 - smoothstep(0.015, 0.015 + aa, abs(fy - 1.56)));
				w = mix(w, base * 0.9, slab);
				w = mix(w, vec3(0.025, 0.027, 0.03), rail * 0.9);
				w *= 1.0 - 0.4 * box(p, vec2(0.0, 0.38), vec2(bw, 0.15), aa) * (1.0 - slab);
			}
			float lit_m = (lit ? 1.0 : 0.0) * hole * (1.0 - fr);
			glass = hole * (1.0 - fr) * (shut ? 0.0 : 1.0);
			dressed = w;
			emit = room * lit_m * fade + vec3(0.016, 0.024, 0.042) * hole * (1.0 - fr) * (lit ? 0.0 : 1.0) * (shut ? 0.0 : 1.0) * (0.4 + 0.6 * inner) * fade;
			// a little light spills on the wall around a lit room
			emit += (lit ? 1.0 : 0.0) * room_c * 0.1 * sur * (1.0 - hole) * fade;
		}
	}
	if (sy < 0.0) {
		// ground floor
		float spitch = pitch + 1.0;
		float scx = floor(along / spitch);
		float slx = along - (scx + 0.5) * spitch;
		float sc1 = hash12(vec2(scx + hid * 71.0, 9.0));
		float sc2 = hash12(vec2(sc1 * 77.7 + 1.1, scx + hid * 5.0));
		vec2 p = vec2(slx, y);
		vec3 w = dressed;
		w *= 0.75 + 0.25 * smoothstep(0.0, 0.7, y);  // damp plinth
		if (shop_h > 0.5 && along > 0.8) {
			float pil = 1.0 - smoothstep(0.0, aa + 0.01, spitch * 0.5 - 0.22 - abs(slx));  // stone pilaster between two shops
			w = mix(w, trim_col * 0.85, pil);
			float is_door = step(sc1, 0.28);
			float win = box(p, vec2(0.0, 1.55), vec2(spitch * 0.5 - 0.3, 0.85), aa) * (1.0 - is_door);
			float lit_s = step(sc2, 0.7);
			vec3 shopc = mix(vec3(1.0, 0.82, 0.55), vec3(0.8, 0.9, 1.0), step(0.85, fract(sc2 * 7.7)));
			float shelf = 0.65 + 0.35 * step(0.5, fract(y * 4.0 + sc1 * 3.0));
			float mullion = 1.0 - smoothstep(0.012, 0.012 + aa, abs(abs(slx) - (spitch * 0.5 - 0.3) * 0.5));
			vec3 glass_s = lit_s > 0.5 ? vec3(0.03) : vec3(0.02, 0.026, 0.04);
			w = mix(w, mix(glass_s, base * 0.5, mullion * 0.6), win);
			float door = box(p, vec2(0.0, 1.1), vec2(0.5, 1.1), aa) * is_door;
			w = mix(w, vec3(0.05, 0.03, 0.02) * (0.7 + 0.6 * sc2), door);
			float fascia = box(p, vec2(0.0, 2.78), vec2(spitch * 0.5 - 0.22, 0.26), aa);
			float text = box(p, vec2(0.0, 2.78), vec2(spitch * 0.5 - 0.5, 0.11), aa) * step(0.4, fract(slx * 5.0 + sc1 * 9.0));
			vec3 sgn_c = awning > 0.5 ? mix(vec3(0.5, 0.04, 0.03), vec3(0.5), step(0.5, fract(slx * 2.5))) : sign_col;
			w = mix(w, sgn_c * (awning > 0.5 ? 1.0 : 0.6), fascia);
			emit += mix(shopc, vec3(1.0, 0.62, 0.3), 0.75) * 0.17 * shelf * win * lit_s * fade;  // a lit shop window is amber lamplight; at 0.7 cream it read as a white roller shutter (Galata, 2026-12-15)
			emit += sgn_c * (awning > 0.5 ? 0.12 : 0.55) * fascia * fade + vec3(1.0, 0.95, 0.8) * 0.9 * text * (awning > 0.5 ? 0.0 : 1.0) * fade;
			emit += vec3(1.0, 0.8, 0.5) * 0.35 * door * (step(0.5, sc2)) * fade;
			glass = max(glass, win * (1.0 - lit_s) * 0.8);
		} else if (ch > 0.3) {
			float lx2 = lx;
			if (ch3 < 0.55) {
				// a timber door in a stone surround (a round arch in an arched house)
				float sur_d = wsdf(vec2(lx2, y), vec2(0.0, 1.15), 0.66, 1.15, arch);
				float door_d = wsdf(vec2(lx2, y), vec2(0.0, 1.0), 0.5, 1.0, arch);
				w = mix(w, trim_col * 0.75, cov(sur_d, aa));
				w = mix(w, vec3(0.045, 0.03, 0.022) * (0.7 + 0.6 * ch2), cov(door_d, aa));
			} else {
				float sur = box(vec2(lx2, y), vec2(0.0, 1.35), vec2(1.0, 0.85), aa);
				float rib = 0.6 + 0.4 * smoothstep(0.3, 0.7, abs(fract(y * 9.0) - 0.5) * 2.0);
				w = mix(w, vec3(0.1, 0.1, 0.105) * rib, sur);
			}
		}
		dressed = w;
	}
	return mix(col, dressed, fade);
}

const float WALL_RELIEF = 0.4;  // the brick scan's relief on side and back walls: 0.8 read as pitted, noisy plaster under the low sun (round 4, V4-CIT-04 / V4-CIT-05)

void vertex() {
	wall_height = VERTEX.y;
	m_pos = VERTEX;
	m_nrm = NORMAL;
	row_id = hash12(floor(MODEL_MATRIX[3].xz * 0.5));
	house_id = UV2.x;
	is_sign = (COLOR.a > 0.75 && COLOR.a < 0.95) ? 1.0 : 0.0;
	is_blade = (COLOR.a > 0.85 && COLOR.a < 0.95) ? 1.0 : 0.0;
	sign_row = floor(COLOR.r * 16.0 + 0.5);
	sign_uv = UV2;
}

void fragment() {
	float face = step(0.75, COLOR.a);
	float roof = step(0.25, COLOR.a) - face;
	float wall = 1.0 - step(0.25, COLOR.a);
	// recessed openings: where the view ray is recess_m behind the wall face, in UV (from screen derivatives, so it needs no tangent convention)
	vec2 uv_dx = dFdx(UV);
	vec2 uv_dy = dFdy(UV);
	vec3 p_dx = dFdx(VERTEX);
	vec3 p_dy = dFdy(VERTEX);
	vec3 pbr_s = texture(pbr_tex, UV).rgb;
	vec2 fuv = UV;
	float reveal = 0.0;
	float pbr_face = pbr * face * (1.0 - is_sign);
	bool rail = pbr_face > 0.5 && COLOR.g < 0.5;
	float rail_open = 0.0;
	vec2 uv_back = UV;
	vec2 uv_m = vec2(0.0);  // UV shift one metre behind the face along the view ray (set for railings and near openings)
	vec3 reveal_c = vec3(0.0);
	float near_k = 1.0 - smoothstep(recess_end_m * 0.6, recess_end_m, -VERTEX.z);
	bool bay_side = face > 0.5 && COLOR.g > 0.5 && COLOR.b < 0.5;  // Storefront.BAY_SIDE: a bay's side or cap strip of the picture, stretched over its depth
	if (rail || (pbr_face > 0.5 && pbr_s.g > 0.5 && near_k > 0.0 && !bay_side)) {
		vec3 gn = normalize(NORMAL);
		vec3 slide = gn - VIEW / max(dot(VIEW, gn), 0.45);
		vec3 cx = cross(p_dy, gn);
		float det = dot(p_dx, cx);
		uv_m = (dot(slide, cx) * uv_dx + dot(slide, cross(gn, p_dx)) * uv_dy) / (abs(det) > 1e-9 ? det : 1e-9);
		if (rail) {
			uv_back = UV + uv_m * 0.6;  // Storefront.BALCONY_OUT
			// the picture's own scrollwork (pack B: 0 iron, 1 open); mip-mapped it stays the share of open wall, so a far
			// railing reads as the picture's railing instead of a veil of sub-pixel bars
			rail_open = smoothstep(0.08, 0.92, pbr_s.b);
		} else {
			vec2 d = uv_m * recess_m * near_k;
			if (textureGrad(pbr_tex, UV + d, uv_dx, uv_dy).g > 0.5) {
				fuv = UV + d;
			} else {
				reveal = 1.0;
				// how deep the ray meets the jamb or the head (two steps of a bisection): lit at the wall face, dark at the glass
				float t = textureGrad(pbr_tex, UV + d * 0.5, uv_dx, uv_dy).g > 0.5 ? 0.75 : 0.25;
				t += textureGrad(pbr_tex, UV + d * t, uv_dx, uv_dy).g > 0.5 ? 0.125 : -0.125;
				float head = step(0.5, textureGrad(pbr_tex, vec2(UV.x + d.x, UV.y), uv_dx, uv_dy).g) * step(d.y, 0.0);  // left through the top: the head faces down, in shade
				reveal_c = textureLod(albedo_tex, UV + d * (t + 0.2), 3.0).rgb * mix(0.8, 0.36, t) * mix(1.0, 0.6, head);  // the casing's own paint
			}
		}
	}
	vec3 photo = textureGrad(albedo_tex, fuv, uv_dx, uv_dy).rgb;
	if (reveal > 0.5) {
		photo = reveal_c;
	}
	if (rail) {
		photo = mix(vec3(0.035, 0.037, 0.04), textureGrad(albedo_tex, uv_back, uv_dx, uv_dy).rgb * 0.75, rail_open);  // iron, or the wall behind in the balcony's shade
		fuv = uv_back;
	}
	photo *= mix(1.0, rail ? 1.0 : pbr_s.b, pbr_face);  // on a railing B is its cut-out, not shade
	// dark paint keeps some body under the street lamps (the green house went black after dark)
	photo *= 1.0 + pbr_face * min(night, 1.0) * 0.07 / (dot(photo, vec3(0.2126, 0.7152, 0.0722)) + 0.04);
	vec3 sign_c = vec3(0.0);
	if (is_sign > 0.5) {
		if (is_blade > 0.5) {
			sign_c = texture(blade_tex, (vec2(mod(sign_row, 4.0), floor(sign_row / 4.0)) + clamp(sign_uv, 0.02, 0.98)) / 4.0).rgb;
		} else {
			sign_c = texture(sign_tex, vec2(clamp(sign_uv.x, 0.003, 0.997), (sign_row + clamp(sign_uv.y, 0.012, 0.988)) / sign_rows)).rgb;
		}
		photo = sign_c;
	}
	vec3 house_tint = vec3(1.0);
	vec3 glow_tint = vec3(1.0);
	if (wall_fx > 0.5) {
		// each placed house gets its own paint tone and its own lit-window level and lamp colour (house_id is per placed house)
		house_tint = mix(vec3(1.0), mix(vec3(1.1, 1.0, 0.86), vec3(0.88, 0.97, 1.1), hk(house_id, 21.0)), 0.55) * (0.86 + 0.28 * hk(house_id, 22.0));
		glow_tint = vec3(1.0, mix(0.86, 1.06, hk(house_id, 23.0)), mix(0.7, 1.12, hk(house_id, 24.0))) * mix(mix(0.55, 0.9, pbr), 1.25, hk(house_id, 25.0));  // a PBR set has its own dark rooms
		photo *= mix(house_tint, vec3(1.0), is_sign);
	}
	if (day_cool > 0.0 && night < 0.05 && face > 0.5 && is_sign < 0.5) {
		// the day picture of a lit lobby is an amber night room under glass; by day the room is daylit: pull the amber to a neutral, lighter tone
		float pl = dot(photo, vec3(0.2126, 0.7152, 0.0722));
		float amber = smoothstep(0.2, 0.55, (photo.r - photo.b) / (pl + 0.06)) * smoothstep(0.02, 0.1, pl);
		photo = mix(photo, vec3(pl) * vec3(1.8, 1.8, 1.85), amber * day_cool);
	}
	vec3 plain = COLOR.rgb;
	NORMAL_MAP = textureGrad(normal_tex, fuv, uv_dx, uv_dy).rgb;
	NORMAL_MAP_DEPTH = relief * face * (1.0 - is_sign) * (1.0 - reveal) * (bay_side ? 0.0 : 1.0);
	// Fine masonry normals alias at oblique angles and in distant window rows.
	float day_face = pbr_face * (1.0 - step(0.05, night));
	float detail = near_k * smoothstep(0.08, 0.55, abs(dot(NORMAL, VIEW)));
	NORMAL_MAP_DEPTH *= mix(1.0, mix(0.28, 0.78, detail), day_face);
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
			NORMAL_MAP_DEPTH = WALL_RELIEF;
			vec3 nl = normalize(m_nrm);
			// not the eave fascia (the dark board, vertex green under 0.1): on a short house it took the top windows as lit strips
			if (wall_fx > 0.5 && COLOR.g > 0.1 && (abs(nl.x) > 0.7 || nl.z > 0.7)) {
				float px = length(fwidth(vec2(UV.x * wall_uv_m, m_pos.y)));
				plain = dress_wall(plain, nl, m_pos, UV, px, house_id, wall_emit, wall_glass);
				NORMAL_MAP_DEPTH = WALL_RELIEF * (1.0 - wall_glass);  // glass is smooth: the brick relief made it glitter with probe stars
			}
		}
	}
	if (face < 0.5 && roof < 0.5) {
		// sunset: the sun (energy 3.2) on a pale wall that faces it clipped far gables to blank white (Ortakoy, 2026-12-15 review);
		// plaster stays a tone (wall_max), and a wall squarely facing the sun gives up sun_wall_cut of its albedo
		plain *= min(1.0, wall_max / max(max(plain.r, max(plain.g, plain.b)), 1e-3));
		plain *= 1.0 - sun_wall_cut * max(dot(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), sun_to), 0.0);
	}
	ALBEDO = (face * photo + (1.0 - face) * plain) * tint;
	// dark glass and shop windows catch the sky at grazing angles; the lum band is linear, about sRGB 0.12 to 0.25
	float lum = dot(photo, vec3(0.2126, 0.7152, 0.0722));
	float glass = face * (1.0 - smoothstep(0.012, 0.05, lum)) * clamp(1.0 - night * 0.5, 0.0, 1.0);
	ROUGHNESS = mix(mix(mix(0.85, 0.3, glass), pbr_s.r, pbr_face), 0.26, wall_glass);
	SPECULAR = mix(mix(0.2, 0.5, glass), 0.6, wall_glass);
	if (matte_end_walls && wall > 0.5) {
		SPECULAR = 0.0;
	}
	if (glass_reflect > 0.0) {
		float cw = glass_reflect * face * (1.0 - is_sign) * (1.0 - smoothstep(0.06, 0.2, lum)) * (1.0 - clamp(night, 0.0, 1.0));  // night: the lit rooms show, not the sky (r6 Low: a grey slab)
		// curtain wall only above the podium (the shop floor glass mirrored as warped chrome, city_quality r3), and flat:
		// the photo relief bent the sky into crumpled metal
		cw *= smoothstep(7.0, 10.0, m_pos.y);
		NORMAL_MAP_DEPTH *= 1.0 - cw;
		ALBEDO *= 1.0 - 0.45 * cw;  // the reflection, not the printed pane, carries the glass
		ROUGHNESS = mix(ROUGHNESS, 0.06, cw);
		SPECULAR = mix(SPECULAR, 1.0, cw);
	}
	// the glow only on the street face (roofs never glow); plain walls get a faint warm lift after dark, or the steps between rows read as black holes
	vec3 glow = is_sign > 0.5 ? sign_c * sign_gain : textureGrad(night_tex, fuv, uv_dx, uv_dy).rgb * (1.0 - 0.7 * reveal) * (rail ? rail_open : 1.0);  // a lit room spills a little light on its reveal
	if (night > 0.0 && face > 0.5 && uv_per_m.x > 0.0 && is_sign < 0.5 && pbr < 0.5) {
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
	if (night > 0.0 && pbr_face > 0.5 && !rail && reveal < 0.5 && pbr_s.g > 0.5 && dot(uv_m, uv_m) > 0.0) {
		float room_k = 1.0 - smoothstep(room_end_m * 0.6, room_end_m, -VERTEX.z);
		vec3 lamp = textureLod(night_tex, fuv, 3.0).rgb;  // the room's own light, curtain folds averaged out
		if (room_k > 0.0 && dot(lamp, vec3(0.333)) > 0.012) {  // a dark room stays dark
			float flat_id = house_id + floor(m_pos.y / 3.0) * 0.37;  // one flat: a house and a storey
			vec2 dr = uv_m * room_depth_m;
			float gb = textureGrad(pbr_tex, fuv + dr, uv_dx, uv_dy).g;
			float shade;
			if (gb > 0.5) {
				float vb = clamp((gb - 0.55) / 0.45, 0.0, 1.0);  // height on the back wall within the opening
				// the back wall: lit from the ceiling lamp, a dark band of furniture at its foot (strong, so it reads at 40 m)
				shade = (0.45 + 1.4 * vb * vb) * mix(0.15, 1.0, smoothstep(0.24, 0.32, vb + 0.1 * hk(flat_id, 41.0)));
			} else {
				// how deep the ray leaves the opening (two bisection steps) and through which edge
				float t = textureGrad(pbr_tex, fuv + dr * 0.5, uv_dx, uv_dy).g > 0.5 ? 0.75 : 0.25;
				t += textureGrad(pbr_tex, fuv + dr * t, uv_dx, uv_dy).g > 0.5 ? 0.125 : -0.125;
				bool level = textureGrad(pbr_tex, fuv + vec2(dr.x, 0.0) * t, uv_dx, uv_dy).g > 0.5;  // still inside sideways: it left through the head or the sill
				if (level && dr.y < 0.0) {
					shade = 0.4 + 2.8 * exp(-pow((t - 0.5) * 3.6, 2.0));  // ceiling, the lamp's hot spot halfway in
				} else if (level) {
					shade = 0.32;  // floor
				} else {
					shade = mix(1.05, 0.3, t);  // side wall, darker toward the back
				}
			}
			// the lamp hangs high: the top of the pane is brighter than its foot, seen from any angle (this gradient is
			// what still reads past 30 m, where the parallax is under a pixel)
			shade *= mix(0.6, 1.4, clamp((pbr_s.g - 0.55) / 0.45, 0.0, 1.0));
			vec3 inner = lamp * shade * (hk(flat_id, 45.0) < 0.08 ? 0.12 : 1.0);  // now and then a whole flat is out for the evening
			// tied-back curtains on three windows in four: a wide, deep panel at each side (0.2 to 0.36 m: two pixels
			// at 40 m), dark red, ochre or plum fabric with folds, lit only at its edge by the room
			float cw = (0.22 + 0.14 * hk(flat_id, 43.0)) * uv_per_m.x * step(0.25, hk(flat_id, 44.0));
			if (cw > 0.0) {
				// a fixed, sharp mip for the edge test: the view-filtered mask is smeared at a grazing angle and lost the panels
				float side = step(textureLod(pbr_tex, fuv - vec2(cw, 0.0), 1.0).g, 0.5) + step(textureLod(pbr_tex, fuv + vec2(cw, 0.0), 1.0).g, 0.5);
				float folds = 0.65 + 0.35 * sin(fuv.x / max(uv_per_m.x, 1e-6) * 42.0);
				float fab = hk(flat_id, 46.0);
				vec3 cloth = fab < 0.45 ? vec3(0.9, 0.32, 0.2) : (fab < 0.8 ? vec3(1.0, 0.7, 0.35) : vec3(0.7, 0.32, 0.45));
				inner = mix(inner, lamp * 0.16 * folds * cloth, min(side, 1.0));
			}
			glow = mix(glow, mix(inner, glow, 0.08), room_k);  // a net curtain keeps a trace of the picture's own folds
		}
	}
	glow *= mix(glow_tint, vec3(1.0), is_sign);
	// Above the shop band only the lit windows keep their glow: the night photos light the whole wall amber to the eaves
	// (Galata, lead review 2026-12-07). Dim pixels (wall, frames) drop to upper_wall_glow, bright ones (windows) stay.
	float glow_l = dot(glow, vec3(0.2126, 0.7152, 0.0722));
	float upper = smoothstep(storey_y0 + 0.5, storey_y0 + 3.0, m_pos.y) * (1.0 - is_sign);
	// a PBR set says where its windows are (G, mip-mapped: the window share of the texel): a far window blended with its
	// wall in the mips fell under the brightness test and the street 40 to 70 m ahead went dark (round 2 review)
	float win_k = mix(smoothstep(0.18, 0.45, glow_l), smoothstep(0.02, 0.15, pbr_s.g), pbr_face * (rail ? 0.0 : 1.0));
	glow *= mix(1.0, mix(upper_wall_glow, 1.0, win_k), upper);
	float wash_k = 1.0 - smoothstep(2.0, wash_fall_m, m_pos.y);
	// upper storeys keep only a trace of the street wash: at 0.18 whole facades glowed amber to the eaves at night (lead review 2026-12-07)
	vec3 wash = photo * street_wash * mix(wash_floor, 1.0, wash_k) * (1.0 - is_sign);
	// the lamps and shop windows light the wall from below: undersides of sills, bays and mouldings catch it, tops lose it
	wash *= mix(1.0, clamp(1.0 + 3.0 * (0.5 - NORMAL_MAP.g), 0.35, 1.9), pbr_face);
	EMISSION = (glow + wash) * night * face + plain * (vec3(1.0, 0.8, 0.6) * night * 0.08 + vec3(0.9, 0.95, 1.0) * wall_fill) * wall + wall_emit * night * (night < 1.0 ? 0.35 : 0.8);  // end-wall windows dimmed, most at sunset (2026-12-14: blank white stickers); plain keeps the brick and concrete grain after dark
	if (emit_warmth < 1.0) {
		vec3 lw = vec3(0.2126, 0.7152, 0.0722);
		EMISSION = mix(emit_white * (dot(EMISSION, lw) / dot(emit_white, lw)), EMISSION, mix(emit_warmth, 1.0, is_sign));
	}
	EMISSION *= emit_gain;
	// Cool skylight on shaded stone. Retain the atlas occlusion and avoid lifting glass and signs.
	EMISSION += vec3(0.16, 0.20, 0.26) * photo * day_face * (1.0 - glass);
}
