shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Feuille qui tombe en tournoyant.
varying float g;
void vertex() {
	g = fract(float(INSTANCE_ID) * 0.618);
	float a = TIME * (1.2 + g * 1.5) + g * 40.0;
	VERTEX.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.yz;
	VERTEX.x += sin(a * 0.7) * 0.35; VERTEX.z += cos(a * 0.5) * 0.35;
}
void fragment() {
	vec2 p = UV - 0.5;
	if (abs(p.x) > 0.3 * (1.0 - pow(abs(p.y) * 2.0, 1.6))) discard;
	vec3 k = g < 0.35 ? vec3(0.28, 0.36, 0.08) : (g < 0.7 ? vec3(0.5, 0.34, 0.07) : vec3(0.42, 0.18, 0.05));
	ALBEDO = k * (abs(p.x) < 0.02 ? 0.7 : 1.0); ROUGHNESS = 0.9; BACKLIGHT = k * 0.5;
}
