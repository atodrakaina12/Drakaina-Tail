// L'eau des rivières, des lacs et de la mer : ce qu'elles ont en commun.
// On voit : le fond à travers l'eau (réfraction ; la lumière est absorbée avec la distance parcourue
// dans l'eau, le rouge d'abord, puis le vert), la lumière diffusée dans l'eau (sa couleur propre),
// les reflets (le ciel par Godot ; les rives, les arbres et les montagnes en suivant le rayon réfléchi
// dans l'image), la lumière qui danse au fond (caustiques) ; l'écume est ajoutée par chaque eau.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D caus_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 absorption = vec3(0.42, 0.11, 0.085);          // par mètre : eau claire
uniform vec3 diffusion = vec3(0.004, 0.014, 0.014);             // lumière renvoyée par l'eau profonde (linéaire)
uniform float trouble = 0.0;                                 // eau chargée : 0 claire, 1 très trouble
uniform float reflets = 1.0;                                 // reflets trouvés dans l'image (0 : ciel seul)
global uniform float night;

// point de la scène (repère vue) derrière ce pixel de l'écran
vec3 scene_vue(vec2 suv, mat4 ip) {
	float z = textureLod(depth_tex, suv, 0.0).r;
	vec4 p = ip * vec4(suv * 2.0 - 1.0, z, 1.0);
	return p.xyz / p.w;
}

vec2 vers_ecran(vec3 p, mat4 proj) {
	vec4 c = proj * vec4(p, 1.0);
	return c.xy / c.w * 0.5 + 0.5;
}

float fresnel_eau(vec3 n, vec3 v) {
	float c = clamp(dot(n, v), 0.0, 1.0);
	return 0.02 + 0.98 * pow(1.0 - c, 5.0);
}

// reflets de ce qui borde l'eau : on suit le rayon réfléchi dans l'image (repère vue).
// Rend la couleur trouvée et la confiance (0 : rien trouvé, le ciel de Godot fait le reflet).
vec4 reflet_image(vec3 vp, vec3 vn, mat4 proj, mat4 ip) {
	vec3 r = reflect(normalize(vp), vn);
	if (r.z > 0.15) return vec4(0.0);                 // vers la caméra : hors de l'image
	float pas = 0.35 + 0.012 * length(vp);
	vec3 p = vp;
	vec3 prev = p;
	for (int i = 0; i < 24; i++) {
		prev = p;
		p += r * pas;
		pas *= 1.2;
		if (p.z > -0.05) break;
		vec2 uv = vers_ecran(p, proj);
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) break;
		float dz = scene_vue(uv, ip).z - p.z;          // > 0 : le rayon est passé derrière la scène
		if (dz > 0.0) {
			if (dz > pas * 3.0 + 1.5) continue;           // un objet bien devant : pas un vrai contact
			vec3 a = prev;
			vec3 b = p;
			for (int j = 0; j < 5; j++) {
				vec3 m = (a + b) * 0.5;
				if (scene_vue(vers_ecran(m, proj), ip).z - m.z > 0.0) b = m; else a = m;
			}
			vec2 ub = vers_ecran(b, proj);
			vec2 e = smoothstep(vec2(0.0), vec2(0.07), ub) * smoothstep(vec2(1.0), vec2(0.93), ub);
			float conf = e.x * e.y * (1.0 - float(i) / 24.0 * 0.4);
			return vec4(textureLod(screen_tex, ub, 0.0).rgb, conf);
		}
	}
	return vec4(0.0);
}

// toute la lumière de l'eau.
// vp : point de la surface (repère vue) ; vn : normale de la surface (repère vue) ; wxz : position (monde).
// alb : lumière diffusée dans l'eau (éclairée par Godot) ; emi : fond vu à travers + reflets trouvés ;
// spec : part du reflet du ciel laissée à Godot ; prof : distance parcourue dans l'eau jusqu'au fond.
void eau_lumiere(vec3 vp, vec3 vn, vec2 suv, mat4 proj, mat4 ip, mat4 vm, vec2 wxz, float t, float caus_k,
		out vec3 alb, out vec3 emi, out float spec, out float prof) {
	vec3 v = -normalize(vp);
	vec3 up = normalize((vm * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 s0 = scene_vue(suv, ip);
	float d0 = max(0.0, length(s0) - length(vp));
	// réfraction : le fond est déplacé par les rides (mais jamais ce qui est devant l'eau)
	vec2 ruv = clamp(suv + (vn.xy - up.xy * dot(vn, up)) * 0.04 * clamp(d0, 0.0, 1.5), vec2(0.001), vec2(0.999));
	vec3 s1 = scene_vue(ruv, ip);
	if (s1.z > vp.z - 0.02) { ruv = suv; s1 = s0; }
	float d = max(0.0, length(s1) - length(vp));
	prof = d;
	float h = d * clamp(dot(v, up), 0.05, 1.0);          // profondeur verticale du fond sous la surface
	vec3 fond = textureLod(screen_tex, ruv, 0.0).rgb;
	// lumière qui danse sur le fond peu profond
	vec2 cu = wxz;
	float c1 = texture(caus_tex, cu / 3.3 + vec2(t * 0.031, t * 0.017)).r;
	float c2 = texture(caus_tex, cu / 2.4 + vec2(-t * 0.023, t * 0.036)).r;
	float caus = min(c1, c2) * 1.8 * exp(-h / 2.2) * smoothstep(0.02, 0.25, h) * (1.0 - night) * caus_k;
	fond *= 1.0 + caus;
	vec3 T = exp(-absorption * (d + h) * (1.0 + trouble * 5.0));
	float F = fresnel_eau(vn, v);
	vec4 rf = reflets > 0.5 ? reflet_image(vp, vn, proj, ip) : vec4(0.0);
	float bord = smoothstep(0.0, 0.12, d);
	rf.a *= bord;
	emi = fond * T * (1.0 - F * bord) + rf.rgb * F * rf.a;
	alb = diffusion * (1.0 - dot(T, vec3(0.3333))) * (1.0 - F);
	spec = (1.0 - rf.a) * bord;
}
