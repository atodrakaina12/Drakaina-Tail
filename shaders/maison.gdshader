shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Maisons des villes (une forme partagée par des centaines de maisons) :
// chaque maison choisit sa palette (murs, tuiles, bois, volets, pierre) et ses fenêtres allumées la nuit.
global uniform float night;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pal : filter_nearest, repeat_disable;
uniform vec3 avg = vec3(0.5);
uniform float detail = 1.0;
uniform float contrast = 1.0;
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform float nrm_depth = 1.0;
uniform int mode = 0;      // 0 normal, 1 vitre, 2 lanterne
const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);
varying vec4 inst;
varying vec3 wp;

void vertex() {
	inst = INSTANCE_CUSTOM;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 to_lin(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	int slot = int(round(COLOR.a * 10.0));
	vec3 c;
	if (slot >= 1 && slot <= 5) {
		c = texelFetch(pal, ivec2(slot - 1, int(inst.x + 0.5)), 0).rgb * COLOR.rgb;
	} else {
		c = to_lin(COLOR.rgb);
	}
	c *= inst.y;
	float dist = length(VERTEX);
	if (mode == 1) {
		// vitres : reflet sombre le jour, lumière chaude derrière une fenêtre sur deux la nuit
		vec3 cell = floor(wp / vec3(1.7, 2.4, 1.7));
		float lit = step(0.52, hash(cell + inst.z * 17.0));
		float pane = 0.85 + 0.15 * hash(floor(wp * 3.0));
		ALBEDO = vec3(0.07, 0.09, 0.12) * pane;
		ROUGHNESS = 0.06;
		METALLIC = 0.25;
		SPECULAR = 0.7;
		float on = smoothstep(0.2, 0.75, night) * lit;
		EMISSION = vec3(1.0, 0.64, 0.3) * on * 2.4 * pane;
	} else if (mode == 2) {
		ALBEDO = vec3(0.3, 0.28, 0.24);
		ROUGHNESS = 0.3;
		EMISSION = vec3(1.0, 0.7, 0.38) * smoothstep(0.2, 0.7, night) * 5.0;
	} else {
		vec3 t = texture(alb, UV).rgb;
		float l = dot(t, LUM) / dot(avg, LUM);
		vec3 dt = pow(max(mix(vec3(l), t / avg, 0.3), vec3(0.0)), vec3(contrast));
		dt = mix(vec3(1.0), dt, detail * (1.0 - smoothstep(120.0, 600.0, dist) * 0.7));
		ALBEDO = c * dt;
		NORMAL_MAP = texture(nrm, UV).rgb;
		NORMAL_MAP_DEPTH = nrm_depth * (1.0 - smoothstep(40.0, 200.0, dist));
		ROUGHNESS = rough;
		METALLIC = metal;
	}
}
