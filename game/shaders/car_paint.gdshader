shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Layered automotive paint in ONE pass (CarMaterials.layer_paint replaces the StandardMaterial3D paint and its mirror
// next_pass with this): the Mobile renderer pays for every pass in primitives, and the Low phone budget has no room for
// a second draw of the body.
//   base coat   candy depth (deeper face-on, lighter at the edges), metallic flake: a per-flake random micro normal in
//               object space that fades out with the pixel footprint, so it sparkles close up and averages out at race
//               distance instead of shimmering
//   clear coat  the engine's second specular lobe (CLEARCOAT) over a roughness-mapped base lobe, plus the street picture
//               mirrored with a Fresnel weight (what car_reflection.gdshader did as a second pass), street-light strips
//   wet         rain beads on the coat, object-space triplanar
// Every uniform of car_reflection.gdshader keeps its name and meaning.
uniform vec4 albedo : source_color = vec4(0.557, 0.059, 0.118, 1.0);
uniform bool use_vertex_colour = false;  // licensed cars: vertex colour 1 = the body, darker = livery stripes
uniform float metallic = 0.32;
uniform float roughness = 0.3;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rough_tex_on = 1.0;
uniform sampler2D flake_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float flake_nrm_scale = 0.035;
uniform vec2 flake_nrm_tiling = vec2(48.0, 48.0);
uniform float clearcoat = 0.35;
uniform float clearcoat_roughness = 0.04;
uniform float rim = 0.0;
uniform float rim_tint = 0.35;
// Candy depth: share of the albedo taken away face-on. 0 = the plain colour.
uniform float depth = 0.0;
// Metallic flop: share of the albedo taken away at grazing angles (a flat panel seen edge-on goes darker than face-on), scaled
// by the paint's metallic. 0 = off. Gives a flank a light-to-dark gradient from the shoulder to the sill, no extra sample.
uniform float flop = 0.22;
// Metallic flake in object space: cells per metre, strength of the micro normal, density of flakes that catch light.
uniform float flake_cells = 180.0;
uniform float flake_strength = 0.0;
// Rain beads (0 = dry): object-space triplanar normal map.
uniform sampler2D bead_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bead_scale = 0.0;
uniform float bead_tiling = 1.5;
uniform float rough_override = -1.0;  // >= 0: wet coat, replaces roughness and its map
// Rain drops (0 = none): discrete domed water beads in object space, one per cell at most. Each is a tiny convex mirror,
// so it throws its own sharp point of lamp light, and the coat between them stays one smooth mirror (the texture beads
// above crumpled the whole deck highlight into foil). Dense on the deck and bonnet, sparse on the flanks.
uniform float drops = 0.0;            // dome tilt strength, 0 = off
uniform float drop_cells = 70.0;      // cells per metre (14 mm cells; 110 read as sand on the deck close-up)
uniform float drop_cover_top = 0.42;  // share of cells holding a drop on up-facing paint
uniform float drop_cover_side = 0.12; // ... on vertical paint

uniform sampler2D pano : source_color, filter_linear_mipmap, repeat_enable;
uniform float strength = 0.0;  // street picture strength; 0 = no mirror
uniform float highlight = 0.0;
uniform float blur = 1.6;
uniform float slide_period_m = 120.0;
uniform float turn = 0.0;
uniform float floor_level = 0.0;
uniform float ground_level = 0.0;
uniform float ground_soft = 0.35;
uniform float strip = 0.0;
uniform vec3 strip_colour : source_color = vec3(1.0, 0.82, 0.58);
uniform float strip_low = 0.16;
uniform float strip_high = 0.55;
uniform float road_damp = 1.0;
uniform float mirror_max = 6.0;  // cap of the mirror's emission, on its brightest channel (CarMaterials.MIRROR_MAX in races)
// Share of the street picture that takes the paint's hue (a metal's reflection carries its colour). 0 = the plain picture.
// Race night: at a grazing angle the mirror's weight is near 1 and a flat bonnet read beige, the colour of the lamps.
uniform float mirror_tint = 0.0;
// Race day and sunset (TimeOfDay.car_sun_glare): knee of the sun's highlight on the paint. 0 = the engine's plain lobes.
// The sun (energy 3) in a GGX lobe peaks in the hundreds and its tail stays above white for about 7 degrees of normal
// round the mirror direction: a flat bonnet that mirrors the sun to the lens is inside that tail everywhere, one clipped
// white sheet whatever the paint. Above the knee the lobe goes on as a logarithm, so the highlight keeps a core and a
// falloff, and the base lobe takes the paint's own reflectance without the grazing white (flake under a coat).
uniform float sun_glare = 0.0;

varying vec3 m_pos;
varying vec3 m_nrm;
varying vec3 coat_n;  // fragment to light: the normal under the flake map and the coat's roughness
varying float coat_r;

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

vec3 unpack_n(vec2 rg) {
	vec2 xy = rg * 2.0 - 1.0;
	return vec3(xy, sqrt(max(0.0, 1.0 - dot(xy, xy))));
}

void vertex() {
	m_pos = VERTEX;
	m_nrm = NORMAL;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);

	vec3 col = albedo.rgb;
	if (use_vertex_colour) {
		col *= COLOR.rgb;
	}
	float chroma = (max(col.r, max(col.g, col.b)) - min(col.r, min(col.g, col.b))) / max(max(col.r, max(col.g, col.b)), 0.001);
	col *= 1.0 - depth * chroma * pow(ndv, 1.4);  // candy depth belongs to coloured paint: white and silver keep their value
	col *= 1.0 - flop * metallic * pow(1.0 - ndv, 2.0);
	if (sun_glare > 0.0) {
		// Race day: the sunlit side of a white car went past white and lost every crease and shut line (2026-12-14). White and
		// silver stop at a third here; under the race sun that is still the brightest thing on the road. Coloured paint is left alone.
		float top = max(col.r, max(col.g, col.b));
		col *= mix(0.32 / max(top, 0.32), 1.0, smoothstep(0.1, 0.4, chroma));
	}
	ALBEDO = col;
	METALLIC = metallic;
	SPECULAR = 0.5;
	float r = roughness;
	if (rough_override >= 0.0) {
		r = rough_override;
	} else if (rough_tex_on > 0.5) {
		r *= texture(rough_tex, UV * flake_nrm_tiling).r;
	}
	ROUGHNESS = r;
	CLEARCOAT = clearcoat;
	CLEARCOAT_ROUGHNESS = clearcoat_roughness;
	RIM = rim;
	RIM_TINT = rim_tint;

	// normal: fine flake/peel map from the mesh UVs, rain beads or flake cells in object space on top
	vec3 nm = vec3(0.5, 0.5, 1.0);
	float nm_depth = 0.0;
	if (bead_scale > 0.0) {
		vec3 w = pow(abs(normalize(m_nrm)), vec3(4.0));
		w /= (w.x + w.y + w.z);
		vec3 p = m_pos * bead_tiling;
		vec3 nx = unpack_n(texture(bead_nrm, p.zy).rg);
		vec3 ny = unpack_n(texture(bead_nrm, p.xz).rg);
		vec3 nz = unpack_n(texture(bead_nrm, p.xy).rg);
		vec3 t = vec3(0.0, 0.0, 1.0);
		t.xy = (nx.xy * w.x + ny.xy * w.y + nz.xy * w.z);
		nm = t * 0.5 + 0.5;
		nm_depth = bead_scale;
	} else if (flake_nrm_scale > 0.0) {
		nm = vec3(unpack_n(texture(flake_nrm, UV * flake_nrm_tiling).rg) * 0.5 + 0.5);
		nm_depth = flake_nrm_scale;
	}
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = nm_depth;

	if (flake_strength > 0.0) {
		float cell = 1.0 / flake_cells;
		float px = length(fwidth(m_pos));
		float fade = 1.0 - smoothstep(cell * 0.35, cell * 1.1, px);
		if (fade > 0.0) {
			vec3 id = floor(m_pos * flake_cells);
			vec3 h = hash33(id) * 2.0 - 1.0;
			float on = step(0.55, fract(h.x * 7.13 + h.y * 3.7));  // roughly four flakes in ten catch light
			vec3 dn = (VIEW_MATRIX * MODEL_MATRIX * vec4(h, 0.0)).xyz * flake_strength * fade * on;
			NORMAL = normalize(NORMAL + dn);
		}
	}

	vec3 n_mirror = n;  // the normal the street mirror reads: the drops' when one is under the pixel
	float mirror_blur = blur;
	if (drops > 0.0) {
		vec3 an = abs(normalize(m_nrm));
		// project onto the dominant object axis plane (no blend: a bead is one bead, not three ghosts)
		vec2 q;
		vec3 ax_u;
		vec3 ax_v;
		if (an.y >= an.x && an.y >= an.z) {
			q = m_pos.xz; ax_u = vec3(1.0, 0.0, 0.0); ax_v = vec3(0.0, 0.0, 1.0);
		} else if (an.x >= an.z) {
			q = m_pos.zy; ax_u = vec3(0.0, 0.0, 1.0); ax_v = vec3(0.0, 1.0, 0.0);
		} else {
			q = m_pos.xy; ax_u = vec3(1.0, 0.0, 0.0); ax_v = vec3(0.0, 1.0, 0.0);
		}
		vec2 g = q * drop_cells;
		float px = length(fwidth(g));  // cells per pixel
		// A drop needs about 7 px to read as a drop; below that it is the wet sheen. At 0.35 to 0.7 (2026-12-14) the chase view
		// (0.3 to 0.5 cells per pixel) kept one- and two-pixel drops: white and black pepper specks over a dark bumper.
		float fade = 1.0 - smoothstep(0.10, 0.24, px);
		if (fade > 0.0) {
			vec2 id = floor(g);
			vec3 h = hash33(vec3(id, 7.0));
			float up = clamp(normalize(m_nrm).y, 0.0, 1.0);
			float cover = mix(drop_cover_side, drop_cover_top, up);
			if (h.z < cover) {
				vec2 c = id + 0.3 + 0.4 * h.xy;
				float rad = 0.12 + 0.34 * pow(fract(h.x * 13.7 + h.y * 5.1), 1.6);  // many small beads, a few big ones
				vec2 d = (g - c) / rad;
				float r2 = dot(d, d);
				if (r2 < 1.0) {
					// spherical-cap slope; the rim is steepest (a dark ring where it tilts away from the lamps)
					vec2 slope = d * inversesqrt(max(1.0 - r2 * 0.92, 0.08));
					vec3 dn_obj = (ax_u * slope.x + ax_v * slope.y) * drops * fade;
					vec3 dn = (VIEW_MATRIX * MODEL_MATRIX * vec4(dn_obj, 0.0)).xyz;
					NORMAL = normalize(NORMAL + dn);
					n_mirror = NORMAL;
					mirror_blur = mix(blur, min(blur, 0.5), fade);  // a bead is a sharp little lens: the lamps in it are points, not smears
					ROUGHNESS = mix(ROUGHNESS, min(ROUGHNESS, 0.03), fade);
					CLEARCOAT_ROUGHNESS *= 1.0 - fade;
				}
			}
		}
	}

	// the street in the clear coat: Fresnel-weighted panorama, street-light strips (race night), as the old second pass
	if (strength > 0.0) {
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-v, n_mirror), 0.0)).xyz;
		vec2 uv = vec2(atan(rv.x, rv.z) / 6.2831853 + 0.5, acos(clamp(rv.y, -1.0, 1.0)) / 3.1415927);
		uv.x += (NODE_POSITION_WORLD.x + NODE_POSITION_WORLD.z) / slide_period_m + turn;
		float fresnel = 0.12 + 0.88 * pow(1.0 - ndv, 3.0);
		vec3 c = min(textureLod(pano, uv, mirror_blur).rgb, vec3(6.0));
		c = max(c - vec3(floor_level), vec3(0.0));
		c *= mix(road_damp, 1.0, smoothstep(-0.12, 0.12, rv.y));
		c *= 1.0 + highlight * smoothstep(0.55, 0.95, max(c.r, max(c.g, c.b)));
		c += vec3(ground_level) * (1.0 - smoothstep(-ground_soft, ground_soft * 0.5, rv.y));
		float bands = exp(-pow((rv.y - strip_low) / 0.035, 2.0)) + 0.8 * exp(-pow((rv.y - strip_high) / 0.05, 2.0));
		c += strip_colour * strip * bands;
		c *= mix(vec3(1.0), (col + 1e-4) / (max(col.r, max(col.g, col.b)) + 1e-4), mirror_tint);
		// capped by its brightest channel, not per channel: clipped one by one, a bright street lost the tint and a red flank went cream
		c *= strength * fresnel;
		EMISSION = c * min(1.0, mirror_max / max(max(c.r, max(c.g, c.b)), 1e-4));
	}
	coat_n = n;
	coat_r = CLEARCOAT_ROUGHNESS;
}

