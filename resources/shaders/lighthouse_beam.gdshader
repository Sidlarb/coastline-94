shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never;

uniform vec4 beam_color : source_color = vec4(1.0, 0.86, 0.48, 0.26);

varying float v_along;

void vertex() {
	// CylinderMesh UV.y runs 0.0 (top/+Y near lantern) -> 1.0 (bottom/-Y far tip)
	v_along = UV.y;
}

void fragment() {
	float along_fade = pow(clamp(1.0 - v_along, 0.0, 1.0), 1.35);
	float edge_fade = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.25);
	float alpha = beam_color.a * along_fade * edge_fade;
	ALBEDO = beam_color.rgb * 1.65;
	ALPHA = alpha;
}
