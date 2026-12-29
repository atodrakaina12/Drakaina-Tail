shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Écume au pied des cascades : une nappe blanche qui bouillonne et s'étale dans le courant.
// UV : centre (0,5 ; 0,5) au pied de la chute ; UV.y croît vers l'aval.

uniform sampler2D foam_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 ecume_col : source_color = vec3(0.88, 0.91, 0.91);

void fragment() {
	float t = TIME;
	vec2 c = UV - vec2(0.5, 0.42);
	float r = length(c * vec2(1.0, 0.8));
	float fo = texture(foam_tex, UV * 2.3 + vec2(0.0, -t * 0.35)).r;
	float fo2 = texture(foam_tex, UV * 4.1 + vec2(t * 0.05, -t * 0.6)).r;
	float a = (1.0 - smoothstep(0.18, 0.5, r)) * clamp(0.35 + fo * 0.8 + fo2 * 0.5, 0.0, 1.0);
	ALBEDO = ecume_col * (0.85 + 0.15 * fo2);
	ROUGHNESS = 0.55;
	SPECULAR = 0.25;
	ALPHA = clamp(a, 0.0, 1.0) * 0.92;
}
