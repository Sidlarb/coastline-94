shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform vec3 tar_dark : source_color = vec3(0.16, 0.15, 0.15);
uniform vec3 gravel_pale : source_color = vec3(0.46, 0.42, 0.35);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV;
	float wy = sin(uv.x * 12.0 + v_world_pos.x * 0.31) * 0.05;
	float edge_y = smoothstep(0.0, 0.12, uv.y + wy) * smoothstep(0.0, 0.12, (1.0 - uv.y) - wy);
	float edge_x = smoothstep(0.0, 0.08, uv.x) * smoothstep(0.0, 0.08, 1.0 - uv.x);

	// Transverse corrugated washboard ribs across driving lane
	float rib_warp = sin(uv.x * 9.0 + v_world_pos.z * 0.15) * 0.65;
	float rib = 0.5 + 0.5 * sin(uv.y * 54.0 + rib_warp);
	float patch_n = 0.5 + 0.5 * sin(v_world_pos.x * 0.65 + v_world_pos.z * 0.48) * cos(v_world_pos.z * 0.82 - v_world_pos.x * 0.41);

	vec3 col = mix(tar_dark, gravel_pale, clamp(rib * 0.62 + patch_n * 0.38, 0.0, 1.0));
	// Cracked longitudinal tar seam streaks along wheel tracks
	float crack_l = 1.0 - smoothstep(0.008, 0.04, abs(uv.x - 0.30 + sin(uv.y * 22.0) * 0.02));
	float crack_r = 1.0 - smoothstep(0.008, 0.04, abs(uv.x - 0.70 + cos(uv.y * 20.0) * 0.02));
	col = mix(col, tar_dark * 0.72, max(crack_l, crack_r) * 0.72);

	float dz = cos(uv.y * 54.0 + rib_warp) * 0.42;
	vec3 n_w = normalize(vec3(0.0, 1.0, dz));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_w, 0.0)).xyz);

	ALBEDO = col;
	ROUGHNESS = 0.88;
	SPECULAR = 0.35;
	ALPHA = edge_y * edge_x * 0.94;
}
