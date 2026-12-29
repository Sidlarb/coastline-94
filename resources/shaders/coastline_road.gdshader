shader_type spatial;

// 0 = asphalt, 1 = dirt_track, 2 = gravel_shoulder, 3 = concrete_bridge, 4 = parking_lot
uniform int road_kind = 0;
uniform vec3 base_color : source_color = vec3(0.28, 0.27, 0.26);
uniform vec3 edge_color : source_color = vec3(0.56, 0.49, 0.37);
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.085;
uniform float wear_strength : hint_range(0.0, 0.35) = 0.14;
uniform float cloud_shadow_strength : hint_range(0.0, 0.50) = 0.0;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.44;
uniform vec3 cloud_shadow_tint : source_color = vec3(0.76, 0.84, 0.96);

varying vec3 v_world_pos;
varying vec2 v_uv;

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy) * 2.0 - 1.0;
}

float gnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float n00 = dot(hash22(i), f);
	float n10 = dot(hash22(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float n01 = dot(hash22(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float n11 = dot(hash22(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return clamp(0.5 + 0.65 * mix(mix(n00, n10, u.x), mix(n01, n11, u.x), u.y), 0.0, 1.0);
}

float vnoise(vec2 p) {
	return gnoise(p);
}

float fbm3(vec2 p) {
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	float v = 0.55 * gnoise(p);
	p = rot * p * 2.13 + vec2(7.3, 11.9);
	v += 0.30 * gnoise(p);
	p = rot * p * 2.07 - vec2(4.1, 6.2);
	v += 0.15 * gnoise(p);
	return v;
}

float sample_cloud_shadow(vec2 xz) {
	vec2 p = xz * 0.0042 + vec2(TIME * 0.014, TIME * 0.0065);
	float c1 = gnoise(p);
	float c2 = gnoise(p * 2.15 + vec2(4.7, -3.1));
	float cov = c1 * 0.68 + c2 * 0.32;
	float thr = mix(0.68, 0.38, cloud_coverage);
	return smoothstep(thr, thr + 0.22, cov);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = UV;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float macro_n = fbm3(wp * 0.16);
	float mid_n = vnoise(wp * 1.15);
	float fine_n = vnoise(wp * 5.8 + vec2(3.7, -2.1));
	float aggregate = (mid_n - 0.5) * 0.58 + (fine_n - 0.5) * 0.42;

	float u = clamp(v_uv.x, 0.0, 1.0);
	float rough = 0.90;
	float spec = 0.38;
	vec3 col = base_color;

	if (road_kind == 0) {
		// Sun-bleached 90s asphalt: subtle aggregate, dual worn tire tracks, faint tar cracks & dusty edges
		col += vec3(aggregate * grain_strength + (macro_n - 0.5) * 0.065);

		float track_l = exp(-pow((u - 0.28) / 0.10, 2.0));
		float track_r = exp(-pow((u - 0.72) / 0.10, 2.0));
		float track_mask = clamp(track_l + track_r, 0.0, 1.0);
		col *= 1.0 - track_mask * wear_strength * 0.65;

		// Faint longitudinal oil/weather sheen on road center & subtle patch repairs
		float patch = smoothstep(0.68, 0.76, fbm3(wp * 0.055 + vec2(3.1, 9.7)));
		col = mix(col, col * 0.84, patch * 0.45);

		// Sparse weathered tar-seal cracks
		float crack_line = abs(vnoise(vec2(u * 4.5, v_world_pos.z * 0.08 + macro_n * 1.8)) - 0.5);
		float crack_mask = (1.0 - smoothstep(0.008, 0.022, crack_line)) * smoothstep(0.42, 0.65, macro_n);
		col = mix(col, col * 0.62, crack_mask * 0.48);

		// Dusty gravel feathering right along the outer asphalt rims
		float edge_d = min(u, 1.0 - u);
		float dust_mask = (1.0 - smoothstep(0.0, 0.095 + macro_n * 0.045, edge_d));
		col = mix(col, edge_color * (0.90 + (mid_n - 0.5) * 0.14), dust_mask * 0.62);

		rough = mix(0.89, 0.76, track_mask * 0.55) + (mid_n - 0.5) * 0.06;
		spec = mix(0.36, 0.48, track_mask);

		// Wet-road rain sheen & subtle puddles
		if (wetness > 0.01) {
			float puddle = smoothstep(0.50, 0.68, macro_n + (1.0 - edge_d * 2.0) * 0.08) * wetness;
			col *= mix(1.0, 0.66, wetness * 0.75 + puddle * 0.18);
			rough = mix(rough, mix(0.36, 0.12, puddle), wetness);
			spec = mix(spec, mix(0.65, 0.90, puddle), wetness);
		}
	} else if (road_kind == 1) {
		// Ochre terracotta / rural dirt track with smooth dual wheel ruts & pebble scatter
		float rut_l = exp(-pow((u - 0.27) / 0.11, 2.0));
		float rut_r = exp(-pow((u - 0.73) / 0.11, 2.0));
		float ruts = clamp(rut_l + rut_r, 0.0, 1.0);
		float pebbles = smoothstep(0.66, 0.86, vnoise(wp * 2.4 + vec2(1.2, 4.7)));
		col += vec3((macro_n - 0.5) * 0.085 + aggregate * (grain_strength * 0.95));
		col = mix(col, col * 0.84, ruts * 0.50);
		col = mix(col, edge_color * 1.06, pebbles * 0.22);
		float edge_d = min(u, 1.0 - u);
		float berm = 1.0 - smoothstep(0.0, 0.16, edge_d);
		col = mix(col, edge_color, berm * 0.55);
		rough = 0.95;
		spec = 0.18;
		if (wetness > 0.01) {
			col *= mix(1.0, 0.72, wetness);
			rough = mix(0.95, 0.48, wetness);
			spec = mix(0.18, 0.48, wetness);
		}
	} else if (road_kind == 2) {
		// Coarse gravel shoulder fading gently toward hillside turf/sand along outer edge
		float grit = (mid_n - 0.5) * 0.11 + (fine_n - 0.5) * 0.06;
		float macro = (macro_n - 0.5) * 0.09;
		col = mix(base_color, edge_color, clamp(smoothstep(0.18, 0.92, macro_n), 0.0, 1.0) * 0.45);
		col += vec3(grit + macro);
		rough = 0.96;
		spec = 0.16;
		if (wetness > 0.01) {
			col *= mix(1.0, 0.76, wetness);
			rough = mix(0.96, 0.56, wetness);
		}
	} else if (road_kind == 3) {
		// Weathered concrete viaduct deck with expansion joints
		float joint = 1.0 - smoothstep(0.0, 0.06, abs(fract(v_world_pos.z * 0.08) - 0.5));
		col += vec3((macro_n - 0.5) * 0.09 + aggregate * 0.06);
		col = mix(col, col * 0.72, joint * 0.45);
		rough = mix(0.88, 0.34, wetness);
		spec = mix(0.32, 0.68, wetness);
	} else {
		// Weathered gas station / motel parking tarmac (never flat pure black!)
		float patch = smoothstep(0.42, 0.74, fbm3(wp * 0.12));
		float oil = smoothstep(0.72, 0.86, vnoise(wp * 0.45));
		col += vec3((macro_n - 0.5) * 0.08 + aggregate * 0.075);
		col = mix(col, edge_color * 0.92, patch * 0.22);
		col = mix(col, col * 0.76, oil * 0.38);
		rough = mix(0.88, 0.28, wetness);
		spec = mix(0.34, 0.74, wetness);
	}

	// Synchronized drifting world-space cloud shadows (slightly gentler so lane markings pop)
	if (cloud_shadow_strength > 0.005) {
		float c_sh = sample_cloud_shadow(v_world_pos.xz) * cloud_shadow_strength;
		col = mix(col, col * cloud_shadow_tint * 0.80, c_sh);
	}

	ALBEDO = clamp(col, vec3(0.06), vec3(0.94));
	ROUGHNESS = clamp(rough, 0.08, 0.98);
	SPECULAR = clamp(spec, 0.05, 0.92);
	METALLIC = 0.0;
}
