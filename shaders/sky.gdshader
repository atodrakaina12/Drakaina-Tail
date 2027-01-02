shader_type sky;
render_mode use_half_res_pass;
// Le ciel de Fiora.
// Atmosphère calculée comme la vraie : diffusion de Rayleigh (le bleu), de Mie (le blanc de la brume,
// le halo du soleil) et absorption de l'ozone (le bleu profond du crépuscule) le long du regard,
// éclairée par le soleil à travers l'atmosphère : midi bleu, horizon pâle, couchant orange et rouge.
// Nuages en volume (une couche de cumulus parcourue à petits pas, éclairée à travers elle-même,
// liseré argenté à contre-jour) et voile de cirrus en altitude. La nuit : lune, étoiles, Voie lactée.
// Le calcul lourd (atmosphère, nuages) se fait à demi-résolution ; soleil, lune et étoiles à pleine.

uniform sampler2D nuages_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(0.0, 0.7, 0.7);
uniform vec3 sun_col = vec3(1.0);              // lumière du soleil arrivant au sol (couleur × intensité)
uniform vec3 moon_dir = vec3(0.3, 0.6, -0.7);
uniform float nuit = 0.0;                      // 0 jour, 1 nuit noire
uniform float couverture = 0.45;               // 0 ciel clair, 1 couvert
uniform vec2 vent = vec2(0.0);                 // déplacement des nuages (m)
uniform vec3 balance = vec3(1.0);              // balance des blancs (soleil de midi blanc)
uniform vec3 ciel_haut = vec3(0.1, 0.2, 0.45);  // lumière du ciel venant d'en haut (pour éclairer les nuages)
uniform int pas_nuages = 18;                  // pas de calcul dans la couche de nuages (selon la qualité)

const float RE = 6360000.0;
const float RA = 6420000.0;
const vec3 BR = vec3(5.802e-6, 13.558e-6, 33.1e-6);
const float BM = 7.0e-6;
const float HR = 8000.0;
const float HM = 1200.0;
const vec3 OZ = vec3(2.6e-6, 7.524e-6, 0.34e-6);
const float SOLEIL = 22.0;
const float NUAGE_BAS = 2100.0;
const float NUAGE_HAUT = 3400.0;

