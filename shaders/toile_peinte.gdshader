shader_type spatial;
// Un petit tableau peint : ciel, montagnes, collines, parfois un lac ou un soleil couchant ; coups de pinceau.
uniform float graine = 0.0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + graine) * 43758.5453); }
float n1(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + 1.0), f.x), f.y); }
void fragment() {
	vec2 u = vec2(UV.x, 1.0 - UV.y);
	u += (vec2(n1(UV * 40.0), n1(UV * 40.0 + 9.0)) - 0.5) * 0.02;
	float soir = h1(vec2(1.0)), eau = step(0.5, h1(vec2(2.0)));
	vec3 col = mix(mix(vec3(0.85, 0.8, 0.65), vec3(0.95, 0.55, 0.25), soir), mix(vec3(0.25, 0.45, 0.7), vec3(0.3, 0.2, 0.4), soir), smoothstep(0.35, 1.0, u.y));
	col = mix(col, vec3(1.0, 0.9, 0.6), smoothstep(0.07, 0.05, length((u - vec2(0.3 + 0.4 * h1(vec2(3.0)), 0.72)) * vec2(1.4, 1.0))));
	float m = 0.45 + 0.3 * n1(vec2(u.x * 3.0, 1.0)) + 0.1 * n1(vec2(u.x * 11.0, 4.0));
	if (u.y < m) col = mix(vec3(0.35, 0.4, 0.5), vec3(0.9), smoothstep(0.1, 0.02, m - u.y) * step(0.58, m));
	float c = 0.28 + 0.16 * n1(vec2(u.x * 2.5, 7.0));
	if (u.y < c) col = mix(vec3(0.16, 0.28, 0.12), vec3(0.4, 0.45, 0.18), n1(u * 9.0));
	if (eau > 0.5 && u.y < 0.2 + 0.03 * n1(vec2(u.x * 6.0, 2.0))) col = mix(vec3(0.15, 0.3, 0.42), vec3(0.6, 0.65, 0.6), n1(vec2(u.x * 5.0, u.y * 60.0)) * 0.6);
	ALBEDO = pow(col * (0.82 + 0.3 * n1(UV * vec2(60.0, 130.0))), vec3(1.7));
	ROUGHNESS = 0.55;
}
