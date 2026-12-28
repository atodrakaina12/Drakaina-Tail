shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Feuillages : vent doux (tronc, branches, feuilles), lumière qui traverse les feuilles.
global uniform float wind_strength;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float alpha_cut = 0.45;
uniform vec3 tint : source_color = vec3(1.0);
uniform float translucency = 0.55;
uniform float snow = 0.0;
varying float vleaf;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	float flex = COLOR.a;               // 0 au pied, 1 au bout des branches
	float ph = dot(base, vec3(0.13, 0.0, 0.17));
	float t = TIME * 0.9;
	float gust = 0.6 + 0.4 * sin(t * 0.37 + ph * 0.3) * sin(t * 0.21 + ph);
	float h = max(VERTEX.y, 0.0);
	// balancement de l'arbre entier
	vec2 sway = vec2(sin(t * 0.8 + ph), cos(t * 0.63 + ph * 1.3)) * 0.012 * h * gust * wind_strength;
	// frémissement des feuilles
	float leaf = 1.0;
	vleaf = leaf;
	vec3 flutter = vec3(sin(t * 5.3 + wp.x * 2.1 + wp.y), sin(t * 4.1 + wp.z * 1.7), cos(t * 4.7 + wp.y * 2.3)) * 0.045 * leaf * flex * gust * wind_strength;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * (vec3(sway.x, 0.0, sway.y) * flex + flutter));
}

void fragment() {
	vec4 tx = texture(leaf_tex, UV);
	if (tx.a < alpha_cut) discard;
	ALBEDO = tx.rgb * COLOR.rgb * tint;
	float sn = snow * step(0.35, fract(sin(dot(floor(UV * 9.0), vec2(12.9898, 78.233))) * 43758.5453));
	ALBEDO = mix(ALBEDO, vec3(0.86, 0.9, 0.95), sn);
	BACKLIGHT = ALBEDO * translucency;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
}
