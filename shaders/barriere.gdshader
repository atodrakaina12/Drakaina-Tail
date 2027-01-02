shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// La barrière de lumière devant un grand trésor : des runes qui montent lentement dans un voile.
uniform vec3 couleur : source_color = vec3(0.5, 0.7, 1.0);
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 u = vec2(UV.x * 26.0, UV.y * 5.0 + TIME * 0.12);
	vec2 c = floor(u), f = fract(u) - 0.5;
	float k = h1(c), r = 0.0;
	r += step(abs(f.x + (k - 0.5) * 0.3), 0.04) * step(abs(f.y), 0.32);
	r += step(abs(f.y - 0.15 - f.x * (k > 0.5 ? 0.7 : -0.7)), 0.05) * step(abs(f.x), 0.22);
	r += step(abs(length(f - vec2(0.05, -0.1)) - 0.12), 0.03) * step(0.6, k);
	float bord = smoothstep(0.12, 0.0, UV.y) + smoothstep(0.93, 1.0, UV.y);
	ALBEDO = couleur * (0.07 + 0.8 * min(r, 1.0) * step(0.25, k) * (0.6 + 0.4 * sin(TIME * 1.7 + k * 20.0)) + bord * 0.9);
}
