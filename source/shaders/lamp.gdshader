shader_type spatial;
// Verre des lanternes : allumé la nuit.
global uniform float night;
void fragment() {
	ALBEDO = vec3(0.32, 0.3, 0.26);
	ROUGHNESS = 0.3;
	float on = smoothstep(0.2, 0.7, night);
	EMISSION = vec3(1.0, 0.7, 0.38) * (on * 5.0);
}
