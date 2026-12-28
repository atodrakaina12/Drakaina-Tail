shader_type spatial;
// Écorce avec le même vent que les feuilles.
global uniform float wind_strength;
uniform sampler2D bark_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float flex = COLOR.a;
	float ph = dot(base, vec3(0.13, 0.0, 0.17));
	float t = TIME * 0.9;
	float gust = 0.6 + 0.4 * sin(t * 0.37 + ph * 0.3) * sin(t * 0.21 + ph);
	float h = max(VERTEX.y, 0.0);
	vec2 sway = vec2(sin(t * 0.8 + ph), cos(t * 0.63 + ph * 1.3)) * 0.012 * h * gust * wind_strength;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(sway.x, 0.0, sway.y) * flex;
}
void fragment() {
	ALBEDO = texture(bark_tex, UV).rgb * COLOR.rgb;
	NORMAL_MAP = texture(bark_nrm, UV).rgb;
	ROUGHNESS = 0.95;
}
