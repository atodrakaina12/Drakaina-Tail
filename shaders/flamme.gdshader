shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// flammes des torches et des braseros (deux quads croisés, UV : 0..1, UV2.y : graine)

void fragment() {
	float y = clamp(UV.y, 0.0, 1.0), x = abs(UV.x - 0.5) * 2.0;
	float g = UV2.y;
	float fl = 0.78 + 0.22 * sin(TIME * 13.0 + g * 40.0) * sin(TIME * 7.3 + g * 17.0);
	float ondule = 0.08 * sin(TIME * 9.0 + y * 6.0 + g * 9.0) * y;
	float a = smoothstep(0.0, 0.22, (1.0 - y) * 0.95 * fl - abs(x + ondule)) * smoothstep(0.0, 0.12, y);
	ALBEDO = mix(vec3(1.0, 0.78, 0.32), vec3(1.0, 0.22, 0.03), y) * 3.2 * a;
}
