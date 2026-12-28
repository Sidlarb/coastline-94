shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform vec3 sand_crest : source_color = vec3(0.76, 0.50, 0.28);
uniform vec3 sand_trough : source_color = vec3(0.58, 0.34, 0.18);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV;
	// Organic wind-blown tongue drifting diagonally across the road (no hard rectangle edges)
	float wx = sin(uv.y * 8.2 + v_world_pos.z * 0.24) * 0.08 + cos(uv.y * 15.0 - v_world_pos.x * 0.19) * 0.04;
	float wy = cos(uv.x * 9.5 + v_world_pos.x * 0.22) * 0.09 + sin(uv.x * 16.5 + v_world_pos.z * 0.17) * 0.04;
	float ex = min(uv.x + wx, 1.0 - (uv.x + wx));
	float ey = min(uv.y + wy, 1.0 - (uv.y + wy));
	float edge_a = smoothstep(0.0, 0.18, ex) * smoothstep(0.0, 0.20, ey);

	// Fine transverse wind ripples
	float r_warp = sin(uv.x * 7.0 + uv.y * 4.5 + v_world_pos.x * 0.11) * 0.9;
	float ripple = 0.5 + 0.5 * sin(uv.y * 38.0 + uv.x * 14.0 + r_warp);
	float grain = 0.5 + 0.5 * sin(v_world_pos.x * 11.3 + v_world_pos.z * 9.7) * cos(v_world_pos.z * 14.1 - v_world_pos.x * 8.3);

	vec3 col = mix(sand_trough, sand_crest, clamp(ripple * 0.72 + grain * 0.28, 0.0, 1.0));
	// Lighter feathery wind-blown dust rim
	col = mix(sand_crest * 1.05, col, smoothstep(0.08, 0.45, edge_a));

	float d_rib = cos(uv.y * 38.0 + uv.x * 14.0 + r_warp) * 0.14;
	vec3 n_w = normalize(vec3(d_rib * 0.35, 1.0, d_rib));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_w, 0.0)).xyz);

	ALBEDO = col;
	ROUGHNESS = 0.93;
	SPECULAR = 0.22;
	ALPHA = edge_a * 0.95;
}