vec2 sphere(vec3 ro, vec3 rd, float r) {
	float b = dot(ro, rd);
	float c = dot(ro, ro) - r * r;
	float h = b * b - c;
	if (h < 0.0) return vec2(-1.0);
	h = sqrt(h);
	return vec2(-b - h, -b + h);
}
vec3 dens(float y) {
	return vec3(exp(-y / HR), exp(-y / HM), max(0.0, 1.0 - abs(y - 25000.0) / 15000.0));
}
vec3 ext(vec3 od) {
	return exp(-(BR * od.x + BM * 1.11 * od.y + OZ * od.z));
}
vec3 vers_soleil(vec3 p, vec3 s) {
	if (sphere(p, s, RE).x > 0.0) return vec3(0.0);
	float L = sphere(p, s, RA).y;
	vec3 od = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		float a = float(i) / 5.0, b = float(i + 1) / 5.0;
		float t0 = a * a * L, t1 = b * b * L;
		od += dens(max(length(p + s * (t0 + t1) * 0.5) - RE, 0.0)) * (t1 - t0);
	}
	return ext(od);
}
// lumière diffusée par l'atmosphère le long du regard rd, éclairée depuis s ; trans : ce qui passe
vec3 atmosphere(vec3 rd, vec3 s, float alt, int n, out vec3 trans) {
	vec3 ro = vec3(0.0, RE + alt, 0.0);
	float tmax = sphere(ro, rd, RA).y;
	float tg = sphere(ro, rd, RE).x;
	if (tg > 0.0) tmax = tg;
	float mu = dot(rd, s);
	float pr = 3.0 / (16.0 * PI) * (1.0 + mu * mu);
	float g = 0.76;
	float pm = 3.0 / (8.0 * PI) * ((1.0 - g * g) * (1.0 + mu * mu)) / ((2.0 + g * g) * pow(1.0 + g * g - 2.0 * g * mu, 1.5));
	vec3 od = vec3(0.0);
	vec3 sr = vec3(0.0), sm = vec3(0.0);
	for (int i = 0; i < n; i++) {
		float a = float(i) / float(n), b = float(i + 1) / float(n);
		float t0 = a * a * tmax, t1 = b * b * tmax;
		vec3 p = ro + rd * (t0 + t1) * 0.5;
		vec3 dd = dens(max(length(p) - RE, 0.0)) * (t1 - t0);
		od += dd * 0.5;
		vec3 T = ext(od) * vers_soleil(p, s);
		od += dd * 0.5;
		sr += T * dd.x;
		sm += T * dd.y;
	}
	trans = ext(od);
	return (sr * BR * pr + sm * BM * pm) * SOLEIL;
}
float hg(float mu, float g) {
	return (1.0 - g * g) / (4.0 * PI * pow(1.0 + g * g - 2.0 * g * mu, 1.5));
}
float h13(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
// densité des nuages au point p (m, la caméra au-dessus de l'origine)
float nuage(vec3 p, float detail) {
	vec2 w = p.xz + vent;
	float hf = clamp((p.y - NUAGE_BAS) / (NUAGE_HAUT - NUAGE_BAS), 0.0, 1.0);
	vec4 a = textureLod(nuages_tex, w / 52000.0, 0.0);
	vec4 b = textureLod(nuages_tex, w / 7800.0 + vec2(hf * 0.06, hf * 0.03), 0.0);
	// deuxième lecture, tournée et à une autre échelle : pas de motif qui se répète
	vec2 wr = vec2(w.x * 0.766 - w.y * 0.643, w.x * 0.643 + w.y * 0.766);
	vec4 b2 = textureLod(nuages_tex, wr / 12700.0 + vec2(0.37, 0.61) + vec2(hf * 0.04, -hf * 0.05), 0.0);
	float cov = clamp(couverture * 1.25 - 0.15 + (a.a - 0.5) * 0.55, 0.0, 1.0);
	// bas plat, sommets ronds ; plus la couverture est forte, plus les nuages sont épais
	float profil = smoothstep(0.0, 0.08, hf) * smoothstep(1.0, mix(0.35, 0.75, cov), hf);
	float base = (b.r * 0.6 + b2.r * 0.4) * 1.08 * profil;
	float d = clamp((base - (1.0 - cov)) / max(cov, 0.05), 0.0, 1.0);
	if (detail > 0.5 && d > 0.0) {
		float e = textureLod(nuages_tex, w / 1700.0 + vec2(hf * 0.21, -hf * 0.13), 0.0).g;
		d = clamp(d - (1.0 - e) * 0.32 * (1.0 - d), 0.0, 1.0);
	}
	return d;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 s = normalize(sun_dir);
	float alt = clamp(POSITION.y, 0.0, 3000.0) + 50.0;
	if (AT_HALF_RES_PASS || AT_CUBEMAP_PASS) {
		// ------------------------------------------------ atmosphère
		vec3 dv = d;
		if (dv.y < 0.0) dv.y *= 0.25;            // sous l'horizon : on prolonge doucement le bas du ciel
		dv = normalize(dv);
		vec3 tv;
		vec3 col = atmosphere(dv, s, alt, AT_CUBEMAP_PASS ? 10 : 14, tv) * balance;
		// diffusion multiple (le ciel éclaire le ciel) : un peu de bleu dans l'heure bleue
		float e = s.y;
		col += vec3(0.010, 0.018, 0.040) * smoothstep(-0.2, 0.0, e) * (1.0 - smoothstep(0.05, 0.25, e));
		// nuit : faible lueur du ciel, un peu plus claire vers l'horizon, et ciel éclairé par la lune
		vec3 mnd = normalize(moon_dir);
		float mlum = smoothstep(-0.05, 0.2, mnd.y);
		vec3 night_sky = vec3(0.0012, 0.0018, 0.0035) * (1.0 + 2.0 * pow(1.0 - max(dv.y, 0.0), 4.0));
		night_sky += vec3(0.004, 0.006, 0.011) * mlum * (0.6 + 0.4 * pow(max(dot(dv, mnd), 0.0), 3.0));
		col += night_sky * nuit;
		// sol au loin (sous l'horizon) : un peu plus sombre
		if (d.y < 0.0) col *= mix(1.0, 0.55, smoothstep(0.0, -0.25, d.y));
		// ------------------------------------------------ nuages
		float tc = 1.0;
		if (d.y > 0.015) {
			float t0 = max((NUAGE_BAS - POSITION.y) / d.y, 0.0);
			float t1 = (NUAGE_HAUT - POSITION.y) / d.y;
			float tfar = 60000.0;
			if (t0 < tfar && t1 > 0.0) {
				t1 = min(t1, t0 + 9000.0);
				int n = AT_CUBEMAP_PASS ? 8 : pas_nuages;
				float ds = (t1 - t0) / float(n);
				float j = AT_CUBEMAP_PASS ? 0.5 : fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) * 0.6 + 0.2   /* décalage régulier et fixe : pas de grain qui grouille */;
				vec3 sunc = sun_col * balance;
				vec3 moonc = vec3(0.012, 0.014, 0.02) * mlum * nuit;
				vec3 amb_top = ciel_haut;
				vec3 amb_bot = amb_top * 0.35 + col * 0.15;
				float mu = dot(d, s);
				float ph = mix(hg(mu, 0.6), hg(mu, -0.25), 0.35) * 4.0 * PI;
				vec3 L = vec3(0.0);
				float T = 1.0;
				for (int i = 0; i < 64; i++) {
					if (i >= n || T < 0.02) break;
					float t = t0 + (float(i) + j) * ds;
					vec3 p = POSITION + d * t;
					float de = nuage(p, AT_CUBEMAP_PASS ? 0.0 : 1.0);
					if (de < 0.003) continue;
					// lumière qui traverse le nuage jusqu'ici
					float od = 0.0;
					for (int k = 1; k <= 3; k++) {
						vec3 q = p + s * (float(k * k) * 110.0);
						od += nuage(q, 0.0) * float(2 * k - 1) * 110.0;
					}
					float sig = 0.022;
					float tau = sig * od;
					float tl = exp(-tau);
					float powder = 1.0 - exp(-tau * 2.0 - 0.3);
					// lumière diffusée de goutte en goutte : elle traverse même les nuages épais (gris, pas bleus)
					float ms = 0.32 / (1.0 + 0.11 * tau);
					float hf = clamp((p.y - NUAGE_BAS) / (NUAGE_HAUT - NUAGE_BAS), 0.0, 1.0);
					vec3 S = sunc * (tl * ph * mix(1.0, powder, 0.5) * 0.9 + ms * mix(0.55, 1.0, hf))
						+ mix(amb_bot, amb_top, hf) + moonc * (tl + ms);
					float a = exp(-sig * de * ds);
					L += T * S * (1.0 - a);
					T *= a;
				}
				// au loin, les nuages se fondent dans la brume de l'horizon
				float far = 1.0 - exp(-t0 / 28000.0);
				float keep = 1.0 - far * 0.85;
				col = col * mix(1.0, T, keep) + L * keep;
				tc = mix(1.0, T, keep);
			}
			// voile de cirrus en altitude (8 km)
			vec2 cu = (POSITION.xz + vent * 1.6 + d.xz * ((8000.0 - POSITION.y) / d.y)) / 26000.0;
			float ci = textureLod(nuages_tex, cu * vec2(1.0, 3.0), 0.0).g * textureLod(nuages_tex, cu * 0.37 + 0.2, 0.0).a;
			ci = smoothstep(0.28, 0.6, ci) * 0.35 * smoothstep(0.015, 0.12, d.y) * (0.4 + couverture);
			vec3 cic = (sun_col * balance * 0.35 * (0.7 + 0.6 * pow(max(dot(d, s), 0.0), 6.0)) + col * 0.6);
			col = mix(col, cic, ci * tc);
		}
		COLOR = col;
		ALPHA = tc;
	} else {
		vec3 col = HALF_RES_COLOR.rgb;
		float tc = HALF_RES_COLOR.a;
		// soleil (disque assombri sur le bord) caché par les nuages
		float mu = dot(d, s);
		float r = acos(clamp(mu, -1.0, 1.0));
		float disk = 1.0 - smoothstep(0.0042, 0.0048, r);
		float limb = 1.0 - 0.45 * pow(clamp(r / 0.0048, 0.0, 1.0), 2.0);
		col += sun_col * balance * disk * limb * 60.0 * tc;
		// lune et étoiles
		vec3 mnd = normalize(moon_dir);
		float mr = acos(clamp(dot(d, mnd), -1.0, 1.0));
		if (mr < 0.012) {
			vec3 tp = normalize(cross(mnd, vec3(0.0, 1.0, 0.0)));
			vec3 bp = cross(tp, mnd);
			vec2 lp = vec2(dot(d - mnd, tp), dot(d - mnd, bp)) / 0.0105;
			float mare = textureLod(nuages_tex, lp * 0.18 + 0.3, 0.0).r;
			float m = (1.0 - smoothstep(0.0095, 0.0105, mr)) * (0.75 + 0.25 * mare);
			col = mix(col, vec3(0.62, 0.64, 0.68) * 0.9, m * tc * smoothstep(-0.03, 0.03, mnd.y));
		}
		col += vec3(0.05, 0.055, 0.07) * pow(max(dot(d, mnd), 0.0), 900.0) * nuit * tc;
		if (nuit > 0.01 && d.y > 0.0) {
			// étoiles : une par case d'une grille sur le ciel, à une place et un éclat au hasard
			// Voie lactée : une bande pâle et nuageuse, avec des lignes sombres
			vec3 mw = normalize(vec3(0.35, 0.45, 0.82));
			float band = exp(-pow(dot(d, mw), 2.0) * 22.0);
			// (quelques milliers d'étoiles visibles, rares les brillantes, plus nombreuses dans la Voie lactée)
			vec3 g = d * 260.0;
			vec3 c = floor(g);
			float h = h13(c);
			vec3 sp = c + vec3(h13(c + 1.7), h13(c + 5.3), h13(c + 9.1));
			float dd = length(g - sp);
			float r = h13(c + 11.1) / (1.0 + 1.5 * band);
			float mag = r < 0.005 ? pow(h13(c + 3.3), 3.0) : (r < 0.03 ? 0.035 * h13(c + 3.3) : 0.0);
			float star = mag * smoothstep(0.3 + 0.25 * sqrt(mag), 0.0, dd) * (0.75 + 0.25 * sin(TIME * (2.0 + h * 3.0) + h * 40.0));
			vec3 sc = mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.85, 0.65), h13(c + 7.7));
			float nb = textureLod(nuages_tex, vec2(atan(d.x, d.z) * 1.3, d.y * 2.0) * 0.35, 0.0).r;
			float dust = textureLod(nuages_tex, vec2(atan(d.x, d.z) * 2.1, d.y * 3.0) * 0.5 + 0.4, 0.0).g;
			vec3 milky = vec3(0.012, 0.013, 0.018) * band * (0.4 + nb) * (1.0 - smoothstep(0.45, 0.8, dust) * 0.7);
			float vis = smoothstep(0.0, 0.18, d.y) * nuit * tc;
			col += (sc * star * 2.5 + milky) * vis;
		}
		COLOR = col;
	}
}
