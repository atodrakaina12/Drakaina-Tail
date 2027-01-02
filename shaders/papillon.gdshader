shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Papillon : deux ailes qui battent ; couleur par particule.
varying vec4 c; varying float g;
void vertex() {
	g = fract(float(INSTANCE_ID) * 0.618); c = COLOR;
	float b = sin(TIME * (17.0 + 6.0 * g) + g * 40.0);
	VERTEX.y += abs(VERTEX.x) * (0.3 + b) * 1.1; VERTEX.x *= 1.0 - 0.35 * abs(b);
	VERTEX.y += sin(TIME * 2.3 + g * 30.0) * 0.25; VERTEX.x += sin(TIME * 1.1 + g * 17.0) * 0.3;
}
void fragment() {
	vec2 p = vec2(abs(UV.x - 0.5) * 2.0, UV.y - 0.5);
	float a = length((p - vec2(0.5, -0.17)) * vec2(1.0, 1.9)), b = length((p - vec2(0.38, 0.22)) * vec2(1.25, 2.0));
	float aile = min(a - 0.47, b - 0.36), corps = max(p.x - 0.05, abs(p.y) - 0.3);
	if (min(aile, corps) > 0.0) discard;
	vec3 k = g < 0.3 ? vec3(0.95, 0.9, 0.75) : (g < 0.55 ? vec3(0.9, 0.55, 0.08) : (g < 0.8 ? vec3(0.15, 0.35, 0.85) : vec3(0.95, 0.85, 0.2)));
	ALBEDO = mix(vec3(0.03), k, smoothstep(0.0, -0.1, aile) * step(0.05, p.x)); ROUGHNESS = 1.0;
	EMISSION = ALBEDO * 0.08;
}
