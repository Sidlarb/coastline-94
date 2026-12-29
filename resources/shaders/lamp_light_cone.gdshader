shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Soft additive volumetric street-lamp light cone (render_priority = 2).
// UV.y = 0 at top bulb apex, 1 at bottom road skirt.

uniform vec3 cone_color : source_color = vec3(1.0, 0.72, 0.32);
uniform float intensity : hint_range(0.0, 1.5) = 0.0;
uniform float softness : hint_range(0.5, 4.0) = 1.65;

void fragment() {
	if (intensity <= 0.004) {
		discard;
	}
	float v_fade = smoothstep(0.0, 0.10, UV.y) * pow(1.0 - UV.y, 1.75);
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), softness);
	float strength = intensity * v_fade * edge;
	ALBEDO = cone_color * strength;
	ALPHA = clamp(strength, 0.0, 0.85);
}
