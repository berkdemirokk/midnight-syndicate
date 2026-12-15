shader_type spatial;
uniform sampler2D front : source_color, filter_linear_mipmap, repeat_enable;
uniform bool night;

void vertex() {
	// Local position is in world metres. Project onto the two sides of each block.
	UV = vec2((abs(NORMAL.x) > 0.5 ? VERTEX.z : VERTEX.x) / 51.0, -VERTEX.y / 22.0);
}

void fragment() {
	vec3 facade = texture(front, UV).rgb;
	vec3 base = mix(COLOR.rgb, COLOR.rgb * (0.08 + 1.5 * facade), COLOR.a);
	ALBEDO = base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (night) {
		EMISSION = mix(base * vec3(0.55, 0.4, 0.28), facade * 0.45, COLOR.a);
	}
}
