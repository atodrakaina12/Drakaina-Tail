shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Sol du royaume de Fiora.
// Sommets : relief tous les 8 m lissé en bicubique (même calcul que WD.h0 côté physique).
// Pixels : 16 couches de textures photo (herbe, terre, sous-bois, roche, grès, sable, neige…) choisies
// d'après le climat de la carte (forêt, neige, désert, cultures, plage…), la pente et l'altitude ;
// les 4 plus présentes sont mélangées selon leur relief (transitions naturelles), avec deux échelles
// pour casser les répétitions et une projection sur trois plans pour les falaises. Au loin : la
// couleur de la carte.

uniform sampler2D hmap : filter_nearest, repeat_disable;
uniform sampler2D rug : filter_linear, repeat_disable;       // amplitude du relief rocheux (16 m)
const float RUG_M = 3.0;
uniform float hmin = -180.0;
uniform float hrange = 2780.0;
uniform sampler2D ctl1 : filter_linear_mipmap, repeat_disable;   // forêt, neige, désert, canyon
uniform sampler2D ctl2 : filter_linear_mipmap, repeat_disable;   // cultures, plage, marais, humidité
uniform sampler2D ctl3 : filter_linear_mipmap, repeat_disable;   // résineux, jungle, erg, température
uniform sampler2D macro : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray couches_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray couches_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float taille[16];
uniform float detail_far = 1100.0;
uniform float normal_strength = 1.0;
global uniform vec3 lod_center;    // caméra principale (même valeur pour l'image et les ombres)

const float STEPM = 8.0;
const float HALFW = 16384.0;
const vec2 VOLCAN = vec2(-14025.0, -4850.0);
varying vec3 wpos;

float hf(ivec2 p) {
	return texelFetch(hmap, clamp(p, ivec2(0), ivec2(4096)), 0).r;
}
float cub(float a, float b, float c, float d, float t) {
	return b + 0.5 * t * (c - a + t * (2.0 * a - 5.0 * b + 4.0 * c - d + t * (3.0 * (b - c) + d - a)));
}
float height_at(vec2 xz) {
	vec2 f = (xz + HALFW) / STEPM;
	ivec2 i = ivec2(floor(f));
	vec2 t = f - vec2(i);
	float r0 = cub(hf(i + ivec2(-1, -1)), hf(i + ivec2(0, -1)), hf(i + ivec2(1, -1)), hf(i + ivec2(2, -1)), t.x);
	float r1 = cub(hf(i + ivec2(-1, 0)), hf(i + ivec2(0, 0)), hf(i + ivec2(1, 0)), hf(i + ivec2(2, 0)), t.x);
	float r2 = cub(hf(i + ivec2(-1, 1)), hf(i + ivec2(0, 1)), hf(i + ivec2(1, 1)), hf(i + ivec2(2, 1)), t.x);
	float r3 = cub(hf(i + ivec2(-1, 2)), hf(i + ivec2(0, 2)), hf(i + ivec2(1, 2)), hf(i + ivec2(2, 2)), t.x);
	return hmin + hrange * cub(r0, r1, r2, r3, t.y);
}

