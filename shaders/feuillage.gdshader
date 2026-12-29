shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// Buissons (mode 0) et fougères (mode 1) : des cartes de feuillage (branches de photo, frondes dessinées).
// Buisson : normales arrondies depuis le centre (lumière douce, comme une boule de feuilles).

#include "res://shaders/couvert_commun.gdshaderinc"

uniform int mode = 0;
uniform sampler2D feuilles : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 vtint;
varying float vin;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float d = length(root.xz - lod_center.xz);
	float fade = ring_fade(d);
	float keep = 0.0;
	float sc = 1.0;
	vec3 tint = vec3(1.0);
	if (fade > 0.01) {
		vec4 c1 = ctl_at(ctl1, root.xz), c2 = ctl_at(ctl2, root.xz), c3 = ctl_at(ctl3, root.xz), c4 = ctl_at(ctl4, root.xz);
		float sl = ground_slope(root.xz);
		float forest = c1.r, farm = c2.r, moist = c2.a, temp = c3.a, conif = c3.r;
		float g = growable(c1, c2, c4, sl);
		float dens = 0.0;
		if (mode == 0) {
			float nv = textureLod(bruit, root.xz / 3500.0 + vec2(0.11, 0.83), 0.0).r;
			vec2 fi = farm > 0.04 ? field_info(root.xz, nv) : vec2(0.0, 1.0);
			float hedge = smoothstep(0.1, 0.35, farm) * (1.0 - smoothstep(0.0, 0.5, fi.y));      // haies le long des champs
			float lisiere = smoothstep(0.2, 0.45, forest) * (1.0 - smoothstep(0.55, 0.8, forest)); // lisières des bois
			float savane = smoothstep(0.03, 0.12, c1.b) * smoothstep(0.5, 0.25, c1.b);
			float pre = 0.05 * smoothstep(0.4, 0.7, noise_at(root.xz, 61.0, 0));
			dens = max(max(hedge * 0.9, lisiere * 0.35), max(pre, savane * 0.25)) * (1.0 - smoothstep(0.3, 0.55, c1.g)) * (1.0 - smoothstep(0.3, 0.42, sl)) * (1.0 - smoothstep(0.12, 0.45, c4.r));
			dens *= 1.0 - smoothstep(0.35, 0.55, c1.b);
			dens *= smoothstep(0.4, 1.2, 1.0 - c2.g * 1.5);
			sc = 0.65 + 0.9 * rnd(root.xz, 5.0) + hedge * 0.4;
			float drybush = max(smoothstep(0.5, 0.25, moist), savane);
			tint = mix(vec3(0.92, 1.0, 0.85), vec3(1.1, 0.95, 0.62), drybush);
			tint = mix(tint, vec3(0.75, 0.85, 0.75), smoothstep(0.35, 0.2, temp));
		} else {
			dens = g * smoothstep(0.42, 0.65, forest + (noise_at(root.xz, 19.0, 1) - 0.5) * 0.4) * (1.0 - conif * 0.6) * smoothstep(0.35, 0.5, moist);
			sc = 0.6 + 0.7 * rnd(root.xz, 6.0);
			tint = mix(vec3(0.95, 1.0, 0.9), vec3(1.15, 1.0, 0.6), smoothstep(0.45, 0.3, moist) * 0.6);
		}
		tint *= 0.82 + 0.3 * rnd(root.xz, 8.0);
		float qv = dens * densite * step(0.98, hors_route(root.xz, 1.4));
		keep = step(rnd(root.xz, 2.0 + float(mode)), qv) * step(1e-4, qv) * fade;
	}
	vec3 outv = root;
	if (keep > 0.01) {
		float ground = ground_height(root.xz);
		if (ground < 0.5) keep = 0.0;
		vec3 lp = (VERTEX - root) * sc * keep;
		float h01 = clamp(lp.y / (mode == 0 ? 1.6 : 0.9), 0.0, 1.0);
		vec2 off = wind_push(root.xz, h01, mode == 0 ? 0.35 : 0.5, mode == 0 ? 2.5 : 1.5) + player_bend(root.xz, ground, h01, mode == 0 ? 0.25 : 0.6);
		lp.xz += off;
		outv = keep > 0.01 ? root + lp + vec3(0.0, ground - (mode == 0 ? 0.12 : 0.02), 0.0) : root;
		// buisson : normale depuis le centre de la boule de feuilles
		if (mode == 0) NORMAL = normalize(mix(normalize(lp - vec3(0.0, 0.55 * sc, 0.0)), vec3(0.0, 1.0, 0.0), 0.2));
	}
	VERTEX = outv;
	vtint = tint;
	vin = UV2.x;
}

void fragment() {
	vec4 t = texture(feuilles, UV);
	vec3 c = t.rgb * vtint;
	// les feuilles du cœur du buisson sont dans l'ombre
	c *= mix(0.55, 1.0, clamp(vin, 0.0, 1.0));
	ALBEDO = c;
	BACKLIGHT = c * 0.55;
	ROUGHNESS = 0.68;
	SPECULAR = 0.3;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
