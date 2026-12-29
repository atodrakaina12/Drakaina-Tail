shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// Fleurs des prés : tige + corolle dessinée dans le shader (pétales en étoile, cœur).
// UV2.x < 0 : la tige ; sinon UV2 = position dans la corolle.

#include "res://shaders/couvert_commun.gdshaderinc"

varying flat int vkind;
varying vec3 vpet;
varying vec3 vcen;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float d = length(root.xz - lod_center.xz);
	float fade = ring_fade(d);
	float keep = 0.0;
	int kind = 0;
	if (fade > 0.01) {
		vec4 c1 = ctl_at(ctl1, root.xz), c2 = ctl_at(ctl2, root.xz), c3 = ctl_at(ctl3, root.xz), c4 = ctl_at(ctl4, root.xz);
		float sl = ground_slope(root.xz);
		float g = growable(c1, c2, c4, sl) * (1.0 - smoothstep(0.3, 0.6, c1.r)) * (1.0 - smoothstep(0.3, 0.6, c2.g));
		float farm = c2.r, moist = c2.a, temp = c3.a;
		float nv = textureLod(bruit, root.xz / 3500.0 + vec2(0.11, 0.83), 0.0).r;
		vec2 fi = farm > 0.04 ? field_info(root.xz, nv) : vec2(0.0, 1.0);
		float infield = smoothstep(0.05, 0.3, farm) * fi.y;
		float border = smoothstep(0.05, 0.3, farm) * (1.0 - fi.y);
		// taches de fleurs dans les prés, coquelicots et bleuets au bord des champs
		float patch = smoothstep(0.55, 0.78, noise_at(root.xz, 37.0, 3)) * (1.0 - infield);
		float dens = g * max(patch * 0.9, border * 0.7) * mix(1.0, 0.5, smoothstep(0.5, 0.25, moist));
		float qv = dens * densite * step(0.98, hors_route(root.xz, 0.5));
		keep = step(rnd(root.xz, 4.0), qv) * step(1e-4, qv) * fade;
		float cold = smoothstep(0.32, 0.18, temp);
		float rk = rnd(root.xz, 11.0);
		float zone = noise_at(root.xz, 97.0, 0);     // chaque pré a ses fleurs dominantes
		if (cold > 0.5) kind = rk < 0.55 ? 4 : 5;                                    // bruyère, linaigrette
		else if (border > 0.3) kind = rk < 0.55 ? 2 : (rk < 0.85 ? 3 : 0);           // coquelicot, bleuet
		else kind = (rk + zone * 0.8) < 0.55 ? 0 : ((rk + zone * 0.8) < 0.95 ? 1 : ((rk + zone * 0.8) < 1.25 ? 2 : 3));
	}
	vec3 outv = root;
	if (keep > 0.01) {
		float ground = ground_height(root.xz);
		if (ground < 0.4) keep = 0.0;
		vec3 lp = (VERTEX - root) * keep;
		float h01 = clamp(lp.y / 0.45, 0.0, 1.0);
		vec2 off = wind_push(root.xz, h01, 0.5, 1.4) + player_bend(root.xz, ground, h01, 0.45);
		lp.xz += off;
		outv = keep > 0.01 ? root + lp + vec3(0.0, ground, 0.0) : root;
	}
	VERTEX = outv;
	vkind = kind;
	vec3 pet = vec3(0.95, 0.95, 0.92), cen = vec3(0.95, 0.75, 0.1);
	if (kind == 1) { pet = vec3(1.0, 0.84, 0.08); cen = vec3(0.9, 0.7, 0.05); }
	else if (kind == 2) { pet = vec3(0.86, 0.08, 0.05); cen = vec3(0.08, 0.06, 0.05); }
	else if (kind == 3) { pet = vec3(0.22, 0.38, 0.92); cen = vec3(0.25, 0.2, 0.55); }
	else if (kind == 4) { pet = vec3(0.62, 0.32, 0.62); cen = vec3(0.5, 0.25, 0.5); }
	else if (kind == 5) { pet = vec3(0.97, 0.97, 0.95); cen = vec3(0.92, 0.92, 0.9); }
	vpet = lin(pet); vcen = lin(cen);
}

void fragment() {
	if (UV2.x < 0.0) {
		ALBEDO = lin(vec3(0.25, 0.42, 0.14)) * (0.5 + 0.5 * UV.y);
		BACKLIGHT = ALBEDO * 0.4;
		ROUGHNESS = 0.7;
	} else {
		vec2 p = UV2 * 2.0 - 1.0;
		float r = length(p), a = atan(p.y, p.x);
		float n = vkind == 0 ? 16.0 : (vkind == 1 ? 5.0 : (vkind == 2 ? 4.0 : (vkind == 3 ? 9.0 : 7.0)));
		float edge = 0.42 + 0.58 * pow(abs(cos(a * n * 0.5)), vkind == 2 ? 0.25 : (vkind == 3 ? 1.6 : 0.6));
		if (vkind == 4 || vkind == 5) edge = 0.55 + 0.45 * abs(cos(a * 9.0)) * (0.6 + 0.4 * fract(sin(a * 31.0) * 91.0));
		float inside = step(r, edge);
		float core = vkind == 4 || vkind == 5 ? 0.0 : (vkind == 0 ? 0.24 : (vkind == 2 ? 0.2 : 0.17));
		vec3 c = mix(vpet * (0.8 + 0.2 * (1.0 - r)), vcen, step(r, core));
		ALBEDO = c;
		BACKLIGHT = c * 0.5;
		ROUGHNESS = vkind == 1 ? 0.35 : 0.6;
		ALPHA = inside;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	}
	SPECULAR = 0.3;
}
