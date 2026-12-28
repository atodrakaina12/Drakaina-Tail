shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, world_vertex_coords;
// Rues pavées des villes et chemins de terre de la campagne, posés sur le relief (décalques).
// Les bords sont nets pierre par pierre, les carrefours se raccordent sans couture,
// les chemins ont des ornières et une bordure d'herbe irrégulière.

uniform int mode = 0;              // 0 pavés, 1 chemin de terre
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform sampler2D col_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D macro_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 h_origin = vec2(-12400.0, -8800.0);
uniform vec2 h_cells = vec2(4100.0, 4450.0);
uniform float h_step = 4.0;
uniform float saturation = 0.86;
uniform float fade_start = 150.0;
uniform float fade_end = 215.0;
uniform float stone = 0.24;        // taille des pavés (m)
const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);
const vec3 A_DIRT = vec3(0.157, 0.098, 0.052);
const vec3 A_GRASS = vec3(0.075, 0.131, 0.023);

varying vec3 wpos;
varying float sd;
varying float hw;
varying vec2 grad;
varying vec3 tint;
varying float vdist;

float height_at(vec2 w) {
	vec2 uv = ((w - h_origin) / h_step + 0.5) / h_cells;
	return textureLod(hmap, uv, 0.0).r * 3276.75 - 60.0;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}
float hash1(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

// pavés : cellule la plus proche, son centre, distance au joint
void voro(vec2 x, float jit, out vec2 cid, out vec2 ccen, out float edge) {
	vec2 n = floor(x); vec2 f = fract(x);
	vec2 mg = vec2(0.0); vec2 mr = vec2(0.0); float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 r = g + 0.5 + (hash2(n + g) - 0.5) * jit - f;
		float d = dot(r, r);
		if (d < md) { md = d; mr = r; mg = g; }
	}
	md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = mg + vec2(float(i), float(j));
		vec2 r = g + 0.5 + (hash2(n + g) - 0.5) * jit - f;
		vec2 dr = r - mr;
		if (dot(dr, dr) > 0.00001) md = min(md, dot(0.5 * (mr + r), normalize(dr)));
	}
	cid = n + mg; ccen = x + mr; edge = md;
}

void vertex() {
	wpos = VERTEX;
	sd = UV.x; hw = UV.y; grad = UV2; tint = COLOR.rgb;
	vdist = distance(CAMERA_POSITION_WORLD, VERTEX);
	// un rien vers la caméra : jamais de scintillement avec le sol dessous
	VERTEX += normalize(CAMERA_POSITION_WORLD - VERTEX) * (0.012 + vdist * 0.00035);
}

vec3 ground_n(vec2 w) {
	float e = h_step;
	float hl = height_at(w - vec2(e, 0.0)), hr = height_at(w + vec2(e, 0.0));
	float hd = height_at(w - vec2(0.0, e)), hu = height_at(w + vec2(0.0, e));
	return normalize(vec3(hl - hr, 2.0 * e, hd - hu));
}

vec3 bump(vec3 n, float h, float k) {
	vec3 dpdx = dFdx(wpos); vec3 dpdy = dFdy(wpos);
	float dhx = dFdx(h); float dhy = dFdy(h);
	vec3 r1 = cross(dpdy, n); vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	if (abs(det) < 1e-8) return n;
	vec3 sg = sign(det) * (dhx * r1 + dhy * r2) / abs(det);
	return normalize(n - sg * k);
}

vec3 ground_col(vec2 w) {
	vec2 muv = ((w - h_origin) / h_step + 0.5) / h_cells;
	vec3 base = texture(col_map, muv).rgb;
	base = mix(vec3(dot(base, LUM)), base, saturation);
	base *= 0.9 + 0.2 * texture(macro_tex, w * 0.0031).r;
	vec3 tg = texture(grass_alb, w / 3.3).rgb;
	float l = dot(tg, LUM) / dot(A_GRASS, LUM);
	return base * mix(vec3(l), tg / A_GRASS, 0.3) * 0.9;
}

