shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform vec3 mud_dark : source_color = vec3(0.18, 0.12, 0.08);
uniform vec3 mud_ridge : source_color = vec3(0.32, 0.23, 0.14);
uniform vec3 rim_dry : source_color = vec3(0.42, 0.32, 0.22);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float organic_noise(vec2 p) {
	float n1 = sin(p.x * 1.7 + p.y * 1.1) * cos(p.y * 1.9 - p.x * 0.8);
	float n2 = sin(p.x * 4.3 - p.y * 3.7) * 0.5;
	float n3 = cos(p.x * 9.1 + p.y * 8.3) * 0.25;
	return 0.5 + 0.5 * ((n1 + n2 + n3) / 1.75);
}

void fragment() {
	vec2 uv = UV;
	// Domain-warped soft organic border so bog never looks like a hard rectangle
	float warp_x = sin(uv.y * 9.42 + v_world_pos.z * 0.35) * 0.075 + cos(uv.y * 15.7 - v_world_pos.x * 0.25) * 0.035;
	float warp_y = cos(uv.x * 11.2 + v_world_pos.x * 0.42) * 0.065 + sin(uv.x * 18.0 + v_world_pos.z * 0.28) * 0.030;
	float ex = min(uv.x + warp_x, 1.0 - (uv.x + warp_x));
	float ey = min(uv.y + warp_y, 1.0 - (uv.y + warp_y));
	float edge_alpha = smoothstep(0.0, 0.16, ex) * smoothstep(0.0, 0.18, ey);

	// Twin longitudinal tire ruts around UV.x = 0.30 and 0.70 with gentle wobble
	float rut_wobble = sin(uv.y * 12.56 + v_world_pos.z * 0.18) * 0.032;
	float r_l = 1.0 - smoothstep(0.02, 0.14, abs((uv.x + rut_wobble) - 0.30));
	float r_r = 1.0 - smoothstep(0.02, 0.14, abs((uv.x - rut_wobble * 0.8) - 0.70));
	float rut_mask = clamp(max(r_l, r_r) * smoothstep(0.04, 0.24, uv.y) * smoothstep(0.96, 0.76, uv.y), 0.0, 1.0);

	// Clumped mud texture using smooth trig FBM (no mod-grid artifacts)
	float n_macro = organic_noise(v_world_pos.xz * 0.42);
	float n_micro = organic_noise(v_world_pos.xz * 1.95 + vec2(3.7, -2.1));
	float mud_h = clamp(n_macro * 0.65 + n_micro * 0.35, 0.0, 1.0);

	float wet_pool = clamp(rut_mask * 0.92 + smoothstep(0.56, 0.24, mud_h) * 0.35, 0.0, 1.0);
	vec3 col = mix(rim_dry, mud_ridge, smoothstep(0.06, 0.32, edge_alpha));
	col = mix(col, mud_dark, clamp(wet_pool * 0.88 + (1.0 - mud_h) * 0.25, 0.0, 1.0));

	// Slight muddy puddle sheen inside the deep ruts
	float rough = mix(0.84, 0.14, smoothstep(0.28, 0.78, wet_pool));
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = mix(0.32, 0.72, wet_pool);
	ALPHA = edge_alpha * 0.96;

	// Subtle rut slope bump for specular catch
	float gx = (smoothstep(0.02, 0.13, abs((uv.x + rut_wobble + 0.015) - 0.30)) - smoothstep(0.02, 0.13, abs((uv.x + rut_wobble - 0.015) - 0.30))) * 0.32;
	gx += (smoothstep(0.02, 0.13, abs((uv.x - rut_wobble * 0.8 + 0.015) - 0.70)) - smoothstep(0.02, 0.13, abs((uv.x - rut_wobble * 0.8 - 0.015) - 0.70))) * 0.32;
	vec3 n_pert = normalize(vec3(gx + (n_micro - 0.5) * 0.14, 1.0, (n_macro - 0.5) * 0.16));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_pert, 0.0)).xyz);
}
