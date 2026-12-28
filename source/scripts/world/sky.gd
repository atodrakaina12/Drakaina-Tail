class_name SkyCycle extends Node
## Cycle jour / nuit : soleil, lune, ciel, brouillard, lumière ambiante.
## Une journée de jeu dure 24 minutes (comme le jeu actuel).

var env: Environment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var sky_mat: ShaderMaterial
var hour := 9.5                  # heure de départ
var speed := 24.0 / (24.0 * 60.0)  # heures de jeu par seconde réelle
var frozen := false

func setup(parent: Node3D, quality: int) -> WorldEnvironment:
	env = Environment.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("cloud_tex", load("res://assets/tex/clouds.png"))
	var sky := Sky.new(); sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0011
	env.fog_sky_affect = 0.12
	env.fog_aerial_perspective = 0.4
	env.fog_height = 30.0
	env.fog_height_density = 0.004
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	apply_quality(quality)
	var we := WorldEnvironment.new(); we.environment = env; we.name = "Ambiance"
	parent.add_child(we)
	sun = DirectionalLight3D.new(); sun.name = "Soleil"
	sun.shadow_enabled = true
	sun.light_angular_distance = 0.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 220.0
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.light_volumetric_fog_energy = 1.4
	parent.add_child(sun)
	moon = DirectionalLight3D.new(); moon.name = "Lune"
	moon.light_color = Color(0.55, 0.65, 0.95)
	moon.shadow_enabled = false
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	parent.add_child(moon)
	update_sky()
	return we

func apply_quality(q: int):
	# 0 bas, 1 moyen, 2 haut, 3 ultra
	env.ssao_enabled = q >= 1
	env.ssao_radius = 1.4; env.ssao_intensity = 1.6; env.ssao_power = 1.4
	env.ssao_detail = 0.6
	env.ssil_enabled = q >= 2
	env.ssil_radius = 4.0; env.ssil_intensity = 0.7
	env.ssr_enabled = false
	env.volumetric_fog_enabled = q >= 2
	env.volumetric_fog_density = 0.0045
	env.volumetric_fog_anisotropy = 0.65
	env.volumetric_fog_length = 120.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_gi_inject = 0.6
	env.volumetric_fog_sky_affect = 0.0
	env.sdfgi_enabled = q >= 3
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.4
	env.sdfgi_energy = 0.8
	if sun:
		sun.directional_shadow_max_distance = [90.0, 150.0, 220.0, 300.0][q]
		sun.shadow_blur = 1.0

func _process(delta: float) -> void:
	if not frozen:
		hour = fmod(hour + delta * speed, 24.0)
	update_sky()

func night_factor() -> float:
	var e := sun_elev()
	return 1.0 - smoothstep(-0.12, 0.08, e)

func sun_elev() -> float:
	return sin((hour - 6.0) / 24.0 * TAU)

func update_sky():
	if sun == null: return
	var a := (hour - 6.0) / 24.0 * TAU     # 6h : lever, 12h : zénith
	var dir := Vector3(cos(a) * 0.82, sin(a), 0.38 + 0.2 * cos(a)).normalized()
	var e := dir.y
	# le soleil éclaire vers -dir
	sun.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD)
	var day := smoothstep(-0.08, 0.22, e)
	var dusk := (1.0 - smoothstep(0.05, 0.38, absf(e))) * smoothstep(-0.18, 0.0, e)
	var warm := Color(1.0, 0.58, 0.32).lerp(Color(1.0, 0.95, 0.86), smoothstep(0.02, 0.45, e))
	sun.light_color = warm
	sun.light_energy = clampf(smoothstep(-0.04, 0.15, e) * 1.35, 0.0, 1.35)
	sun.visible = e > -0.06
	var md := -dir
	md.y = absf(md.y) * 0.8 + 0.2
	moon.look_at_from_position(Vector3.ZERO, -md.normalized(), Vector3.UP)
	moon.light_energy = (1.0 - day) * 0.22
	moon.visible = day < 0.95
	sky_mat.set_shader_parameter("day", day)
	sky_mat.set_shader_parameter("dusk", dusk)
	sky_mat.set_shader_parameter("moon_dir", md.normalized())
	env.ambient_light_energy = lerpf(0.35, 1.0, day)
	env.ambient_light_sky_contribution = 1.0
	env.fog_light_color = Color(0.62, 0.7, 0.82).lerp(Color(0.95, 0.62, 0.42), dusk * 0.7).lerp(Color(0.05, 0.07, 0.12), 1.0 - day)
	env.fog_light_energy = lerpf(0.4, 1.0, day)
	env.volumetric_fog_albedo = Color(0.9, 0.88, 0.85).lerp(Color(1.0, 0.75, 0.55), dusk)
	env.tonemap_exposure = lerpf(1.7, 1.0, day)
	RenderingServer.global_shader_parameter_set("night", night_factor())
	RenderingServer.global_shader_parameter_set("wind_strength", 1.0)
