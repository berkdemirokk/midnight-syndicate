shader_type spatial;
// Maslak far glass towers (maslak_dress.gd puts it on every LOD2 impostor of the track and on the skyline towers behind
// them). The kit impostor atlas is a grey box with punched windows; a business district skyline is curtain wall: dark
// tinted glass in a mullion grid, a spandrel band at every slab, the sky and the other towers mirrored in the panes by
// day, whole office floors lit or dark at night and a red or white LED line on the roof edge of some towers.
// In the model's own metres, with the generated curtain-wall tile (build_maslak_rows.py); one draw per batch as before.
// fog_disabled: the scene fog washed the far glass to flat pale grey by day; the shader adds its own bluer aerial depth (aer).
render_mode specular_schlick_ggx, cull_back, fog_disabled;

uniform vec3 box_min = vec3(-0.5);  // model-space bounds of the mesh: roof line and corners
uniform vec3 box_max = vec3(0.5);
uniform float night : hint_range(0.0, 1.0) = 1.0;  // 0 day, about 0.5 sunset, 1 night
uniform vec3 sky_zenith : source_color = vec3(0.02, 0.035, 0.085);
uniform vec3 sky_horizon : source_color = vec3(0.10, 0.08, 0.20);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_colour : source_color = vec3(0.0);
uniform float reflect_gain : hint_range(0.0, 2.0) = 1.0;
uniform float window_energy : hint_range(0.0, 8.0) = 0.3;  // far floors must stay below the near towers' amber windows
uniform float led_energy : hint_range(0.0, 8.0) = 2.2;
uniform float crown_energy : hint_range(0.0, 8.0) = 0.3;  // lit crown windows at night (concept: lit tower tops); 0.55 read as a white band
uniform float beacon_energy : hint_range(0.0, 16.0) = 7.0;  // red aviation lights on the roof corners
uniform float floor_h_m = 3.9;
uniform float bay_w_m = 1.35;
// Generated curtain-wall elevation (build_maslak_rows.py): day albedo and the night room picture (frames black), one tile
// of tile_m metres repeating over the face, u = 0 on a mullion, v = 0 on a floor line. 0 = the procedural grid only.
uniform float tex_mix : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D facade_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D facade_night : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tile_m = vec2(25.6, 19.5);

varying vec3 mpos;
varying vec3 mnrm;
varying vec3 scl;
varying vec3 world_pos;
varying float tower_id;

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

// 1 on a line of width w (m) every period p (m); fades to its mean coverage once a pixel spans the period (no moire)
float grid_line(float x, float p, float w) {
	float fw = max(fwidth(x), 1e-4);
	float d = abs(fract(x / p + 0.5) - 0.5) * p;
	float l = 1.0 - smoothstep(w * 0.5 - fw * 0.5, w * 0.5 + fw * 0.5, d);
	return mix(l, w / p, smoothstep(p * 0.3, p * 0.8, fw));
}

