shader_type spatial;
// Window panes, shop interiors and far-building impostors share this shader.
// Panes are dark glass: low albedo, glossy, a little metallic so the reflection probes and the
// street lights show in them. Only atlas texels above glow_threshold emit, so roughly a quarter
// of the windows are lit and the rest stay dark glass (the emissive atlas carries a grey value even
// in unlit cells). The threshold is soft so the detail painted inside a lit cell (ceiling grid,
// blinds, furniture) survives instead of turning into a flat slab. Lit cells take one of two
// whites, warm or cool, chosen by the cell's own hue: raw atlas blue read as neon, not as offices.
// Output is HDR: EMISSION above 1 feeds the glow.

render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;  // anisotropic: shop and window rows are seen edge-on from the chase camera; trilinear smeared them into blocks
uniform sampler2D emissive_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Multiplies albedo after tint. Glass panes use about 0.2, walls on impostors about 1.
uniform float albedo_scale : hint_range(0.0, 4.0) = 1.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.6;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.0;
uniform float glow_energy : hint_range(0.0, 16.0) = 3.0;
uniform float glow_threshold : hint_range(0.0, 0.99) = 0.5;
// Width of the soft threshold band above glow_threshold.
uniform float glow_softness : hint_range(0.01, 0.5) = 0.2;
// 0 = only the warm/cool whites, 1 = raw atlas colour.
uniform float glow_saturation : hint_range(0.0, 1.0) = 0.15;
uniform vec3 glow_tint = vec3(1.0, 0.78, 0.5);
uniform vec3 glow_tint_cool = vec3(0.72, 0.84, 1.0);
// Big tower panes map one atlas cell over a whole floor, so a lit cell lit the whole floor.
// When cell_size_m > 0 the glow is split into world-space window cells of that size and only
// lit_fraction of them stay on (stable per cell). 0 = off (small panes, impostors).
uniform vec2 cell_size_m = vec2(0.0, 0.0);
uniform float lit_fraction : hint_range(0.0, 1.0) = 0.45;
// Dark gap between cells, in metres, so lit cells read as separate windows.
uniform float cell_mullion_m : hint_range(0.0, 0.5) = 0.12;

// Skyline cards: > 0 cuts the flat card into a row of tower silhouettes (this many towers across
// the card), so the far skyline does not read as a black rectangle with a straight top edge.
uniform float skyline_towers = 0.0;
uniform float skyline_min_h : hint_range(0.0, 1.0) = 0.35;
// true when UV.y = 0 is the top of the card
uniform bool skyline_v_down = true;

// Rooms behind the glass (interior mapping): 0 = flat atlas look (impostors, skyline cards), 1 = every window
// cell shows a small room with a back wall, ceiling, floor and side walls that shift with the view angle.
uniform float interior_strength : hint_range(0.0, 1.0) = 0.0;
uniform float room_depth_m : hint_range(0.5, 12.0) = 3.5;
// Room size when cell_size_m is 0 (small panes).
uniform vec2 room_size_m = vec2(2.4, 3.1);
// How bright an unlit room is in daylight (it is much darker than the street).
uniform float interior_day_light : hint_range(0.0, 1.0) = 0.22;
// Sky mirrored in the glass: analytic sky colours set per time of day (no reflection probe needed).
uniform float glass_reflect : hint_range(0.0, 2.0) = 0.0;
uniform vec3 sky_zenith : source_color = vec3(0.02, 0.035, 0.085);
uniform vec3 sky_horizon : source_color = vec3(0.10, 0.08, 0.20);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_colour : source_color = vec3(0.0, 0.0, 0.0);
// Window frame colour in the mullion gaps.
uniform vec3 frame_colour : source_color = vec3(0.10, 0.11, 0.12);

uniform float shade_lift : hint_range(0.0, 1.0) = 0.0;
// Mip bias on the emissive read: > 0 softens the glow picture (shop interiors: the lit room, not its painted goods).
uniform float emissive_blur : hint_range(0.0, 8.0) = 0.0;
// 1 on far impostors (MaterialLibrary._impostor): minified glow follows the mip average instead of the threshold.
uniform float far_coverage : hint_range(0.0, 1.0) = 0.0;

