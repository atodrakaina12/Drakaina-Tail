shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;
// La mer : houle à plusieurs échelles, eau turquoise sur le sable des hauts-fonds et bleu profond au
// large, reflets des côtes et des îles, vagues qui déferlent en écume sur les plages.

#include "res://shaders/eau_commun.gdshaderinc"

uniform vec3 ecume_col : source_color = vec3(0.9, 0.93, 0.93);
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	vec2 w = wpos.xz;
	vec2 n1 = texture(nrm_tex, w / 17.0 + vec2(t * 0.013, t * 0.008)).rg * 2.0 - 1.0;
	vec2 n2 = texture(nrm_tex, w / 43.0 + vec2(-t * 0.006, t * 0.012)).rg * 2.0 - 1.0;
	vec2 n3 = texture(nrm_tex, w / 6.5 + vec2(t * 0.025, -t * 0.017)).rg * 2.0 - 1.0;
	vec2 n4 = texture(nrm_tex, w / 140.0 + vec2(t * 0.0025, t * 0.004)).rg * 2.0 - 1.0;
	float dist = length(VERTEX);
	float lointain = mix(1.0, 0.32, smoothstep(50.0, 1500.0, dist));
	vec2 g = (n1 * 0.45 + n2 * 0.35 + n3 * 0.22) * lointain * 0.7 + n4 * 0.12;
	vec3 nw = normalize(vec3(g.x, 1.0, g.y));
	vec3 vn = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec3 alb; vec3 emi; float spec; float prof;
	eau_lumiere(VERTEX, vn, SCREEN_UV, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, VIEW_MATRIX, w, t, 1.0, alb, emi, spec, prof);
	// vagues qui déferlent : des lignes d'écume qui avancent vers la plage et s'effacent
	float fo = texture(foam_tex, w / 5.0 + vec2(t * 0.02, t * 0.013)).r;
	float fo2 = texture(foam_tex, w / 13.0 - vec2(t * 0.011, t * 0.007)).r;
	float pres = 1.0 - smoothstep(0.0, 2.2, prof);
	float front = fract(t * 0.11 - prof * 0.32 + fo2 * 0.25);
	float ligne = smoothstep(0.0, 0.08, front) * (1.0 - smoothstep(0.08, 0.45, front));
	float ecume = clamp(pres * (ligne * 1.2 + (1.0 - smoothstep(0.0, 0.45, prof)) * 0.6) * (0.35 + fo * 0.9) - 0.18, 0.0, 1.0);
	ecume *= smoothstep(0.0, 0.04, prof);
	ALBEDO = mix(alb, ecume_col, ecume);
	EMISSION = emi * (1.0 - ecume);
	SPECULAR = 0.35 * spec * (1.0 - ecume);
	ROUGHNESS = mix(0.04, 0.5, ecume);
	NORMAL = vn;
	ALPHA = 1.0;
}
