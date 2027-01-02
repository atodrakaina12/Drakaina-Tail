shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Bâtiments des villes. Tout est dessiné ici d'après les UV (en mètres) et la couleur des sommets :
// COLOR.r = genre de surface (mur, toit, pierre, pignon, bois, cathédrale, toile, eau),
// COLOR.g = style (1 : rez-de-chaussée en pierre, 2 : colombages, 4 : façade sur rue, 8 : bannière,
//           16 : grand bâtiment, 32 : maison de guilde), COLOR.b = crépi * 8 + volets (ou couleur du toit),
// COLOR.a = nombre d'étages + 8 × (case de la porte + 1) ; UV2 = longueur du mur, graine.
// Façades : soubassement et rez-de-chaussée en pierre, crépis de couleur ou colombages, fenêtres
// à petits bois et volets, portes ; la nuit, une partie des fenêtres s'allume.

uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray facades : filter_linear_mipmap_anisotropic, repeat_enable;   // RG relief, B grain, A rugosité
uniform float avec_grain = 0.0;
global uniform float night;
varying vec3 wp;
varying flat vec4 st;
varying vec2 info;

float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	st = floor(COLOR * 255.0 + 0.5);
	info = UV2;
}

// moellons / pierre de taille
vec3 pierre(vec2 uv, float H, out float joint) {
	float row = floor(uv.y / H);
	float off = h1(vec2(row, 3.7)) * 0.9;
	float bw = 0.45 + 0.35 * h1(vec2(row, 9.1));
	float cx = floor((uv.x + off) / bw);
	float fx = fract((uv.x + off) / bw), fy = fract(uv.y / H);
	float h = h1(vec2(cx, row) + info.y * 17.0);
	float jx = min(fx, 1.0 - fx) * bw, jy = min(fy, 1.0 - fy) * H;
	joint = smoothstep(0.006, 0.025, min(jx, jy));
	float tex = texture(bruit, wp.xz / 1.3 + vec2(wp.y * 0.21, 0.0)).r * 0.6 + texture(bruit, uv / 0.45).g * 0.4;
	vec3 s = mix(vec3(0.20, 0.19, 0.17), vec3(0.36, 0.33, 0.28), h) * (0.78 + 0.45 * tex);
	return mix(vec3(0.10, 0.095, 0.085), s, joint);
}

vec3 crepi_couleur(int k) {
	if (k == 0) return vec3(0.60, 0.55, 0.43);    // crème
	if (k == 1) return vec3(0.56, 0.40, 0.21);    // ocre
	if (k == 2) return vec3(0.60, 0.44, 0.39);    // rose pâle
	if (k == 3) return vec3(0.68, 0.66, 0.60);    // blanc cassé
	if (k == 4) return vec3(0.64, 0.57, 0.33);    // jaune paille
	if (k == 5) return vec3(0.47, 0.50, 0.52);    // gris bleuté
	if (k == 6) return vec3(0.68, 0.47, 0.27);    // terre crue, sable (désert)
	if (k == 7) return vec3(0.78, 0.77, 0.72);    // blanc de chaux (sud, Edoria)
	if (k == 10) return vec3(0.60, 0.33, 0.19);   // terre cuite
	return vec3(0.5);
}
vec3 volet_couleur(int k) {
	if (k == 0) return vec3(0.10, 0.22, 0.12);
	if (k == 1) return vec3(0.09, 0.16, 0.30);
	if (k == 2) return vec3(0.32, 0.09, 0.06);
	return vec3(0.30, 0.34, 0.37);
}

