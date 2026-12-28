shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Constructions fixes de la 1.5.0 (rues, murs, ponts, quais, guildes…) : couleurs d'origine
// enrichies d'une texture projetée selon la face (pavés, pierre, enduit, bois…).
global uniform float night;
global uniform float wind_strength;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 avg = vec3(0.5);
uniform float tiling = 0.33;
uniform float contrast = 1.0;
uniform float detail_amount = 1.0;
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform int mode = 0;          // 0 normal, 1 lumière la nuit, 2 feuillage au vent, 3 eau
const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mode == 2) {
		float s = (0.3 + wind_strength) * COLOR.a * 4.0;
		float ph = TIME * 1.6 + wp.x * 0.35 + wp.z * 0.27;
		vec3 off = vec3(sin(ph), 0.0, cos(ph * 0.8)) * 0.05 * s;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
		wp += off;
	}
}

void fragment() {
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	vec3 vdir = normalize(CAMERA_POSITION_WORLD - wp);
	if (dot(n, vdir) < 0.0) n = -n;
	vec3 base = COLOR.rgb;
	vec3 an = abs(n); an /= (an.x + an.y + an.z);
	vec3 t = texture(alb, wp.zy * tiling).rgb * an.x + texture(alb, wp.xz * tiling).rgb * an.y + texture(alb, wp.xy * tiling).rgb * an.z;
	float l = dot(t, LUM) / dot(avg, LUM);
	vec3 dt = pow(max(mix(vec3(l), t / avg, 0.25), vec3(0.0)), vec3(contrast));
	float dist = length(VERTEX);
	dt = mix(vec3(1.0), dt, detail_amount * (1.0 - smoothstep(80.0, 500.0, dist) * 0.75));
	vec3 col = base * dt;
	vec3 nt = texture(nrm, wp.xz * tiling).rgb * 2.0 - 1.0;
	vec3 tx = normalize(abs(n.y) > 0.9 ? vec3(1.0, 0.0, 0.0) - n * n.x : cross(vec3(0.0, 1.0, 0.0), n));
	vec3 ty = cross(n, tx);
	vec3 nw = normalize(n + (tx * nt.x + ty * nt.y) * 0.6 * detail_amount * (1.0 - smoothstep(30.0, 150.0, dist)));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ROUGHNESS = rough;
	METALLIC = metal;
	if (mode == 1) {
		float on = smoothstep(0.18, 0.7, night);
		ALBEDO = col * mix(1.0, 0.35, on);
		EMISSION = col * (0.15 + on * 3.2);
	} else if (mode == 3) {
		ALBEDO = col * 0.5;
		ROUGHNESS = 0.05;
		SPECULAR = 0.8;
	} else {
		ALBEDO = col;
	}
}
