shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, world_vertex_coords;
// Sol de tout le monde : une grille déformée par la carte des hauteurs (16 × 18 km),
// couleurs d'origine de la 1.5.0 enrichies de textures (herbe, terre, pavés, sable, roche, neige).

uniform sampler2D hmap : filter_linear, repeat_disable;
uniform sampler2D col_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D type_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D macro_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cob_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cob_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 h_origin = vec2(-12400.0, -8800.0);
uniform vec2 h_cells = vec2(4100.0, 4450.0);
uniform float h_step = 4.0;
uniform float split_k = 2.0;
uniform float grid_n = 32.0;
uniform float saturation = 0.95;
uniform vec3 lush = vec3(0.60, 0.58, 0.37);
uniform float sea = -0.55;
const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);
const vec3 A_GRASS = vec3(0.075, 0.131, 0.023);
const vec3 A_DIRT = vec3(0.157, 0.098, 0.052);
const vec3 A_SAND = vec3(0.493, 0.405, 0.240);
const vec3 A_ROCK = vec3(0.211, 0.200, 0.177);
const vec3 A_COB = vec3(0.202, 0.174, 0.141);

varying vec3 wpos;
varying float vdist;

float height_at(vec2 w) {
	vec2 uv = ((w - h_origin) / h_step + 0.5) / h_cells;
	return textureLod(hmap, uv, 0.0).r * 3276.75 - 60.0;
}