// Far impostors only (wall_mix > 0): the painted wall of the atlas is replaced by the building's own LOD1 wall texture
// (CityBuilder._impostor_wall), projected in metres like wet_facade, so the 1-draw impostor keeps the brick or stucco of
// the LOD1 it replaces instead of a flat pastel slab. Dark texels (windows, shops, doors) keep the atlas.
uniform sampler2D wall_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 wall_tint : source_color = vec3(1.0);
uniform float wall_tile_m : hint_range(0.5, 20.0) = 2.0;
uniform float wall_mix : hint_range(0.0, 1.0) = 0.0;

// Curtain-wall mode (Maslak glass towers; 0 = off, every other track is unchanged). A tiled map carries the mullion and
// transom profile: RG = tangent normal, B = roughness, A = frame mask. The map covers curtain_tile_m metres of facade.
// Each tower (its model origin) gets its own glass tint, whole floors go dark or lit, lit floors get ceiling light strips,
// and the glass mirrors a skyline of lit towers instead of an empty horizon.
uniform float curtain_strength : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D curtain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 curtain_tile_m = vec2(1.2, 1.95);
uniform float curtain_bump : hint_range(0.0, 2.0) = 0.9;
uniform float floor_h_m : hint_range(2.5, 6.0) = 3.9;
// Share of whole floors left dark (cleaners gone, lights off); the others are lit in most of their bays.
uniform float floor_dark : hint_range(0.0, 1.0) = 0.38;
uniform float floor_lit_bays : hint_range(0.0, 1.0) = 0.9;
uniform float ceiling_strips : hint_range(0.0, 4.0) = 0.0;  // lit rooms: ceiling light strips (0 = none)
uniform float tower_tint_var : hint_range(0.0, 1.0) = 1.0;
uniform float reflect_towers : hint_range(0.0, 2.0) = 0.0;
// Far curtain-wall boxes by day (flat_mode with curtain_strength; TimeOfDay sets it, 1 by day, 0 at night): the painted
// atlas is a black box with lit-looking window dots, so the face becomes a blue glass grid with spandrel bands instead.
uniform float day_glass : hint_range(0.0, 1.0) = 0.0;
// Far skyline cards whose painted picture is a night skyline (black body, lit windows baked into the albedo): by day the
// card is read as a blue glass tower with slightly lighter windows instead (Maslak). Needs day_glass from TimeOfDay.
uniform float card_glass : hint_range(0.0, 1.0) = 0.0;

// Procedural street front for the far boxes (front_mode > 0; Bogaz, Galata, Dolapdere): the painted atlas squares become
// storeys with framed windows, sills, string courses, a shop floor and a cornice, in the box's own wall colour. By day
// the glass is dark and nothing glows (glow_energy follows the hour); after dark about a third of the rooms are lit,
// warm and dim. front_h is the box height in metres (the cornice); 0 = no cornice.
uniform float front_mode : hint_range(0.0, 1.0) = 0.0;
uniform float front_h = 0.0;
uniform float front_lit : hint_range(0.0, 1.0) = 0.33;

varying vec3 world_pos;
varying float base_y;
varying float tower_id;
// World position and the instance's horizontal axes: buildings stand at any yaw along the street, so facade-space
// coordinates (room cells, wall texture) follow the instance's axes, not the world's.
varying vec3 local_pos;
varying vec3 ax_x;
varying vec3 ax_z;

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ax_x = normalize(MODEL_MATRIX[0].xyz);
	ax_z = normalize(MODEL_MATRIX[2].xyz);
	local_pos = vec3(dot(world_pos, ax_x), world_pos.y, dot(world_pos, ax_z));
	tower_id = hash13(floor(MODEL_MATRIX[3].xyz * 0.5 + 0.5) * 0.173 + 3.7);
	base_y = MODEL_MATRIX[3].y;
}

