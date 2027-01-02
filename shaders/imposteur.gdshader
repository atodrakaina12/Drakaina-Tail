shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Arbres lointains : un imposteur par arbre. Chaque variante d'arbre a été photographiée sous
// 64 angles (grille hémi-octaédrique 8 x 8) ; on montre le mélange des trois photos les plus
// proches de l'angle de vue, chacune recalée sur son propre plan (parallaxe juste).
// La carte des arbres dit quel arbre pousse dans chaque case de 6 m.

#include "res://shaders/foret_commun.gdshaderinc"

uniform sampler2D carte_arbres : filter_nearest, repeat_disable;
uniform sampler2DArray atlas_couleur : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray atlas_normale : filter_linear_mipmap, repeat_disable;
uniform vec4 variantes[24];      // centre (x, y, z) et rayon de chaque variante (avant mise à l'échelle)
uniform float couronne[24];      // hauteur du bas de la couronne de chaque variante (avant mise à l'échelle)
uniform int premiere[8];         // première variante de chaque espèce
uniform float neige_esp[8];      // l'espèce retient-elle la neige ?
uniform float sol_detail = 1.0;  // 1 : hauteur du sol avec les rochers (proche), 0 : relief lissé (loin)
uniform bool libre = false;       // arbres posés un par un (villes) : INSTANCE_CUSTOM = variante, échelle, orientation, espèce
instance uniform vec4 bande = vec4(90.0, 100.0, 3000.0, 3200.0);

const float G = 8.0;
const int NC = 5462;

varying flat vec4 v_cr;           // centre, rayon
varying flat vec4 v_misc;         // cos, sin de l'orientation, couche, neige
varying flat vec4 v_nu4;          // nuance, -
varying flat vec3 v_io;           // fondus (apparition, disparition), hauteur du bas de la couronne (monde)
varying flat vec4 v_a0;           // photo k : direction (monde), poids
varying flat vec4 v_a1;
varying flat vec4 v_a2;
varying flat vec4 v_b0;           // photo k : axe x de l'image (monde), case de la grille (x + 8 y)
varying flat vec4 v_b1;
varying flat vec4 v_b2;
varying vec3 v_pos;

