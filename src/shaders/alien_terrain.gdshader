shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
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
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base_col = COLOR.rgb;

	// World-space procedural micro-grain rock noise to break up flat shading
	float n1 = value_noise(v_world_pos.xz * 0.45);
	float n2 = value_noise(v_world_pos.xz * 1.9 + vec2(17.3, 9.1));
	float grain = (n1 * 0.65 + n2 * 0.35) - 0.5;
	vec3 col = base_col * (1.0 + grain * 0.24);

	// Subtle topographic contour lines every 1.2m of elevation
	float contour_phase = abs(fract(v_world_pos.y / 1.2) - 0.5);
	float contour = 1.0 - smoothstep(0.015, 0.045, contour_phase);
	float hill_mask = smoothstep(0.08, 0.35, abs(v_world_pos.y));
	col = mix(col, col + vec3(0.06, 0.14, 0.18), contour * hill_mask * 0.35);

	// Faint sci-fi tactical coordinate grid shimmer on flat landing/deposit pads
	vec2 g_dist = abs(fract(v_world_pos.xz * 0.5) - 0.5);
	float grid_line = 1.0 - smoothstep(0.012, 0.032, min(g_dist.x, g_dist.y));
	float pad_mask = 1.0 - smoothstep(0.02, 0.12, abs(v_world_pos.y));
	col += vec3(0.05, 0.16, 0.22) * grid_line * pad_mask * 0.4;

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(0.86 - grain * 0.12, 0.72, 0.96);
	METALLIC = 0.12;
}
