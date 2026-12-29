shader_type spatial;
render_mode blend_mix, unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

// Sis V2 (Paket A): Firewatch / BotW-inspired Atmospheric Aerial Perspective (Reverse-Z safe).
// Features camera/road-relative height valley pooling, breathing 2D mist wisps,
// S-exponential distance clarity, Sky3D horizon color blending, and elevation-angle sky feathering.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 fog_near_color : source_color = vec3(0.74, 0.84, 0.88);
uniform vec3 fog_mid_color : source_color = vec3(0.38, 0.56, 0.78);
uniform vec3 fog_far_color : source_color = vec3(0.28, 0.34, 0.58);
uniform vec3 sky_horizon_color : source_color = vec3(0.76, 0.82, 0.88);
uniform vec3 sun_color : source_color = vec3(1.0, 0.82, 0.54);
uniform vec3 sun_dir = vec3(-0.55, 0.32, -0.76);
uniform float fog_start : hint_range(5.0, 180.0) = 62.0;
uniform float fog_end : hint_range(180.0, 1800.0) = 1100.0;
uniform float fog_strength : hint_range(0.0, 0.90) = 0.44;
uniform float base_y = 0.0;
uniform float height_top : hint_range(-20.0, 160.0) = 42.0;
uniform float height_falloff : hint_range(0.0, 1.0) = 0.55;
uniform float valley_strength : hint_range(0.0, 1.0) = 0.45;
uniform float sky_feather : hint_range(0.0, 1.0) = 0.55;
uniform float sun_scatter : hint_range(0.0, 1.0) = 0.32;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float raw_depth = texture(depth_texture, SCREEN_UV).x;
	// Godot 4 Reverse-Z sky guard + disabled night skip
	if (raw_depth <= 0.00001 || fog_strength <= 0.002) {
		discard;
	}
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_depth, 1.0);
	view_pos.xyz /= view_pos.w;
	float dist = length(view_pos.xyz);
	if (dist <= fog_start) {
		discard;
	}

	vec3 world_pos = (INV_VIEW_MATRIX * vec4(view_pos.xyz, 1.0)).xyz;
	vec3 world_ray = normalize(world_pos - CAMERA_POSITION_WORLD);

	// Smooth S-exponential curve: foreground trees stay razor-sharp, depth builds cleanly beyond 100m
	float t = clamp((dist - fog_start) / max(fog_end - fog_start, 1.0), 0.0, 1.0);
	float d_curve = pow(t, 1.48);

	// 3-stop aerial ramp melting seamlessly into Sky3D horizon color
	vec3 far_blended = mix(fog_far_color, sky_horizon_color, 0.58);
	vec3 grad_col = (t < 0.44)
		? mix(fog_near_color, fog_mid_color, smoothstep(0.0, 0.44, t))
		: mix(fog_mid_color, far_blended, smoothstep(0.44, 1.0, t));

	// Tighter, cleaner directional Mie glow around sun disk (no full-screen orange wash)
	float sun_dot = max(dot(world_ray, normalize(sun_dir)), 0.0);
	float mie = pow(sun_dot, 7.0) * sun_scatter * smoothstep(0.08, 0.72, t);
	grad_col = mix(grad_col, mix(grad_col, sun_color, 0.72), clamp(mie, 0.0, 0.46));

	// Camera/road-relative valley pooling + subtle breathing drifting wisps
	float rel_y = world_pos.y - base_y;
	vec2 w_uv = world_pos.xz * 0.0085 + vec2(TIME * 0.014, TIME * 0.008);
	float wisp = vnoise2(w_uv) * 0.65 + vnoise2(w_uv * 2.13 + vec2(4.7, -3.1)) * 0.35;
	float low_pool = 1.0 + valley_strength * 0.35 * (1.0 - smoothstep(-18.0, 10.0, rel_y)) * (0.84 + 0.32 * wisp);
	float high_thin = mix(1.0, 1.0 - height_falloff * 0.52, smoothstep(8.0, 58.0, rel_y));
	float h_mult = low_pool * high_thin;

	// Elevation-angle sky feathering prevents harsh treetop-vs-clear-sky sticker boundary
	float up_feather = mix(1.0, 1.0 - sky_feather, smoothstep(0.03, 0.30, world_ray.y));
	// Keep stylized distant mountain silhouette ring readable
	float hor_guard = mix(1.0, 0.38, smoothstep(1700.0, 2150.0, dist));
	float alpha = clamp(d_curve * fog_strength * h_mult * up_feather * hor_guard, 0.0, 0.74);

	ALBEDO = grad_col;
	ALPHA = alpha;
}
