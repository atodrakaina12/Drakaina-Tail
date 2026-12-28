shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Mer, fleuves, lacs et canaux (une seule nappe d'eau qui suit la caméra) :
// houle légère, réfraction, couleur selon la profondeur, écume sur les rivages.
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.18, 0.52, 0.55);
uniform vec3 deep : source_color = vec3(0.03, 0.13, 0.25);
uniform vec3 edo_shallow : source_color = vec3(0.45, 0.32, 0.62);
uniform vec3 edo_deep : source_color = vec3(0.12, 0.05, 0.24);
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	vec2 w = wpos.xz;
	vec2 a = w / 17.0 + vec2(t * 0.013, t * 0.008);
	vec2 b = w / 43.0 + vec2(-t * 0.006, t * 0.012);
	vec2 c = w / 6.5 + vec2(t * 0.025, -t * 0.017);
	vec3 n1 = texture(nrm_tex, a).rgb * 2.0 - 1.0;
	vec3 n2 = texture(nrm_tex, b).rgb * 2.0 - 1.0;
	vec3 n3 = texture(nrm_tex, c).rgb * 2.0 - 1.0;
	float dist = length(VERTEX);
	float calm = mix(1.0, 0.3, smoothstep(40.0, 900.0, dist));
	vec3 n = normalize(vec3((n1.xy + n2.xy * 0.8 + n3.xy * 0.45) * calm, 1.5));
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.85;
	float zb = texture(depth_tex, SCREEN_UV).r;
	vec4 vb = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zb, 1.0);
	vb.xyz /= vb.w;
	float depth = max(0.0, -vb.z + VERTEX.z);
	vec2 ruv = SCREEN_UV + n.xy * 0.03 * clamp(depth, 0.0, 1.0) * calm;
	float zr = texture(depth_tex, ruv).r;
	vec4 vr = INV_PROJECTION_MATRIX * vec4(ruv * 2.0 - 1.0, zr, 1.0);
	vr.xyz /= vr.w;
	if (-vr.z < -VERTEX.z) ruv = SCREEN_UV;
	vec3 under = textureLod(screen_tex, ruv, 0.0).rgb;
	float edo = smoothstep(2580.0, 2620.0, w.x);
	vec3 sh = mix(shallow, edo_shallow, edo);
	vec3 dp = mix(deep, edo_deep, edo);
	float k = 1.0 - exp(-depth * 0.32);
	vec3 water = mix(under * mix(vec3(1.0), sh * 1.8, 0.6), dp, k);
	water = mix(water, sh, 0.12 * (1.0 - k));
	// écume des rivages (vagues qui viennent mourir)
	float fo = texture(foam_tex, w / 5.0 + vec2(t * 0.02, t * 0.013)).r;
	float shore = 1.0 - smoothstep(0.0, 0.7, depth);
	float wave = 0.5 + 0.5 * sin(t * 1.4 - depth * 9.0 + fo * 3.0);
	float fm = clamp(shore * (0.35 + fo * 0.8) * (0.6 + wave * 0.6) - 0.22, 0.0, 1.0);
	water = mix(water, vec3(0.92, 0.95, 0.95), fm * 0.8);
	ALBEDO = water;
	ROUGHNESS = mix(0.03, 0.35, fm);
	SPECULAR = 0.6;
	ALPHA = 1.0;
}
