shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// Herbe en brins (mode 0 : près, 1 : plus loin, plus grosse), touffes sèches (2), blé (3), roseaux (4).
// Chaque instance est une touffe de brins ; UV.y = hauteur dans le brin (0 au pied, 1 à la pointe).

#include "res://shaders/couvert_commun.gdshaderinc"

uniform int mode = 0;
uniform float taille = 1.0;
varying vec3 vcol;
varying float vh;
varying float vdry;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float d = length(root.xz - lod_center.xz);
	float fade = ring_fade(d);
	float keep = 0.0;
	float hs = 1.0;
	vec3 col = vec3(0.3, 0.45, 0.15);
	float dry = 0.0;
	if (fade > 0.01) {
		vec4 c1 = ctl_at(ctl1, root.xz), c2 = ctl_at(ctl2, root.xz), c3 = ctl_at(ctl3, root.xz), c4 = ctl_at(ctl4, root.xz);
		float sl = ground_slope(root.xz);
		float r = rnd(root.xz, float(mode) * 3.1 + 1.0);
		float moist = c2.a, temp = c3.a, farm = c2.r;
		float nv = textureLod(bruit, root.xz / 3500.0 + vec2(0.11, 0.83), 0.0).r;
		vec2 fi = farm > 0.04 ? field_info(root.xz, nv) : vec2(0.0, 1.0);
		float infield = smoothstep(0.05, 0.3, farm) * fi.y;          // au cœur d'une parcelle
		dry = smoothstep(0.52, 0.26, moist + (noise_at(root.xz, 211.0, 2) - 0.5) * 0.2);
		float cold = smoothstep(0.30, 0.17, temp);
		float g = growable(c1, c2, c4, sl);
		float dens = 0.0;
		if (mode <= 1) {
			dens = g * (1.0 - smoothstep(0.35, 0.7, c1.r) * 0.75) * (1.0 - smoothstep(0.3, 0.6, c2.g));
			// parcelles : pas d'herbe dans le blé ni dans les labours
			dens *= 1.0 - infield * step(1.5, fi.x);
			// clairières et touffes plus ou moins serrées
			float pn = noise_at(root.xz, 23.0, 1);
			dens *= smoothstep(0.12, 0.42, pn + 0.15);
			hs = (0.7 + 0.6 * pn) * mix(1.0, 1.3, smoothstep(0.62, 0.9, moist)) * mix(1.0, 1.2, dry) * mix(1.0, 0.32, cold);
			// cultures vertes : rases et régulières ; prés fauchés près des villes
			if (fi.x > 0.5 && fi.x < 1.5) hs *= mix(1.0, 0.6, infield);
			hs *= mix(1.0, 0.75, smoothstep(0.3, 0.8, farm) * (1.0 - infield));
		} else if (mode == 2) {
			// touffes sèches : steppe, lisière du désert, dunes des plages, alpages
			float savane = smoothstep(0.03, 0.15, c1.b) * smoothstep(0.55, 0.3, c1.b);
			float alpage = smoothstep(0.0, 0.1, sl) * smoothstep(800.0, 1100.0, root.y + 900.0 * (1.0 - temp));
			dens = max(max(dry * 0.45, savane * 0.8), max(c2.g * 0.5 * smoothstep(0.0, 0.08, sl), cold * 0.25));
			dens *= (1.0 - smoothstep(0.25, 0.55, c1.g)) * (1.0 - smoothstep(0.28, 0.4, sl)) * (1.0 - smoothstep(0.12, 0.45, c4.r));
			dens *= 1.0 - infield;
			dens *= smoothstep(0.35, 0.6, noise_at(root.xz, 31.0, 3));
			hs = 0.8 + 0.5 * rnd(root.xz, 9.0);
			dry = max(dry, 0.75);
		} else if (mode == 4) {
			// roseaux : au bord de l'eau calme (lacs, étangs, rivières lentes, marais), pas sur les plages
			float rive = smoothstep(0.78, 0.97, c4.g);
			float peu_profond = smoothstep(0.15, 0.45, c4.r) * (1.0 - smoothstep(0.6, 0.9, c4.r));
			dens = max(rive * 0.9, peu_profond * 0.7) + c2.b * 0.5;
			dens *= 1.0 - smoothstep(0.42, 0.66, c4.r);          // seulement au bord, jamais au milieu de l'eau
			dens *= 1.0 - smoothstep(0.06, 0.16, sl);
			dens *= 1.0 - smoothstep(0.08, 0.3, c2.g);
			dens *= smoothstep(0.18, 0.32, temp) * (1.0 - smoothstep(0.25, 0.5, c1.g)) * (1.0 - smoothstep(0.1, 0.35, c1.b));
			dens *= smoothstep(0.3, 0.55, noise_at(root.xz, 19.0, 2) + 0.1);
			hs = 0.75 + 0.5 * rnd(root.xz, 4.0);
		} else {
			// blé : seulement dans les parcelles de blé
			dens = infield * step(1.5, fi.x) * step(fi.x, 2.5) * g;
			hs = 0.92 + 0.16 * noise_at(root.xz, 17.0, 0);
		}
		// routes : pas d'herbe sur la chaussée (une bande rase au milieu des routes de terre)
		float hr = hors_route(root.xz, mode >= 3 ? 0.9 : 0.15);
		dens *= step(0.05, hr);
		hs *= mix(0.4, 1.0, smoothstep(0.75, 1.0, hr));
		keep = step(r, dens * densite) * step(1e-4, dens * densite) * fade;
		// couleur : vert des prés, paille des steppes, olive du grand nord, un peu de la couleur du sol
		vec3 green = lin(vec3(0.42, 0.54, 0.21)), lush = lin(vec3(0.30, 0.49, 0.15));
		vec3 straw = lin(vec3(0.70, 0.60, 0.33)), tundra = lin(vec3(0.46, 0.46, 0.30));
		col = mix(green, lush, smoothstep(0.6, 0.88, moist));
		col = mix(col, straw, dry);
		col = mix(col, tundra, cold);
		if (mode == 3) col = lin(vec3(0.80, 0.66, 0.34)) * (0.85 + 0.3 * noise_at(root.xz, 9.0, 1));
		if (mode == 4) col = mix(lin(vec3(0.40, 0.50, 0.22)), lin(vec3(0.62, 0.58, 0.32)), noise_at(root.xz, 7.0, 2) * 0.6);
		col = mix(col, macro_at(root.xz), mode >= 3 ? 0.05 : 0.22);
		col *= 0.82 + 0.36 * rnd(root.xz, 7.0);
		// taches d'herbe plus jaune (sol plus sec, herbe en graines)
		col = mix(col, col * vec3(1.25, 1.1, 0.7), smoothstep(0.58, 0.8, noise_at(root.xz, 17.0, 2)) * 0.6 * float(mode < 2));
	}
	vec3 outv = root;
	if (keep > 0.01) {
		float ground = ground_height(root.xz);
		if (ground < 0.35) keep = 0.0;
		vec3 lp = (VERTEX - root) * vec3(1.0, hs * keep, 1.0) * taille;
		float h01 = UV.y;
		float tall = max(lp.y, 0.05);
		float stiff = mode == 3 ? 1.6 : (mode == 4 ? 1.8 : 1.0);
		vec2 off = wind_push(root.xz, h01, tall, stiff) + player_bend(root.xz, ground, h01, tall);
		lp.xz += off;
		lp.y = max(lp.y - length(off) * 0.55 * h01, lp.y * 0.35);
		outv = keep > 0.01 ? root + lp + vec3(0.0, ground, 0.0) : root;
	}
	VERTEX = outv;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.72));
	vcol = col; vh = UV.y; vdry = dry;
}

void fragment() {
	vec3 c = vcol * (0.58 + 0.42 * vh);
	// pointes plus claires (et plus sèches)
	c = mix(c, vcol * vec3(1.18, 1.12, 0.78), smoothstep(0.55, 1.0, vh) * (0.5 + 0.5 * vdry));
	if (mode == 3) c = mix(c, vcol * vec3(1.25, 1.12, 0.75), smoothstep(0.78, 0.9, vh));   // épis
	ALBEDO = c;
	BACKLIGHT = c * 0.6;
	ROUGHNESS = 0.72;
	SPECULAR = 0.3;
	AO = mix(0.6, 1.0, vh);
	AO_LIGHT_AFFECT = 0.5;
}
