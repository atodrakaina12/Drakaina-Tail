shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;
// Un oiseau au loin : une silhouette dont les ailes battent, avec des moments de plané.
varying float g;
void vertex() {
	g = fract(float(INSTANCE_ID) * 0.618);
	float plane = smoothstep(-0.2, 0.5, sin(TIME * 0.7 + g * 6.0));
	VERTEX.y += abs(VERTEX.x) * sin(TIME * 8.0 + g * 20.0) * 0.55 * plane + abs(VERTEX.x) * 0.12;
}
void fragment() {
	vec2 p = vec2(abs(UV.x - 0.5) * 2.0, UV.y - 0.5);
	float aile = abs(p.y - 0.18 * p.x * p.x - 0.02) - 0.2 * (1.0 - p.x * 0.85), corps = max(p.x - 0.07, abs(p.y) - 0.45);
	if (min(aile, corps) > 0.0) discard;
	ALBEDO = vec3(0.07, 0.07, 0.085); ROUGHNESS = 1.0;
}
