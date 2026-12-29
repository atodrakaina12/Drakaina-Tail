shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Arbres proches (vrais maillages) : écorce (photo + relief) ou cartes de feuillage.
// Vent : le tronc ploie, les branches se balancent, les feuilles frémissent.
// Les niveaux de détail se relaient par un tramage à l'écran (aucun saut brusque).

#include "res://shaders/foret_commun.gdshaderinc"

uniform bool feuillage = false;
uniform sampler2D tex_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_albedo2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float haut2 = 9.0;            // au-dessus de cette hauteur relative : deuxième écorce (pin : rousse)
uniform float ecorce_v = 1.0;         // largeur / hauteur de la photo d'écorce
uniform vec3 teinte : source_color = vec3(1.0);
uniform vec3 teinte_morte : source_color = vec3(0.55, 0.42, 0.25);
uniform float neige_ok = 0.0;         // ce feuillage retient la neige (résineux)
uniform float souplesse = 1.0;
uniform float translucide = 0.5;
instance uniform vec4 bande = vec4(-1.0, 0.0, 1000000.0, 2000000.0);   // apparaît de x à y, disparaît de z à w (m)

varying vec4 vc;
varying vec2 vu2;
varying float vin;
varying float vout;
varying vec3 vnu;
varying float vsn;
varying vec3 vwn;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float d = length(root.xz - lod_center.xz);
	float tin = bande.x < 0.0 ? 1.0 : smoothstep(bande.x, bande.y, d);
	float tout = smoothstep(bande.z, bande.w, d);
	vin = tin;
	vout = tout;
	ivec2 c = case_de(root.xz);
	vnu = arbre_nuance(c);
	vsn = neige_ok * arbre_neige(root.xz);
	vc = COLOR;
	vu2 = UV2;
	if (tin <= 0.0 || tout >= 1.0) {
		VERTEX = root;
	} else {
		float sc = length(MODEL_MATRIX[1].xyz);
		vec3 rel = VERTEX - root;
		float hgt = max(rel.y, 0.0);
		float h01 = UV2.x;
		vec2 wd = normalize(vec2(1.0, 0.35));
		float g = rafale(root.xz) * wind_strength;
		float tp = hc(c, ivec2(9, 9)) * 3.14;
		// le tronc ploie : le haut davantage que le bas
		float sway = (0.65 + 0.35 * sin(TIME * 0.8 + tp)) * g * 0.010 * souplesse;
		vec3 off = vec3(wd.x, 0.0, wd.y) * sway * h01 * h01 * hgt;
		// les branches se balancent, leurs bouts davantage
		float fl = COLOR.r;
		float bb = sin(TIME * 1.7 + COLOR.b * 6.283 + tp) * 0.6 + sin(TIME * 2.9 + COLOR.b * 11.0) * 0.4;
		off += (vec3(wd.x, 0.0, wd.y) * 0.5 + vec3(0.0, 0.45, 0.0)) * fl * fl * bb * g * 0.22 * sc * souplesse;
		// les feuilles frémissent
		float fr = COLOR.g * sin(TIME * 7.3 + COLOR.b * 37.0 + rel.y * 1.7 + rel.x) * g * 0.045 * sc;
		off += NORMAL * fr;
		VERTEX += off;
	}
	vwn = NORMAL;
}

void fragment() {
	// textures lues avant le « discard » du tramage (mipmaps justes)
	vec4 t = texture(tex_albedo, feuillage ? UV : vec2(UV.x, UV.y * ecorce_v));
	vec3 nm = texture(tex_normal, vec2(UV.x, UV.y * ecorce_v)).rgb;
	vec3 t2 = texture(tex_albedo2, vec2(UV.x, UV.y * ecorce_v)).rgb;
	float n = tramage(FRAGCOORD.xy);
	if (n >= vin || n < vout) discard;
	vec3 alb;
	float a = 1.0;
	float ao = vc.a;
	if (feuillage) {
		a = t.a;
		alb = t.rgb * teinte * vnu;
		if (vu2.y > 1.5) alb = vec3(dot(t.rgb, vec3(0.3, 0.59, 0.11))) * 2.2 * teinte_morte;   // palme sèche
		if (!FRONT_FACING) NORMAL = -NORMAL;      // garder la normale arrondie de la couronne
		ROUGHNESS = 0.62;
		SPECULAR = 0.35;
	} else {
		alb = t.rgb;
		if (haut2 < 1.5) alb = mix(alb, t2, smoothstep(haut2 - 0.08, haut2 + 0.08, vu2.x));
		alb *= teinte;
		NORMAL_MAP = nm;
		NORMAL_MAP_DEPTH = 1.2;
		ROUGHNESS = 0.92;
		SPECULAR = 0.2;
	}
	// neige sur ce qui regarde le ciel
	float s = 0.0;
	if (vsn > 0.01) {
		float up = smoothstep(0.15, 0.65, normalize(vwn).y + (feuillage ? 0.15 : -0.2));
		s = clamp(vsn * up * 1.4, 0.0, 1.0);
		alb = mix(alb, vec3(0.82, 0.85, 0.9), s);
	}
	if (feuillage) BACKLIGHT = alb * translucide * (1.0 - s);
	ALBEDO = alb * mix(1.0, ao, 0.5);
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
