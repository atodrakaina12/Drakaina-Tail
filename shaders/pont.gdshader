shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Ponts : moellons de pierre (assises décalées, joints, pierres plus ou moins claires) ou bois
// (planches en travers du tablier, veinage, joints sombres). UV en mètres (voir scripts/world/ponts.gd).

uniform bool bois = false;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
varying vec3 wp;

float h1(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV;
	vec3 col;
	float rough;
	float relief = 0.0;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (!bois) {
		// moellons : assises de 0,3 m environ, pierres de 0,45 à 0,8 m, joints de mortier
		float H = 0.31;
		float row = floor(uv.y / H);
		float off = h1(vec2(row, 3.7)) * 0.9;
		float bw = 0.5 + 0.3 * h1(vec2(row, 9.1));
		float cx = floor((uv.x + off) / bw);
		float fx = fract((uv.x + off) / bw), fy = fract(uv.y / H);
		float h = h1(vec2(cx, row));
		float jx = min(fx, 1.0 - fx) * bw, jy = min(fy, 1.0 - fy) * H;
		float joint = smoothstep(0.006, 0.028, min(jx, jy));
		float tex = texture(bruit, wp.xz / 1.3 + vec2(wp.y * 0.21, 0.0)).r * 0.6 + texture(bruit, uv / 0.45).g * 0.4;
		vec3 st = mix(vec3(0.17, 0.16, 0.14), vec3(0.32, 0.29, 0.25), h) * (0.78 + 0.45 * tex);
		st = mix(st, st * vec3(1.12, 1.0, 0.82), step(0.82, h1(vec2(cx * 1.7, row + 4.0))));
		col = mix(vec3(0.085, 0.08, 0.07), st, joint);
		// salissures et mousse par endroits sur les murs
		col = mix(col, col * vec3(0.7, 0.8, 0.6), clamp(texture(bruit, wp.xz / 7.0).b - 0.45, 0.0, 1.0) * 0.6 * step(abs(wn.y), 0.5));
		rough = mix(0.96, 0.82, joint);
		relief = joint * (0.6 + 0.4 * h);
	} else {
		// planches de 0,28 m en travers, veinage dans la longueur de chaque planche
		float P = 0.28;
		float k = floor(uv.x / P);
		float fx = fract(uv.x / P);
		float h = h1(vec2(k, 1.3));
		float gap = smoothstep(0.0, 0.05, fx) * smoothstep(1.0, 0.95, fx);
		float grain = texture(bruit, vec2(uv.y * 0.35 + h * 3.0, uv.x * 4.0)).r;
		vec3 wood = mix(vec3(0.13, 0.08, 0.045), vec3(0.25, 0.16, 0.085), h) * (0.75 + 0.5 * grain);
		// usé et grisé par le temps
		wood = mix(wood, vec3(dot(wood, vec3(0.33))) * vec3(1.05, 1.0, 0.92), 0.25 + 0.3 * texture(bruit, wp.xz / 5.0).g);
		col = mix(vec3(0.03, 0.022, 0.015), wood, gap);
		rough = 0.88;
		relief = gap;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	AO = mix(0.75, 1.0, relief);
	AO_LIGHT_AFFECT = 0.3;
}
