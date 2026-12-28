shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Herbe : brins qui ondulent au vent, s'écartent sous les pas, fondu au loin.
global uniform float wind_strength;
global uniform vec3 player_pos;
uniform sampler2D macro_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 base_col : source_color = vec3(0.16, 0.24, 0.07);
uniform vec3 tip_col : source_color = vec3(0.52, 0.62, 0.24);
uniform vec3 dry_col : source_color = vec3(0.66, 0.62, 0.32);
uniform float fade_start = 30.0;
uniform float fade_end = 52.0;
uniform sampler2D col_map : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 h_origin = vec2(-12400.0, -8800.0);
uniform vec2 h_cells = vec2(4100.0, 4450.0);
uniform vec3 ref_col = vec3(0.122, 0.434, 0.084);
uniform vec3 lush = vec3(0.70, 0.68, 0.44);
uniform vec3 tip_lush = vec3(0.66, 0.9, 0.55);
varying float vh;
varying vec3 vcol;
varying vec3 base_tint;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 root = MODEL_MATRIX[3].xyz;
	float d = distance(root, CAMERA_POSITION_WORLD);
	float shrink = 1.0 - smoothstep(fade_start, fade_end, d);
	float h = UV.y;      // 0 au pied, 1 au sommet du brin
	vh = h;
	VERTEX *= vec3(1.0, shrink, 1.0);
	float t = TIME;
	float m = texture(macro_tex, root.xz * 0.004).r;
	float gust = texture(macro_tex, root.xz * 0.01 - vec2(t * 0.03, t * 0.012)).r;
	vec3 wind = vec3(1.0, 0.0, 0.4) * (sin(t * 1.7 + root.x * 0.35 + root.z * 0.2) * 0.12 + gust * 0.32) * wind_strength;
	// écarte l'herbe autour du joueur
	vec3 away = root - player_pos;
	float pd = length(away.xz);
	vec3 push = vec3(away.x, 0.0, away.z) / max(pd, 0.01) * (1.0 - smoothstep(0.2, 1.1, pd)) * 0.7;
	vec3 off = (wind + push) * h * h;
	off.y = -length(off) * 0.35;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * off * shrink;
	vcol = mix(tip_col, dry_col, smoothstep(0.55, 0.85, m) * 0.3) * COLOR.rgb;
	// teinte du sol de la 1.5.0 à cet endroit (prés, sous-bois, terres du nord…)
	vec3 gc = textureLod(col_map, ((root.xz - h_origin) / 4.0 + 0.5) / h_cells, 0.0).rgb;
	vec3 k = clamp(gc / ref_col, vec3(0.35), vec3(2.2));
	vcol *= mix(vec3(1.0), k, 0.75) * tip_lush;
	base_tint = mix(vec3(1.0), k, 0.6) * lush;
}

void fragment() {
	vec3 c = mix(base_col * base_tint, vcol, smoothstep(0.0, 0.9, vh));
	ALBEDO = c;
	BACKLIGHT = c * 0.45;
	ROUGHNESS = 0.85;
	AO = mix(0.45, 1.0, vh);
	AO_LIGHT_AFFECT = 0.4;
	NORMAL = mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.6);
}
