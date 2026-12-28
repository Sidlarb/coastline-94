shader_type spatial;

// 0 = limewash_plaster, 1 = weathered_timber, 2 = stone_masonry, 3 = flagstone_cobble, 4 = painted_trim, 5 = sandstone_rock
uniform int mat_style = 0;
uniform vec3 base_color : source_color = vec3(0.92, 0.90, 0.85);
uniform vec3 alt_color : source_color = vec3(0.76, 0.72, 0.65);
uniform float ao_strength : hint_range(0.0, 0.55) = 0.24;
uniform float rough_base : hint_range(0.15, 0.98) = 0.90;

varying vec3 v_world_pos;
varying vec3 v_world_n;
varying float v_local_y;

float hash21(vec2 p) {
	p = mod(p, 289.0);
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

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

float fbm2(vec2 p) {
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	return 0.62 * gnoise(p) + 0.38 * gnoise(rot * p * 2.15 + vec2(4.3, 7.1));
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local_y = VERTEX.y;
}

void fragment() {
	vec3 wn = abs(v_world_n);
	vec2 tri_uv = v_world_pos.xz;
	if (wn.x > wn.y && wn.x > wn.z) {
		tri_uv = v_world_pos.zy;
	} else if (wn.z > wn.y && wn.z > wn.x) {
		tri_uv = v_world_pos.xy;
	}

	float macro_n = fbm2(tri_uv * 0.42);
	float fine_n = vnoise(tri_uv * 2.8);
	vec3 col = base_color;
	float rough = rough_base;

	if (mat_style == 0) {
		// Sun-weathered limewash stucco plaster with faint damp blotches
		float blotch = (macro_n - 0.5) * 0.12 + (fine_n - 0.5) * 0.045;
		col = mix(base_color, alt_color, smoothstep(0.55, 0.85, macro_n) * 0.25) + vec3(blotch);
	} else if (mat_style == 1) {
		// Weathered timber horizontal/vertical grain planks
		float plank = fract(tri_uv.y * 2.8);
		float seam = 1.0 - smoothstep(0.0, 0.08, min(plank, 1.0 - plank));
		float grain = vnoise(vec2(tri_uv.x * 1.1, tri_uv.y * 9.5));
		col = mix(base_color, alt_color, grain * 0.35 + seam * 0.45);
		col *= (0.94 + macro_n * 0.12);
	} else if (mat_style == 2) {
		// Rural stone masonry courses with warm mortar tint
		float row_f = floor(tri_uv.y * 2.4);
		float rx = tri_uv.x * 1.3 + mod(row_f, 2.0) * 0.5;
		vec2 cell = vec2(fract(rx), fract(tri_uv.y * 2.4));
		float mortar = 1.0 - smoothstep(0.05, 0.11, min(min(cell.x, 1.0 - cell.x), min(cell.y, 1.0 - cell.y)));
		float stone_var = hash21(vec2(floor(rx), row_f));
		vec3 stone_c = mix(base_color, alt_color, stone_var * 0.55 + (fine_n - 0.5) * 0.12);
		col = mix(stone_c, alt_color * 1.08, mortar * 0.60);
	} else if (mat_style == 3) {
		// Flagstone / cobble plaza paving slabs
		float row_f = floor(v_world_pos.z * 0.92);
		float rx = v_world_pos.x * 0.92 + mod(row_f, 2.0) * 0.5;
		vec2 cell = vec2(fract(rx), fract(v_world_pos.z * 0.92));
		float grout = 1.0 - smoothstep(0.04, 0.10, min(min(cell.x, 1.0 - cell.x), min(cell.y, 1.0 - cell.y)));
		float tile_var = hash21(vec2(floor(rx), row_f));
		vec3 slab = mix(base_color, alt_color, tile_var * 0.42 + (macro_n - 0.5) * 0.14);
		col = mix(slab, alt_color * 0.72, grout * 0.55);
	} else if (mat_style == 5) {
		// Soft sandstone/rock strata with zero blocky cell boundaries
		float warp = fbm2(tri_uv * 0.14) * 2.6;
		float band = fbm2(vec2(v_world_pos.y * 0.28 + warp, (v_world_pos.x + v_world_pos.z) * 0.065));
		col = mix(alt_color, base_color, smoothstep(0.24, 0.76, band));
		col += vec3((fine_n - 0.5) * 0.055);
	} else {
		// Painted retro wood/metal trim with gentle sun fading
		col += vec3((macro_n - 0.5) * 0.08 + (fine_n - 0.5) * 0.03);
	}

	// Ground-contact weathering / soft base AO so structures feel physically seated (even with cast_shadow=OFF)
	if (ao_strength > 0.001 && mat_style != 3) {
		float base_dirt = 1.0 - smoothstep(-0.2, 1.35, v_world_pos.y - floor(v_world_pos.y * 0.0 + (v_world_pos.y - v_local_y)));
		float grad = smoothstep(-0.5, 1.6, v_local_y + 1.0);
		col *= mix(1.0 - ao_strength, 1.0, clamp(mix(grad, 1.0 - base_dirt * 0.35, 0.2), 0.0, 1.0));
	}

	ALBEDO = clamp(col, vec3(0.05), vec3(0.94));
	ROUGHNESS = clamp(rough, 0.18, 0.98);
	METALLIC = 0.0;
}