void vertex() {
	float S = MODEL_MATRIX[0][0];
	vec2 o = MODEL_MATRIX[3].xz;
	bool skirt = VERTEX.y < -0.5;
	vec2 lv = (VERTEX.xz - o) / S;
	vec2 g = floor(lv * grid_n + 0.5);
	vec2 w0 = o + g / grid_n * S;
	// transition douce vers le niveau de détail plus grossier (pas de « saut » quand on avance)
	float d = distance(w0, CAMERA_POSITION_WORLD.xz);
	float k = clamp((d - 1.25 * split_k * S) / (0.65 * split_k * S), 0.0, 1.0);
	g -= fract(g * 0.5) * 2.0 * k;
	vec2 w = o + g / grid_n * S;
	float hh = height_at(w);
	if (skirt) hh -= 2.0 + S / grid_n * 0.6;
	wpos = vec3(w.x, hh, w.y);
	vdist = d;
	VERTEX = wpos;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

vec3 detail(vec3 t, vec3 avg, float contrast) {
	float l = dot(t, LUM) / dot(avg, LUM);
	vec3 c = mix(vec3(l), t / avg, 0.3);
	return pow(max(c, vec3(0.0)), vec3(contrast));
}

vec3 unpack_n(vec4 t) {
	return vec3(t.xy * 2.0 - 1.0, 0.0);
}

void fragment() {
	vec2 w = wpos.xz;
	// normale du relief (différences finies sur la carte des hauteurs)
	float e = h_step;
	float hl = height_at(w - vec2(e, 0.0)), hr = height_at(w + vec2(e, 0.0));
	float hd = height_at(w - vec2(0.0, e)), hu = height_at(w + vec2(0.0, e));
	vec3 n = normalize(vec3(hl - hr, 2.0 * e, hd - hu));
	vec2 muv = ((w - h_origin) / h_step + 0.5) / h_cells;
	vec3 base = texture(col_map, muv).rgb;
	vec4 ty = texture(type_map, muv);
	float lb = dot(base, LUM);
	base = mix(vec3(lb), base, saturation);
	// grandes taches de variation (champs plus secs, sous-bois plus sombres)
	float m1 = texture(macro_tex, w * 0.0031).r;
	float m2 = texture(macro_tex, w * 0.00071 + 0.41).r;
	base *= 0.9 + 0.2 * m1;
	base *= mix(vec3(1.0), vec3(1.06, 1.02, 0.9), smoothstep(0.55, 0.8, m2) * 0.6);
	float dist = vdist;
	float near = 1.0 - smoothstep(60.0, 420.0, dist);
	vec2 u1 = w / 3.3;
	vec2 u2 = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * w / 10.3;
	float kf = smoothstep(18.0, 90.0, dist) * 0.6 + 0.2;
	float noiseb = texture(macro_tex, w * 0.045).r - 0.5;
	float slope = 1.0 - n.y;
	float w_road = smoothstep(0.3, 0.7, ty.r + noiseb * 0.35);
	float w_pave = smoothstep(0.35, 0.6, ty.g + noiseb * 0.15);
	float w_sand = smoothstep(0.3, 0.7, ty.b + noiseb * 0.3);
	float w_rock = max(smoothstep(0.35, 0.65, ty.a + noiseb * 0.3), smoothstep(0.32, 0.52, slope + noiseb * 0.1) * (1.0 - w_pave));
	float w_snow = smoothstep(0.62, 0.74, min(base.r, min(base.g, base.b))) * (1.0 - w_pave);
	// textures
	vec3 tg = mix(texture(grass_alb, u1).rgb, texture(grass_alb, u2).rgb, kf);
	vec3 td = mix(texture(dirt_alb, w / 2.7).rgb, texture(dirt_alb, u2 * 1.3).rgb, kf);
	vec3 tsd = mix(texture(sand_alb, w / 3.1).rgb, texture(sand_alb, u2).rgb, kf);
	vec3 an = abs(n) / (abs(n.x) + abs(n.y) + abs(n.z));
	vec3 tr = texture(rock_alb, wpos.zy / 6.5).rgb * an.x + texture(rock_alb, w / 6.5).rgb * an.y + texture(rock_alb, wpos.xy / 6.5).rgb * an.z;
	vec3 tc = texture(cob_alb, w / 3.4).rgb;
	vec3 dgr = detail(tg, A_GRASS, 0.9);
	vec3 ddi = detail(td, A_DIRT, 0.8);
	vec3 dsa = detail(tsd, A_SAND, 1.0);
	vec3 dro = detail(tr, A_ROCK, 1.1);
	vec3 dco = detail(tc, A_COB, 1.25);
	vec3 dsn = mix(vec3(1.0), dsa, 0.35);
	vec3 dd = dgr;
	dd = mix(dd, ddi, w_road);
	dd = mix(dd, dsa, w_sand);
	dd = mix(dd, dro, w_rock);
	dd = mix(dd, dsn, w_snow);
	dd = mix(dd, dco, w_pave);
	dd = mix(vec3(1.0), dd, near * 0.85 + 0.15);
	vec3 col = base * dd;
	// prairies : verts plus profonds et plus vivants, reflets jaunes au soleil
	float wg = (1.0 - w_road) * (1.0 - w_sand) * (1.0 - w_rock) * (1.0 - w_snow) * (1.0 - w_pave);
	float isg = smoothstep(0.015, 0.09, base.g - max(base.r, base.b));
	vec3 lc = col * lush;
	lc = mix(vec3(dot(lc, LUM)), lc, 0.88);
	col = mix(col, lc, wg * isg);
	// roche : on garde la teinte de la roche sur les fortes pentes
	col = mix(col, tr * (lb / dot(A_ROCK, LUM)) * 0.9, w_rock * 0.35 * (1.0 - w_snow));
	// normales de détail
	vec3 nm = unpack_n(texture(grass_nrm, u1));
	nm = mix(nm, unpack_n(texture(dirt_nrm, w / 2.7)), w_road);
	nm = mix(nm, unpack_n(texture(sand_nrm, w / 3.1)), max(w_sand, w_snow * 0.6));
	nm = mix(nm, unpack_n(texture(rock_nrm, w / 6.5)), w_rock);
	nm = mix(nm, unpack_n(texture(cob_nrm, w / 3.4)), w_pave);
	nm *= near * 0.9;
	vec3 tx = normalize(vec3(1.0, 0.0, 0.0) - n * n.x);
	vec3 tz = normalize(cross(tx, n));
	vec3 nw = normalize(n + tx * nm.x - tz * nm.y);
	// berges mouillées, fonds sous l'eau
	float wet = 1.0 - smoothstep(sea, sea + 0.9, wpos.y);
	col *= mix(1.0, 0.6, wet);
	ALBEDO = col;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ROUGHNESS = mix(mix(0.92, 0.75, w_pave), 0.3, wet * 0.8 + w_snow * 0.2);
	SPECULAR = mix(0.35, 0.5, w_snow);
}
