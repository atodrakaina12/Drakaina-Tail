// Fonctions communes au sol et à tout ce qui pousse dessus (herbe, fleurs, buissons…) :
// même hauteur exactement (relief bicubique + rochers), mêmes champs, même climat.

uniform sampler2D hmap : filter_nearest, repeat_disable;
uniform sampler2D rug : filter_linear, repeat_disable;       // amplitude du relief rocheux (16 m)
uniform sampler2D routes : filter_linear, repeat_disable;    // routes (8 m) : décalage vers l'axe, demi-largeur, revêtement
uniform float hmin = -180.0;
uniform float hrange = 2780.0;
global uniform vec3 lod_center;    // caméra principale (même valeur pour l'image et les ombres)

const float STEPM = 8.0;
const float HALFW = 16384.0;
const float RUG_M = 3.0;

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
// route la plus proche : xy = décalage du point vers l'axe de la route (m), z = demi-largeur de la chaussée (m),
// w = revêtement (0 : pas de route, 1 : pavés, 2 : terre, 3 : sentier, 4 : sous un pont)
vec4 route_at(vec2 xz) {
	vec2 g = (xz + HALFW) / STEPM;
	vec4 r = textureLod(routes, (g + 0.5) / 4097.0, 0.0);
	float m = texelFetch(routes, clamp(ivec2(floor(g + 0.5)), ivec2(0), ivec2(4096)), 0).a * 255.0;
	return vec4((r.rg * 255.0 - 127.5) * 0.125, r.b * 8.0, floor((m - 15.0) / 40.0 + 0.5));
}
// relief rocheux : effacé sur les routes (à moitié sur les sentiers de montagne)
float rock_amp(vec2 xz) {
	float a = textureLod(rug, ((xz + HALFW) / 16.0 + 0.5) / 2049.0, 0.0).r * RUG_M;
	if (a > 0.001) {
		vec4 r = route_at(xz);
		if (r.w > 0.5) {
			float k = smoothstep(r.z + 0.5, r.z + 5.0, length(r.xy));
			a *= r.w > 2.5 ? mix(0.35, 1.0, k) : k;
		}
	}
	return a;
}
// relief rocheux (même calcul que WD.rock_detail) ; k1, k2 : atténuation des deux octaves
float rock_detail(vec2 xz, float k1, float k2) {
	return 0.65 * k1 * vn(xz / 13.0) + 0.35 * k2 * (1.0 - 2.0 * abs(vn(xz / 4.5 + 37.0)));
}
// hauteur du sol telle que le sol l'affiche (les rochers s'effacent avec la distance à la caméra)
float ground_height(vec2 xz) {
	float hgt = height_at(xz);
	float amp = rock_amp(xz);
	if (amp > 0.001) {
		float d = length(xz - lod_center.xz);
		hgt += amp * rock_detail(xz, 1.0 - smoothstep(180.0, 300.0, d), 1.0 - smoothstep(70.0, 140.0, d));
	}
	return hgt;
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
// parcelles des champs : x = culture (0 pré, 1 culture verte, 2 blé, 3 labour), y = 0 sur les bords (chemins herbeux)
// nv = bruit très large (texture de bruit en xz / 3500), le même que le sol
vec2 field_info(vec2 xz, float nv) {
	float fa = 0.35 + 0.55 * round((nv - 0.5) * 6.0);
	vec2 fr = mat2(vec2(cos(fa), -sin(fa)), vec2(sin(fa), cos(fa))) * xz;
	vec2 g = fr / vec2(140.0, 95.0) + vec2(fa * 7.0, fa * 3.0);
	vec2 cell = floor(g);
	float hs = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float kf = hs < 0.22 ? 2.0 : (hs < 0.34 ? 3.0 : (hs < 0.7 ? 1.0 : 0.0));
	vec2 cf = fract(g);
	float border = smoothstep(0.0, 0.03, min(min(cf.x, 1.0 - cf.x), min(cf.y, 1.0 - cf.y) * 1.47));
	return vec2(kf, border);
}
// orientation des sillons d'une parcelle
float field_angle(float nv) {
	return 0.35 + 0.55 * round((nv - 0.5) * 6.0);
}

// combien il reste de végétation ici (0 sur la chaussée) ; garde : marge en plus de la chaussée
float hors_route(vec2 xz, float garde) {
	vec4 r = route_at(xz);
	if (r.w < 0.5) return 1.0;
	float d = length(r.xy);
	if (r.w > 3.5) return smoothstep(r.z + 1.6, r.z + 2.2, d);     // sous un pont : rien ne pousse à travers le tablier
	float k = smoothstep(r.z + garde - 0.25, r.z + garde + 0.35, d);
	// au milieu des routes de terre : une bande d'herbe rase entre les ornières
	if (r.w > 1.5 && r.w < 2.5) k = max(k, (1.0 - smoothstep(0.16, 0.32, d)) * 0.7);
	return k;
}
