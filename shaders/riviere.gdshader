shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Rivières : ruban posé sur le lit creusé par le générateur. Le courant suit le ruban
// (UV.y = distance le long de la rivière, UV.x = travers ; UV2 = sens du courant), plus vif
// dans les pentes : rapides, puis cascades d'eau blanche dans les torrents de montagne.

#include "res://shaders/eau_commun.gdshaderinc"

uniform vec3 ecume_col : source_color = vec3(0.86, 0.89, 0.89);
varying float vlarg;
varying float vvit;
varying float vpente;
varying vec2 vflux;
varying vec3 wpos;

void vertex() {
	vlarg = COLOR.r * 100.0;
	vvit = COLOR.g * 4.0;
	vpente = COLOR.b;
	vflux = UV2;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	vec2 f = normalize(vflux + vec2(0.00001, 0.0));
	vec2 sd = vec2(-f.y, f.x);
	float across = UV.x * vlarg;
	float along = UV.y;
	float vit = vvit;
	float rapide = smoothstep(0.04, 0.14, vpente);
	float blanc = smoothstep(0.12, 0.32, vpente);
	// rides qui descendent le courant
	vec2 a = vec2(across / 7.0, along / 7.0 - t * vit / 7.0);
	vec2 b = vec2(across / 2.6 + 0.37, along / 2.6 - t * vit * 1.15 / 2.6);
	vec2 n1 = texture(nrm_tex, a).rg * 2.0 - 1.0;
	vec2 n2 = texture(nrm_tex, b).rg * 2.0 - 1.0;
	float dist = length(VERTEX);
	float force = (0.18 + 0.3 * clamp(vit, 0.0, 2.0) + rapide * 0.6) * mix(1.0, 0.45, smoothstep(30.0, 500.0, dist));
	vec2 g = (n1 * 0.6 + n2 * 0.4) * force;
	vec3 nw = normalize(vec3(0.0, 1.0, 0.0) + vec3(sd.x, 0.0, sd.y) * g.x + vec3(f.x, 0.0, f.y) * g.y);
	vec3 vn = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec3 alb; vec3 emi; float spec; float prof;
	eau_lumiere(VERTEX, vn, SCREEN_UV, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, VIEW_MATRIX, wpos.xz, t, 1.0 - rapide, alb, emi, spec, prof);
	// écume : eau blanche des cascades, rapides, remous le long des berges
	float fo = texture(foam_tex, vec2(across / 4.0, along / 4.0 - t * vit * 0.9 / 4.0)).r;
	float fo2 = texture(foam_tex, vec2(across / 1.7 + 0.5, along / 1.7 - t * vit * 1.35 / 1.7)).r;
	float bulles = smoothstep(0.35, 0.85, fo * fo2 * 2.2);
	float bord = 1.0 - smoothstep(0.05, 0.6, prof);
	float ecume = blanc * (0.6 + 0.4 * bulles) + rapide * (1.0 - blanc) * bulles * 0.55 + bord * bulles * 0.3 * clamp(vit, 0.2, 1.0);
	ecume = clamp(ecume, 0.0, 1.0) * smoothstep(0.0, 0.05, prof);
	ALBEDO = mix(alb, ecume_col, ecume);
	EMISSION = emi * (1.0 - ecume);
	SPECULAR = 0.35 * spec * (1.0 - ecume * 0.8);
	ROUGHNESS = mix(0.05, 0.5, ecume);
	NORMAL = vn;
	ALPHA = 1.0;
}