void fragment() {
	vec2 w = wpos.xz;
	vec3 n = ground_n(w);
	float fade = smoothstep(fade_start, fade_end, vdist);
	float near = 1.0 - smoothstep(25.0, 70.0, vdist);
	vec3 tn = pow(max(tint, vec3(0.0)), vec3(2.2));      // couleur d'origine (sRGB) -> linéaire
	vec2 gd = length(grad) > 0.001 ? normalize(grad) : vec2(0.0);
	if (mode == 0) {
		vec2 x = w / stone;
		vec2 cid; vec2 cc; float edge;
		voro(x, 0.75, cid, cc, edge);
		float r = hash1(cid);
		float sdc = sd + dot(gd, (cc - x) * stone);          // distance au bord au centre du pavé
		if (sdc + (r - 0.5) * 0.09 < 0.02) discard;          // bord net, pierre par pierre
		if (hash1(cid + 7.1) < fade) discard;                // au loin : le sol peint prend le relais
		float curb = 1.0 - smoothstep(0.26, 0.34, sdc);      // rangée de bordure
		vec3 c = tn * 0.58 * mix(vec3(1.0), vec3(1.14, 1.1, 1.02), curb * 0.6);
		c *= 0.68 + 0.6 * r;
		c *= mix(vec3(1.0), vec3(1.05, 0.98, 0.9), step(0.7, hash1(cid + 3.3)));
		float wear = texture(macro_tex, w * 0.045).r;
		c *= 0.92 + 0.16 * wear;
		// joints : sombres, un peu de mousse vers les bords, effacés au loin (pas de moirage)
		float px = fwidth(x.x) + fwidth(x.y);
		float jw = 0.075 + px * 0.6;
		float joint = 1.0 - smoothstep(jw * 0.5, jw, edge);
		joint *= 1.0 - smoothstep(0.25, 0.6, px);
		vec3 grout = mix(vec3(0.07, 0.065, 0.055), vec3(0.06, 0.09, 0.04), smoothstep(1.2, 0.0, sd) * 0.7);
		c = mix(c, grout, joint * 0.92);
		float hgt = sqrt(clamp(edge * 4.0, 0.0, 1.0)) * (0.7 + 0.3 * r);
		vec3 nb = bump(n, hgt * 0.05, 1.0 * near);
		ALBEDO = c;
		ROUGHNESS = mix(0.78, 0.95, joint) - 0.1 * wear * (1.0 - joint);
		SPECULAR = 0.4;
		NORMAL = normalize((VIEW_MATRIX * vec4(nb, 0.0)).xyz);
	} else {
		// chemin de terre
		float n1 = texture(macro_tex, w * 0.11).r - 0.5;
		float n2 = texture(macro_tex, w * 0.53 + 0.37).r - 0.5;
		float e = sd + n1 * 1.0 + n2 * 0.35;
		if (e < 0.0) discard;
		if (hash1(floor(w * 3.0)) < fade) discard;
		float dc = max(hw - sd, 0.0);                      // distance à l'axe
		vec3 td = mix(texture(dirt_alb, w / 2.7).rgb, texture(dirt_alb, w / 9.1 + 0.3).rgb, 0.4);
		float l = dot(td, LUM) / dot(A_DIRT, LUM);
		vec3 dirt = mix(vec3(0.42, 0.31, 0.2), tn * 0.75, 0.45);
		dirt = pow(dirt, vec3(1.0)) * mix(vec3(l), td / A_DIRT, 0.35);
		float rut = 1.0 - smoothstep(0.18, 0.38, abs(dc - 0.82));
		dirt *= mix(1.0, 0.78, rut);
		// cailloux
		vec2 cid; vec2 cc; float edge;
		voro(w / 0.11, 1.0, cid, cc, edge);
		float pr = hash1(cid);
		float peb = step(0.86, pr) * smoothstep(0.02, 0.12, edge) * (1.0 - rut * 0.7);
		dirt = mix(dirt, vec3(0.36, 0.34, 0.31) * (0.8 + 0.4 * hash1(cid + 2.0)), peb * near * 0.8);
		// herbe au milieu et sur les bords
		vec3 gc = ground_col(w);
		float mid = (1.0 - smoothstep(0.15, 0.42, dc)) * smoothstep(-0.1, 0.25, n2 + 0.1);
		float border = 1.0 - smoothstep(0.0, 0.55, e);
		vec3 c = mix(dirt, gc, clamp(mid * 0.55 + border * 0.85, 0.0, 1.0));
		vec3 nt = texture(dirt_nrm, w / 2.7).rgb * 2.0 - 1.0;
		vec3 tx = normalize(vec3(1.0, 0.0, 0.0) - n * n.x);
		vec3 tz = normalize(cross(tx, n));
		vec3 nw = normalize(n + (tx * nt.x - tz * nt.y) * 0.8 * near);
		nw = bump(nw, peb * 0.02, near);
		ALBEDO = c;
		ROUGHNESS = mix(0.95, 0.82, rut);
		SPECULAR = 0.3;
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	}
}
