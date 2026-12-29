shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Rivières : ruban posé sur le lit creusé par le générateur. Les rides suivent le courant
// (UV.y = distance le long de la rivière, UV.x = travers), couleur selon la profondeur,
// réfraction du fond, écume légère le long des berges.
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.20, 0.30, 0.22);
uniform vec3 deep : source_color = vec3(0.04, 0.10, 0.10);
varying float vwidth;
varying float vspeed;

void vertex() {
	vwidth = COLOR.r * 100.0;
	vspeed = COLOR.g * 4.0;
}

void fragment() {
	float t = TIME;
	float across = UV.x * vwidth;
	float along = UV.y;
	vec2 a = vec2(across / 6.0, along / 6.0 - t * vspeed / 6.0);
	vec2 b = vec2(across / 2.3 + 0.37, along / 2.3 - t * vspeed / 2.3 * 1.1);
	vec3 n1 = texture(nrm_tex, a).rgb * 2.0 - 1.0;
	vec3 n2 = texture(nrm_tex, b).rgb * 2.0 - 1.0;
	float dist = length(VERTEX);
	float calm = mix(1.0, 0.35, smoothstep(20.0, 400.0, dist));
	vec3 n = normalize(vec3((n1.xy * 0.6 + n2.xy * 0.4) * calm * (0.5 + 0.5 * clamp(vspeed, 0.0, 1.5)), 1.2));
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.7;
	float zb = texture(depth_tex, SCREEN_UV).r;
	vec4 vb = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zb, 1.0);
	vb.xyz /= vb.w;
	float depth = max(0.0, -vb.z + VERTEX.z);
	vec2 ruv = SCREEN_UV + n.xy * 0.02 * clamp(depth, 0.0, 1.0) * calm;
	vec3 under = textureLod(screen_tex, ruv, 0.0).rgb;
	float k = 1.0 - exp(-depth * 0.9);
	vec3 water = mix(under * mix(vec3(1.0), shallow * 2.2, 0.55), deep, k);
	float edge = 1.0 - smoothstep(0.0, 0.25, depth);
	water = mix(water, vec3(0.75, 0.78, 0.72), edge * 0.18 * clamp(vspeed, 0.0, 1.0));
	ALBEDO = water;
	ROUGHNESS = 0.05;
	SPECULAR = 0.55;
	ALPHA = clamp(0.35 + k * 0.65 + 0.4, 0.0, 1.0) * smoothstep(0.0, 0.08, depth);
}
