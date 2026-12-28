shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 paint_color : source_color = vec4(0.28, 0.56, 0.55, 1.0);
uniform float local_y_offset = 0.0;
uniform float wear_amount : hint_range(0.0, 1.0) = 0.80;
uniform float dirt_level : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_local_pos;
varying vec3 v_local_nrm;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

float fbm3(vec3 p) {
	float v = vnoise3(p) * 0.65;
	v += vnoise3(p * 2.17 + vec3(13.1, 7.3, 4.7)) * 0.35;
	return v;
}

void vertex() {
	v_local_pos = VERTEX;
	v_local_nrm = normalize(NORMAL);
}

void fragment() {
	float car_y = v_local_pos.y + local_y_offset;
	vec3 sample_pos = vec3(v_local_pos.x, car_y, v_local_pos.z);

	vec3 col = paint_color.rgb;
	float rough = 0.56;
	float metal = 0.08;

	// 1. Subtle sun-bleached matte fade on hood & upper facing panels
	float up_mask = clamp(v_local_nrm.y, 0.0, 1.0);
	float sun_n = fbm3(sample_pos * 2.1);
	float fade = up_mask * smoothstep(0.32, 0.85, sun_n) * 0.28 * wear_amount;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 sun_bleached = mix(col, vec3(luma) * 1.12 + vec3(0.08, 0.06, 0.03), 0.58);
	col = mix(col, sun_bleached, fade);
	rough = mix(rough, 0.80, fade);

	// 2. Aegean road dust gradient rising from lower rockers & wheel arches
	float dust_n = fbm3(sample_pos * 4.5 + vec3(2.3, 0.0, 9.1));
	float dust_mask = smoothstep(0.49, 0.16, car_y) * smoothstep(0.26, 0.72, dust_n) * 0.72 * wear_amount;
	vec3 dust_col = vec3(0.58, 0.50, 0.37);
	col = mix(col, dust_col, dust_mask);
	rough = mix(rough, 0.92, dust_mask);

	// 3. Subtle oxidized rust / paint-chip flecks along lower sills & wheel arches
	float arch_f = 1.0 - smoothstep(0.30, 0.56, abs(v_local_pos.z + 1.32));
	float arch_r = 1.0 - smoothstep(0.30, 0.56, abs(v_local_pos.z - 1.32));
	float low_edge = smoothstep(0.36, 0.17, car_y);
	float rust_zone = clamp(low_edge * 0.85 + max(arch_f, arch_r) * smoothstep(0.48, 0.24, car_y), 0.0, 1.0);
	float rust_n = fbm3(sample_pos * 10.5 + vec3(5.2, 1.7, 3.3));
	float rust_mask = rust_zone * smoothstep(0.66, 0.84, rust_n) * 0.88 * wear_amount;
	vec3 rust_col = vec3(0.40, 0.19, 0.11);
	col = mix(col, rust_col, rust_mask);
	rough = mix(rough, 0.95, rust_mask);
	metal = mix(metal, 0.02, rust_mask);

	// 4. Branch & roadside bush scratches stretched horizontally along side doors/fenders
	float side_mask = smoothstep(0.52, 0.85, abs(v_local_nrm.x));
	float streak_n1 = vnoise3(vec3(sample_pos.x * 3.0, car_y * 28.0, sample_pos.z * 2.1));
	float streak_n2 = vnoise3(vec3(sample_pos.x * 5.0 + 7.4, car_y * 52.0 + 4.1, sample_pos.z * 3.4));
	float scratch_break = smoothstep(0.38, 0.68, vnoise3(vec3(sample_pos.x * 2.0, car_y * 6.0, sample_pos.z * 1.4)));
	float scratch_line = smoothstep(0.84, 0.94, streak_n1) * smoothstep(0.42, 0.78, streak_n2);
	float scratch_mask = side_mask * scratch_line * scratch_break * smoothstep(0.20, 0.34, car_y) * 0.76 * wear_amount;
	vec3 primer_col = vec3(0.76, 0.74, 0.68);
	col = mix(col, primer_col, scratch_mask);
	rough = mix(rough, 0.34, scratch_mask);
	metal = mix(metal, 0.42, scratch_mask);

	// 5. Fine hood/edge micro-chips
	float chip_n = vnoise3(sample_pos * 18.0 + vec3(9.4, 2.1, 6.6));
	float chip_mask = up_mask * smoothstep(0.90, 0.96, chip_n) * 0.48 * wear_amount;
	col = mix(col, vec3(0.68, 0.66, 0.60), chip_mask);

	// 6. Dynamic coastal mud / road-grime splatter (rinsed off at Cove Car Wash!)
	if (dirt_level > 0.005) {
		float mud_zone = smoothstep(0.66, 0.14, car_y) + max(arch_f, arch_r) * smoothstep(0.76, 0.22, car_y) * 0.85;
		mud_zone = clamp(mud_zone, 0.0, 1.0);
		float mud_n1 = fbm3(sample_pos * 5.6 + vec3(3.7, 1.4, 8.2));
		float mud_n2 = vnoise3(sample_pos * 16.0 + vec3(1.1, 4.3, 6.9));
		float mud_thresh = mix(0.86, 0.14, dirt_level);
		float mud_mask = mud_zone * smoothstep(mud_thresh, mud_thresh + 0.24, mud_n1 * 0.72 + mud_n2 * 0.28) * clamp(dirt_level * 1.25, 0.0, 1.0);
		vec3 mud_col = mix(vec3(0.30, 0.22, 0.14), vec3(0.46, 0.38, 0.26), mud_n2);
		col = mix(col, mud_col, mud_mask * 0.92);
		rough = mix(rough, 0.97, mud_mask);
		metal = mix(metal, 0.0, mud_mask);
	}

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
}
