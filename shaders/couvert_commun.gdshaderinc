// Ce qui pousse sur le sol (herbe, fleurs, buissons, fougères, blé) : posé sur le GPU.
// Chaque touffe est une instance d'un MultiMesh qui suit la caméra ; le shader la pose sur le sol
// (même hauteur que le sol), décide si elle pousse ici (climat, pente, champs, eau) et la fait bouger
// (vent, passage du joueur).

#include "res://shaders/terrain_commun.gdshaderinc"

uniform sampler2D ctl1 : filter_linear, repeat_disable;   // forêt, neige, désert, canyon
uniform sampler2D ctl2 : filter_linear, repeat_disable;   // cultures, plage, marais, humidité
uniform sampler2D ctl3 : filter_linear, repeat_disable;   // résineux, jungle, erg, température
uniform sampler2D ctl4 : filter_linear, repeat_disable;   // eau, rives
uniform sampler2D macro : source_color, filter_linear, repeat_disable;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform vec2 ring = vec2(0.0, 40.0);       // couronne où l'on dessine (m) : début, fin
uniform float densite = 1.0;               // selon la qualité
global uniform float wind_strength;
global uniform vec3 player_pos;

vec4 ctl_at(sampler2D t, vec2 xz) {
	return textureLod(t, ((xz + HALFW) / 16.0 + 0.5) / 2049.0, 0.0);
}
vec3 macro_at(vec2 xz) {
	return textureLod(macro, (xz + HALFW) / 32768.0, 0.0).rgb;
}
float rnd(vec2 p, float k) {
	return fract(sin(dot(p, vec2(12.9898 + k, 78.233 - k * 1.7))) * 43758.5453);
}
float noise_at(vec2 xz, float scale, int ch) {
	vec4 n = textureLod(bruit, xz / scale + vec2(0.37, 0.61), 0.0);
	return ch == 0 ? n.r : (ch == 1 ? n.g : (ch == 2 ? n.b : n.a));
}
// pente (1 - n.y) d'après le relief tous les 8 m
float ground_slope(vec2 xz) {
	vec2 f = (xz + HALFW) / STEPM;
	ivec2 i = ivec2(floor(f + 0.5));
	float gx = (hf(i + ivec2(1, 0)) - hf(i - ivec2(1, 0))) * hrange / (2.0 * STEPM);
	float gz = (hf(i + ivec2(0, 1)) - hf(i - ivec2(0, 1))) * hrange / (2.0 * STEPM);
	return 1.0 - inversesqrt(1.0 + gx * gx + gz * gz);
}
float ring_fade(float d) {
	float a = ring.x > 0.0 ? smoothstep(ring.x - 6.0, ring.x + 6.0, d) : 1.0;
	float b = 1.0 - smoothstep(ring.y * 0.72, ring.y, d);
	return a * b;
}
// vent : des rafales qui traversent les prés
vec2 wind_push(vec2 xz, float h01, float tall, float stiff) {
	vec2 dir = normalize(vec2(1.0, 0.35));
	float g = textureLod(bruit, xz / 53.0 - dir * TIME * 0.05, 0.0).r;
	float w = wind_strength * (0.25 + 1.5 * g * g) * (0.82 + 0.18 * sin(TIME * 2.1 + xz.x * 0.9 + xz.y * 0.5));
	return dir * w * 0.28 * tall * h01 * h01 / stiff;
}
// le joueur écarte ce qui pousse autour de lui
vec2 player_bend(vec2 xz, float ground, float h01, float tall) {
	vec2 dv = xz - player_pos.xz;
	float d = length(dv);
	float near = (1.0 - smoothstep(0.2, 1.0, d)) * (1.0 - smoothstep(1.2, 2.5, abs(player_pos.y - ground)));
	return dv / max(d, 0.01) * near * 0.6 * tall * h01;
}
vec3 lin(vec3 c) {
	return pow(c, vec3(2.2));
}
// ce qui empêche toute végétation : eau, neige, désert, roche nue
float growable(vec4 c1, vec4 c2, vec4 c4, float sl) {
	float g = 1.0;
	g *= 1.0 - smoothstep(0.25, 0.55, c1.g);     // neige
	g *= 1.0 - smoothstep(0.15, 0.45, c1.b);     // désert
	g *= 1.0 - smoothstep(0.25, 0.55, c1.a);     // canyon
	g *= 1.0 - smoothstep(0.28, 0.40, sl);       // roche nue
	g *= 1.0 - smoothstep(0.12, 0.45, c4.r);     // eau
	return g;
}
