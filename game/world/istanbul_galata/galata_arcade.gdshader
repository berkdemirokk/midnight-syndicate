shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Galata tower arcade (galata_tower.gd ArcadeRing): a ring of round-headed openings on a bare cylinder. Outside the
// arches the fragment is discarded, so the stone piers of the model show between them. Dark openings by day, warm lit
// rooms at night (concept 02_Galata: the amber ring under the cone).

uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float arches = 14.0;
uniform float band_h = 5.1;  // height of the ring mesh (galata_tower.gd ARCADE_Y1 - ARCADE_Y0)
uniform vec3 day_colour : source_color = vec3(0.07, 0.065, 0.06);
uniform vec3 lit_colour : source_color = vec3(1.0, 0.32, 0.22);  // concept 02_Galata: salmon arches, not amber
uniform float lit_gain : hint_range(0.0, 6.0) = 1.6;  // red just over 1 blooms; 2.6 tonemapped to pale yellow

varying vec2 ring_uv;  // x: turns around the axis, y: 0 bottom of the band, 1 top

void vertex() {
	ring_uv = vec2(atan(VERTEX.z, VERTEX.x) / TAU + 0.5, VERTEX.y / band_h + 0.5);
}

void fragment() {
	float x = abs(fract(ring_uv.x * arches) - 0.5) * 2.0;  // 0 at the arch axis, 1 at the pier centre
	float h = ring_uv.y;
	float w = 0.62;  // opening width share of a bay
	float spring = 0.58;  // springing line of the round head
	bool inside = h > 0.08 && x < w && (h < spring || length(vec2(x / w, (h - spring) / 0.3)) < 1.0);
	if (!inside) {
		discard;
	}
	float warm = mix(1.15, 0.7, h);  // brighter low in the room, as lamps under the vault
	ALBEDO = mix(day_colour, lit_colour * lit_gain * warm, night);
}
