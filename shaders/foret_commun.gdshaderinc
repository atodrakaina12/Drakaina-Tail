// Arbres : carte des arbres (une case de 6 m, un octet), hachage, vent, fondus entre niveaux
// de détail. Le jeu fait exactement le même calcul sur le processeur (Foret.gd) pour les arbres
// proches : les maillages et les imposteurs lointains tombent au même endroit.

#include "res://shaders/terrain_commun.gdshaderinc"

uniform sampler2D ctl1 : filter_linear, repeat_disable;     // forêt, neige, désert, canyon
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
global uniform float wind_strength;

const float CASE = 6.0;
const float TAILLES = 7.0;

// hasard d'une case, entre -1 et 1 (même entier que WD._hash)
float hc(ivec2 c, ivec2 k) {
	return hash2(c + k);
}
ivec2 case_de(vec2 xz) {
	return ivec2(floor((xz + HALFW) / CASE));
}
// taille, orientation et nuance d'un arbre d'après sa case et sa classe de taille
float arbre_echelle(ivec2 c, int sz) {
	return 0.62 + 0.1 * float(sz) + 0.05 * hc(c, ivec2(3, 1));
}
vec2 arbre_xz(ivec2 c) {
	return vec2(-HALFW) + (vec2(c) + 0.5) * CASE + vec2(hc(c, ivec2(1013, 77)), hc(c, ivec2(-311, 2203))) * 0.42 * CASE;
}
float arbre_yaw(ivec2 c) {
	return hc(c, ivec2(57, -991)) * PI;
}
// nuance du feuillage d'un arbre (un peu plus jaune, plus sombre, plus bleuté…)
vec3 arbre_nuance(ivec2 c) {
	float a = hc(c, ivec2(-77, 1999));
	float b = hc(c, ivec2(401, -13));
	return vec3(1.0 + 0.1 * a, 1.0 + 0.06 * a - 0.03 * b, 1.0 - 0.12 * a + 0.06 * b) * (0.9 + 0.12 * b);
}
// neige posée sur les branches (résineux du nord)
float arbre_neige(vec2 xz) {
	float s = textureLod(ctl1, ((xz + HALFW) / 16.0 + 0.5) / 2049.0, 0.0).g;
	return smoothstep(0.25, 0.65, s);
}
// tramage stable à l'écran pour fondre un niveau de détail dans le suivant
float tramage(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}
// rafales : de grandes vagues de vent qui traversent les forêts
float rafale(vec2 xz) {
	vec2 dir = normalize(vec2(1.0, 0.35));
	float g = textureLod(bruit, xz / 260.0 - dir * TIME * 0.018, 0.0).g;
	return 0.55 + 0.9 * g * g;
}
