shader_type spatial;
render_mode blend_mix, cull_disabled;

uniform vec3 shallow_col : source_color = vec3(0.16, 0.40, 0.44);
uniform vec3 deep_col : source_color = vec3(0.10, 0.28, 0.36);
uniform vec3 foam_col : source_color = vec3(0.92, 0.96, 0.97);
uniform float flow_speed : hint_range(0.2, 4.0) = 1.4;

varying vec3 v_world_pos;

void vertex() {
	float w = sin(UV.x * 16.0 - TIME * flow_speed * 2.1 + UV.y * 5.0) * 0.025;
	w += cos(UV.y * 10.0 + UV.x * 9.0 - TIME * flow_speed * 1.4) * 0.015;
	VERTEX.y += w;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV;
	// Feathered entry/exit banks along road (UV.y) so creek laps smoothly onto gravel
	float bank_warp = sin(uv.x * 22.0 + v_world_pos.x * 0.18) * 0.045 + cos(uv.x * 37.0 - v_world_pos.z * 0.25) * 0.025;
	float edge_y = smoothstep(0.0, 0.14, uv.y + bank_warp) * smoothstep(0.0, 0.14, (1.0 - uv.y) - bank_warp);
	float edge_x = smoothstep(0.0, 0.06, uv.x) * smoothstep(0.0, 0.06, 1.0 - uv.x);

	// Flowing cross-road creek ripples (UV.x is along stream flow)
	float f1 = sin(uv.x * 28.0 - TIME * flow_speed * 2.6 + sin(uv.y * 11.0) * 1.8);
	float f2 = sin(uv.x * 46.0 - TIME * flow_speed * 3.4 - uv.y * 14.0) * 0.55;
	float f3 = cos(uv.x * 18.0 + uv.y * 20.0 - TIME * flow_speed * 1.9) * 0.45;
	float ripple = clamp(0.5 + 0.5 * ((f1 + f2 + f3) / 2.0), 0.0, 1.0);

	float center_depth = smoothstep(0.05, 0.42, min(uv.y, 1.0 - uv.y));
	vec3 water = mix(shallow_col, deep_col, center_depth);

	// Aerated white foam streaks riding ripple crests + shore lap
	float crest_foam = smoothstep(0.76, 0.94, ripple) * (0.35 + 0.45 * center_depth);
	float shore_foam = (1.0 - smoothstep(0.05, 0.22, min(uv.y, 1.0 - uv.y))) * smoothstep(0.40, 0.78, ripple) * 0.65;
	float foam = clamp(max(crest_foam, shore_foam), 0.0, 0.85);
	water = mix(water, foam_col, foam);

	// Sky sheen specular Fresnel
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0);
	water = mix(water, vec3(0.74, 0.86, 0.92), fresnel * 0.38);

	float nx = cos(uv.x * 28.0 - TIME * flow_speed * 2.6) * 0.08 + cos(uv.x * 46.0 - TIME * flow_speed * 3.4) * 0.05;
	float nz = sin(uv.y * 16.0 - TIME * flow_speed * 1.7 + uv.x * 9.0) * 0.07;
	vec3 n_w = normalize(vec3(-nx, 1.0, -nz));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_w, 0.0)).xyz);

	ALBEDO = water;
	ROUGHNESS = mix(0.08, 0.48, foam);
	SPECULAR = 0.82;
	ALPHA = edge_y * edge_x * mix(0.68, 0.86, max(center_depth, foam));
}
