shader_type spatial;
render_mode cull_disabled;

// Stylized sky-bird wing-flapping shader for Coastline '94 Living Nature.
// Flaps wings symmetrically along +/-X using INSTANCE_CUSTOM.x (phase) and
// INSTANCE_CUSTOM.y (glide-vs-flap amplitude), with subtle wing-tip flex.

uniform vec3 albedo_color : source_color = vec3(0.92, 0.92, 0.90);
uniform float wing_half_span : hint_range(0.10, 1.25) = 0.55;
uniform float max_flap_height : hint_range(0.05, 0.85) = 0.34;
uniform float glide_dihedral : hint_range(0.0, 0.20) = 0.055;
uniform float body_bob : hint_range(0.0, 0.12) = 0.032;
uniform float sun_backlight_scale : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	float wing_abs = abs(VERTEX.x);
	float span_n = max(wing_half_span, 0.10);
	float wing_mask = smoothstep(min(0.06, span_n * 0.16), span_n, wing_abs);
	float tip_mask = smoothstep(span_n * 0.50, span_n * 1.15, wing_abs);
	float phase = INSTANCE_CUSTOM.x;
	float flap_amp = clamp(INSTANCE_CUSTOM.y, 0.0, 1.25);

	float flap_wave = sin(phase);
	float tip_flex = sin(phase - 0.65) * 0.28;
	float lift = (flap_wave * wing_mask + tip_flex * tip_mask) * flap_amp * max_flap_height;
	float dihedral = wing_mask * glide_dihedral * (1.0 - clamp(flap_amp, 0.0, 1.0));

	VERTEX.y += lift + dihedral;
	VERTEX.y -= flap_wave * body_bob * flap_amp * (1.0 - wing_mask);
	VERTEX.x *= 1.0 - abs(flap_wave) * 0.09 * clamp(flap_amp, 0.0, 1.0) * wing_mask;
}

void fragment() {
	ALBEDO = clamp(albedo_color, vec3(0.03), vec3(0.96));
	ROUGHNESS = 0.86;
	SPECULAR = 0.14;
	METALLIC = 0.0;
}

void light() {
	float inv_pi = 0.318309886;
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		// Soft wrapped daylight shading so soaring silhouettes read crisply from below
		float wrap_diff = clamp((ndl + 0.36) / 1.36, 0.0, 1.0);
		vec3 lit = ALBEDO * LIGHT_COLOR * wrap_diff * ATTENUATION * inv_pi * 0.96;
		if (sun_backlight_scale > 0.005) {
			float back_dot = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 2.5);
			lit += ALBEDO * LIGHT_COLOR * back_dot * 0.16 * sun_backlight_scale * ATTENUATION * inv_pi;
		}
		DIFFUSE_LIGHT += lit;
	} else {
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * max(ndl, 0.0) * ATTENUATION * inv_pi;
	}
}