vec3 rot_y(vec3 v, vec2 cs) {
	return vec3(v.x * cs.x + v.z * cs.y, v.y, -v.x * cs.y + v.z * cs.x);
}
vec2 hemi_oct(vec3 d) {
	d /= (abs(d.x) + abs(d.y) + abs(d.z));
	return vec2(d.x + d.z, d.x - d.z);
}
vec3 hemi_oct_dec(vec2 e) {
	vec2 t = vec2(e.x + e.y, e.x - e.y) * 0.5;
	return normalize(vec3(t.x, 1.0 - abs(t.x) - abs(t.y), t.y));
}
vec3 oct_dec(vec2 p) {
	p = p * 2.0 - 1.0;
	vec3 n = vec3(p.x, 1.0 - abs(p.x) - abs(p.y), p.y);
	if (n.y < 0.0) n.xz = (1.0 - abs(n.zx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.z >= 0.0 ? 1.0 : -1.0);
	return normalize(n);
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	ivec2 c = case_de(root.xz);
	int code = 0;
	if (c.x >= 0 && c.y >= 0 && c.x < NC && c.y < NC) code = int(texelFetch(carte_arbres, c, 0).r * 255.0 + 0.5);
	if (libre) code = 1;
	vec2 xz = libre ? root.xz : arbre_xz(c);
	float d = length(xz - lod_center.xz);
	float tin = smoothstep(bande.x, bande.y, d);
	float tout = smoothstep(bande.z, bande.w, d);
	v_io = vec3(tin, tout, 0.0);
	vec3 outv = root;
	if (code > 0 && tin > 0.0 && tout < 1.0) {
		int k = code - 1;
		int sz = k % 7;
		k /= 7;
		int vr = k % 4;
		int esp = k / 4;
		int gv = premiere[esp] + vr;
		float sc = arbre_echelle(c, sz);
		float yaw = arbre_yaw(c);
		if (libre) {
			gv = int(INSTANCE_CUSTOM.x + 0.5);
			sc = INSTANCE_CUSTOM.y;
			yaw = INSTANCE_CUSTOM.z;
			esp = int(INSTANCE_CUSTOM.w + 0.5);
		}
		vec2 cs = vec2(cos(yaw), sin(yaw));
		float gy = libre ? root.y + 0.15 : (sol_detail > 0.5 ? ground_height(xz) : height_at(xz));
		vec4 vi = variantes[gv];
		vec3 cen = vec3(xz.x, gy - 0.15, xz.y) + rot_y(vi.xyz, cs) * sc;
		float R = vi.w * sc;
		// face à la caméra (ou à la lumière pour les ombres : projection orthogonale)
		bool ortho = PROJECTION_MATRIX[3][3] > 0.5;
		vec3 V = ortho ? INV_VIEW_MATRIX[2].xyz : normalize(CAMERA_POSITION_WORLD - cen);
		vec3 right = abs(V.y) > 0.999 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), V));
		vec3 up = cross(V, right);
		vec2 corner = vec2(UV.x - 0.5, 0.5 - UV.y);
		outv = cen + (right * corner.x + up * corner.y) * 2.0 * R;
		// ombre : le panneau tourné vers le soleil est reculé le long des rayons (l'ombre au sol ne
		// bouge pas) pour ne pas assombrir son propre panneau tourné vers la caméra
		if (ortho) outv -= V * R * 0.6;
		// les trois photos les plus proches de l'angle de vue
		vec3 vl = rot_y(V, vec2(cs.x, -cs.y));
		vl.y = max(vl.y, 0.0);
		vl = normalize(vl + vec3(0.0, 0.0001, 0.0));
		vec2 g = (hemi_oct(vl) * 0.5 + 0.5) * (G - 1.0);
		vec2 cell = clamp(floor(g), vec2(0.0), vec2(G - 2.0));
		vec2 f = g - cell;
		vec3 f0, f1, f2;
		if (f.x + f.y < 1.0) {
			f0 = vec3(cell, 1.0 - f.x - f.y);
			f1 = vec3(cell + vec2(1.0, 0.0), f.x);
			f2 = vec3(cell + vec2(0.0, 1.0), f.y);
		} else {
			f0 = vec3(cell + vec2(1.0, 0.0), 1.0 - f.y);
			f1 = vec3(cell + vec2(0.0, 1.0), 1.0 - f.x);
			f2 = vec3(cell + vec2(1.0, 1.0), f.x + f.y - 1.0);
		}
		for (int k = 0; k < 3; k++) {
			vec2 fr = k == 0 ? f0.xy : (k == 1 ? f1.xy : f2.xy);
			vec3 Dl = hemi_oct_dec(fr / (G - 1.0) * 2.0 - 1.0);
			vec3 up0 = Dl.y > 0.999 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
			vec3 Xl = normalize(cross(up0, Dl));
			vec3 Dw = rot_y(Dl, cs);
			vec3 Xw = rot_y(Xl, cs);
			float wk = k == 0 ? f0.z : (k == 1 ? f1.z : f2.z);
			vec4 A = vec4(Dw, wk);
			vec4 B = vec4(Xw, fr.x + fr.y * 8.0);
			if (k == 0) { v_a0 = A; v_b0 = B; }
			else if (k == 1) { v_a1 = A; v_b1 = B; }
			else { v_a2 = A; v_b2 = B; }
		}
		v_cr = vec4(cen, R);
		v_misc = vec4(cs, float(gv), neige_esp[esp] * arbre_neige(xz));
		// arbres voisins : au cœur d'une forêt, le bas des arbres est dans l'ombre des couronnes
		float voisins = 0.0;
		for (int dj = -1; dj <= 1; dj++) {
			for (int di = -1; di <= 1; di++) {
				ivec2 q = clamp(c + ivec2(di, dj), ivec2(0), ivec2(NC - 1));
				voisins += step(0.5 / 255.0, texelFetch(carte_arbres, q, 0).r);
			}
		}
		v_nu4 = vec4(arbre_nuance(c), libre ? 0.0 : voisins / 9.0);
		v_io.z = gy - 0.15 + couronne[gv] * sc;
		NORMAL = V;
	} else {
		v_io = vec3(0.0, 0.0, 0.0);
	}
	VERTEX = outv;
	v_pos = outv;
}

// image de la photo vue par ce rayon (recalée sur le plan de la photo)
vec2 photo_uv(vec3 ray, vec3 D, vec3 Xw) {
	float den = dot(ray, D);
	float t = dot(v_cr.xyz - v_pos, D) / (abs(den) < 0.0001 ? 0.0001 : den);
	vec3 L = v_pos + ray * t - v_cr.xyz;
	vec3 Yw = cross(D, Xw);
	return vec2(dot(L, Xw), -dot(L, Yw)) / (2.0 * v_cr.w) + 0.5;
}
bool dedans(vec2 uv) {
	return uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0;
}
vec3 adr(vec4 b, vec2 uv) {
	float fx = mod(b.w, 8.0);
	float fy = floor(b.w / 8.0 + 0.01);
	return vec3((vec2(fx, fy) + uv) / G, v_misc.z);
}

