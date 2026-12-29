shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Lacs et étangs : eau calme. Rides du vent par endroits, miroir ailleurs (les rives, les arbres et
// les montagnes s'y reflètent), fond visible près des berges, petite écume qui lèche le rivage.

#include "res://shaders/eau_commun.gdshaderinc"

uniform vec3 ecume_col : source_color = vec3(0.84, 0.87, 0.86);
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	vec2 w = wpos.xz;
	// risées : le vent ride le lac par plaques qui se déplacent, le reste est un miroir
	float ris = texture(foam_tex, w / 230.0 + vec2(t * 0.004, t * 0.0025)).r;
	float vent = smoothstep(0.35, 0.75, ris);
	vec2 n1 = texture(nrm_tex, w / 9.0 + vec2(t * 0.018, t * 0.011)).rg * 2.0 - 1.0;
	vec2 n2 = texture(nrm_tex, w / 3.1 + vec2(-t * 0.026, t * 0.031)).rg * 2.0 - 1.0;
	vec2 n3 = texture(nrm_tex, w / 31.0 + vec2(t * 0.006, -t * 0.004)).rg * 2.0 - 1.0;
	float dist = length(VERTEX);
	float lointain = mix(1.0, 0.35, smoothstep(40.0, 900.0, dist));
	vec2 g = (n1 * 0.5 + n2 * 0.35) * (0.12 + 0.5 * vent) * lointain + n3 * 0.06;
	vec3 nw = normalize(vec3(g.x, 1.0, g.y));
	vec3 vn = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec3 alb; vec3 emi; float spec; float prof;
	eau_lumiere(VERTEX, vn, SCREEN_UV, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, VIEW_MATRIX, w, t, 1.0, alb, emi, spec, prof);
	// le long du rivage : une ligne d'écume qui avance et recule doucement
	float fo = texture(foam_tex, w / 3.0 + vec2(t * 0.02, t * 0.013)).r;
	float vague = 0.5 + 0.5 * sin(t * 0.9 - prof * 14.0 + fo * 2.0);
	float ecume = clamp((1.0 - smoothstep(0.02, 0.3, prof)) * (0.25 + fo * 0.7) * (0.4 + vague * 0.6) - 0.2, 0.0, 1.0) * smoothstep(0.0, 0.03, prof);
	ALBEDO = mix(alb, ecume_col, ecume);
	EMISSION = emi * (1.0 - ecume);
	SPECULAR = 0.35 * spec * (1.0 - ecume);
	ROUGHNESS = mix(mix(0.02, 0.07, vent), 0.45, ecume);
	NORMAL = vn;
	ALPHA = 1.0;
}
