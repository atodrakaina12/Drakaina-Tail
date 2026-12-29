shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Fleuve : courant, réfraction, couleur selon la profondeur, écume sur les berges.
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.24, 0.42, 0.40);
uniform vec3 deep : source_color = vec3(0.04, 0.13, 0.15);
uniform float flow = 0.55;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;
	VERTEX.y += sin(wpos.x * 0.7 + t * 1.3) * 0.015 + sin(wpos.z * 0.9 - t * 1.7) * 0.012;
}

void fragment() {
	float t = TIME;
	vec2 uv = UV * vec2(1.0, 1.0);
	vec2 a = vec2(uv.x * 2.2, uv.y / 7.0 - t * flow * 0.14);
	vec2 b = vec2(uv.x * 1.3 + 0.37, uv.y / 13.0 - t * flow * 0.07);
	vec2 c2 = vec2(uv.x * 4.0 + 0.11, uv.y / 3.5 - t * flow * 0.21);
	vec3 n1 = texture(nrm_tex, a).rgb * 2.0 - 1.0;
	vec3 n2 = texture(nrm_tex, b).rgb * 2.0 - 1.0;
	vec3 n3 = texture(nrm_tex, c2).rgb * 2.0 - 1.0;
	vec3 n = normalize(vec3(n1.xy + n2.xy * 0.8 + n3.xy * 0.5, 1.4));
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.9;
	// profondeur de l'eau sous ce pixel
	float zb = texture(depth_tex, SCREEN_UV).r;
	vec4 vb = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zb, 1.0);
	vb.xyz /= vb.w;
	float depth = max(0.0, -vb.z - (-VERTEX.z));
	vec2 ruv = SCREEN_UV + n.xy * 0.035 * clamp(depth, 0.0, 1.0);
	// évite de réfracter ce qui est devant l'eau
	float zr = texture(depth_tex, ruv).r;
	vec4 vr = INV_PROJECTION_MATRIX * vec4(ruv * 2.0 - 1.0, zr, 1.0);
	vr.xyz /= vr.w;
	if (-vr.z < -VERTEX.z) ruv = SCREEN_UV;
	vec3 under = textureLod(screen_tex, ruv, 0.0).rgb;
	float k = 1.0 - exp(-depth * 0.75);
	vec3 water = mix(under * mix(vec3(1.0), shallow * 1.6, 0.55), deep, k);
	// écume près des berges et dans le courant
	float foam = texture(foam_tex, vec2(uv.x * 3.0, uv.y / 5.0 - t * flow * 0.18)).r;
	float shore = 1.0 - smoothstep(0.0, 0.45, depth);
	float fm = clamp(shore * (0.5 + foam) - 0.25, 0.0, 1.0);
	water = mix(water, vec3(0.9, 0.93, 0.92), fm * 0.75);
	ALBEDO = water;
	ROUGHNESS = mix(0.04, 0.35, fm);
	METALLIC = 0.0;
	SPECULAR = 0.6;
	ALPHA = 1.0;
}
