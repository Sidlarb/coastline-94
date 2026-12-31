shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

uniform vec3 horizon_color : source_color = vec3(0.92, 0.74, 0.56);
uniform vec3 ridge_color : source_color = vec3(0.42, 0.48, 0.60);
uniform vec3 sun_color : source_color = vec3(1.0, 0.84, 0.56);
uniform vec3 sun_dir = vec3(-0.55, 0.32, -0.76);
uniform float haze_mix : hint_range(0.0, 1.0) = 0.55;
uniform float max_height = 180.0;

varying vec3 v_world_pos;
varying vec3 v_local_pos;
varying float v_height_t;

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height_t = clamp((VERTEX.y + 40.0) / max(max_height, 1.0), 0.0, 1.0);
}

void fragment() {
	// Soft atmospheric ridge shading locked to ring-local coordinates (zero swimming/morphing!)
	float f_tex = sin(v_local_pos.x * 0.0026 + v_local_pos.z * 0.0020) * 0.5
		+ cos(v_local_pos.x * 0.0062 - v_local_pos.z * 0.0048) * 0.3;
	float ridge_t = clamp(v_height_t * 0.88 + f_tex * 0.08, 0.0, 1.0);
	vec3 col = mix(horizon_color, ridge_color, pow(ridge_t, 0.72) * (1.0 - haze_mix * 0.45));

	// Warm sun-side atmospheric rim scatter
	vec3 view_dir = normalize(v_world_pos - CAMERA_POSITION_WORLD);
	float sun_dot = max(dot(view_dir, normalize(sun_dir)), 0.0);
	col += sun_color * pow(sun_dot, 5.0) * 0.24 * max(0.0, sign(sun_dir.y + 0.06));

	// Guarantee bottom blends cleanly into horizon sky with zero hard seam
	float base_fade = smoothstep(0.0, 0.26, v_height_t);
	col = mix(horizon_color, col, base_fade);

	ALBEDO = clamp(col, vec3(0.0012), vec3(1.5));
}
