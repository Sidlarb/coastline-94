shader_type spatial;
render_mode blend_mix, unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

// Pack 16B: Firewatch-inspired multi-color depth-gradient atmospheric fog (Reverse-Z safe).
// Maps view distance onto near -> mid -> far color ramp with sun Mie scatter and soft valley pooling.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 fog_near_color : source_color = vec3(0.74, 0.84, 0.88);
uniform vec3 fog_mid_color : source_color = vec3(0.38, 0.56, 0.78);
uniform vec3 fog_far_color : source_color = vec3(0.28, 0.34, 0.58);
uniform vec3 sun_color : source_color = vec3(1.0, 0.82, 0.54);
uniform vec3 sun_dir = vec3(-0.55, 0.32, -0.76);
uniform float fog_start : hint_range(5.0, 150.0) = 36.0;
uniform float fog_end : hint_range(180.0, 1600.0) = 880.0;
uniform float fog_strength : hint_range(0.0, 0.90) = 0.56;
uniform float height_top : hint_range(-20.0, 160.0) = 42.0;
uniform float height_falloff : hint_range(0.0, 1.0) = 0.38;
uniform float sun_scatter : hint_range(0.0, 1.0) = 0.42;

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

	float t = clamp((dist - fog_start) / max(fog_end - fog_start, 1.0), 0.0, 1.0);
	vec3 grad_col = (t < 0.42)
		? mix(fog_near_color, fog_mid_color, smoothstep(0.0, 0.42, t))
		: mix(fog_mid_color, fog_far_color, smoothstep(0.42, 1.0, t));

	// Directional golden sun in-scattering into atmospheric haze
	float sun_dot = max(dot(world_ray, normalize(sun_dir)), 0.0);
	float mie = pow(sun_dot, 4.5) * sun_scatter * smoothstep(0.05, 0.65, t);
	grad_col = mix(grad_col, mix(grad_col, sun_color, 0.78), clamp(mie, 0.0, 0.75));

	// Soft height pooling (valleys hold richer colored mist, peaks stay crisp)
	float h_t = 1.0 - smoothstep(height_top - 34.0, height_top + 28.0, world_pos.y);
	float h_mult = mix(1.0 - height_falloff * 0.45, 1.0 + height_falloff * 0.35, h_t);
	// Keep stylized horizon mountain ring readable
	float hor_guard = mix(1.0, 0.35, smoothstep(1700.0, 2150.0, dist));
	float alpha = clamp(pow(t, 0.82) * fog_strength * h_mult * hor_guard, 0.0, 0.82);

	ALBEDO = grad_col;
	ALPHA = alpha;
}
