shader_type spatial;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Retro low-poly flat-shaded terrain facets with safe handedness guard
	vec3 flat_n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	if (dot(flat_n, NORMAL) < 0.0) {
		flat_n = -flat_n;
	}
	NORMAL = flat_n;

	// Subtle world-space micro-grain variation (±0.035) to break large facets
	float g = sin(v_world_pos.x * 0.19) * cos(v_world_pos.z * 0.17) * 0.022
		+ sin((v_world_pos.x + v_world_pos.z) * 0.07) * 0.015;
	ALBEDO = clamp(COLOR.rgb + vec3(g), vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}