void fragment() {
	int genre = int(st.r);
	int bits = int(st.g);
	int coul = int(st.b);
	int etages = int(st.a) % 8;
	int case_porte = int(st.a) / 8 - 1;
	vec2 uv = UV;
	float L = info.x;
	vec3 col = vec3(0.5);
	float rough = 0.9;
	vec3 emis = vec3(0.0);
	float ao = 1.0;
	float spec = 0.4;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (genre == 0 || genre == 3) {
		// ---------------------------------------------------------------- façades
		bool grand = (bits & 16) != 0, guilde = (bits & 32) != 0;
		float hr = grand ? 4.2 : (guilde ? 4.0 : 3.4);
		float he = grand ? 4.2 : (guilde ? 3.6 : 3.0);
		float v = uv.y;
		int f = v < hr ? 0 : 1 + int(floor((v - hr) / he));
		float fy = f == 0 ? v : v - hr - he * float(f - 1);          // hauteur dans l'étage
		bool pignon = genre == 3;
		if (pignon) f = max(f, 1);
		// fenêtres : réparties sur la longueur du mur
		float nw = max(1.0, floor(L / (grand ? 3.6 : 2.6)));
		float sp = L / nw;
		float ci = floor(uv.x / sp);
		float lx = uv.x - (ci + 0.5) * sp;
		float ww = grand ? 0.75 : (f == 0 ? 0.55 : 0.48);
		float y0 = f == 0 ? 0.85 : 0.9, y1 = f == 0 ? 2.45 : 2.3;
		if (grand) { y0 = 0.9; y1 = 3.3; }
		bool desert = (bits & 8) != 0 && genre == 0;        // maisons du désert : petites baies en arc
		if (desert) { ww = 0.34; y0 = f == 0 ? 1.05 : 1.0; y1 = f == 0 ? 1.95 : 1.85; }
		bool porte = case_porte >= 0 && f == 0 && abs(ci - float(case_porte)) < 0.5 && !pignon;
		float dw = grand || guilde ? 1.15 : 0.62, dh = grand || guilde ? 3.2 : 2.25;
		bool fen = L > 2.2 && abs(lx) < ww && fy > y0 && fy < y1 && !porte && v > 0.0;
		if (desert && !porte && L > 2.2 && v > 0.0 && fy >= y1 && length(vec2(lx, fy - y1)) < ww) fen = true;
		if (pignon) {
			// une petite fenêtre au milieu du pignon
			float vt = v - (hr + he * float(etages - 1));
			fen = abs(uv.x - L * 0.5) < 0.42 && vt > 0.6 && vt < 1.7 && L > 4.0;
			lx = uv.x - L * 0.5; ww = 0.42; fy = vt; y0 = 0.6; y1 = 1.7;
		}
		bool volet = !fen && !porte && coul % 8 < 4 && L > 2.2 && abs(lx) >= ww && abs(lx) < ww * 1.95 && fy > y0 && fy < y1 && v > 0.0 && (f > 0 || (bits & 1) == 0) && !pignon;
		// mur : pierre en bas (soubassement, et rez-de-chaussée si style pierre), sinon crépi ou colombages
		float jn;
		bool en_pierre = v < 0.45 || (f == 0 && (bits & 1) != 0);
		vec3 cr = crepi_couleur(coul / 8);
		float tx = texture(bruit, wp.xz / 3.1 + vec2(wp.y * 0.13, 0.0)).g;
		vec3 mur = cr * (0.86 + 0.24 * tx) * (0.92 + 0.16 * h1(vec2(info.y * 31.0, 1.0)));
		// salissures en bas des murs, coulures sous les fenêtres
		mur *= 1.0 - 0.18 * (1.0 - smoothstep(0.4, 2.0, v));
		int ck = coul / 8;
		if (en_pierre || ck == 8) mur = pierre(uv, 0.3, jn);
		if (ck == 9 && !(en_pierre && f == 0)) {
			// bardage de planches (chalets, cases de la jungle)
			float pl = fract(uv.y / 0.24);
			float hb = h1(vec2(floor(uv.y / 0.24), info.y * 9.0));
			mur = mix(vec3(0.13, 0.08, 0.045), vec3(0.22, 0.14, 0.08), hb) * (0.8 + 0.35 * texture(bruit, vec2(uv.x * 0.5, uv.y * 4.0)).r);
			mur *= mix(0.55, 1.0, smoothstep(0.0, 0.12, pl));
		}
		// colombages : poutres aux planchers, poteaux entre les fenêtres, croix de Saint-André
		if ((bits & 2) != 0 && (f >= 1 || pignon) && !fen && !volet) {
			float bois = 0.0;
			float t = 0.11;
			float fl = pignon ? v - (hr + he * float(etages - 1)) : fy;
			bois = max(bois, step(fl, t) + step(he - t, fl) * (pignon ? 0.0 : 1.0));
			float ax = abs(lx);
			bois = max(bois, step(abs(ax - ww * 1.0 - 0.1), 0.09));
			bois = max(bois, step(abs(uv.x - 0.09), 0.09) + step(abs(uv.x - L + 0.09), 0.09));
			// croix entre les fenêtres
			float pw = sp * 0.5 - ww - 0.2;
			float px = ax - ww - 0.2;
			if (pw > 0.35 && px > 0.0 && px < pw) {
				float a = px / pw, b = (fl - t) / (he - 2.0 * t);
				bois = max(bois, step(abs(a - b), 0.13) + step(abs(a - (1.0 - b)), 0.13));
			}
			if (pignon) {
				float rel = uv.x / max(L, 0.1);
				bois = max(bois, step(abs(rel - 0.5), 0.02));
			}
			if (bois > 0.5) {
				mur = vec3(0.10, 0.06, 0.035) * (0.8 + 0.4 * texture(bruit, vec2(uv.x * 0.4, uv.y * 3.0)).r);
				rough = 0.85;
			}
		}
		col = mur;
		rough = en_pierre ? 0.92 : 0.88;
		if (fen) {
			// encadrement clair, petits bois en croix, vitre sombre ; la nuit, lumière chaude derrière
			float bx = ww - abs(lx), by = min(fy - y0, y1 - fy);
			float cadre = 1.0 - step(0.07, min(bx, by));
			float croix = step(abs(lx), 0.035) + step(abs(fy - (y0 + (y1 - y0) * 0.62)), 0.03);
			if (desert) {
				// moucharabieh : treillis de bois sombre, sans encadrement clair
				vec2 q = vec2(lx, fy) / 0.11;
				croix = step(0.8, abs(fract(q.x + q.y) - 0.5) * 2.0) + step(0.8, abs(fract(q.x - q.y) - 0.5) * 2.0);
				cadre = 0.0;
			}
			vec3 verre = vec3(0.018, 0.024, 0.03);
			float id = h1(vec2(ci, float(f)) + info.y * 13.0 + floor(wp.x / 50.0));
			float allume = step(id, 0.42) * smoothstep(0.25, 0.75, night);
			col = mix(verre, desert ? vec3(0.12, 0.075, 0.04) : vec3(0.55, 0.52, 0.47), clamp(cadre + croix, 0.0, 1.0));
			rough = mix(0.05, 0.7, clamp(cadre + croix, 0.0, 1.0));
			spec = 0.7;
			if (cadre + croix < 0.5) emis = vec3(1.0, 0.62, 0.28) * allume * (0.55 + 0.45 * id) * 2.2;
			ao = 0.85;
		} else if (volet) {
			float lamel = step(0.5, fract(fy / 0.09));
			col = volet_couleur(coul % 8) * (0.85 + 0.2 * lamel) * (0.9 + 0.2 * tx);
			rough = 0.7;
		} else if (porte) {
			float pd = abs(lx);
			if (pd < dw && fy < dh) {
				float planche = step(0.5, fract(lx / 0.16));
				col = mix(vec3(0.12, 0.07, 0.04), vec3(0.16, 0.10, 0.055), planche) * (0.85 + 0.3 * tx);
				if (pd > dw - 0.08 || fy > dh - 0.08) col = vec3(0.30, 0.28, 0.25);
				rough = 0.8;
				ao = 0.8;
			}
		}
		// ombre sous l'avant-toit
		if (genre == 0) {
			float top = hr + he * float(etages - 1);
			ao *= mix(1.0, 0.7, smoothstep(top - 0.6, top, v));
		}
	} else if (genre == 1) {
		// ---------------------------------------------------------------- tuiles (ou ardoises)
		int k = coul % 8;
		bool ardoise = k == 3 || k == 5;
		float RH = ardoise ? 0.18 : 0.24, TW = ardoise ? 0.3 : 0.27;
		float row = floor(uv.y / RH);
		float fy = fract(uv.y / RH);
		float cc = floor((uv.x + row * TW * 0.5) / TW);
		float fx = fract((uv.x + row * TW * 0.5) / TW);
		float h = h1(vec2(cc, row) + info.y * 7.0);
		vec3 base = k == 0 ? vec3(0.30, 0.085, 0.045) : (k == 1 ? vec3(0.40, 0.16, 0.065) : (k == 2 ? vec3(0.21, 0.095, 0.055) : vec3(0.075, 0.085, 0.10)));
		if (k == 5) base = vec3(0.06, 0.09, 0.17);
		col = base * (0.78 + 0.4 * h);
		if (k == 4) {
			// chaume : paille en mèches dans le sens de la pente
			float fib = texture(bruit, vec2(uv.x * 2.5, uv.y * 0.35)).r;
			col = mix(vec3(0.26, 0.19, 0.08), vec3(0.42, 0.33, 0.15), fib) * (0.85 + 0.25 * texture(bruit, wp.xz / 3.0).g);
			fy = 0.6;
		}
		// chaque rangée recouvre la suivante : ombre en bas, tuiles rondes
		float sh = smoothstep(0.0, 0.35, fy);
		float rond = (ardoise || k == 4) ? 1.0 : 0.82 + 0.18 * sin(fx * 3.14159);
		col *= mix(0.55, 1.0, sh) * rond;
		// mousse et usure
		float m = texture(bruit, wp.xz / 4.0).b;
		col = mix(col, vec3(0.09, 0.11, 0.05), smoothstep(0.62, 0.85, m) * 0.5);
		rough = ardoise ? 0.55 : (k == 4 ? 0.95 : 0.75);
		// neige sur les toits des villes du nord
		if ((bits & 2) != 0 && wn.y > 0.2) {
			float nz = texture(bruit, wp.xz / 2.7).r;
			float cov = smoothstep(0.2, 0.5, wn.y) * smoothstep(0.2, 0.5, nz + 0.3 * fy);
			col = mix(col, vec3(0.80, 0.83, 0.88) * (0.92 + 0.1 * nz), cov);
			rough = mix(rough, 0.62, cov);
		}
		// dessous des débords : sombre
		if (wn.y < -0.2) { col = vec3(0.06, 0.045, 0.03); rough = 0.9; }
	} else if (genre == 2) {
		float jn;
		col = pierre(uv, 0.32, jn);
		if ((bits & 1) != 0) col *= vec3(0.34, 0.32, 0.37);       // pierre noire (tour du Corbeau)
		rough = 0.93;
		ao = mix(0.8, 1.0, jn);
	} else if (genre == 4) {
		float grain = texture(bruit, vec2(uv.x * 0.3, uv.y * 4.0)).r;
		col = vec3(0.14, 0.09, 0.05) * (0.7 + 0.6 * grain);
		// planches : un joint sombre toutes les 20 cm, des planches de teintes un peu différentes
		float pl = fract(uv.y / 0.2);
		col *= mix(0.55, 1.0, smoothstep(0.0, 0.06, pl) * smoothstep(1.0, 0.94, pl)) * (0.85 + 0.3 * h1(vec2(floor(uv.y / 0.2), floor(uv.x / 2.4 + floor(uv.y / 0.2) * 0.37))));
		rough = 0.85;
	} else if (genre == 5) {
		// ---------------------------------------------------------------- cathédrale, tours
		float jn;
		col = pierre(uv, 0.36, jn) * vec3(1.05, 1.02, 0.96);
		if ((bits & 64) != 0) col *= vec3(0.34, 0.32, 0.37);      // pierre noire (tour du Corbeau)
		rough = 0.92;
		// 2 : baies des clochers, 8 : fenêtres hautes de la nef, 1 : bas-côtés et chevet, 4 : façade
		float sp0 = (bits & 2) != 0 ? 2.6 : 4.6;
		float sp = L / max(1.0, floor(L / sp0));        // baies centrées sur le mur
		float ci = floor(uv.x / sp);
		float lx = uv.x - (ci + 0.5) * sp;
		float v = uv.y;
		float hw = (bits & 2) != 0 ? 0.55 : 0.95;
		float v0 = (bits & 2) != 0 ? 1.0 : ((bits & 8) != 0 ? 15.2 : ((bits & 1) != 0 ? 2.8 : 3.2));
		float v1 = (bits & 2) != 0 ? 6.0 : ((bits & 8) != 0 ? 19.8 : ((bits & 1) != 0 ? 7.6 : 8.8));
		bool fen = false;
		if (L > 2.5 && abs(lx) < hw && v > v0) {
			if (v < v1) fen = true;
			else {
				// arc brisé : deux cercles qui se croisent au sommet
				float r = hw * 1.6;
				float dy = v - v1;
				float a = length(vec2(abs(lx) + (r - hw), dy));
				fen = a < r && dy < r * 0.8;
			}
		}
		// rosace et grand portail sur la façade
		bool rosace = false;
		bool portail = false;
		if ((bits & 4) != 0) {
			bool petite = (bits & 16) != 0, moyenne = (bits & 32) != 0;
			float rv = petite ? 5.4 : (moyenne ? 8.6 : 15.5), rr0 = petite ? 1.1 : (moyenne ? 2.0 : 3.2);
			float rr = length(vec2(uv.x - L * 0.5, v - rv));
			if (rr < rr0) { rosace = true; fen = rr < rr0 - 0.2; }
			float px = abs(uv.x - L * 0.5);
			float pw = petite ? 1.1 : (moyenne ? 1.6 : 2.4), ph = petite ? 2.4 : (moyenne ? 3.4 : 4.6);
			fen = fen && !(px < pw + 0.3 && v < ph + 4.0) || (rosace && fen);
			if (px < pw && v > -0.5) {
				float r = pw * 1.6;
				float dy = v - ph;
				portail = v < ph || (length(vec2(px + (r - pw), dy)) < r && dy < r * 0.85);
			}
		}
		if (fen) {
			// vitraux : petits morceaux de couleur sertis de plomb, lumineux la nuit
			vec2 g = (bits & 2) != 0 ? vec2(0.0) : floor(vec2(uv.x, v) / 0.22);
			float hh = h1(g + ci * 3.1);
			vec3 vit = hh < 0.25 ? vec3(0.6, 0.08, 0.06) : (hh < 0.5 ? vec3(0.08, 0.15, 0.6) : (hh < 0.75 ? vec3(0.65, 0.5, 0.1) : vec3(0.1, 0.45, 0.2)));
			float plomb = (bits & 2) != 0 ? 0.0 : 1.0 - step(0.025, min(min(fract(uv.x / 0.22), 1.0 - fract(uv.x / 0.22)), min(fract(v / 0.22), 1.0 - fract(v / 0.22))) * 0.22);
			if ((bits & 2) != 0) { col = vec3(0.02); rough = 0.9; }
			else {
				col = mix(vit * 0.22, vec3(0.03), plomb);
				emis = vit * (1.0 - plomb) * smoothstep(0.3, 0.8, night) * 1.4;
				rough = 0.2;
			}
		} else if (rosace) {
			col = vec3(0.30, 0.28, 0.24);
		}
		if (portail) {
			float px = abs(uv.x - L * 0.5);
			float planche = step(0.5, fract(uv.x / 0.22));
			col = mix(vec3(0.10, 0.06, 0.035), vec3(0.14, 0.085, 0.05), planche);
			if (px < 0.06) col = vec3(0.05, 0.03, 0.02);
			// pentures de fer
			if (abs(fract(v / 1.6) - 0.5) < 0.04 && px < 2.1) col = vec3(0.04);
			rough = 0.8;
			emis = vec3(0.0);
		}
		// contreforts suggérés : bandes plus claires tous les sp mètres
		if (!fen && abs(abs(lx) - sp * 0.5) < 0.3) col *= 1.12;
	} else if (genre == 6) {
		// ---------------------------------------------------------------- toiles des étals, bannières
		if ((bits & 8) != 0) {
			vec2 q = uv;
			int gi = coul;
			vec3 rouge = vec3(0.30, 0.02, 0.03), dore = vec3(0.65, 0.45, 0.08);
			if (gi == 1) { rouge = vec3(0.04, 0.09, 0.30); dore = vec3(0.70, 0.72, 0.75); }      // Pégase d'Azur
			if (gi == 2) { rouge = vec3(0.04, 0.20, 0.10); dore = vec3(0.70, 0.72, 0.75); }      // Écaille de Lamya
			if (gi == 3) { rouge = vec3(0.65, 0.45, 0.08); dore = vec3(0.04, 0.04, 0.05); }      // Croc de Sabre
			if (gi == 4) { rouge = vec3(0.20, 0.05, 0.25); dore = vec3(0.65, 0.45, 0.08); }      // Quatuor Cerbère
			if (gi == 5) { rouge = vec3(0.03, 0.22, 0.26); dore = vec3(0.72, 0.70, 0.60); }      // Nageoire de Sirène
			if (gi == 6) { rouge = vec3(0.22, 0.12, 0.05); dore = vec3(0.65, 0.45, 0.08); }      // Refuge de Kaït
			if (gi == 7) { rouge = vec3(0.45, 0.12, 0.25); dore = vec3(0.75, 0.72, 0.65); }      // Collines-aux-Fées
			if (gi == 8) { rouge = vec3(0.03, 0.03, 0.035); dore = vec3(0.45, 0.04, 0.03); }     // Ogre du Crépuscule
			if (gi == 9) { rouge = vec3(0.06, 0.12, 0.05); dore = vec3(0.40, 0.38, 0.34); }      // Bois-de-Fer
			if (gi == 10) { rouge = vec3(0.02, 0.018, 0.025); dore = vec3(0.40, 0.04, 0.09); }  // Queue du Corbeau
			col = rouge;
			float bord = step(min(min(q.x, 1.0 - q.x), q.y), 0.06);
			vec2 e = vec2((q.x - 0.5) * 2.6, (q.y - 0.62) * 4.6);
			float r = length(e);
			float anneau = step(abs(r - 1.0), 0.1);
			// emblème : une aile de dragon stylisée dans l'anneau
			float aile = step(r, 0.85) * step(abs(e.y + 0.15 - 0.55 * sin(e.x * 2.2)), 0.16 + 0.12 * (1.0 - abs(e.x)));
			col = mix(col, dore, clamp(bord + anneau + aile, 0.0, 1.0));
			rough = 0.85;
		} else {
			int k = bits % 4;
			vec3 c1 = k == 0 ? vec3(0.40, 0.05, 0.04) : (k == 1 ? vec3(0.06, 0.12, 0.38) : (k == 2 ? vec3(0.10, 0.28, 0.07) : vec3(0.48, 0.22, 0.04)));
			vec3 c2 = vec3(0.62, 0.58, 0.48);
			col = mix(c1, c2, step(0.5, fract(uv.x / 0.5)));
			rough = 0.9;
		}
	} else if (genre == 8) {
		// terrasse : enduit de terre, quelques taches
		vec3 cr = crepi_couleur(coul / 8);
		col = cr * 0.9 * (0.85 + 0.25 * texture(bruit, wp.xz / 2.3).g);
		rough = 0.95;
	} else if (genre == 7) {
		vec2 r = texture(bruit, wp.xz / 1.7 + TIME * 0.03).rg - 0.5;
		col = vec3(0.015, 0.035, 0.04);
		rough = 0.05;
		spec = 0.6;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(r.x * 0.2, 0.0, r.y * 0.2, 0.0)).xyz);
	} else if (genre == 9) {
		// ---------------------------------------------------------------- os (cimetière des dragons)
		float n1 = texture(bruit, uv / 3.0).r, n2 = texture(bruit, uv / 0.7 + 0.3).g;
		col = mix(vec3(0.36, 0.33, 0.26), vec3(0.56, 0.52, 0.43), n1) * (0.8 + 0.3 * n2);
		col = mix(col, vec3(0.20, 0.22, 0.12), smoothstep(0.6, 0.85, texture(bruit, uv / 5.0 + 0.2).g) * 0.5);     // mousse
		col *= 1.0 - 0.45 * step(0.93, texture(bruit, uv / 1.9 + 0.7).b);     // fissures
		rough = 0.8;
	} else if (genre == 10) {
		// ---------------------------------------------------------------- roche (grottes)
		vec3 q = wp / 2.3;
		float n1 = texture(bruit, q.xz + q.y * 0.37).r * 0.5 + texture(bruit, q.xy * 0.7).g * 0.3 + texture(bruit, q.zy * 0.9 + 0.5).b * 0.2;
		vec3 c0 = coul == 1 ? vec3(0.15, 0.17, 0.23) : (coul == 2 ? vec3(0.20, 0.13, 0.09) : (coul == 3 ? vec3(0.004, 0.004, 0.005) : vec3(0.17, 0.16, 0.14)));
		col = c0 * (0.6 + 0.9 * n1);
		rough = 0.95;
		ao = 0.75 + 0.25 * n1;
	} else if (genre == 11) {
		// ---------------------------------------------------------------- Cube de Tartare : plaques de métal noir, runes rouges
		vec2 pq = uv / 3.0;
		vec2 f2 = abs(fract(pq) - 0.5);
		float joint = step(0.47, max(f2.x, f2.y));
		float rune = step(0.985, h1(floor(uv / 0.5) + floor(pq) * 7.0)) + step(abs(fract(uv.y / 12.0) - 0.5), 0.012);
		col = vec3(0.025, 0.022, 0.026) * (0.8 + 0.4 * h1(floor(pq)));
		col = mix(col, vec3(0.005), joint);
		emis = vec3(0.9, 0.06, 0.03) * clamp(rune, 0.0, 1.0) * (0.75 + 0.25 * sin(TIME * 1.7 + uv.x * 0.3)) * 2.0;
		rough = 0.35; spec = 0.6;
	} else if (genre == 12) {
		// ---------------------------------------------------------------- cristal lumineux
		float f = 0.5 + 0.5 * sin(wp.y * 3.0 + TIME * 0.8 + info.y * 6.0);
		vec3 c0 = coul == 1 ? vec3(0.55, 0.25, 0.95) : vec3(0.25, 0.75, 1.0);
		col = c0 * 0.15;
		emis = c0 * (0.9 + 0.5 * f) * 1.8;
		rough = 0.1; spec = 0.9;
	}
	// ---- le grain des matières (photos) : crépi, pierre, bois, tuile ; sur deux plans verticaux et à plat
	vec3 vn = NORMAL;
	if (avec_grain > 0.5) {
		float dv = length(VERTEX);
		float gf = 1.0 - smoothstep(45.0, 110.0, dv);
		if (gf > 0.01) {
			bool mur_f = genre == 0 || genre == 3;
			bool vitre = rough < 0.3;
			float lum = dot(col, vec3(0.33));
			float tr = genre == 1 ? 3.0 : (genre == 4 ? 2.0 : (genre == 2 || genre == 5 ? 1.0 : 0.0));
			float ech = 7.0;
			if (mur_f) {
				if (uv.y < 0.45 || (uv.y < 3.4 && (bits & 1) != 0 && (bits & 48) == 0) || coul / 8 == 8) tr = 1.0;
				if (coul / 8 == 9 || lum < 0.13) tr = 2.0;
			}
			if (genre == 1 && coul % 8 == 4) tr = 2.0;
			if (tr == 1.0) ech = 5.0; else if (tr == 2.0) ech = 2.8; else if (tr == 3.0) ech = 4.0;
			if (!vitre && genre != 6) {
				vec3 t = dFdx(VERTEX), b = dFdy(VERTEX); vec2 du = dFdx(uv), dv2 = dFdy(uv);
				vec4 g = texture(facades, vec3(uv / ech * vec2(1.0, -1.0) + vec2(info.y * 3.7, 0.0), tr));
				vec3 T = normalize(t * dv2.y - b * du.y + 1e-9), B = normalize(b * du.x - t * dv2.x + 1e-9);
				float det = du.x * dv2.y - du.y * dv2.x;
				T *= sign(det); B *= sign(det);
				vec2 nx = (g.rg * 2.0 - 1.0) * (tr == 1.0 ? 1.3 : 0.9) * gf;
				if (abs(det) > 1e-12) vn = normalize(NORMAL + T * nx.x + B * nx.y);
				col *= mix(1.0, clamp(g.b * 2.0, 0.35, 1.7), 0.75 * gf);
				rough = mix(rough, clamp(rough * (0.6 + 0.5 * g.a), 0.2, 1.0), gf);
			}
		}
	}
	NORMAL = vn;
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emis;
	AO = ao;
	AO_LIGHT_AFFECT = 0.4;
}
