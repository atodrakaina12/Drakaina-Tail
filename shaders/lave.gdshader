shader_type spatial;
// Lave : croûte sombre qui dérive, fissures incandescentes.
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
varying vec3 p;
float n1(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 43758.5); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = p.xz * 1.3 + TIME * 0.03;
	float a = n1(u + 2.0 * vec2(n1(u * 1.7 + TIME * 0.05), n1(u * 1.7 + 9.0)));
	float b = abs(n1(u * 2.6 + a * 2.0) - 0.5) * 2.0;
	float chaud = pow(1.0 - b, 5.0) * 1.3 + smoothstep(0.55, 0.9, a) * 0.8;
	ALBEDO = vec3(0.03, 0.02, 0.02); ROUGHNESS = 0.8;
	EMISSION = mix(vec3(0.5, 0.03, 0.0), vec3(1.0, 0.55, 0.12), clamp(chaud, 0.0, 1.0)) * (0.15 + 3.2 * chaud);
}
