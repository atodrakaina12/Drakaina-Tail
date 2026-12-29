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
	env.fog_sky_affect = 0.06
	env.fog_aerial_perspective = 0.4
	env.fog_height = 30.0
	env.fog_height_density = 0.004
	env.fog_sun_scatter = 0.08
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.06
	env.adjustment_contrast = 1.1
	# étalonnage : ombres légèrement bleu-vert, lumières dorées (comme l'image de référence)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 0.82, 1.0])
	g.colors = PackedColorArray([Color(0.0, 0.004, 0.02), Color(0.168, 0.182, 0.205), Color(0.505, 0.5, 0.488), Color(0.84, 0.822, 0.775), Color(1.0, 0.985, 0.94)])
	var gt := GradientTexture1D.new(); gt.gradient = g; gt.width = 256
	env.adjustment_color_correction = gt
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
	env.ssr_enabled = q >= 2
	env.ssr_max_steps = 48; env.ssr_fade_in = 0.15; env.ssr_fade_out = 2.0; env.ssr_depth_tolerance = 0.4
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
	# ombres du soleil : 4096 (qualité haute) suffit et coûte quatre fois moins que 8192 avec les forêts
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][q], true)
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
	var warm := Color(1.0, 0.6, 0.34).lerp(Color(1.0, 0.93, 0.82), smoothstep(0.0, 0.38, e))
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
	env.ambient_light_energy = lerpf(0.32, 0.9, day) - dusk * 0.18
	env.ambient_light_sky_contribution = 1.0
	env.fog_light_color = Color(0.68, 0.73, 0.80).lerp(Color(1.0, 0.66, 0.44), dusk * 0.75).lerp(Color(0.05, 0.07, 0.12), 1.0 - day)
	env.fog_light_energy = lerpf(0.4, 1.0, day)
	env.volumetric_fog_albedo = Color(0.9, 0.88, 0.85).lerp(Color(1.0, 0.75, 0.55), dusk)
	env.tonemap_exposure = lerpf(1.5, 0.86, day) + dusk * 0.1
	RenderingServer.global_shader_parameter_set("night", night_factor())
	RenderingServer.global_shader_parameter_set("wind_strength", 1.0)
