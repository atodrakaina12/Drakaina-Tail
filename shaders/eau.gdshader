shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Eau des canaux, bassins et fontaines (géométrie de la 1.5.0) : eau sombre et profonde
// qui reflète le ciel et les maisons, petites rides, reflets du soleil, mousse le long des bords.
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D macro_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.045, 0.105, 0.095);
uniform vec3 murky : source_color = vec3(0.10, 0.15, 0.09);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	vec2 w = wp.xz;
	vec3 n1 = texture(nrm_tex, w / 5.5 + vec2(t * 0.021, t * 0.013)).rgb * 2.0 - 1.0;
	vec3 n2 = texture(nrm_tex, w / 13.0 + vec2(-t * 0.011, t * 0.017)).rgb * 2.0 - 1.0;
	vec3 n3 = texture(nrm_tex, w / 1.9 + vec2(t * 0.04, -t * 0.03)).rgb * 2.0 - 1.0;
	float dist = length(VERTEX);
	float calm = mix(1.0, 0.35, smoothstep(15.0, 220.0, dist));
	vec3 nn = normalize(vec3((n1.xy * 0.55 + n2.xy * 0.45 + n3.xy * 0.22) * calm, 1.0));
	NORMAL_MAP = nn * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.55;
	// couleur propre à chaque lieu (bleu des fontaines, eau magique d'Edolas) gardée en filigrane
	vec3 own = COLOR.rgb;
	float m = texture(macro_tex, w * 0.05).r;
	vec3 body = mix(deep, murky, m * 0.6);
	body = mix(body, own * 0.22, 0.25);
	float fres = pow(1.0 - clamp(dot(normalize(-VERTEX), NORMAL), 0.0, 1.0), 4.0);
	ALBEDO = body * (1.0 - fres * 0.5);
	ROUGHNESS = 0.035;
	METALLIC = 0.0;
	SPECULAR = 0.62;
}