void vertex() {
	mpos = VERTEX;
	mnrm = NORMAL;
	scl = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tower_id = hash13(floor(MODEL_MATRIX[3].xyz * 0.5 + 0.5) * 0.173 + 3.7);
}

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
	float dist = length(world_pos - CAMERA_POSITION_WORLD);
	// each tower its own glass: teal, steel blue, smoky grey, blue-green
	float tq = tower_id * 3.999;
	vec3 tint = tq < 1.0 ? vec3(0.55, 0.9, 1.0) : (tq < 2.0 ? vec3(0.55, 0.68, 1.0) : (tq < 3.0 ? vec3(0.85, 0.88, 0.92) : vec3(0.6, 0.85, 0.8)));
	tint = mix(vec3(dot(tint, vec3(0.333))), tint, 0.5);  // full tint read as cobalt paint against a grey-blue sky
	float h_up = (mpos.y - box_min.y) * scl.y;  // metres above the foot of the tower
	float to_roof = (box_max.y - mpos.y) * scl.y;
	if (abs(mnrm.y) > 0.7) {
		// roof: dark membrane with plant boxes, a faint aircraft light at night
		ALBEDO = vec3(0.07, 0.075, 0.08);
		ROUGHNESS = 0.9;
		EMISSION = vec3(0.0);
	} else {
		bool side_x = abs(mnrm.x) > abs(mnrm.z);
		float hz = side_x ? mpos.z * scl.z : mpos.x * scl.x;  // metres along this face
		float lo = side_x ? box_min.z * scl.z : box_min.x * scl.x;
		float hi = side_x ? box_max.z * scl.z : box_max.x * scl.x;
		float y = world_pos.y;
		float fy = fract(y / floor_h_m);
		vec2 cell = vec2(floor(hz / bay_w_m), floor(y / floor_h_m));
		float face = side_x ? sign(mnrm.x) : 2.0 + sign(mnrm.z);
		// spandrel: the opaque band over each slab (lower 22 % of a floor), mullions every bay, a slim transom at the slab
		float spandrel = grid_line(y + floor_h_m * 0.39, floor_h_m, floor_h_m * 0.22);
		float mullion = grid_line(hz, bay_w_m, 0.14);
		float frame = max(mullion, grid_line(y, floor_h_m, 0.12));
		float pane = (1.0 - spandrel) * (1.0 - frame);
		vec2 tuv = vec2(hz / tile_m.x, -y / tile_m.y);
		vec3 dt = texture(facade_tex, tuv).rgb;
		dt = mix(vec3(dot(dt, vec3(0.333))), dt, 0.6);  // the picture's own blue on top of the tint was too saturated
		vec3 nt = texture(facade_night, tuv).rgb;
		pane = mix(pane, smoothstep(0.03, 0.12, nt.r), tex_mix);  // mip-averaged frame mask: no shimmer far away
		// glass mirror: the sky and a broken skyline of other towers; every pane a little out of true
		vec3 pc = floor(vec3(hz / bay_w_m, y / floor_h_m, face));
		vec3 tilt = (vec3(hash13(pc), hash13(pc + 3.1), hash13(pc + 7.7)) - 0.5) * 0.035;
		vec3 r = reflect(view, normalize(nw + tilt));
		vec3 sky = mix(sky_horizon, sky_zenith, smoothstep(-0.05, 0.35, r.y));
		float ang = atan(r.z, r.x);
		float col = floor(ang * 9.0);
		float top_y = 0.06 + 0.32 * hash13(vec3(col, 21.0, 3.0));
		float in_tower = step(r.y, top_y);
		vec2 wc = vec2(floor(ang * 80.0), floor(r.y * 50.0));
		float lit_r = step(0.88, hash13(vec3(wc, col))) * night;  // 0.7 / 0.6 scattered bright pane specks over the lower floors
		vec3 other = mix(sky_horizon * 0.3 + vec3(0.01, 0.015, 0.02), vec3(0.012, 0.02, 0.04), night) + vec3(1.0, 0.82, 0.55) * lit_r * 0.12;
		sky = mix(sky, other, in_tower);
		sky = mix(vec3(dot(sky, vec3(0.333))), sky, 0.6);
		sky += sun_colour * pow(max(dot(r, normalize(sun_dir)), 0.0), 120.0) * 2.0;  // 4.0 left white streaks on random panes
		float fres = 0.08 + 0.92 * pow(1.0 - clamp(dot(-view, nw), 0.0, 1.0), 4.0);
		float refl = mix(0.45, 1.0, fres) * reflect_gain;
		// some panes show the room behind (blinds half down, a lighter or darker interior)
		float room = hash13(vec3(cell, face + 5.0));
		vec3 glass = vec3(0.025, 0.03, 0.04) * tint * mix(0.7, 1.5, room);
		// night: lit or dark per office run (4 picture bays) on one floor, snapped to the grid; whole floors dark per tower.
		// Per-cell decisions read as blocky camouflage noise at 300 m.
		// Round 2: 4-bay runs on 30-60 % of the floors drew flat cream slabs at 0.67 scale; 2-bay runs, a lit share that varies
		// per floor (22-100 %), a dimmer per-bay level and a dark slab line read as rows of office windows like the concept.
		float run = floor(hz / (bay_w_m * 2.0));
		float fl_p = mix(0.3, 1.0, hash13(vec3(cell.y, tower_id * 91.0, face))) * mix(0.75, 1.0, tower_id);  // share of the floor's offices lit
		float bay_on = step(hash13(vec3(run, cell.y, face + 11.0)), fl_p);  // varied density per floor, not all-or-nothing bands
		bay_on *= step(6.0, h_up);  // lobby level: no office light (a flat white strip at the foot on High)
		vec3 lamp = vec3(1.0, 0.7, 0.4);  // warm white office light (concept); the cool-LED towers outshone the near facades
		float ceil_k = mix(0.55, 1.15, smoothstep(0.22, 1.0, fy));
		ceil_k = mix(ceil_k, 0.55 + nt.r * 0.9, tex_mix);  // the room picture: ceiling strips, desks, columns
		float fade = mix(1.0, 0.5, smoothstep(200.0, 700.0, dist));  // depth: far floors dimmer than near ones
		vec3 lit = lamp * window_energy * ceil_k * fade * mix(0.45, 1.1, hash13(vec3(cell, face + 7.0))) * bay_on * night;  // per bay, so a lit run is not one even slab
		lit *= 1.0 - 0.75 * spandrel;  // the slab between floors stays dark (grid_line fades to its coverage far away: no shimmer)
		// fix round: unlit panes were pure black between the lit runs; dark navy glass catching the city glow (concept)
		vec3 dark_glass = vec3(0.010, 0.018, 0.036) * night * (1.0 - bay_on) * fade;
		vec3 spand_c = vec3(0.09, 0.1, 0.115) * mix(vec3(1.0), tint, 0.5);
		vec3 frame_c = vec3(0.16, 0.17, 0.19);
		ALBEDO = mix(mix(spand_c, frame_c, frame), glass, pane);
		ALBEDO = mix(ALBEDO, dt * mix(vec3(1.0), tint, 0.5) * mix(0.3, 0.1, night), tex_mix);  // night: 0.25 lit the picture grey-white under the ambient
		METALLIC = mix(0.5, 0.0, pane);
		ROUGHNESS = mix(0.6, 0.35, pane);  // the mirror is faked in EMISSION; 0.12 cut street-lamp highlights into white pane blocks
		SPECULAR = 0.2;
		vec3 e = (sky * refl * tint * (1.0 - 0.75 * clamp(length(lit), 0.0, 1.0)) + lit + dark_glass) * pane;
		e += sky * refl * 0.18 * (1.0 - pane);  // the frames and spandrels catch a little of the sky too
		// LED accents: a line round the roof edge on one tower in two (red or white), a red corner fin on some
		float led_pick = hash13(vec3(tower_id * 13.0, 4.4, 1.9));
		vec3 led_c = led_pick > 0.75 ? vec3(1.0, 0.92, 0.85) : vec3(1.0, 0.07, 0.09);
		float roof_line = (1.0 - smoothstep(0.0, 0.6, to_roof)) * step(0.45, led_pick);
		float corner = min(hz - lo, hi - hz);
		// fin width at least ~1 pixel: 0.45 m went sub-pixel past 300 m and the fins vanished; fins on about half the towers (concept)
		float edge_w = max(0.45, fwidth(hz) * 1.2);
		float edge = 1.0 - smoothstep(0.0, edge_w, corner);
		float fin = edge * step(0.5, fract(led_pick * 9.7)) * step(h_up, (box_max.y - box_min.y) * scl.y * 0.98);
		e += led_c * led_energy * max(roof_line, fin) * smoothstep(0.15, 0.85, night);  // off by day (0.15 of the night value glowed red on the edge of every other tower)
		// crown: the top window row of most TALL towers lit pane by pane (cool white or warm), so the skyline has lit tops
		// instead of black heads (round 3 score). Fix round: a roof-distance band times the mip-blurred picture mask drew a
		// flat cream slab with a dripping lower edge on the mid towers; now one whole window row (between two spandrels),
		// about half its bays lit, the procedural pane mask, and only towers over 120 m (the ring and the tallest kit towers).
		float crown_pick = fract(led_pick * 5.3 + 0.21);
		float wrow = floor(y / floor_h_m - 0.72);  // window rows run spandrel top to spandrel top (spandrel centred at fy 0.61)
		float top_row = floor((y + to_roof) / floor_h_m - 0.72) - 1.0;  // the last whole window row under the roof
		float tower_h = (box_max.y - box_min.y) * scl.y;
		float crown = step(0.4, crown_pick) * step(120.0, tower_h) * (1.0 - step(0.5, abs(wrow - top_row)));
		float crown_bay = step(0.45, hash13(vec3(cell.x, wrow, face + 23.0))) * mix(0.6, 1.0, hash13(vec3(cell.x, face, 7.0)));
		vec3 crown_c = crown_pick > 0.75 ? vec3(0.7, 0.85, 1.0) : vec3(1.0, 0.78, 0.5);
		e += crown_c * crown_energy * crown * crown_bay * (1.0 - spandrel) * (1.0 - mullion) * night;
		// aviation beacons: a red dot on each roof corner, at least ~1.5 px wide so a 500 m tower still shows it
		float bw = max(1.2, fwidth(hz) * 2.5);
		float bh = max(1.2, fwidth(y) * 2.5);
		float beacon = (1.0 - smoothstep(0.0, bw, corner)) * (1.0 - smoothstep(0.0, bh, to_roof));
		e += vec3(1.0, 0.04, 0.03) * beacon_energy * beacon * night;
		// a cool glint on every corner at night: the far towers lost their silhouette against the night sky
		e += vec3(0.16, 0.24, 0.42) * edge * (1.0 - fin) * night;
		// aerial depth by day: far glass fades toward the horizon instead of staying saturated
		float aer = smoothstep(250.0, 1100.0, dist) * (1.0 - night) * 0.4;  // 0.55 from 150 m read as pale ghosts (round 2)
		ALBEDO *= 1.0 - aer;
		EMISSION = mix(e, sky_horizon * 0.6, aer);
	}
}
