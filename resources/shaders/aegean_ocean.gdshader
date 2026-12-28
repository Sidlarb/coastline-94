shader_type spatial;
render_mode cull_disabled;

uniform vec3 shallow_color : source_color = vec3(0.12, 0.62, 0.60);
uniform vec3 deep_color : source_color = vec3(0.06, 0.22, 0.40);
uniform vec3 foam_color : source_color = vec3(0.98, 0.95, 0.88);
uniform vec3 sun_dir = vec3(-0.55, 0.32, -0.76);
uniform vec3 sun_color : source_color = vec3(1.0, 0.86, 0.60);
uniform vec3 sky_horizon_color : source_color = vec3(0.95, 0.76, 0.56);
uniform vec3 sky_zenith_color : source_color = vec3(0.18, 0.42, 0.72);
uniform float wave_amp : hint_range(0.0, 0.4) = 0.11;
uniform float depth_fade : hint_range(1.0, 24.0) = 10.5;
uniform float foam_depth : hint_range(0.2, 4.0) = 1.25;

uniform sampler2D depth_texture : hint_depth_texture, filter_linear;

varying vec3 v_world_pos;

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w1 = sin(wpos.x * 0.048 + wpos.z * 0.028 + TIME * 0.74);
	float w2 = sin(wpos.x * -0.036 + wpos.z * 0.066 + TIME * 0.58) * 0.55;
	float w3 = sin(wpos.x * 0.095 - wpos.z * 0.082 + TIME * 1.05) * 0.22;
	VERTEX.y += (w1 + w2 + w3) * 0.55 * wave_amp;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 wave_normal_world(vec2 xz, float t, float dist_atten) {
	// Domain-warped 6-layer multi-directional Aegean swell + chop (eliminates straight horizontal striping!)
	vec2 warp = vec2(
		sin(xz.y * 0.073 + xz.x * 0.031 + t * 0.28) * 3.8 + sin(xz.y * 0.14 - xz.x * 0.09 - t * 0.21) * 1.4,
		cos(xz.x * 0.068 - xz.y * 0.042 + t * 0.24) * 3.6 + cos(xz.x * 0.15 + xz.y * 0.11 + t * 0.19) * 1.3
	);
	vec2 w = xz + warp;
	float far_soft = 0.25 + 0.75 * dist_atten;
	float gx = 0.0;
	float gz = 0.0;
	float a1 = w.x * 0.11 + w.y * 0.08 + t * 0.56;
	gx += cos(a1) * 0.015 * far_soft;
	gz += cos(a1) * 0.011 * far_soft;
	float a2 = w.x * -0.14 + w.y * 0.17 - t * 0.48;
	gx += cos(a2) * -0.014 * far_soft;
	gz += cos(a2) * 0.018 * far_soft;
	float a3 = w.x * 0.29 - w.y * 0.23 + t * 0.82;
	gx += cos(a3) * 0.013 * dist_atten;
	gz += cos(a3) * -0.010 * dist_atten;
	float a4 = w.x * 0.61 + w.y * 0.49 - t * 1.10;
	gx += cos(a4) * 0.010 * dist_atten;
	gz += cos(a4) * 0.008 * dist_atten;
	float a5 = w.x * -1.18 + w.y * 0.94 + t * 1.42;
	gx += cos(a5) * 0.006 * dist_atten;
	gz += cos(a5) * -0.005 * dist_atten;
	float a6 = w.x * 2.05 - w.y * 1.62 - t * 1.85;
	gx += cos(a6) * 0.004 * dist_atten;
	gz += cos(a6) * 0.003 * dist_atten;
	return normalize(vec3(-gx, 1.0, -gz));
}

void fragment() {
	float cam_dist = length(v_world_pos.xz - CAMERA_POSITION_WORLD.xz);
	float dist_atten = 1.0 - smoothstep(140.0, 720.0, cam_dist);
	vec3 world_n = wave_normal_world(v_world_pos.xz, TIME, max(dist_atten, 0.15));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);

	// Reverse-Z depth guard: NEVER emit shoreline foam where depth buffer hits empty sky!
	float raw_depth = texture(depth_texture, SCREEN_UV).x;
	float water_depth = 80.0;
	bool has_bed = (raw_depth > 0.00001);
	if (has_bed) {
		vec4 view_pos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_depth, 1.0);
		view_pos.xyz /= view_pos.w;
		water_depth = max(0.0, (-view_pos.z) - (-VERTEX.z));
	}

	float depth_t = smoothstep(0.0, depth_fade, water_depth);
	vec3 base_col = mix(shallow_color, deep_color, pow(depth_t, 0.72));

	// Sky Fresnel reflection synced to live sky shader palette
	vec3 world_view = normalize(v_world_pos - CAMERA_POSITION_WORLD);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.2);
	vec3 refl_dir = reflect(world_view, world_n);
	float hor_t = smoothstep(-0.04, 0.56, refl_dir.y);
	vec3 sky_refl = mix(sky_horizon_color, sky_zenith_color, hor_t);
	base_col = mix(base_col, sky_refl, clamp(0.16 + fresnel * 0.70, 0.0, 0.86));

	// Broad + crisp golden sun glitter road across the sea
	vec3 s_dir = normalize(sun_dir);
	vec3 h_vec = normalize(s_dir + (-world_view));
	float ndh = max(dot(world_n, h_vec), 0.0);
	float sun_broad = pow(ndh, 28.0) * 0.34;
	float sun_sparkle = pow(ndh, 220.0) * 1.25;
	base_col += sun_color * (sun_broad + sun_sparkle) * max(0.0, sign(s_dir.y + 0.05));

	// Shoreline contact rim & gentle breathing surf lap (suppressed in distance & sky edges!)
	float foam_mask = 0.0;
	if (has_bed && cam_dist < 380.0 && water_depth > 0.02) {
		float shore_aa = smoothstep(0.02, 0.18, water_depth);
		float contact_foam = (1.0 - smoothstep(0.14, 0.56, water_depth)) * shore_aa;
		float lap_noise = sin(v_world_pos.x * 0.14 + v_world_pos.z * 0.11) * 0.55;
		float lap_wave = sin(water_depth * 4.8 - TIME * 1.25 + lap_noise);
		float lap_band = smoothstep(0.70, 0.94, lap_wave) * (1.0 - smoothstep(0.18, foam_depth, water_depth)) * shore_aa;
		float foam_dist_fade = 1.0 - smoothstep(160.0, 380.0, cam_dist);
		foam_mask = clamp(max(contact_foam * 0.82, lap_band * 0.52) * foam_dist_fade, 0.0, 1.0);
		base_col = mix(base_col, foam_color, foam_mask);
	}

	// Smooth horizon atmospheric blend so ocean never ends in a sharp line or white dash
	float horizon_blend = smoothstep(650.0, 1950.0, cam_dist);
	base_col = mix(base_col, sky_horizon_color, horizon_blend);

	ALBEDO = clamp(base_col, vec3(0.02), vec3(1.2));
	ROUGHNESS = mix(0.07, 0.70, foam_mask);
	SPECULAR = 0.80;
	METALLIC = 0.06;
	ALPHA = clamp(mix(0.56 + water_depth * 0.14 + fresnel * 0.28 + foam_mask * 0.36, 1.0, horizon_blend), 0.56, 0.99);
}