void fragment() {
	bool ortho = PROJECTION_MATRIX[3][3] > 0.5;
	vec3 ray = ortho ? -INV_VIEW_MATRIX[2].xyz : normalize(v_pos - CAMERA_POSITION_WORLD);
	vec2 u0 = photo_uv(ray, v_a0.xyz, v_b0.xyz);
	vec2 u1 = photo_uv(ray, v_a1.xyz, v_b1.xyz);
	vec2 u2 = photo_uv(ray, v_a2.xyz, v_b2.xyz);
	// dérivées prises ici, avant tout « discard » ou embranchement : sinon la carte graphique
	// peut choisir un niveau de mipmap absurde (images floues et étalées)
	vec2 gx = dFdx(u0) / G;
	vec2 gy = dFdy(u0) / G;
	float n = tramage(FRAGCOORD.xy);
	if (n >= v_io.x || n < v_io.y) discard;
	if (ortho) {
		// ombre : la photo dominante seule suffit (couverture)
		vec4 A = v_a0;
		vec4 B = v_b0;
		vec2 uu = u0;
		if (v_a1.w > A.w) { A = v_a1; B = v_b1; uu = u1; }
		if (v_a2.w > A.w) { A = v_a2; B = v_b2; uu = u2; }
		if (!dedans(uu) || textureGrad(atlas_couleur, adr(B, uu), gx, gy).a < 0.5) discard;
		ALBEDO = vec3(0.0);
	} else {
	vec3 a0 = adr(v_b0, u0);
	vec3 a1 = adr(v_b1, u1);
	vec3 a2 = adr(v_b2, u2);
	// la photo dominante d'abord : si elle est vide ici et pèse au moins la moitié, le mélange
	// ne peut pas atteindre le seuil : on s'arrête (la plupart des pixels d'un panneau sont vides)
	float w0 = dedans(u0) ? v_a0.w : 0.0;
	float w1 = dedans(u1) ? v_a1.w : 0.0;
	float w2 = dedans(u2) ? v_a2.w : 0.0;
	vec4 c0 = vec4(0.0), c1 = vec4(0.0), c2 = vec4(0.0);
	if (w0 >= w1 && w0 >= w2) {
		c0 = textureGrad(atlas_couleur, a0, gx, gy);
		if (c0.a < 0.01 && w0 >= 0.5) discard;
		if (w1 > 0.001) c1 = textureGrad(atlas_couleur, a1, gx, gy);
		if (w2 > 0.001) c2 = textureGrad(atlas_couleur, a2, gx, gy);
	} else if (w1 >= w2) {
		c1 = textureGrad(atlas_couleur, a1, gx, gy);
		if (c1.a < 0.01 && w1 >= 0.5) discard;
		if (w0 > 0.001) c0 = textureGrad(atlas_couleur, a0, gx, gy);
		if (w2 > 0.001) c2 = textureGrad(atlas_couleur, a2, gx, gy);
	} else {
		c2 = textureGrad(atlas_couleur, a2, gx, gy);
		if (c2.a < 0.01 && w2 >= 0.5) discard;
		if (w0 > 0.001) c0 = textureGrad(atlas_couleur, a0, gx, gy);
		if (w1 > 0.001) c1 = textureGrad(atlas_couleur, a1, gx, gy);
	}
	float k0 = w0 * c0.a, k1 = w1 * c1.a, k2 = w2 * c2.a;
	float cov = k0 + k1 + k2;
	if (cov < 0.5) discard;
	vec3 alb = (c0.rgb * k0 + c1.rgb * k1 + c2.rgb * k2) / cov;
	vec3 nrm = vec3(0.0);
	float ao = 0.0;
	if (k0 > 0.001) { vec4 b = textureGrad(atlas_normale, a0, gx, gy); nrm += oct_dec(b.rg) * k0; ao += b.b * k0; }
	if (k1 > 0.001) { vec4 b = textureGrad(atlas_normale, a1, gx, gy); nrm += oct_dec(b.rg) * k1; ao += b.b * k1; }
	if (k2 > 0.001) { vec4 b = textureGrad(atlas_normale, a2, gx, gy); nrm += oct_dec(b.rg) * k2; ao += b.b * k2; }
	vec3 nl = normalize(nrm + vec3(0.0, 0.0001, 0.0));
	ao /= cov;
	vec3 nw = rot_y(nl, v_misc.xy);
	alb *= v_nu4.rgb;
	float s = 0.0;
	if (v_misc.w > 0.01) {
		s = clamp(v_misc.w * smoothstep(0.3, 0.8, nw.y) * 1.4, 0.0, 1.0);
		alb = mix(alb, vec3(0.82, 0.85, 0.9) * mix(1.0, ao, 0.5), s);
	}
	// sous les couronnes, au cœur des forêts : à l'ombre (les imposteurs n'ont pas d'ombre propre)
	float qy = (v_pos + ray * (dot(v_cr.xyz - v_pos, v_a0.xyz) / min(dot(ray, v_a0.xyz), -0.0001))).y;
	float dessous = 1.0 - smoothstep(v_io.z - 2.0, v_io.z + 3.0, qy);
	float ombre = dessous * smoothstep(0.35, 0.85, v_nu4.w);
	alb *= mix(1.0, 0.42, ombre);
	// seules les feuilles laissent passer la lumière (les troncs, gris ou bruns, non)
	float feuille = smoothstep(0.005, 0.05, alb.g - max(alb.r, alb.b) * 0.95) * (1.0 - ombre);
	ALBEDO = alb;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	BACKLIGHT = alb * 0.4 * (1.0 - s) * feuille;
	AO = ao;
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = 0.75;
	SPECULAR = 0.28;
	}
}
