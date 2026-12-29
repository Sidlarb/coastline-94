shader_type spatial;
render_mode cull_back;

// Pack 16B: Breath of the Wild-inspired stylized foliage crown shader.
// Blends flat low-poly normals toward a soft hemisphere crown normal, adds warm backlit
// subsurface glow, subtle sun-aligned Fresnel rim, and synced drifting cloud shadows.

uniform vec3 crown_color : source_color = vec3(0.32, 0.50, 0.24);
uniform vec3 backlight_tint : source_color = vec3(0.96, 0.88, 0.42);
uniform float crown_center_y = 2.6;
uniform float normal_soften : hint_range(0.0, 0.85) = 0.48;
uniform float backlight_strength : hint_range(0.0, 1.0) = 0.46;
uniform float rim_strength : hint_range(0.0, 0.6) = 0.24;
uniform float sun_backlight_scale : hint_range(0.0, 1.0) = 1.0;
uniform float wind_strength : hint_range(0.0, 0.35) = 0.085;
uniform float cloud_shadow_strength : hint_range(0.0, 0.50) = 0.0;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.44;
uniform vec3 cloud_shadow_tint : source_color = vec3(0.76, 0.84, 0.96);

varying vec3 v_world_pos;
varying float v_local_y;
varying vec4 v_inst_col;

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

float sample_cloud_shadow(vec2 xz) {
	vec2 p = xz * 0.0042 + vec2(TIME * 0.014, TIME * 0.0065);
	float c1 = gnoise(p);
	float c2 = gnoise(p * 2.15 + vec2(4.7, -3.1));
	float cov = c1 * 0.68 + c2 * 0.32;
	float thr = mix(0.68, 0.38, cloud_coverage);
	return smoothstep(thr, thr + 0.22, cov);
}

void vertex() {
	// Organic trunk-anchored dual-frequency wind sway (0.0 strictly at base)
	vec3 w_base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sway_mask = smoothstep(0.55, 4.2, VERTEX.y);
	float ph = TIME * 1.45 + w_base.x * 0.085 + w_base.z * 0.070;
	float gust = sin(ph) * 0.72 + sin(ph * 2.13 + VERTEX.x * 1.6) * 0.28;
	VERTEX.x += gust * wind_strength * sway_mask;
	VERTEX.z += cos(ph * 0.87) * wind_strength * 0.55 * sway_mask;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_local_y = VERTEX.y;
	v_inst_col = COLOR;
	vec3 hemi_n = normalize(vec3(VERTEX.x, max(VERTEX.y - crown_center_y, 0.25) * 0.85, VERTEX.z) + vec3(0.0, 0.35, 0.0));
	NORMAL = normalize(mix(NORMAL, hemi_n, normal_soften));
}

void fragment() {
	vec3 col = crown_color * v_inst_col.rgb;
	col *= mix(0.84, 1.08, smoothstep(crown_center_y - 1.6, crown_center_y + 2.2, v_local_y));
	if (cloud_shadow_strength > 0.005) {
		float c_sh = sample_cloud_shadow(v_world_pos.xz) * cloud_shadow_strength;
		col = mix(col, col * cloud_shadow_tint * 0.80, c_sh);
	}
	ALBEDO = clamp(col, vec3(0.03), vec3(0.95));
	ROUGHNESS = 0.86;
	SPECULAR = 0.20;
	METALLIC = 0.0;
}

void light() {
	float inv_pi = 0.318309886;
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		// Sun / Moon: soft-wrapped diffuse + energy-conserving backlit glow strictly gated by daylight & ATTENUATION
		float wrap_diff = clamp((ndl + 0.20) / 1.20, 0.0, 1.0);
		vec3 lit = ALBEDO * LIGHT_COLOR * wrap_diff * ATTENUATION * inv_pi * 0.92;
		if (sun_backlight_scale > 0.005) {
			float back_dot = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 3.0);
			float sss = back_dot * backlight_strength * sun_backlight_scale * ATTENUATION;
			float fres = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.2);
			float rim = fres * rim_strength * sun_backlight_scale * clamp(ndl * 0.5 + 0.5, 0.0, 1.0) * ATTENUATION;
			lit += (ALBEDO * 0.72 + backlight_tint * 0.28) * LIGHT_COLOR * sss * inv_pi;
			lit += mix(ALBEDO, LIGHT_COLOR, 0.45) * rim * inv_pi;
		}
		DIFFUSE_LIGHT += lit;
	} else {
		// Non-directional lights (rotating lighthouse SpotLight3D, streetlamps, headlights): pure Lambert (zero neon pulsing!)
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * max(ndl, 0.0) * ATTENUATION * inv_pi;
	}
}