void fragment() {
	if (skyline_towers > 0.0) {
		float col = floor(UV.x * skyline_towers);
		float h = mix(skyline_min_h, 1.0, hash13(vec3(col, 3.1, 7.7)));
		// a setback crown on some towers
		float sub = fract(UV.x * skyline_towers);
		if (hash13(vec3(col, 9.2, 1.3)) > 0.6 && (sub < 0.2 || sub > 0.8)) {
			h -= 0.06;
		}
		float up = skyline_v_down ? 1.0 - UV.y : UV.y;  // 0 at the bottom of the card, 1 at the top
		if (up > h) {
			discard;
		}
	}
	ALBEDO = texture(albedo_tex, UV).rgb * tint.rgb * albedo_scale;
	if (wall_mix > 0.0) {
		vec3 nwl = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		vec2 wuv = abs(dot(nwl, ax_x)) > abs(dot(nwl, ax_z)) ? local_pos.zy : local_pos.xy;
		if (abs(nwl.y) > 0.7) {
			wuv = local_pos.xz;
		}
		// the mask reads the raw atlas: TimeOfDay greys and scales the impostor tint per hour
		vec3 raw = texture(albedo_tex, UV).rgb;
		float l = dot(raw, vec3(0.3, 0.59, 0.11));
		// walls are the bright, warm or neutral texels; glass (blue-grey) and shopfronts stay atlas
		float wall = smoothstep(0.38, 0.52, l) * (1.0 - clamp((raw.b - raw.r) * 8.0, 0.0, 1.0)) * wall_mix;
		// a little of the painted value survives (cornices, soot, plinth); about 0.8 on a plain wall, as wet_facade's
		// wall film and grime darken the LOD1; the hour's impostor scale still applies
		float hour = dot(tint.rgb, vec3(0.3, 0.59, 0.11)) * albedo_scale * 1.25;
		vec3 wc = texture(wall_tex, wuv / wall_tile_m).rgb * wall_tint * (0.5 + 0.45 * l) * hour;
		ALBEDO = mix(ALBEDO, wc, wall);
	}
	if (card_glass > 0.0 && day_glass > 0.0) {
		float lw = dot(texture(albedo_tex, UV).rgb, vec3(0.3, 0.59, 0.11));
		vec3 body = vec3(0.12, 0.19, 0.3) * (0.85 + 0.3 * hash13(vec3(floor(UV.x * 140.0), floor(UV.y * 90.0), 1.0)));
		vec3 pane_c = vec3(0.24, 0.33, 0.45);
		ALBEDO = mix(ALBEDO, mix(body, pane_c, smoothstep(0.08, 0.3, lw)), card_glass * day_glass);
	}
	ROUGHNESS = roughness_value;
	METALLIC = metallic_value;
	vec3 e = texture(emissive_tex, UV, emissive_blur).rgb;
	float peak = max(e.r, max(e.g, e.b));
	float on = smoothstep(glow_threshold, glow_threshold + glow_softness, peak);
	// Far impostors (far_coverage > 0): their emissive is 0 (dark) or about 0.8 (lit), and its mips average lit and dark
	// windows. Thresholding that average lit whole columns as stripes (A/B 2026-12-08), so once the texture is
	// minified the glow follows the average itself (the share of lit texels) with the lit colour renormalised.
	vec2 em_px = UV * vec2(textureSize(emissive_tex, 0));
	float far_k = far_coverage * smoothstep(0.0, 1.5, log2(max(min(length(dFdx(em_px)), length(dFdy(em_px))), 1e-4)));
	if (far_k > 0.0 && peak > 0.001) {
		float lit_level = glow_threshold + glow_softness;
		on = mix(on, clamp(peak / lit_level, 0.0, 1.0), far_k);
		e = mix(e, e * (lit_level / peak), far_k);
	}
	float lum = dot(e, vec3(0.3, 0.59, 0.11));
	float cool = clamp((e.b - e.r) * 4.0, 0.0, 1.0);
	vec3 white = mix(glow_tint, glow_tint_cool, cool);
	if (cell_size_m.x > 0.0) {
		// Horizontal coordinate along whichever facade axis this pane faces.
		vec3 n = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float h = n.x > n.z ? world_pos.z : world_pos.x;
		vec2 c = vec2(h, world_pos.y) / cell_size_m;
		vec2 cell = floor(c);
		vec2 f = fract(c) * cell_size_m;
		float gap = step(cell_mullion_m, f.x) * step(cell_mullion_m, f.y);
		float lit_f = lit_fraction;
		if (curtain_strength > 0.0) {
			// whole floors: a lit office floor or a dark one, per tower
			float fy = floor(world_pos.y / floor_h_m);
			float fl_on = step(floor_dark * (0.5 + tower_id), hash13(vec3(fy, tower_id * 91.0, 2.0)));
			lit_f = mix(lit_fraction, floor_lit_bays, curtain_strength) * fl_on;
		}
		float pick = step(hash13(vec3(cell, floor(n.x > n.z ? world_pos.x : world_pos.z))), lit_f);
		// With rooms behind the glass the atlas no longer decides which windows are lit: the cell does, so houses
		// whose panes sample dark atlas texels still get their share of warm lit rooms.
		on = mix(on * pick * gap, pick * gap, interior_strength);
		lum *= mix(0.7, 1.15, hash13(vec3(cell.yx, 7.0)));
	}
	bool flat_mode = cell_size_m.x <= 0.0 && interior_strength <= 0.0;
	if (curtain_strength > 0.0 && flat_mode) {
		// Far towers (painted atlas): the lit bars become rows of single 1.5 m windows with mullion gaps, whole floors
		// dark or lit, every window its own brightness. No texture lookup: this runs on the 1-draw impostors.
		vec3 ni = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float hi = ni.x > ni.z ? world_pos.z : world_pos.x;
		vec2 ci = vec2(hi / 1.5, world_pos.y / floor_h_m);
		vec2 cell_i = floor(ci);
		float gap_i = step(0.07, fract(ci.x)) * step(0.1, fract(ci.y));
		float fl_i = step(floor_dark * (0.5 + tower_id), hash13(vec3(cell_i.y, tower_id * 91.0, 2.0)));
		float w_i = step(0.12, hash13(vec3(cell_i, floor(ni.x > ni.z ? world_pos.x : world_pos.z))));
		on *= mix(1.0, gap_i * fl_i * w_i, curtain_strength);
		lum *= mix(0.6, 1.2, hash13(vec3(cell_i.yx, 7.0)));
	}
	// Cool (LED) windows at the warm windows' energy read as flat pale-blue rectangles, worst on second-row impostors
	// (Bogaz bld_ahsap_row_a LOD2, night): they glow at a bit over half.
	vec3 glow = mix(white * lum, e, glow_saturation) * on * glow_energy * mix(1.0, 0.55, cool);
	// Every lit window gets its own brightness and a few turn cool: the atlas gives one flat warm value per cell, which
	// read as a uniform wash on far facades (CITY_TOD_AUDIT.md). Walls are axis aligned, so x + z runs along the wall.
	float wv = hash13(vec3(floor((world_pos.x + world_pos.z) / 1.3), floor(world_pos.y / 1.7), 3.0));
	// Far impostors: a pixel covers several of those 1.3 m cells, so the per-cell hash turned into pixel noise; fade it
	// to its mean there.
	glow *= mix(mix(0.55, 1.3, wv) * mix(vec3(1.0), vec3(0.8, 0.92, 1.12), step(0.86, fract(wv * 7.31))), vec3(0.925), far_k);
	if (interior_strength > 0.0 || glass_reflect > 0.0) {
		vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
		bool along_z = abs(dot(nw, ax_x)) > abs(dot(nw, ax_z));
		vec3 tw = along_z ? ax_z : ax_x;
		float hh = along_z ? local_pos.z : local_pos.x;
		float fres = 0.04 + 0.96 * pow(1.0 - clamp(dot(-view, nw), 0.0, 1.0), 5.0);
		if (interior_strength > 0.0 && abs(nw.y) < 0.5) {
			vec2 cs = cell_size_m.x > 0.0 ? cell_size_m : room_size_m;
			vec2 c = vec2(hh, world_pos.y) / cs;
			vec2 cell = floor(c);
			vec2 p = fract(c) * cs;
			// Ray into the room, in facade space: x along the wall, y up, z into the building.
			vec3 d = vec3(dot(view, tw), view.y, max(-dot(view, nw), 0.05));
			float tx = d.x > 0.0 ? (cs.x - p.x) / d.x : (d.x < 0.0 ? -p.x / d.x : 1e5);
			float ty = d.y > 0.0 ? (cs.y - p.y) / d.y : (d.y < 0.0 ? -p.y / d.y : 1e5);
			float tz = room_depth_m / d.z;
			float th = min(tz, min(tx, ty));
			float depth01 = clamp(d.z * th / room_depth_m, 0.0, 1.0);
			float rh = hash13(vec3(cell, 5.0));
			vec3 room = mix(vec3(0.58, 0.52, 0.43), vec3(0.44, 0.48, 0.55), rh);
			float shade = 0.8;  // back wall
			if (th == ty) {
				shade = d.y > 0.0 ? 1.0 : 0.42;  // ceiling, floor
			} else if (th == tx) {
				shade = 0.62;  // side walls
			} else {
				// furniture band and a door on the back wall
				vec2 hit = p + d.xy * th;
				shade *= 1.0 - 0.35 * step(hit.y, cs.y * 0.34) * step(0.35, hash13(vec3(cell, floor(hit.x * 1.3))));
			}
			vec3 interior = room * shade * mix(1.0, 0.4, depth01);
			float strip = 0.0;
			if (ceiling_strips > 0.0 && th == ty && d.y > 0.0) {
				// ceiling light strips run along the facade, every 1.8 m into the room, broken at the bay ends
				vec2 hit_c = vec2(p.x + d.x * th, d.z * th);
				strip = step(abs(fract(hit_c.y / 1.8 + 0.25) - 0.5), 0.045) * step(0.18, fract(hit_c.x / (cs.x * 0.5)));
			}
			// Lit by a ceiling lamp: bright under the ceiling, dim at the floor. Without it a tall cell (a balcony door)
			// showed one even pale slab (Dolapdere night, GPU run 20261203_191912).
			float lamp_y = clamp((p.y + d.y * th) / cs.y, 0.0, 1.0);
			float lamp = mix(0.35, 1.15, lamp_y * lamp_y);
			// Blinds or a curtain close part of some windows (flat, on the glass plane).
			float blind = hash13(vec3(cell.yx, 11.0));
			float cover = step(0.62, blind) * step(1.0 - (blind - 0.62) * 2.2, fract(c).y);
			interior = mix(interior, vec3(0.62, 0.60, 0.55) * (0.7 + 0.3 * rh), cover);
			ALBEDO = mix(ALBEDO, interior * interior_day_light, interior_strength);
			// A lit room glows with its own depth instead of the flat atlas cell.
			// Soft knee: a lit room at full glow burnt to one flat pale slab (Dolapdere bld_dd_f5 LOD1 balcony door). The
			// knee keeps the lamp and depth gradient inside the room instead of clipping it; cool rooms glow at about half.
			vec3 room_glow = interior * lamp * white * on * glow_energy * 1.7 * mix(1.0, 0.55, cool);
			room_glow += vec3(1.0, 0.95, 0.85) * strip * on * ceiling_strips * glow_energy * 0.6;
			glow = mix(glow, room_glow / (1.0 + 0.4 * room_glow), interior_strength);
			if (cell_size_m.x > 0.0) {
				float gapm = step(cell_mullion_m, p.x) * step(cell_mullion_m, p.y);
				ALBEDO = mix(frame_colour, ALBEDO, gapm);
			}
		}
		if (glass_reflect > 0.0) {
			// Every pane sits a little out of true, so neighbouring panes do not show one continuous sky gradient.
			vec3 pane = floor(world_pos / vec3(1.1, 1.4, 1.1));
			vec3 tilt = (vec3(hash13(pane), hash13(pane + 3.1), hash13(pane + 7.7)) - 0.5) * 0.09;
			vec3 r = reflect(view, normalize(nw + tilt));
			vec3 sky = mix(sky_horizon, sky_zenith, smoothstep(0.0, 0.65, r.y));
			// The far side of the street in the glass: a broken roofline of dim buildings instead of sky down to the horizon.
			float ang = atan(r.z, r.x);
			float roofline = 0.10 + 0.22 * hash13(vec3(floor(ang * 5.0), 1.0, 2.0)) + 0.05 * hash13(vec3(floor(ang * 23.0), 4.0, 6.0));
			vec3 street = sky_horizon * mix(0.22, 0.42, hash13(vec3(floor(ang * 5.0), 9.0, 3.0)));
			sky = mix(street, sky, smoothstep(roofline - 0.01, roofline + 0.01, r.y));
			if (reflect_towers > 0.0) {
				float colA = floor(ang * 14.0);
				float top_y = 0.12 + 0.55 * hash13(vec3(colA, 21.0, 3.0));
				float inside = step(r.y, top_y) * step(0.0, r.y + 0.04);
				vec2 wcell = vec2(floor(ang * 110.0), floor(r.y * 70.0));
				float lit = step(0.74, hash13(vec3(wcell, colA))) * step(0.12, fract(ang * 110.0)) * step(0.15, fract(r.y * 70.0));
				vec3 face = vec3(0.012, 0.02, 0.04) + vec3(1.0, 0.82, 0.55) * lit * 0.9;
				// a red LED edge on one tower in three
				float edge_led = step(fract(ang * 14.0), 0.045) * step(0.66, hash13(vec3(colA, 5.5, 8.1)));
				face += vec3(1.0, 0.06, 0.08) * edge_led * 1.4;
				sky = mix(sky, face * reflect_towers, inside);
			}
			sky = mix(vec3(dot(sky, vec3(0.333))), sky, 0.5) * 0.8;  // glass greys the sky: pure sky blue read as blue paint
			sky += sun_colour * pow(max(dot(r, normalize(sun_dir)), 0.0), 180.0) * 6.0;
			float amount = mix(0.3, 1.0, fres) * glass_reflect;
			ALBEDO *= 1.0 - 0.6 * clamp(amount, 0.0, 1.0);
			glow = glow * (1.0 - 0.35 * clamp(amount, 0.0, 1.0)) + sky * amount;
		}
	}
	// Far impostor towers: the side turned away from the sun or moon got ambient only and drew pure black. A small
	// sky-blue fill on the albedo keeps them as dark blue volumes (impostors only; 0 elsewhere).
	glow += (ALBEDO + 0.4) * vec3(0.55, 0.62, 0.9) * shade_lift;
	if (curtain_strength > 0.0) {
		vec3 nwc = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		if (abs(nwc.y) < 0.5 && !flat_mode) {
			bool azc = abs(dot(nwc, ax_x)) > abs(dot(nwc, ax_z));
			vec3 twc = azc ? ax_z : ax_x;
			float hhc = azc ? local_pos.z : local_pos.x;
			vec4 cm = texture(curtain_tex, vec2(hhc, world_pos.y) / curtain_tile_m);
			float mask = cm.a * curtain_strength;
			vec3 pn = twc * (cm.r * 2.0 - 1.0) + vec3(0.0, 1.0, 0.0) * (cm.g * 2.0 - 1.0);
			NORMAL = normalize(NORMAL + curtain_bump * mask * (VIEW_MATRIX * vec4(pn, 0.0)).xyz);
			ROUGHNESS = mix(ROUGHNESS, cm.b, mask);
			METALLIC = mix(METALLIC, 0.85, mask);
			ALBEDO = mix(ALBEDO, frame_colour * 1.4, mask);
			glow *= 1.0 - mask;
		}
		if (flat_mode && day_glass > 0.0 && abs(nwc.y) < 0.5) {
			float hg = abs(dot(nwc, ax_x)) > abs(dot(nwc, ax_z)) ? local_pos.z : local_pos.x;
			vec2 cg = vec2(hg / 1.5, world_pos.y / floor_h_m);
			float mull_g = 1.0 - step(0.07, fract(cg.x));
			float spand = step(fract(cg.y), 0.24);
			float up = clamp(world_pos.y / 160.0, 0.0, 1.0);
			vec3 gl = mix(vec3(0.2, 0.31, 0.44), vec3(0.36, 0.5, 0.66), up) * (0.85 + 0.3 * hash13(vec3(floor(cg), 5.0)));
			vec3 dg = mix(gl, vec3(0.3, 0.32, 0.35), max(spand, mull_g * 0.7));
			ALBEDO = mix(ALBEDO, dg * 0.8, day_glass);
			glow = mix(glow, dg * 0.22, day_glass);
		}
		// each tower its own glass: teal, steel blue, smoky grey or bronze-green
		vec3 c0 = vec3(0.62, 0.95, 1.0);
		vec3 c1 = vec3(0.5, 0.62, 1.0);
		vec3 c2 = vec3(1.0, 0.95, 0.85);
		vec3 c3 = vec3(1.0, 0.8, 0.5);
		float tq = tower_id * 3.999;
		vec3 tc = tq < 1.0 ? c0 : (tq < 2.0 ? c1 : (tq < 3.0 ? c2 : c3));
		vec3 tv = mix(vec3(1.0), tc, tower_tint_var * curtain_strength);
		float bright = mix(1.0, 0.75 + 0.5 * fract(tower_id * 17.3), tower_tint_var * curtain_strength);
		ALBEDO *= tv * bright;
		glow = glow * mix(vec3(1.0), tv, 0.9);
	}

	if (front_mode > 0.0) {
		vec3 nf = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float hour_f = dot(tint.rgb, vec3(0.3, 0.59, 0.11)) * albedo_scale;
		float hid = tower_id;
		vec3 fa = ALBEDO;
		vec3 fg = vec3(0.0);
		float fr = 0.85;
		if (abs(nf.y) > 0.7) {
			vec3 roof = mix(vec3(0.17, 0.075, 0.055), vec3(0.13, 0.135, 0.145), step(0.5, fract(hid * 13.7)));
			fa = roof * clamp(hour_f * 1.3, 0.35, 1.2);
		} else {
			bool az = abs(dot(nf, ax_x)) > abs(dot(nf, ax_z));
			float along = az ? local_pos.z : local_pos.x;
			float y = max(world_pos.y - base_y, 0.0);
			float px = max(fwidth(along) + fwidth(y), 1e-4);
			float fade = 1.0 - smoothstep(0.25, 0.8, px);
			float aa = max(px * 0.7, 0.01);
			float sh = 3.0 + 0.3 * floor(fract(hid * 5.3) * 3.0);
			float gf = sh + 0.7;
			float pitch = 2.4 + 0.3 * floor(fract(hid * 7.7) * 3.0);
			vec3 avg = textureLod(albedo_tex, UV, 8.0).rgb;
			vec3 wallc = clamp(avg * 1.45, 0.0, 1.0) * tint.rgb * albedo_scale;
			if (wall_mix > 0.0) {
				vec3 wt = texture(wall_tex, vec2(along, y) / wall_tile_m).rgb * wall_tint * hour_f * 1.25;
				wallc = mix(wallc, wt, 0.65 * wall_mix);
			}
			wallc *= mix(0.6, 1.0, day_glass);  // after dark the moon-lit pale wall read brighter than the first row beside it
			float cx0 = floor(along / pitch);
			wallc *= 0.9 + 0.2 * hash13(vec3(cx0 * 0.37, floor(y / sh), hid * 40.0));
			wallc *= 1.0 - 0.16 * (1.0 - smoothstep(0.0, 1.6, y));
			vec3 trim = clamp(wallc * 1.3 + 0.06 * hour_f, 0.0, 1.0);
			vec3 glass_day = mix(vec3(0.11, 0.13, 0.17), vec3(0.035, 0.045, 0.065), smoothstep(0.0, 1.0, (y - gf) / 6.0)) * clamp(hour_f * 1.4, 0.45, 1.2);
			vec3 col = wallc;
			float room_h = hash13(vec3(floor(along / pitch), floor(y / sh), hid * 17.0));
			vec3 warm = mix(vec3(1.0, 0.55, 0.22), vec3(1.0, 0.8, 0.5), fract(room_h * 11.3));
			if (y < gf) {
				float spitch = pitch * 1.5;
				float scx = floor(along / spitch);
				float slx = along - (scx + 0.5) * spitch;
				float sc = hash13(vec3(scx * 0.77, hid * 91.0, 4.0));
				float sc2 = hash13(vec3(scx * 1.7, hid * 31.0, 9.0));
				float glass_in = (1.0 - smoothstep(spitch * 0.5 - 0.32, spitch * 0.5 - 0.32 + aa, abs(slx))) * smoothstep(0.35 - aa, 0.35, y) * (1.0 - smoothstep(2.55, 2.55 + aa, y));
				float fascia = smoothstep(2.62 - aa, 2.62, y) * (1.0 - smoothstep(3.3, 3.3 + aa, y)) * (1.0 - smoothstep(spitch * 0.5 - 0.05, spitch * 0.5 - 0.05 + aa, abs(slx)));
				vec3 sign_c = sc < 0.25 ? vec3(0.2, 0.075, 0.065) : (sc < 0.5 ? vec3(0.07, 0.11, 0.085) : (sc < 0.75 ? vec3(0.08, 0.095, 0.14) : vec3(0.42, 0.39, 0.33)));
				col = wallc * 0.82;
				col = mix(col, glass_day, glass_in * fade);
				col = mix(col, sign_c * clamp(hour_f * 1.3, 0.4, 1.2), fascia * fade);
				float shop_lit = step(sc2, 0.7);
				fg += warm * 0.85 * glass_in * shop_lit * glow_energy * fade * (0.8 + 0.4 * sc);
				fg += sign_c * 0.9 * fascia * glow_energy * fade;
			} else {
				float yy = y - gf;
				float k = floor(yy / sh);
				float fy = yy - k * sh;
				float cx = floor(along / pitch);
				float lx = along - (cx + 0.5) * pitch;
				float top_k = front_h > 0.0 ? floor((front_h - gf - 0.6) / sh) : 99.0;
				float has_win = step(k, top_k) * step(0.12, hash13(vec3(cx * 1.9, k, hid * 77.0)));
				float hwid = 0.5;
				float win = (1.0 - smoothstep(hwid, hwid + aa, abs(lx))) * (1.0 - smoothstep(0.75, 0.75 + aa, abs(fy - 1.6))) * has_win;
				float surround = (1.0 - smoothstep(hwid + 0.13, hwid + 0.13 + aa, abs(lx))) * (1.0 - smoothstep(0.88, 0.88 + aa, abs(fy - 1.6))) * has_win;
				float sill = (1.0 - smoothstep(hwid + 0.22, hwid + 0.22 + aa, abs(lx))) * smoothstep(0.7 - aa, 0.7, fy) * (1.0 - smoothstep(0.82, 0.82 + aa, fy)) * has_win;
				float mull = max(1.0 - smoothstep(0.02, 0.02 + aa, abs(lx)), 1.0 - smoothstep(0.02, 0.02 + aa, abs(fy - 1.75)));
				float string_c = (1.0 - smoothstep(0.06, 0.06 + aa, abs(fy - sh + 0.06)));
				col = mix(col, trim, surround * fade);
				col = mix(col, trim * 1.1, sill * fade);
				col *= 1.0 - 0.3 * string_c * fade;
				float lit = step(room_h, front_lit * mix(0.6, 1.5, hid));
				float blind = step(0.78, fract(room_h * 3.7)) * (1.0 - lit);
				vec3 pane = mix(glass_day, vec3(0.5, 0.47, 0.4) * clamp(hour_f * 1.5, 0.4, 1.0), blind * step(1.75, fy));
				pane = mix(pane, trim * 0.9, mull * 0.55 * (1.0 - lit));
				col = mix(col, lit > 0.5 ? vec3(0.03) : pane, win * fade);
				float gradient = 0.55 + 0.7 * (1.0 - clamp((fy - 0.85) / 1.5, 0.0, 1.0));
				fg += warm * (lit * 0.9 * gradient) * (1.0 - 0.7 * mull) * win * glow_energy * fade * (0.75 + 0.5 * fract(room_h * 23.1));
			}
			if (front_h > 0.0) {
				float ct = front_h - y;
				float band = 1.0 - smoothstep(0.5, 0.5 + aa, ct);
				col = mix(col, trim * 1.05, band * step(0.0, ct) * fade);
				col *= 1.0 - 0.35 * smoothstep(0.5, 0.62, ct) * (1.0 - smoothstep(0.62, 1.0, ct));
			}
			fa = col;
		}
		ALBEDO = mix(ALBEDO, fa, front_mode);
		ROUGHNESS = mix(ROUGHNESS, fr, front_mode);
		fg += fa * vec3(0.55, 0.62, 0.9) * shade_lift * 0.4;  // the sky-blue fill of the far boxes, much less than the painted atlas had
		glow = mix(glow, fg, front_mode);
	}
	EMISSION = glow;
}
