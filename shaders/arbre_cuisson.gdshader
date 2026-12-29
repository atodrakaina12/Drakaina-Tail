shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;
// Cuisson des imposteurs : chaque arbre est photographié sous 64 angles.
// passe 0 : couleur (avec l'ombre du cœur du houppier) et couverture ;
// passe 1 : normale (codage octaédrique sur r, g) et occlusion (b).
// Les valeurs sont écrites en « linéaire » : la vue les réencode en sRGB, on retrouve donc
// exactement les nombres voulus dans l'image.

uniform bool feuillage = false;
uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_albedo2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float haut2 = 9.0;
uniform float ecorce_v = 1.0;
uniform vec3 teinte : source_color = vec3(1.0);
uniform vec3 teinte_morte : source_color = vec3(0.55, 0.42, 0.25);
uniform float neige_ok = 0.0;
uniform float souplesse = 1.0;
uniform float translucide = 0.5;
uniform int passe = 0;

varying vec4 vc;
varying vec2 vu2;
varying vec3 vwn;

void vertex() {
	vc = COLOR;
	vu2 = UV2;
	vwn = NORMAL;
}

vec3 vers_lineaire(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
vec2 oct_code(vec3 n) {
	n /= (abs(n.x) + abs(n.y) + abs(n.z));
	vec2 p = n.xz;
	if (n.y < 0.0) p = (1.0 - abs(p.yx)) * vec2(p.x >= 0.0 ? 1.0 : -1.0, p.y >= 0.0 ? 1.0 : -1.0);
	return p * 0.5 + 0.5;
}

void fragment() {
	vec3 alb;
	float a = 1.0;
	if (feuillage) {
		vec4 t = texture(tex_albedo, UV);
		a = t.a;
		alb = t.rgb * teinte;
		if (vu2.y > 1.5) alb = vec3(dot(t.rgb, vec3(0.3, 0.59, 0.11))) * 2.2 * teinte_morte;   // palme sèche
	} else {
		vec2 uv = vec2(UV.x, UV.y * ecorce_v);
		alb = texture(tex_albedo, uv).rgb;
		if (haut2 < 1.5) alb = mix(alb, texture(tex_albedo2, uv).rgb, smoothstep(haut2 - 0.08, haut2 + 0.08, vu2.x));
		alb *= teinte;
	}
	if (passe == 0) {
		ALBEDO = alb * mix(1.0, vc.a, 0.5);
	} else {
		vec3 nn = normalize(vwn);
		if (!feuillage && !FRONT_FACING) nn = -nn;
		ALBEDO = vers_lineaire(vec3(oct_code(nn), vc.a));
	}
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