float schlick5(float u) {
	float m = clamp(1.0 - u, 0.0, 1.0);
	float m2 = m * m;
	return m2 * m2 * m;
}

float d_ggx(float ndh, float a) {
	float t = ndh * a;
	float k = a / (1.0 - ndh * ndh + t * t);
	return k * k / PI;
}

const float LAMP_KNEE = 0.6;

// Direct light: the engine's own lobes written out (diffuse_burley, specular_schlick_ggx, clear coat and rim as in the
// renderer's light_compute), because the sun's highlight is shaped here (sun_glare). With sun_glare 0 this is the built-in light.
void light() {
	vec3 h = normalize(VIEW + LIGHT);
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float ndv = clamp(dot(NORMAL, VIEW), 1e-4, 1.0);
	float ldh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float f5 = schlick5(ldh);
	vec3 lit = LIGHT_COLOR * ATTENUATION;
	// The player's head lamps on a car close ahead (the light comes from where the camera looks): white paint burned to a
	// blank sheet, 91 % of a rival's tail at night. Up to the knee nothing changes, above it the light grows only slowly.
	float lamp = max(lit.r, max(lit.g, lit.b)) / PI;
	// White and silver still burned out (a tail at 255, 248, 229), so bright paint has a lower knee and a flatter growth (2026-12-14).
	float pale = smoothstep(0.35, 0.7, dot(ALBEDO, vec3(0.2126, 0.7152, 0.0722)));
	float knee = mix(LAMP_KNEE, 0.28, pale);
	if (!LIGHT_IS_DIRECTIONAL && lamp > knee) {
		lit *= mix(1.0, knee * (1.0 + mix(0.25, 0.12, pale) * log(lamp / knee)) / lamp, smoothstep(0.75, 0.95, dot(LIGHT, VIEW)));
	}
	float fd = 2.0 * ldh * ldh * ROUGHNESS - 0.5;
	DIFFUSE_LIGHT += lit * ((1.0 + fd * schlick5(ndv)) * (1.0 + fd * schlick5(ndl)) * ndl / PI);
	if (rim > 0.0) {
		DIFFUSE_LIGHT += pow(max(1e-4, 1.0 - ndv), max(0.0, (1.0 - ROUGHNESS) * 16.0)) * rim * mix(vec3(1.0), ALBEDO, rim_tint) * lit;
	}
	float a = max(ROUGHNESS * ROUGHNESS, 1e-4);
	float lobe = ndl * d_ggx(clamp(dot(NORMAL, h), 0.0, 1.0), a) * 0.5 / mix(2.0 * ndl * ndv, ndl + ndv, a);
	vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
	vec3 base = (f0 + (clamp(dot(f0, vec3(16.5)), METALLIC, 1.0) - f0) * f5) * lobe * lit;
	vec3 coat = lit * (clearcoat * 0.25 / max(ldh * ldh, 1e-4) * mix(0.04, 1.0, f5) * d_ggx(clamp(dot(coat_n, h), 0.0, 1.0), mix(0.001, 0.1, coat_r)) * ndl);
	if (sun_glare > 0.0 && LIGHT_IS_DIRECTIONAL) {
		base = f0 * lobe * lit;
		float mb = max(base.r, max(base.g, base.b));
		base *= sun_glare * log(1.0 + mb / sun_glare) / max(mb, 1e-5);
		float mc = max(coat.r, max(coat.g, coat.b));
		coat *= sun_glare * log(1.0 + mc / sun_glare) / max(mc, 1e-5);
	}
	vec3 spec = (base + coat) * SPECULAR_AMOUNT;
	// The race camera carries two lights for the car (RaceScene: the fill at the lens, the rim straight ahead of it, x = 0 in
	// view space). Nobody sees those lamps, so their mirror image has no business in the paint: it burned a white flash dot
	// into every roof, day and night, at the same place of the picture. A knee leaves their soft sheen.
	bool on_camera = LIGHT_IS_DIRECTIONAL ? (abs(LIGHT.x) < 0.0005 && LIGHT.z < 0.0) : dot(LIGHT, VIEW) > 0.9998;
	if (on_camera) {
		float ms = max(spec.r, max(spec.g, spec.b));
		spec *= 0.12 * log(1.0 + ms / 0.12) / max(ms, 1e-5);
	}
	SPECULAR_LIGHT += spec;
}
