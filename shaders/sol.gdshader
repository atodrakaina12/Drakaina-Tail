shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Sol du royaume de Fiora.
// Sommets : relief tous les 8 m lissé en bicubique (même calcul que WD.h0 côté physique).
// Pixels : 16 couches de textures photo (herbe, terre, sous-bois, roche, grès, sable, neige…) choisies
// d'après le climat de la carte (forêt, neige, désert, cultures, plage…), la pente et l'altitude ;
// les 4 plus présentes sont mélangées selon leur relief (transitions naturelles), avec deux échelles
// pour casser les répétitions et une projection sur trois plans pour les falaises. Au loin : la
// couleur de la carte.

uniform sampler2D ctl1 : filter_linear_mipmap, repeat_disable;   // forêt, neige, désert, canyon
uniform sampler2D ctl2 : filter_linear_mipmap, repeat_disable;   // cultures, plage, marais, humidité
uniform sampler2D ctl3 : filter_linear_mipmap, repeat_disable;   // résineux, jungle, erg, température
uniform sampler2D ctl4 : filter_linear_mipmap, repeat_disable;   // eau (lacs, rivières), rives
uniform sampler2D macro : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray couches_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray couches_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float taille[16];
uniform float detail_far = 1100.0;
uniform float normal_strength = 1.0;
#include "res://shaders/terrain_commun.gdshaderinc"

const vec2 VOLCAN = vec2(-14025.0, -4850.0);
varying vec3 wpos;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz;
	float S = length(MODEL_MATRIX[0].xyz);
	float hgt = ground_height(w.xz);
	if (VERTEX.y < -0.5) hgt -= max(1.5, S * 0.03);     // jupe
	VERTEX.y = hgt;
	wpos = vec3(w.x, hgt, w.z);
}

