shader_type spatial;
render_mode cull_back;
// Sol : herbe, terre, sable, roche (selon la pente) et pavés, mélangés par la carte des sols.
uniform sampler2D mask_tex : filter_linear, repeat_disable;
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
uniform sampler2D cob_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float half_size = 512.0;
varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize(cross(NORMAL, vec3(0.0, 0.0, 1.0)));
	BINORMAL = normalize(cross(TANGENT, NORMAL));
}

vec4 tri(sampler2D t, vec2 uv1, vec2 uv2, float k) {
	return mix(texture(t, uv1), texture(t, uv2), k);
}

void fragment() {
	vec2 w = wpos.xz;
	vec2 muv = (w + half_size) / (half_size * 2.0);
	vec4 m = texture(mask_tex, muv);
	float macro = texture(macro_tex, w * 0.004).r;
	float macro2 = texture(macro_tex, w * 0.0011 + 0.37).r;
	float dist = length(VERTEX);
	// deux échelles décalées pour casser les répétitions
	vec2 u1 = w / 3.2;
	vec2 u2 = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * w / 9.7;
	float kfar = smoothstep(15.0, 80.0, dist) * 0.65 + 0.2;
	vec3 g = tri(grass_alb, u1, u2, kfar).rgb;
	// variation de teinte de l'herbe (zones plus sèches, plus sombres)
	g *= mix(vec3(0.86, 0.94, 0.78), vec3(1.12, 1.06, 0.86), smoothstep(0.3, 0.75, macro));
	g = mix(g, g * vec3(1.18, 1.02, 0.7), smoothstep(0.55, 0.85, macro2) * 0.5);
	vec3 gn = tri(grass_nrm, u1, u2, kfar).rgb;
	vec3 d = tri(dirt_alb, w / 2.6, u2 * 1.3, kfar).rgb;
	vec3 dn = texture(dirt_nrm, w / 2.6).rgb;
	vec3 s = tri(sand_alb, w / 3.0, u2, kfar).rgb;
	vec3 sn = texture(sand_nrm, w / 3.0).rgb;
	// roche : projection selon la normale (pentes)
	vec3 an = abs(wnrm);
	vec3 rx = texture(rock_alb, wpos.zy / 6.0).rgb, rz = texture(rock_alb, wpos.xy / 6.0).rgb, ry = texture(rock_alb, w / 6.0).rgb;
	vec3 r = (rx * an.x + ry * an.y + rz * an.z) / (an.x + an.y + an.z);
	vec3 rn = texture(rock_nrm, w / 6.0).rgb;
	vec3 c = texture(cob_alb, w / 3.4).rgb;
	vec3 cn = texture(cob_nrm, w / 3.4).rgb;
	vec3 corm = texture(cob_orm, w / 3.4).rgb;
	float slope = 1.0 - wnrm.y;
	// mélange guidé par la hauteur des textures (transitions naturelles)
	float noiseb = texture(macro_tex, w * 0.05).r;
	float wd = smoothstep(0.35, 0.65, m.g + (noiseb - 0.5) * 0.5);
	float ws = smoothstep(0.3, 0.7, m.b + (noiseb - 0.5) * 0.4);
	float wr = smoothstep(0.22, 0.42, slope + (noiseb - 0.5) * 0.12);
	float wc = smoothstep(0.45, 0.6, m.r + (noiseb - 0.5) * 0.15);
	float under = 1.0 - smoothstep(-0.4, 0.6, wpos.y);
	vec3 col = g; vec3 nm = gn; float rough = 0.9; float ao = 1.0;
	col = mix(col, d, wd); nm = mix(nm, dn, wd);
	col = mix(col, s, max(ws, under * 0.8)); nm = mix(nm, sn, max(ws, under * 0.8));
	col = mix(col, mix(r, d * 0.8, under), wr); nm = mix(nm, rn, wr);
	col = mix(col, c, wc); nm = mix(nm, cn, wc); rough = mix(rough, corm.g, wc); ao = mix(ao, corm.r, wc);
	// berges humides plus sombres
	float wet = 1.0 - smoothstep(0.0, 0.9, wpos.y);
	col *= mix(1.0, 0.62, wet);
	rough = mix(rough, 0.35, wet * 0.8);
	ALBEDO = col;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = mix(1.0, 0.4, smoothstep(30.0, 120.0, dist));
	ROUGHNESS = rough;
	AO = ao;
	AO_LIGHT_AFFECT = 0.5;
}
