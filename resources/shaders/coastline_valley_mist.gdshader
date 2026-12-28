shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 mist_color : source_color = vec3(0.82, 0.86, 0.88);
uniform float opacity : hint_range(0.0, 0.85) = 0.22;
uniform float drift_speed = 0.018;
uniform float noise_scale = 0.024;
uniform sampler2D depth_texture : hint_depth_texture, filter_linear;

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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = UV;
}

void fragment() {
	// Smooth radial edge fade so no rectangular quad border ever shows
	vec2 centered = (v_uv - vec2(0.5)) * 2.0;
	float edge_fade = 1.0 - smoothstep(0.32, 0.98, length(centered));

	// Scrolling 2-octave FBM mist bank
	vec2 p = v_world_pos.xz * noise_scale + vec2(TIME * drift_speed, TIME * drift_speed * 0.42);
	float n1 = vnoise(p);
	float n2 = vnoise(p * 2.15 - vec2(TIME * drift_speed * 0.65, -TIME * drift_speed * 0.35));
	float mist_n = smoothstep(0.24, 0.80, n1 * 0.62 + n2 * 0.38);

	// Soft depth contact fade so hills/trees dissolve smoothly into mist
	float raw_depth = texture(depth_texture, SCREEN_UV).x;
	float soft_depth = 1.0;
	if (raw_depth > 0.00001) {
		vec4 view_pos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_depth, 1.0);
		view_pos.xyz /= view_pos.w;
		float dz = max(0.0, (-view_pos.z) - (-VERTEX.z));
		soft_depth = smoothstep(0.0, 6.5, dz);
	}

	float a = clamp(edge_fade * mist_n * soft_depth * opacity, 0.0, 0.65);
	ALBEDO = mist_color;
	ALPHA = a;
}
