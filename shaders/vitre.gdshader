shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Vitres vues de l'intérieur : la clarté du dehors à travers de petits carreaux, ou un vitrail de couleurs.
uniform vec2 taille = vec2(1.0);
uniform float jour = 1.0;
uniform float vitrail = 0.0;
uniform float graine = 0.0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + graine * 7.0) * 43758.5453); }
void fragment() {
	vec2 m = (UV - 0.5) * taille;
	vec3 ciel = mix(vec3(0.55, 0.72, 0.95), vec3(0.95, 0.9, 0.78), clamp(UV.y * 1.1, 0.0, 1.0));
	ciel = mix(vec3(0.02, 0.03, 0.08), ciel, jour);
	if (vitrail > 0.5) {
		// vitrail : losanges colorés sertis de plomb, une rosace en haut, une bordure
		vec2 q = vec2(m.x + m.y * 0.6, m.x - m.y * 0.6) / 0.34;
		vec2 c = floor(q); vec2 f = abs(fract(q) - 0.5);
		float r = length(vec2(m.x, m.y + taille.y * 0.5 - taille.x * 0.5));
		float a = atan(m.x, m.y + taille.y * 0.5 - taille.x * 0.5);
		float plomb = smoothstep(0.45, 0.47, max(f.x, f.y));
		float k = h1(c);
		if (r < taille.x * 0.42) {
			float s = floor((a + PI) / (TAU / 12.0)); float an = floor(r / (taille.x * 0.14));
			k = h1(vec2(s * mod(an + 1.0, 2.0) + 3.0, an));
			plomb = max(smoothstep(0.46, 0.49, abs(fract((a + PI) / (TAU / 12.0)) - 0.5)), smoothstep(0.44, 0.47, abs(fract(r / (taille.x * 0.14)) - 0.5)));
		}
		vec3 col = k < 0.2 ? vec3(0.9, 0.12, 0.1) : (k < 0.42 ? vec3(0.12, 0.25, 0.95) : (k < 0.6 ? vec3(1.0, 0.72, 0.15) : (k < 0.78 ? vec3(0.1, 0.65, 0.3) : vec3(0.65, 0.2, 0.8))));
		vec2 b = taille * 0.5 - abs(m);
		if (min(b.x, b.y) < 0.09) { col = vec3(1.0, 0.8, 0.35); plomb = smoothstep(0.02, 0.0, abs(min(b.x, b.y) - 0.09)); }
		ALBEDO = mix(col * (0.08 + 0.85 * jour) * (0.75 + 0.5 * h1(c + 3.0)), vec3(0.01), clamp(plomb, 0.0, 1.0));
	} else {
		vec2 n = max(vec2(1.0), floor(taille / vec2(0.34, 0.4)));
		vec2 f = abs(fract(UV * n) - 0.5) / n * taille;
		vec2 d = taille / n * 0.5 - f;
		float bois = 1.0 - smoothstep(0.014, 0.02, min(taille.x / n.x * 0.5 - f.x, taille.y / n.y * 0.5 - f.y));
		vec2 b = taille * 0.5 - abs(m);
		bois = max(bois, 1.0 - smoothstep(0.045, 0.05, min(b.x, b.y)));
		float arbres = smoothstep(0.62, 0.75, UV.y + 0.06 * sin(UV.x * 23.0 + graine * 20.0) + 0.05 * sin(UV.x * 51.0));
		vec3 col = mix(ciel, vec3(0.3, 0.42, 0.22) * (0.08 + 0.92 * jour), arbres * 0.8);
		ALBEDO = mix(col * (0.4 + 1.5 * jour), vec3(0.1, 0.055, 0.03) * (0.2 + 0.8 * jour), bois);
	}
}
