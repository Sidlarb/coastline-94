shader_type sky;

uniform vec3 sky_top_color : source_color = vec3(0.10, 0.34, 0.70);
uniform vec3 sky_horizon_color : source_color = vec3(0.84, 0.78, 0.70);
uniform vec3 ground_bottom_color : source_color = vec3(0.12, 0.24, 0.36);
uniform vec3 ground_horizon_color : source_color = vec3(0.76, 0.68, 0.58);
uniform vec3 sun_dir = vec3(-0.55, 0.32, -0.76);
uniform vec3 sun_color : source_color = vec3(1.0, 0.88, 0.66);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.44;
uniform float cloud_warmth : hint_range(0.0, 1.0) = 0.62;
uniform float star_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float haze_strength : hint_range(0.0, 1.0) = 0.40;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

// Quintic gradient-like smooth noise (eliminates bilinear diamond/triangle facets in sky clouds!)
vec2 grad2(vec2 i) {
	float a = hash21(i) * 6.2831853;
	return vec2(cos(a), sin(a));
}

float gnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float n00 = dot(grad2(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0));
	float n10 = dot(grad2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float n01 = dot(grad2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float n11 = dot(grad2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return 0.5 + 0.5 * mix(mix(n00, n10, u.x), mix(n01, n11, u.x), u.y);
}

float fbm4(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += a * gnoise(p);
		p = rot * p * 2.04 + vec2(11.3, 6.7);
		a *= 0.49;
	}
	return v;
}

float fbm2(vec2 p) {
	float v = 0.62 * gnoise(p);
	p = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80)) * p * 2.11 + vec2(4.2, 9.1);
	v += 0.38 * gnoise(p);
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 s_dir = normalize(sun_dir);
	float up = dir.y;

	// Base Rayleigh-inspired sky gradient
	float sky_t = pow(clamp(up, 0.0, 1.0), 0.48);
	vec3 sky_col = mix(sky_horizon_color, sky_top_color, sky_t);

	// Soft horizon haze band for warm 90s film atmospheric depth
	float band = exp(-abs(up) * (6.2 - haze_strength * 2.0));
	sky_col = mix(sky_col, mix(sky_horizon_color, sun_color, 0.18 * cloud_warmth), band * (0.24 + haze_strength * 0.28));

	// Warm Mie sun scatter + crisp solar disc
	float sun_dot = max(dot(dir, s_dir), 0.0);
	float sun_halo = pow(sun_dot, 8.0) * 0.24 + pow(sun_dot, 52.0) * 0.38;
	float sun_disc = smoothstep(0.9984, 0.9995, sun_dot) * 1.35;
	float sun_vis = smoothstep(-0.08, 0.06, s_dir.y);
	sky_col += sun_color * (sun_halo + sun_disc) * sun_vis;

	// Domain-warped silky-smooth cumulus + wispy cirrus clouds (ZERO facets!)
	if (up > 0.015) {
		float proj = max(up + 0.18, 0.10);
		vec2 uv_base = (dir.xz / proj) * 1.45 + vec2(TIME * 0.0040, TIME * 0.0018);
		vec2 warp = vec2(fbm2(uv_base * 0.72), fbm2(uv_base * 0.72 + vec2(5.1, 2.3))) - vec2(0.5);
		vec2 uv_lo = uv_base + warp * 0.58;
		vec2 uv_hi = (dir.xz / (proj * 1.45)) * 2.25 + warp * 0.28 - vec2(TIME * 0.0022, -TIME * 0.0014);

		float cov_lo = fbm4(uv_lo);
		float cov_detail = fbm2(uv_lo * 2.3 + vec2(TIME * 0.005, 0.0));
		float thresh = mix(0.67, 0.36, cloud_coverage);
		float cumulus = smoothstep(thresh, thresh + 0.25, cov_lo * 0.84 + cov_detail * 0.16);

		vec2 sun_off = normalize(s_dir.xz + vec2(0.0001)) * 0.12;
		float lit_sample = fbm2(uv_lo + sun_off);
		float sun_rim = clamp((cov_lo - lit_sample) * 2.8 + 0.56, 0.0, 1.0);

		vec3 cloud_shadow = mix(sky_top_color * 0.90, sky_horizon_color * 0.82, 0.44);
		vec3 cloud_bright = mix(vec3(0.98, 0.96, 0.92), sun_color * 1.06, cloud_warmth * 0.68);
		vec3 cloud_col = mix(cloud_shadow, cloud_bright, sun_rim);
		cloud_col += sun_color * pow(sun_dot, 5.0) * 0.26 * sun_vis;

		float cirrus_n = fbm2(uv_hi * vec2(1.85, 0.72));
		float cirrus = smoothstep(0.55, 0.84, cirrus_n) * (0.14 + cloud_coverage * 0.16);

		float hor_fade = smoothstep(0.015, 0.18, up);
		sky_col = mix(sky_col, cloud_col, clamp(cirrus * 0.60 * hor_fade, 0.0, 0.40));
		sky_col = mix(sky_col, cloud_col, clamp(cumulus * (0.72 + cloud_coverage * 0.16) * hor_fade, 0.0, 0.86));
	}

	// Organic jittered 2-layer pinpoint night starfield (zero diagonal grid rows!)
	if (star_intensity > 0.01 && up > 0.06) {
		float sky_fade = smoothstep(0.06, 0.30, up);
		vec3 star_acc = vec3(0.0);
		for (int layer = 0; layer < 2; layer++) {
			float scale = (layer == 0) ? 74.0 : 128.0;
			float seed_off = float(layer) * 53.7;
			vec2 st_uv = (dir.xz / (up + 0.42)) * scale + vec2(seed_off, -seed_off * 0.7);
			vec2 cell = floor(st_uv);
			vec2 f = fract(st_uv);
			float pick = hash21(cell + vec2(43.1, 19.7 + seed_off));
			if (pick > 0.962) {
				vec2 star_pos = vec2(
					mix(0.18, 0.82, hash21(cell + vec2(11.3, 27.9 + seed_off))),
					mix(0.18, 0.82, hash21(cell + vec2(37.1, 5.4 + seed_off)))
				);
				float d = length(f - star_pos);
				float rad = (layer == 0) ? 0.14 : 0.10;
				float dot_v = 1.0 - smoothstep(rad * 0.25, rad, d);
				float bright = mix(0.45, 1.0, (pick - 0.962) / 0.038);
				float twinkle = 0.78 + 0.22 * sin(TIME * (1.6 + float(layer) * 0.7) + pick * 197.3);
				vec3 s_tint = mix(vec3(0.78, 0.86, 1.0), vec3(1.0, 0.93, 0.80), hash21(cell + vec2(71.2, 13.8)));
				star_acc += s_tint * dot_v * bright * twinkle;
			}
		}
		sky_col += star_acc * star_intensity * sky_fade;
	}

	if (up < 0.0) {
		float g_t = pow(clamp(-up, 0.0, 1.0), 0.55);
		vec3 g_col = mix(ground_horizon_color, ground_bottom_color, g_t);
		sky_col = mix(sky_horizon_color, g_col, smoothstep(0.0, 0.10, -up));
	}

	COLOR = clamp(sky_col, vec3(0.0), vec3(4.0));
}
