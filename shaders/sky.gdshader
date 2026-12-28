shader_type sky;
render_mode use_half_res_pass;
// Ciel : dégradé selon le soleil, nuages qui dérivent, étoiles et lune la nuit.
uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable;
uniform float coverage = 0.48;
uniform float day = 1.0;      // 1 jour, 0 nuit
uniform float dusk = 0.0;     // aube / crépuscule
uniform vec3 moon_dir = vec3(0.3, 0.6, -0.7);

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void sky() {
	vec3 d = EYEDIR;
	vec3 sun = LIGHT0_DIRECTION;
	float up = clamp(d.y, -1.0, 1.0);
	float h = pow(1.0 - max(up, 0.0), 3.0);
	// couleurs du jour, du couchant, de la nuit
	vec3 zen_d = vec3(0.20, 0.42, 0.78), hor_d = vec3(0.70, 0.80, 0.90);
	vec3 zen_s = vec3(0.24, 0.26, 0.48), hor_s = vec3(1.00, 0.56, 0.30);
	vec3 zen_n = vec3(0.012, 0.018, 0.045), hor_n = vec3(0.05, 0.07, 0.12);
	vec3 zen = mix(zen_n, zen_d, day); vec3 hor = mix(hor_n, hor_d, day);
	float sd = max(dot(d, sun), 0.0);
	zen = mix(zen, zen_s, dusk * 0.6);
	hor = mix(hor, hor_s, dusk * (0.35 + 0.65 * pow(sd, 3.0)));
	vec3 col = mix(zen, hor, h);
	if (up < 0.0) col = mix(hor, hor * 0.45, smoothstep(0.0, -0.3, up));
	// soleil
	float disk = smoothstep(0.9994, 0.9997, sd);
	col += LIGHT0_COLOR * LIGHT0_ENERGY * (disk * 18.0 + pow(sd, 400.0) * 1.5 + pow(sd, 12.0) * 0.18 * (0.3 + dusk));
	// lune et étoiles
	float md = max(dot(d, normalize(moon_dir)), 0.0);
	col += vec3(0.85, 0.9, 1.0) * (smoothstep(0.9990, 0.9993, md) * 2.0 + pow(md, 60.0) * 0.05) * (1.0 - day);
	if (!AT_CUBEMAP_PASS) {
		vec3 sp = floor(d * 380.0);
		float st = step(0.9965, hash(sp)) * (0.5 + 0.5 * sin(TIME * 2.0 + hash(sp + 1.0) * 40.0));
		col += vec3(st) * (1.0 - day) * smoothstep(0.0, 0.25, up) * 0.9;
	}
	// nuages sur un plan au-dessus de la tête
	if (up > 0.0) {
		vec2 cuv = d.xz / (up + 0.12) * 0.42;
		vec2 wind = vec2(TIME * 0.0045, TIME * 0.0016);
		float n = texture(cloud_tex, cuv * 0.6 + wind).r * 0.65 + texture(cloud_tex, cuv * 1.9 - wind * 1.7).r * 0.35;
		float dens = smoothstep(coverage, coverage + 0.28, n);
		float thick = smoothstep(coverage, coverage + 0.6, n);
		vec3 lit = mix(vec3(0.06, 0.07, 0.1), vec3(1.0, 0.98, 0.95), day) + hor_s * dusk * 0.6;
		vec3 shade = mix(lit * 0.55, lit, 1.0 - thick) ;
		shade += LIGHT0_COLOR * pow(sd, 6.0) * 0.5 * day;
		float fade = smoothstep(0.0, 0.18, up);
		col = mix(col, shade, dens * fade * 0.92);
	}
	COLOR = col;
}