// ---- pavés des routes royales (cellules de Voronoï : pierres bombées, joints de terre)
vec2 h22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}
float paves(vec2 xz, vec2 off, float hw, vec3 n0, out vec3 col, out vec3 nrm, out float rgh, out float hgt) {
	const float T = 0.3;                       // taille d'un pavé (m)
	vec2 p = xz / T;
	vec2 ip = floor(p), fp = fract(p);
	float d1 = 9.0, d2 = 9.0; vec2 c1 = vec2(0.0), id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + h22(ip + g) * 0.75 + 0.125 - fp;
			float d = dot(r, r);
			if (d < d1) { d2 = d1; d1 = d; c1 = r; id = ip + g; } else if (d < d2) { d2 = d; }
		}
	}
	float e = sqrt(d2) - sqrt(d1);             // à peu près la distance au joint
	vec2 h = h22(id + 17.0);
	// un pavé est entier ou absent : on regarde où tombe son centre
	vec2 dc = c1 * T;
	float L = length(off);
	float dcen = L > 0.3 ? abs(L - dot(dc, off / L)) : length(off - dc);
	float pv = 1.0 - step(hw + (h.x - 0.5) * 0.3, dcen);
	float joint = smoothstep(0.035, 0.13, e);
	float bom = smoothstep(0.0, 0.55, e);
	vec3 st = mix(vec3(0.075, 0.07, 0.064), vec3(0.18, 0.165, 0.145), h.x) * (0.8 + 0.4 * h.y);
	st = mix(st, st * vec3(1.15, 1.0, 0.8), step(0.86, h.y));          // quelques pierres plus chaudes
	col = mix(vec3(0.06, 0.05, 0.04), st, joint);
	vec2 tilt = -c1 * 0.5 * (1.0 - bom * 0.5);
	nrm = normalize(vec3(n0.x + tilt.x * joint, n0.y, n0.z + tilt.y * joint));
	rgh = mix(0.95, 0.6 + 0.2 * h.y, joint);
	hgt = joint * (0.55 + 0.45 * bom);
	return pv;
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
			vec2 fi = field_info(xz, nV.r);
			int kf = int(fi.x);
			int kl = kf == 2 ? 2 : (kf == 3 ? 3 : (kf == 1 ? 1 : 0));
			OVER(kl, farm * 0.7 * fi.y * (1.0 - fo));     // bords de parcelle (chemins herbeux) : prairie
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
		// berges et fonds des rivières et des lacs : galets en montagne et dans les torrents, boue dans
		// les plaines basses et les marais, sable ailleurs
		vec4 c4 = texture(ctl4, cuv);
		float rive = smoothstep(0.6, 0.92, c4.g + (nB.g - 0.5) * 0.12);
		float fondeau = smoothstep(0.2, 0.7, c4.r);
		float caillou = clamp(smoothstep(0.03, 0.12, slope) + alpine + smoothstep(0.3, 0.15, temp) * 0.5 + (nB.r - 0.5) * 0.6, 0.0, 1.0);
		float bas = smoothstep(140.0, 40.0, alt) * (1.0 - caillou);
		OVER(11, (rive * 0.7 + fondeau) * caillou * (1.0 - snow) * (1.0 - beach));
		OVER(12, (rive * bas * 0.5 + marsh * rive * 0.4) * (1.0 - snow));
		OVER(9, fondeau * (1.0 - caillou) * 0.85);
		// pentes : éboulis au pied, roche nue au-dessus (grès dans le canyon, basalte sur le volcan)
		float volc = smoothstep(980.0, 700.0, length(xz - VOLCAN));
		float rock = smoothstep(0.30, 0.42, slope + (nB.a - 0.5) * 0.10);
		float scree = smoothstep(0.16, 0.28, slope + (nB.b - 0.5) * 0.1) * (1.0 - rock);
		OVER(11, scree * 0.65 * (1.0 - canyon));
		int kr = volc > 0.5 ? 13 : (canyon > 0.35 ? 7 : 6);
		OVER(kr, rock);
		OVER(13, volc);
		// neige (glisse des pentes raides)
		OVER(10, snow * (1.0 - smoothstep(0.42, 0.62, slope)) * (1.0 - fondeau * 0.9));
		// ---- routes et chemins
		vec4 rt = route_at(xz);
		float rd = length(rt.xy);
		float rcov = 0.0;
		if (rt.w > 0.5 && rt.w < 3.5 && rd < rt.z + 3.0) {
			float hw = rt.z;
			float en = (texture(bruit, xz / 3.3 + vec2(0.31, 0.17)).g - 0.5) + (nB.b - 0.5) * 0.6;
			if (rt.w < 1.5) {
				// route royale : bas-côtés de gravier, herbe foulée ; les pavés viennent après le mélange
				rcov = 1.0 - smoothstep(hw + 0.2, hw + 1.3, rd);
				OVER(11, (1.0 - smoothstep(hw + 0.3, hw + 1.4 + en * 0.6, rd)) * 0.8 * (1.0 - snow * 0.5));
				OVER(2, (1.0 - smoothstep(hw + 1.2, hw + 2.6 + en, rd)) * 0.3 * (1.0 - snow));
			} else if (rt.w < 2.5) {
				// route de terre : deux ornières, une bande d'herbe au milieu, herbe foulée sur les bords
				float c = 1.0 - smoothstep(hw - 0.3, hw + 0.25, rd + en * 0.45);
				float milieu = 1.0 - smoothstep(0.16, 0.34, rd + en * 0.08);
				float orn = 1.0 - smoothstep(0.1, 0.32, abs(rd - 0.82 - en * 0.06));
				rcov = c;
				OVER(2, (1.0 - smoothstep(hw, hw + 1.5 + en * 0.5, rd)) * 0.5 * (1.0 - snow));
				OVER(3, c * (1.0 - milieu * 0.85) * (1.0 - snow * 0.6));
				OVER(11, c * smoothstep(0.55, 0.75, nB.a) * 0.45 * (1.0 - milieu));
				OVER(12, c * orn * 0.55 * (1.0 - snow));
			} else {
				// sentier : terre battue aux bords irréguliers, cailloux en montagne
				float c = 1.0 - smoothstep(hw - 0.2, hw + 0.25, rd + en * 0.35);
				rcov = c;
				OVER(3, c * 0.95 * (1.0 - snow * 0.4));
				OVER(11, c * (0.25 + 0.5 * smoothstep(0.1, 0.3, slope)) * smoothstep(0.4, 0.7, nB.a));
			}
		}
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
		// pavés des routes royales
		if (rt.w > 0.5 && rt.w < 1.5 && rd < rt.z + 0.6) {
			vec3 pc; vec3 pn; float pr; float ph;
			float pv = paves(xz, rt.xy, rt.z, n, pc, pn, pr, ph);
			pc *= 0.85 + 0.3 * texture(bruit, xz / 0.83).r;
			pv *= 1.0 - snow * 0.7;
			dc = mix(dc, pc, pv); dnrm = normalize(mix(dnrm, pn, pv)); dr = mix(dr, pr, pv); dh = mix(dh, ph, pv);
		}
		if (farm > 0.01 && rcov < 0.99) {
			float fa = field_angle(nV.r);
			float rowc = dot(xz, vec2(cos(fa), -sin(fa)));
			float rows = 0.5 + 0.5 * sin(rowc * 6.2831 / 1.6);
			float plow = 0.0;
			for (int k = 0; k < 4; k++) { if (ids[k] == 3 || ids[k] == 2) plow += bw[k] / max(sw, 1e-5); }
			dc *= mix(1.0, mix(0.82, 1.08, rows), plow * farm * fd * (1.0 - rcov));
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
		float wet = max(smoothstep(1.2, 0.15, alt), smoothstep(0.86, 0.98, c4.g) * 0.8) * (1.0 - snow);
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
