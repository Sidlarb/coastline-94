shader_type spatial;

// Paket B (Çevre & Arazi V2): Firewatch / Art of Rally stylized terrain shader.
// Features triplanar rock/strata projection, natural slope outcrops, painterly mottling,
// forest moss/autumn litter, alpine scree, distance-faded close micro-grain, and synced cloud shadows.

uniform float cloud_shadow_strength : hint_range(0.0, 0.50) = 0.0;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.44;
uniform vec3 cloud_shadow_tint : source_color = vec3(0.76, 0.84, 0.96);

varying vec3 v_world_pos;
varying vec2 v_climate;

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy) * 2.0 - 1.0;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float n00 = dot(hash22(i), f);
	float n10 = dot(hash22(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float n01 = dot(hash22(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float n11 = dot(hash22(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return clamp(0.5 + 0.65 * mix(mix(n00, n10, u.x), mix(n01, n11, u.x), u.y), 0.0, 1.0);
}

float fbm3(vec2 p) {
	float v = 0.54 * vnoise(p);
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	p = rot * p * 2.08 + vec2(5.1, 8.7);
	v += 0.30 * vnoise(p);
	p = rot * p * 2.12 - vec2(3.4, 2.9);
	v += 0.16 * vnoise(p);
	return v;
}

// Triplanar procedural rock strata & fractures (zero UV stretching on vertical cliff cuts)
float sample_triplanar_rock(vec3 p, vec3 wn, float aridity) {
	vec3 tw = pow(abs(wn), vec3(4.0));
	tw /= max(tw.x + tw.y + tw.z, 0.001);
	float y_scale = mix(0.24, 0.34, aridity);
	float rx = (tw.x > 0.04) ? fbm3(vec2(p.y * y_scale, p.z * 0.065)) : 0.5;
	float ry = (tw.y > 0.04) ? fbm3(p.xz * 0.095) : 0.5;
	float rz = (tw.z > 0.04) ? fbm3(vec2(p.y * y_scale, p.x * 0.065)) : 0.5;
	float warp = vnoise(p.xz * 0.045 + vec2(p.y * 0.04, 0.0)) * 0.35 - 0.175;
	return clamp(rx * tw.x + ry * tw.y + rz * tw.z + warp * 0.55, 0.0, 1.0);
}

float terrain_micro_h(vec2 xz) {
	return vnoise(xz * 0.10) * 0.60 + vnoise(xz * 0.38) * 0.40;
}

float sample_cloud_shadow(vec2 xz) {
	vec2 p = xz * 0.0042 + vec2(TIME * 0.014, TIME * 0.0065);
	float c1 = vnoise(p);
	float c2 = vnoise(p * 2.15 + vec2(4.7, -3.1));
	float cov = c1 * 0.68 + c2 * 0.32;
	float thr = mix(0.68, 0.38, cloud_coverage);
	return smoothstep(thr, thr + 0.22, cov);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// UV.x = aridity [0..1], UV.y = elevation [0..1]
	v_climate = UV;
}

void fragment() {
	// Blend smooth interpolated vertex normal with distance-faded procedural micro-relief bump
	vec3 smooth_wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float slope_raw = clamp(1.0 - smooth_wn.y, 0.0, 1.0);
	float wy = v_world_pos.y;
	float coastal = clamp(COLOR.a, 0.0, 1.0);
	float aridity = clamp(v_climate.x, 0.0, 1.0);
	float elev_n = clamp(v_climate.y, 0.0, 1.0);
	float cam_dist = length(v_world_pos - CAMERA_POSITION_WORLD);

	vec3 detail_wn = smooth_wn;
	float bump_fade = 1.0 - smoothstep(64.0, 88.0, cam_dist);
	if (bump_fade > 0.005) {
		float eps = 0.90;
		float h_c = terrain_micro_h(v_world_pos.xz);
		float h_r = terrain_micro_h(v_world_pos.xz + vec2(eps, 0.0));
		float h_u = terrain_micro_h(v_world_pos.xz + vec2(0.0, eps));
		float bump_amp = mix(0.38, 0.85, smoothstep(0.12, 0.40, slope_raw)) * bump_fade;
		detail_wn = normalize(smooth_wn + vec3((h_c - h_r) * bump_amp, 0.0, (h_c - h_u) * bump_amp));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(detail_wn, 0.0)).xyz);

	float slope = clamp(1.0 - detail_wn.y, 0.0, 1.0);

	// Rich painterly multi-scale mottling + distance-faded close grass/soil micro-grain
	float macro_m = fbm3(v_world_pos.xz * 0.022);
	float mid_m = fbm3(v_world_pos.xz * 0.11 + vec2(12.4, -7.1));
	float fine_fade = 1.0 - smoothstep(105.0, 140.0, cam_dist);
	float fine_m = (fine_fade > 0.005) ? mix(0.5, vnoise(v_world_pos.xz * 0.72), fine_fade) : 0.5;
	float close_fade = 1.0 - smoothstep(28.0, 92.0, cam_dist);
	float micro_grain = 0.0;
	if (close_fade > 0.005) {
		micro_grain = ((vnoise(v_world_pos.xz * 2.4) - 0.5) * 0.055 + (vnoise(v_world_pos.xz * 6.2) - 0.5) * 0.035) * close_fade;
	}
	float mottle = (macro_m - 0.5) * 0.16 + (mid_m - 0.5) * 0.11 + (fine_m - 0.5) * 0.055 + micro_grain;

	// Biome ground albedo enriched with dark forest moss/humus, dry grass, autumn leaf litter & alpine scree
	vec3 dry_tuft = vec3(0.56, 0.48, 0.29);
	vec3 moss_humus = vec3(0.14, 0.24, 0.13);
	vec3 autumn_litter = vec3(0.52, 0.29, 0.14);
	vec3 alpine_scree = vec3(0.42, 0.45, 0.47);
	vec3 base_ground = COLOR.rgb;
	base_ground = mix(base_ground, dry_tuft, smoothstep(0.54, 0.84, mid_m) * clamp(aridity, 0.0, 0.88) * 0.36);
	base_ground = mix(base_ground, moss_humus, smoothstep(0.50, 0.82, macro_m) * (1.0 - aridity) * 0.44);
	float litter_w = (1.0 - coastal) * smoothstep(0.05, 0.22, 1.0 - slope) * (1.0 - smoothstep(0.62, 0.82, elev_n));
	if (litter_w > 0.01) {
		float litter_mask = smoothstep(0.48, 0.78, fbm3(v_world_pos.xz * 0.055 + vec2(-6.3, 9.1))) * litter_w;
		base_ground = mix(base_ground, autumn_litter, litter_mask * 0.24);
	}
	base_ground = mix(base_ground, alpine_scree, smoothstep(0.56, 0.80, elev_n) * smoothstep(0.42, 0.76, mid_m) * 0.42);
	vec3 col = clamp(base_ground + vec3(mottle), vec3(0.05), vec3(0.92));

	// Triplanar stratified cliff & rock outcrop layer (early-out skips 10 vnoise on flat/grassy pixels)
	float rock_lo_thr = mix(0.14, 0.10, smoothstep(0.58, 0.84, aridity));
	float rock_hi_thr = mix(0.34, 0.24, smoothstep(0.58, 0.84, aridity));
	float rock_mask = smoothstep(rock_lo_thr, rock_hi_thr, slope + (mid_m - 0.5) * 0.14);
	float strata_t = 0.5;
	if (rock_mask > 0.005) {
		float tri_n = sample_triplanar_rock(v_world_pos, detail_wn, aridity);
		strata_t = smoothstep(0.22, 0.78, tri_n);
		float ledge_edge = smoothstep(0.58, 0.74, tri_n) - smoothstep(0.74, 0.88, tri_n);

		vec3 aegean_hi = vec3(0.62, 0.52, 0.40);
		vec3 aegean_lo = vec3(0.36, 0.29, 0.23);
		vec3 mesa_hi = vec3(0.68, 0.35, 0.21);
		vec3 mesa_lo = vec3(0.38, 0.17, 0.12);
		vec3 basalt_hi = vec3(0.33, 0.34, 0.30);
		vec3 basalt_lo = vec3(0.16, 0.18, 0.17);
		vec3 alpine_hi = vec3(0.52, 0.54, 0.58);
		vec3 alpine_lo = vec3(0.28, 0.31, 0.36);

		vec3 inland_rock = mix(
			mix(basalt_lo, basalt_hi, strata_t),
			mix(alpine_lo, alpine_hi, strata_t),
			smoothstep(0.54, 0.78, elev_n)
		);
		vec3 coastal_rock = mix(aegean_lo, aegean_hi, strata_t);
		vec3 rock_col = mix(inland_rock, coastal_rock, smoothstep(0.25, 0.72, coastal));
		vec3 mesa_rock = mix(mesa_lo, mesa_hi, strata_t);
		rock_col = mix(rock_col, mesa_rock, smoothstep(0.58, 0.82, aridity));
		rock_col += vec3(ledge_edge * 0.08 + (mid_m - 0.5) * 0.09 + (fine_m - 0.5) * 0.05 + micro_grain * 0.8);

		col = mix(col, rock_col, rock_mask);
		// Deeper shaded crevice AO on steep stratified rock faces
		col *= mix(1.0, 0.76 + 0.24 * strata_t, rock_mask * 0.80);
	}

	// Golden crescent sandy beach & underwater seabed (skipped on elevated inland mountain roads)
	float beach_mask = 0.0;
	float wet_band = 0.0;
	if (wy < -1.0) {
		float beach_y_mask = (1.0 - smoothstep(-3.2, -1.7, wy)) * smoothstep(-5.2, -4.1, wy);
		float beach_slope_mask = 1.0 - smoothstep(0.20, 0.38, slope);
		beach_mask = beach_y_mask * beach_slope_mask * smoothstep(0.20, 0.58, coastal);
		wet_band = 1.0 - smoothstep(-4.42, -3.70, wy);
		vec3 dry_sand = vec3(0.79, 0.68, 0.48) + vec3((mid_m - 0.5) * 0.05);
		vec3 wet_sand = vec3(0.50, 0.41, 0.29);
		vec3 beach_col = mix(dry_sand, wet_sand, wet_band);
		col = mix(col, beach_col, beach_mask);

		float seabed_mask = 1.0 - smoothstep(-4.7, -4.05, wy);
		float depth_dim = smoothstep(-11.5, -4.3, wy);
		vec3 seabed_col = mix(vec3(0.24, 0.28, 0.26), vec3(0.56, 0.50, 0.36), depth_dim);
		col = mix(col, seabed_col, seabed_mask);
	}

	// Synchronized drifting world-space cloud shadows for Firewatch / postcard depth
	if (cloud_shadow_strength > 0.005) {
		float c_sh = sample_cloud_shadow(v_world_pos.xz) * cloud_shadow_strength;
		col = mix(col, col * cloud_shadow_tint * 0.78, c_sh);
	}

	ALBEDO = clamp(col, vec3(0.05), vec3(0.90));
	ROUGHNESS = mix(mix(0.94, 0.76, rock_mask), 0.44, wet_band * beach_mask);
	METALLIC = 0.0;
}