float hash2(ivec2 q) {
	uint h = uint(q.x) * 374761393u + uint(q.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = h ^ (h >> 16u);
	return float(h & 65535u) / 32767.5 - 1.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (3.0 - 2.0 * f);
	ivec2 q = ivec2(i);
	float a = hash2(q), b = hash2(q + ivec2(1, 0)), c = hash2(q + ivec2(0, 1)), d = hash2(q + ivec2(1, 1));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}
float rock_amp(vec2 xz) {
	return textureLod(rug, ((xz + HALFW) / 16.0 + 0.5) / 2049.0, 0.0).r * RUG_M;
}
// relief rocheux (même calcul que WD.rock_detail) ; k1, k2 : atténuation des deux octaves
float rock_detail(vec2 xz, float k1, float k2) {
	return 0.65 * k1 * vn(xz / 13.0) + 0.35 * k2 * (1.0 - 2.0 * abs(vn(xz / 4.5 + 37.0)));
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz;
	float S = length(MODEL_MATRIX[0].xyz);
	float hgt = height_at(w.xz);
	float amp = rock_amp(w.xz);
	if (amp > 0.001) {
		// les détails s'effacent avec la distance à la caméra (pas selon le carré) : deux carrés voisins
		// donnent la même hauteur sur leur bord commun, sans fente
		float d = length(w.xz - lod_center.xz);
		hgt += amp * rock_detail(w.xz, 1.0 - smoothstep(180.0, 300.0, d), 1.0 - smoothstep(70.0, 140.0, d));
	}
	if (VERTEX.y < -0.5) hgt -= max(1.5, S * 0.03);     // jupe
	VERTEX.y = hgt;
	wpos = vec3(w.x, hgt, w.z);
}

vec2 gradh(ivec2 p) {
	return vec2(hf(p + ivec2(1, 0)) - hf(p - ivec2(1, 0)), hf(p + ivec2(0, 1)) - hf(p - ivec2(0, 1))) * (hrange / (2.0 * STEPM));
}
vec3 base_normal(vec2 xz) {
	vec2 f = (xz + HALFW) / STEPM;
	ivec2 i = ivec2(floor(f));
	vec2 t = f - vec2(i);
	vec2 g = mix(mix(gradh(i), gradh(i + ivec2(1, 0)), t.x), mix(gradh(i + ivec2(0, 1)), gradh(i + ivec2(1, 1)), t.x), t.y);
	return normalize(vec3(-g.x, 1.0, -g.y));
}

float lat_temp(float v) {
	// même table que la carte : froid au nord, chaud au sud
	if (v < 0.12) return mix(0.05, 0.12, v / 0.12);
	if (v < 0.2) return mix(0.12, 0.26, (v - 0.12) / 0.08);
	if (v < 0.3) return mix(0.26, 0.42, (v - 0.2) / 0.1);
	if (v < 0.5) return mix(0.42, 0.6, (v - 0.3) / 0.2);
	if (v < 0.7) return mix(0.6, 0.76, (v - 0.5) / 0.2);
	if (v < 0.85) return mix(0.76, 0.92, (v - 0.7) / 0.15);
	return mix(0.92, 1.0, (v - 0.85) / 0.15);
}

// une couche vue du dessus, deux échelles mélangées ; normale de détail rendue en (x, z) monde
void layer_top(int k, vec2 xz, float m2, out vec3 alb, out float h, out vec2 dn, out float rough) {
	float s = taille[k];
	vec2 uv1 = xz / s;
	vec2 uv2 = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * xz / (s * 3.3) + vec2(0.31, 0.57);
	vec4 a1 = texture(couches_alb, vec3(uv1, float(k)));
	vec4 n1 = texture(couches_nrm, vec3(uv1, float(k)));
	vec2 t1 = n1.rg * 2.0 - 1.0;
	vec2 d1 = vec2(t1.x, -t1.y);
	if (m2 > 0.01) {
		vec4 a2 = texture(couches_alb, vec3(uv2, float(k)));
		vec4 n2 = texture(couches_nrm, vec3(uv2, float(k)));
		vec2 t2 = n2.rg * 2.0 - 1.0;
		vec2 d2 = vec2(0.8 * t2.x + 0.6 * t2.y, 0.6 * t2.x - 0.8 * t2.y);
		a1 = mix(a1, a2, m2); n1.a = mix(n1.a, n2.a, m2); d1 = mix(d1, d2 * 0.8, m2);
	}
	alb = a1.rgb; h = a1.a; rough = n1.a; dn = d1;
}

// roche des falaises : projection sur trois plans (les strates restent horizontales)
vec4 tri2(sampler2DArray t, vec2 uv, float k, float m2) {
	vec4 a = texture(t, vec3(uv, k));
	vec4 b = texture(t, vec3(uv * 0.31 + vec2(0.37, 0.61), k));
	return mix(a, b, m2);
}
void layer_tri(int k, vec3 p, vec3 n, float m2, out vec3 alb, out float h, out vec3 nw, out float rough) {
	float s = taille[k];
	vec3 bw = pow(abs(n), vec3(4.0));
	bw /= (bw.x + bw.y + bw.z);
	vec4 ax = tri2(couches_alb, vec2(p.z, -p.y) / s, float(k), m2);
	vec4 nx = tri2(couches_nrm, vec2(p.z, -p.y) / s, float(k), m2);
	vec4 az = tri2(couches_alb, vec2(p.x, -p.y) / s, float(k), m2);
	vec4 nz = tri2(couches_nrm, vec2(p.x, -p.y) / s, float(k), m2);
	vec4 ay = tri2(couches_alb, p.xz / s, float(k), m2);
	vec4 ny = tri2(couches_nrm, p.xz / s, float(k), m2);
	vec2 tx = nx.rg * 2.0 - 1.0, tz = nz.rg * 2.0 - 1.0, ty = ny.rg * 2.0 - 1.0;
	// normales de détail de chaque plan, ramenées dans le monde (mélange « whiteout »)
	vec3 nxw = normalize(vec3(n.x, n.y + tx.y, n.z + tx.x));
	vec3 nzw = normalize(vec3(n.x + tz.x, n.y + tz.y, n.z));
	vec3 nyw = normalize(vec3(n.x + ty.x, n.y, n.z - ty.y));
	nw = normalize(nxw * bw.x + nyw * bw.y + nzw * bw.z);
	alb = ax.rgb * bw.x + ay.rgb * bw.y + az.rgb * bw.z;
	h = ax.a * bw.x + ay.a * bw.y + az.a * bw.z;
	rough = nx.a * bw.x + ny.a * bw.y + nz.a * bw.z;
}

#define OVER(K, A) { float a_ = clamp((A), 0.0, 1.0); for (int i_ = 0; i_ < 16; i_++) { w[i_] *= 1.0 - a_; } w[K] += a_; }

void fragment() {
	vec2 xz = wpos.xz;
	float dist = length(VERTEX);
	vec3 n = base_normal(xz);
	float ramp = rock_amp(xz);
	if (ramp > 0.001) {
		float k1 = 1.0 - smoothstep(300.0, 900.0, dist), k2 = 1.0 - smoothstep(60.0, 220.0, dist);
		float e = 0.5;
		float dx = rock_detail(xz + vec2(e, 0.0), k1, k2) - rock_detail(xz - vec2(e, 0.0), k1, k2);
		float dz = rock_detail(xz + vec2(0.0, e), k1, k2) - rock_detail(xz - vec2(0.0, e), k1, k2);
		n = normalize(n + vec3(-dx, 0.0, -dz) * ramp / (2.0 * e));
	}
	vec2 cuv = ((xz + HALFW) / 16.0 + 0.5) / 2049.0;
	vec3 far_col = texture(macro, (xz + HALFW) / 32768.0).rgb;
	float fd = 1.0 - smoothstep(detail_far * 0.45, detail_far, dist);
	vec3 col = far_col;
	float rough = 0.9;
	vec3 nf = n;
	float ao = 1.0;
	if (fd > 0.001) {
		vec4 c1 = texture(ctl1, cuv);
		vec4 c2 = texture(ctl2, cuv);
		vec4 c3 = texture(ctl3, cuv);
		vec4 nA = texture(bruit, xz / 211.0);
		vec4 nB = texture(bruit, xz / 41.0 + vec2(0.37, 0.71));
		vec4 nV = texture(bruit, xz / 3500.0 + vec2(0.11, 0.83));
		float slope = 1.0 - n.y;
		float alt = wpos.y;
		float tl = lat_temp((xz.y + HALFW) / 32768.0);
		float temp = c3.a;
		float forest = clamp(c1.r + (nA.r - 0.5) * 0.35 + (nB.r - 0.5) * 0.15, 0.0, 1.0);
		float snow = smoothstep(0.32, 0.62, c1.g + (nA.g - 0.5) * 0.35 + (nB.g - 0.5) * 0.12);
		float desert = c1.b, canyon = c1.a;
		float farm = c2.r, beach = c2.g, marsh = c2.b, moist = c2.a;
		float conif = c3.r, erg = c3.b;
		float w[16];
		for (int i = 0; i < 16; i++) w[i] = 0.0;
		// terrain découvert : prairie, gazon (humide), herbe sèche, quelques plaques de terre
		float dry = smoothstep(0.50, 0.26, moist + (nA.b - 0.5) * 0.2);
		float lush = smoothstep(0.66, 0.9, moist + (nA.r - 0.5) * 0.2) * 0.55;
		w[0] = (1.0 - dry) * (1.0 - lush);
		w[1] = lush * (1.0 - dry);
		w[2] = dry;
		w[3] = smoothstep(0.76, 0.84, nB.b) * 0.45;
		// toundra du grand nord ; pelouses et éboulis au-dessus des arbres
		float cold = smoothstep(0.30, 0.17, temp + (nA.a - 0.5) * 0.06);
		OVER(14, cold);
		float treeline = 200.0 + (tl - 0.12) * 3000.0 + (nA.b - 0.5) * 140.0;
		float alpine = smoothstep(treeline - 60.0, treeline + 220.0, alt);
		OVER(14, alpine * 0.55);
		OVER(11, alpine * smoothstep(0.08, 0.2, slope) * 0.6);
		// sous-bois : feuilles mortes, aiguilles sous les résineux
		float fo = smoothstep(0.3, 0.62, forest) * (1.0 - alpine);
		OVER(4, fo * (1.0 - conif));
		OVER(5, fo * conif);
		// champs autour des villes : chaque parcelle a sa culture
		if (farm > 0.01) {
			float fa = 0.35 + 0.55 * round((nV.r - 0.5) * 6.0);
			vec2 fr = mat2(vec2(cos(fa), -sin(fa)), vec2(sin(fa), cos(fa))) * xz;
			vec2 cell = floor(fr / vec2(140.0, 95.0) + vec2(fa * 7.0, fa * 3.0));
			float hs = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
			int kf = hs < 0.22 ? 2 : (hs < 0.34 ? 3 : (hs < 0.7 ? 1 : 0));
			// bords de parcelle (chemins herbeux) : on garde la prairie
			vec2 cf = fract(fr / vec2(140.0, 95.0) + vec2(fa * 7.0, fa * 3.0));
			float border = smoothstep(0.0, 0.03, min(min(cf.x, 1.0 - cf.x) * 1.0, min(cf.y, 1.0 - cf.y) * 1.47));
			OVER(kf, farm * 0.7 * border * (1.0 - fo));
		}
		// désert : sable (erg) ou plaine de cailloux (reg) ; grès rouge sur le plateau du canyon
		float sand = smoothstep(0.2, 0.7, desert + (nA.r - 0.5) * 0.25);
		OVER(8, sand * mix(0.7, 1.0, erg));
		OVER(11, sand * (1.0 - erg) * 0.3 * smoothstep(0.45, 0.6, nB.a));
		OVER(7, canyon * 0.55 * smoothstep(0.08, 0.2, slope));
		OVER(8, canyon * 0.6 * smoothstep(0.2, 0.08, slope));
		// plages, marais, fonds marins
		OVER(9, beach * 1.15);
		OVER(12, marsh * 0.5);
		OVER(9, smoothstep(0.3, -1.5, alt) * 0.9);
		// pentes : éboulis au pied, roche nue au-dessus (grès dans le canyon, basalte sur le volcan)
		float volc = smoothstep(980.0, 700.0, length(xz - VOLCAN));
		float rock = smoothstep(0.30, 0.42, slope + (nB.a - 0.5) * 0.10);
		float scree = smoothstep(0.16, 0.28, slope + (nB.b - 0.5) * 0.1) * (1.0 - rock);
		OVER(11, scree * 0.65 * (1.0 - canyon));
		int kr = volc > 0.5 ? 13 : (canyon > 0.35 ? 7 : 6);
		OVER(kr, rock);
		OVER(13, volc);
		// neige (glisse des pentes raides)
		OVER(10, snow * (1.0 - smoothstep(0.42, 0.62, slope)));
		// les quatre couches les plus présentes
		int id0 = 0, id1 = 0, id2 = 0, id3 = 0;
		float w0 = -1.0, w1 = -1.0, w2 = -1.0, w3 = -1.0;
		for (int i = 0; i < 16; i++) {
			float v = w[i];
			if (v > w0) { w3 = w2; id3 = id2; w2 = w1; id2 = id1; w1 = w0; id1 = id0; w0 = v; id0 = i; }
			else if (v > w1) { w3 = w2; id3 = id2; w2 = w1; id2 = id1; w1 = v; id1 = i; }
			else if (v > w2) { w3 = w2; id3 = id2; w2 = v; id2 = i; }
			else if (v > w3) { w3 = v; id3 = i; }
		}
		int ids[4] = int[4](id0, id1, id2, id3);
		float ws[4] = float[4](w0, w1, w2, w3);
		float m2 = smoothstep(0.35, 0.65, nA.a) * 0.6 + smoothstep(25.0, 140.0, dist) * 0.4;
		bool steep = slope > 0.22;
		vec3 al[4]; float hh[4]; vec3 nn[4]; float rr[4];
		float mx = -1e9;
		for (int k = 0; k < 4; k++) {
			if (ws[k] < 0.02) { hh[k] = -1e9; al[k] = vec3(0.0); nn[k] = n; rr[k] = 0.9; continue; }
			int L = ids[k];
			if (steep && (L == 6 || L == 7 || L == 13)) {
				layer_tri(L, wpos, n, clamp(0.35 + m2, 0.0, 0.85), al[k], hh[k], nn[k], rr[k]);
			} else {
				vec2 dn;
				layer_top(L, xz, m2, al[k], hh[k], dn, rr[k]);
				float ns = normal_strength * (L == 10 ? 2.6 : (L == 8 || L == 9 ? 1.6 : 1.0));
				nn[k] = normalize(vec3(n.x + dn.x * ns, n.y, n.z + dn.y * ns));
			}
			hh[k] = hh[k] + ws[k] * 1.6;
			mx = max(mx, hh[k]);
		}
		float bw[4]; float sw = 0.0;
		for (int k = 0; k < 4; k++) { bw[k] = max(hh[k] - mx + 0.45, 0.0); sw += bw[k]; }
		vec3 dc = vec3(0.0); vec3 dnrm = vec3(0.0); float dr = 0.0; float dh = 0.0;
		for (int k = 0; k < 4; k++) {
			float b = bw[k] / max(sw, 1e-5);
			dc += al[k] * b; dnrm += nn[k] * b; dr += rr[k] * b; dh += (hh[k] - ws[k] * 1.6) * b;
		}
		if (farm > 0.01) {
			float fa = 0.35 + 0.55 * round((nV.r - 0.5) * 6.0);
			float rowc = dot(xz, vec2(cos(fa), -sin(fa)));
			float rows = 0.5 + 0.5 * sin(rowc * 6.2831 / 1.6);
			float plow = 0.0;
			for (int k = 0; k < 4; k++) { if (ids[k] == 3 || ids[k] == 2) plow += bw[k] / max(sw, 1e-5); }
			dc *= mix(1.0, mix(0.82, 1.08, rows), plow * farm * fd);
		}
		// variation de teinte à grande échelle (les grands aplats ne paraissent pas uniformes)
		dc *= mix(0.88, 1.1, nA.g) * mix(0.94, 1.05, nB.r);
		float rk = 0.0;
		for (int k = 0; k < 4; k++) { if (ids[k] == 6 || ids[k] == 7 || ids[k] == 13) rk += bw[k] / max(sw, 1e-5); }
		dc *= mix(1.0, mix(0.72, 1.18, texture(bruit, xz / 63.0 + vec2(0.5, 0.2)).a) * mix(0.85, 1.1, nA.b), rk);
		// sable et cailloux du canyon : teinte rouille
		dc = mix(dc, dc * vec3(1.14, 0.80, 0.64), canyon * 0.85);
		float snw = 0.0;
		for (int k = 0; k < 4; k++) { if (ids[k] == 10) snw += bw[k] / max(sw, 1e-5); }
		dc *= mix(1.0, 0.86, snw);
		// bords de mer mouillés
		float wet = smoothstep(1.2, 0.15, alt) * (1.0 - snow);
		dc *= mix(1.0, 0.7, wet);
		dr = mix(dr, 0.35, wet * 0.8);
		col = mix(far_col, dc, fd);
		nf = normalize(mix(n, dnrm, fd));
		rough = mix(0.9, dr, fd);
		ao = mix(1.0, mix(0.72, 1.0, clamp(dh * 1.5, 0.0, 1.0)), fd);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
	NORMAL = normalize((VIEW_MATRIX * vec4(nf, 0.0)).xyz);
}
