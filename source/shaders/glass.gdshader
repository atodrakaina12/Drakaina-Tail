shader_type spatial;
render_mode cull_back, diffuse_burley;
// Vitres : reflet du ciel le jour, lumière chaude derrière certaines fenêtres la nuit.
global uniform float night;
uniform vec3 tint : source_color = vec3(0.10, 0.13, 0.16);

void fragment() {
	float lit = COLOR.r;
	float sel = step(0.5, lit);
	vec2 cell = floor(UV * 2.2);
	float pane = 0.85 + 0.15 * fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
	ALBEDO = tint * pane;
	ROUGHNESS = 0.06;
	METALLIC = 0.2;
	SPECULAR = 0.7;
	float glow = smoothstep(0.25, 0.85, night) * sel * (0.85 + 0.15 * sin(TIME * 1.3 + lit * 40.0));
	EMISSION = vec3(1.0, 0.66, 0.32) * glow * 2.6 * pane;
}
