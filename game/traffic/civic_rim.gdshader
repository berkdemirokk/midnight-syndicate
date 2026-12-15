shader_type spatial;
render_mode cull_disabled;

instance uniform vec2 wheel_cs = vec2(1.0, 0.0);
uniform vec4 alloy : source_color;
uniform float metallic;
uniform float roughness;

void vertex() {
	// build_traffic.py: spoke boxes sit 14 mm inside the outer lip. The
	// stationary lip and headlight reflectors share M_Rim with the spokes.
	vec2 centre = vec2(0.32, sign(VERTEX.z) * 1.375);
	vec2 offset = VERTEX.yz - centre;
	if (abs(abs(VERTEX.x) - 0.8585) < 0.009 && dot(offset, offset) < 0.04) {
		mat2 spin = mat2(wheel_cs, vec2(-wheel_cs.y, wheel_cs.x));
		VERTEX.yz = centre + spin * offset;
		NORMAL.yz = spin * NORMAL.yz;
	}
}

void fragment() {
	ALBEDO = alloy.rgb;
	METALLIC = metallic;
	ROUGHNESS = roughness;
}
