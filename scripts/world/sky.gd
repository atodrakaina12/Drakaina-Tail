class_name SkyCycle extends Node
## Cycle jour / nuit : soleil, lune, ciel, nuages, brume, lumière ambiante.
## Une journée de jeu dure 24 minutes (comme le jeu actuel).
## La couleur et la force du soleil viennent du même calcul d'atmosphère que le ciel (shaders/sky.gdshader) :
## blanc à midi, doré l'après-midi, orange puis rouge au coucher, qui s'éteint sous l'horizon.

var env: Environment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var sky_mat: ShaderMaterial
var hour := 9.5                  # heure de départ
var speed := 24.0 / (24.0 * 60.0)  # heures de jeu par seconde réelle
var frozen := false
var quality := 2
var couverture := -1.0           # < 0 : la météo change d'elle-même ; sinon fixée (essais)
var meteo_t := 145.0             # temps de jeu (heures) pour la météo : on commence par un beau temps
var vent := Vector2.ZERO         # déplacement des nuages (m)
var ombre := 1.0                 # part du soleil qui passe à travers les nuages (1 : ciel dégagé)
var _nimg: Image                 # la texture des nuages, lue aussi ici pour savoir si un nuage cache le soleil
var balance := Vector3.ONE
var sous_terre := false          # dans un donjon : ni soleil ni ciel, une lumière d'ambiance sombre
var ambiance_donjon := Color(0.04, 0.04, 0.045)
var exposition_sous_terre := 1.9
var _etait_sous_terre := false

# même atmosphère que le shader du ciel
const RE := 6360000.0
const RA := 6420000.0
const BR := Vector3(5.802e-6, 13.558e-6, 33.1e-6)
const BM := 7.0e-6
const HR := 8000.0
const HM := 1200.0
const OZ := Vector3(2.6e-6, 7.524e-6, 0.34e-6)
const SOLEIL := 22.0

func setup(parent: Node3D, q: int) -> WorldEnvironment:
	quality = q
	env = Environment.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var nt: Texture2D = load("res://assets/tex/nuages.png")
	sky_mat.set_shader_parameter("nuages_tex", nt)
	_nimg = nt.get_image()
	if _nimg and _nimg.is_compressed(): _nimg.decompress()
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
	# brume : la couleur des lointains vient du ciel lui-même (perspective aérienne)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.00005
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.85
	env.fog_height = 140.0
	env.fog_height_density = 0.0006
	env.fog_sun_scatter = 0.12
	env.volumetric_fog_anisotropy = 0.7
	env.volumetric_fog_length = 160.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_gi_inject = 0.5
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.08
	# étalonnage : ombres légèrement bleu-vert, lumières dorées
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 0.82, 1.0])
	g.colors = PackedColorArray([Color(0.0, 0.004, 0.02), Color(0.168, 0.182, 0.205), Color(0.505, 0.5, 0.488), Color(0.84, 0.822, 0.775), Color(1.0, 0.985, 0.94)])
	var gt := GradientTexture1D.new(); gt.gradient = g; gt.width = 256
	env.adjustment_color_correction = gt
	# balance des blancs : le soleil haut (60°) est blanc
	var ref := transmittance(Vector3(0.0, RE + 200.0, 0.0), Vector3(0.0, sin(deg_to_rad(60.0)), cos(deg_to_rad(60.0))))
	balance = Vector3(1.0 / ref.x, 1.0 / ref.y, 1.0 / ref.z)
	sky_mat.set_shader_parameter("balance", balance)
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
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	parent.add_child(sun)
	moon = DirectionalLight3D.new(); moon.name = "Lune"
	moon.light_color = Color(0.62, 0.7, 0.95)
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 80.0
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	parent.add_child(moon)
	apply_quality(q)
	update_sky()
	return we

func apply_quality(q: int):
	# 0 bas, 1 moyen, 2 haut, 3 ultra
	quality = q
	env.ssao_enabled = q >= 1
	env.ssao_radius = 1.4; env.ssao_intensity = 1.6; env.ssao_power = 1.4
	env.ssao_detail = 0.6
	env.ssil_enabled = q >= 2
	env.ssil_radius = 4.0; env.ssil_intensity = 0.7
	env.ssr_enabled = q >= 2
	env.ssr_max_steps = 24 if q < 3 else 48; env.ssr_fade_in = 0.15; env.ssr_fade_out = 2.0; env.ssr_depth_tolerance = 0.4
	env.volumetric_fog_enabled = q >= 2
	env.sdfgi_enabled = q >= 3
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.4
	env.sdfgi_energy = 0.8
	# nuages : moins de pas sur les petites configurations
	if sky_mat: sky_mat.set_shader_parameter("pas_nuages", [10, 14, 18, 22][q])
	# ombres du soleil : 4096 (qualité haute) suffit et coûte quatre fois moins que 8192 avec les forêts
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][q], true)
	if sun:
		sun.directional_shadow_max_distance = [90.0, 150.0, 220.0, 300.0][q]
		sun.shadow_blur = 1.0

func _process(delta: float) -> void:
	if not frozen:
		hour = fmod(hour + delta * speed, 24.0)
		meteo_t += delta * speed
	# les nuages avancent avec le vent (environ 7 m/s)
	vent += Vector2(7.0, 2.4) * delta
	# un nuage devant le soleil : la lumière baisse doucement
	var cam := get_viewport().get_camera_3d()
	var o := _ombre_nuages(cam.global_position if cam else Vector3(0, 300, 0), sun_direction())
	ombre = lerpf(ombre, o, 1.0 - exp(-delta / 1.5))
	update_sky()

func _ss(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _tex(uv: Vector2) -> Color:
	var w := _nimg.get_width()
	var h := _nimg.get_height()
	var x := uv.x * w - 0.5
	var y := uv.y * h - 0.5
	var x0 := floori(x)
	var y0 := floori(y)
	var fx := x - x0
	var fy := y - y0
	var c00 := _nimg.get_pixel(posmod(x0, w), posmod(y0, h))
	var c10 := _nimg.get_pixel(posmod(x0 + 1, w), posmod(y0, h))
	var c01 := _nimg.get_pixel(posmod(x0, w), posmod(y0 + 1, h))
	var c11 := _nimg.get_pixel(posmod(x0 + 1, w), posmod(y0 + 1, h))
	return c00.lerp(c10, fx).lerp(c01.lerp(c11, fx), fy)

## même calcul que nuage() dans sky.gdshader (sans les petits détails)
func _nuage(p: Vector3, cg: float) -> float:
	var w := Vector2(p.x, p.z) + vent
	var hf := clampf((p.y - 2100.0) / 1300.0, 0.0, 1.0)
	var a := _tex(w / 52000.0)
	var b := _tex(w / 7800.0 + Vector2(hf * 0.06, hf * 0.03))
	var wr := Vector2(w.x * 0.766 - w.y * 0.643, w.x * 0.643 + w.y * 0.766)
	var b2 := _tex(wr / 12700.0 + Vector2(0.37, 0.61) + Vector2(hf * 0.04, -hf * 0.05))
	var cov := clampf(cg * 1.25 - 0.15 + (a.a - 0.5) * 0.55, 0.0, 1.0)
	var profil := _ss(0.0, 0.08, hf) * _ss(1.0, lerpf(0.35, 0.75, cov), hf)
	var base := (b.r * 0.6 + b2.r * 0.4) * 1.08 * profil
	return clampf((base - (1.0 - cov)) / maxf(cov, 0.05), 0.0, 1.0)

## part de la lumière du soleil (ou de la lune) qui arrive en p à travers les nuages
func _ombre_nuages(p: Vector3, s: Vector3) -> float:
	if _nimg == null: return 1.0
	if s.y < 0.0: s = -s
	s.y = maxf(s.y, 0.05)
	s = s.normalized()
	var t0 := maxf((2100.0 - p.y) / s.y, 0.0)
	var t1 := (3400.0 - p.y) / s.y
	if t1 <= 0.0: return 1.0
	t1 = minf(t1, t0 + 9000.0)
	var cg := meteo()
	var ds := (t1 - t0) / 8.0
	var od := 0.0
	for i in 8:
		od += _nuage(p + s * (t0 + (i + 0.5) * ds), cg) * ds
	return lerpf(0.2, 1.0, exp(-0.022 * od * 0.5))

func night_factor() -> float:
	return 1.0 - smoothstep(-0.2, -0.02, sun_elev())

func sun_elev() -> float:
	return sun_direction().y

func sun_direction() -> Vector3:
	var a := (hour - 6.0) / 24.0 * TAU     # 6 h : lever à l'est, 12 h : au plus haut, 18 h : coucher à l'ouest
	return Vector3(cos(a) * 0.82, sin(a), 0.38 + 0.2 * cos(a)).normalized()

## couverture nuageuse : varie lentement d'un jour à l'autre (ciel clair, beau temps, couvert)
func meteo() -> float:
	if couverture >= 0.0: return couverture
	var t := meteo_t / 24.0
	var n := 0.5 + 0.28 * sin(t * 1.7 + 0.6) + 0.18 * sin(t * 4.3 + 2.1) + 0.1 * sin(t * 9.7)
	return clampf(0.15 + n * 0.6, 0.12, 0.85)

# ---------------------------------------------------------------- atmosphère (comme le shader)
static func _sphere(ro: Vector3, rd: Vector3, r: float) -> Vector2:
	var b := ro.dot(rd)
	var c := ro.dot(ro) - r * r
	var h := b * b - c
	if h < 0.0: return Vector2(-1.0, -1.0)
	h = sqrt(h)
	return Vector2(-b - h, -b + h)

static func _dens(y: float) -> Vector3:
	return Vector3(exp(-y / HR), exp(-y / HM), maxf(0.0, 1.0 - absf(y - 25000.0) / 15000.0))

static func _ext(od: Vector3) -> Vector3:
	return Vector3(exp(-(BR.x * od.x + BM * 1.11 * od.y + OZ.x * od.z)), exp(-(BR.y * od.x + BM * 1.11 * od.y + OZ.y * od.z)), exp(-(BR.z * od.x + BM * 1.11 * od.y + OZ.z * od.z)))

## lumière du soleil qui arrive en p (part de chaque couleur qui traverse l'atmosphère)
static func transmittance(p: Vector3, s: Vector3) -> Vector3:
	if _sphere(p, s, RE).x > 0.0: return Vector3.ZERO
	var L := _sphere(p, s, RA).y
	var od := Vector3.ZERO
	for i in 8:
		var a := float(i) / 8.0; var b := float(i + 1) / 8.0
		var t0 := a * a * L; var t1 := b * b * L
		od += _dens(maxf((p + s * (t0 + t1) * 0.5).length() - RE, 0.0)) * (t1 - t0)
	return _ext(od)

## lumière du ciel dans une direction (pour l'éclairage des nuages)
static func ciel(rd: Vector3, s: Vector3, alt: float) -> Vector3:
	var ro := Vector3(0.0, RE + alt, 0.0)
	var tmax := _sphere(ro, rd, RA).y
	var mu := rd.dot(s)
	var pr := 3.0 / (16.0 * PI) * (1.0 + mu * mu)
	var g := 0.76
	var pm := 3.0 / (8.0 * PI) * ((1.0 - g * g) * (1.0 + mu * mu)) / ((2.0 + g * g) * pow(1.0 + g * g - 2.0 * g * mu, 1.5))
	var od := Vector3.ZERO
	var sr := Vector3.ZERO; var sm := Vector3.ZERO
	var n := 8
	for i in n:
		var a := float(i) / n; var b := float(i + 1) / n
		var t0 := a * a * tmax; var t1 := b * b * tmax
		var p := ro + rd * (t0 + t1) * 0.5
		var dd := _dens(maxf(p.length() - RE, 0.0)) * (t1 - t0)
		od += dd * 0.5
		var T := _ext(od) * transmittance(p, s)
		od += dd * 0.5
		sr += T * dd.x; sm += T * dd.y
	return (sr * BR * pr + sm * BM * pm) * SOLEIL

func update_sky():
	if sun == null: return
	if sous_terre:
		sun.visible = false; moon.visible = false
		if not _etait_sous_terre:
			_etait_sous_terre = true
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0, 0, 0)
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			env.fog_aerial_perspective = 0.0
		env.ambient_light_color = ambiance_donjon
		env.ambient_light_energy = 1.0
		env.fog_density = 0.006
		env.fog_height_density = 0.0
		env.fog_light_color = ambiance_donjon * 0.6
		env.fog_light_energy = 1.0
		env.volumetric_fog_density = 0.006
		env.volumetric_fog_albedo = Color(0.8, 0.78, 0.75)
		env.tonemap_exposure = exposition_sous_terre
		RenderingServer.global_shader_parameter_set("night", 0.0)
		return
	if _etait_sous_terre:
		_etait_sous_terre = false
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		env.fog_aerial_perspective = 0.85
	var dir := sun_direction()
	var e := dir.y
	var alt := 300.0
	var T := transmittance(Vector3(0.0, RE + alt, 0.0), dir)
	var Tb := T * balance
	var mx := maxf(maxf(Tb.x, Tb.y), maxf(Tb.z, 0.0001))
	# le soleil éclaire vers -dir
	sun.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD)
	# la lumière du soleil bas reste dorée (pas rouge sang) : on adoucit la couleur calculée
	sun.light_color = Color(pow(Tb.x / mx, 0.6), pow(Tb.y / mx, 0.6), pow(Tb.z / mx, 0.6))
	sun.light_energy = 1.55 * minf(mx, 1.0) * smoothstep(-0.015, 0.04, e) * ombre
	sun.visible = e > -0.02
	var nuit := night_factor()
	var day := smoothstep(-0.1, 0.2, e)
	# la lune, à l'opposé du soleil (toujours un peu au-dessus de l'horizon la nuit)
	var md := -dir
	md.y = absf(md.y) * 0.8 + 0.2
	md = md.normalized()
	moon.look_at_from_position(Vector3.ZERO, -md, Vector3.UP)
	moon.light_energy = 0.16 * nuit * ombre
	moon.visible = nuit > 0.02
	sky_mat.set_shader_parameter("sun_dir", dir)
	sky_mat.set_shader_parameter("sun_col", T * smoothstep(-0.02, 0.02, e))
	sky_mat.set_shader_parameter("moon_dir", md)
	sky_mat.set_shader_parameter("nuit", nuit)
	sky_mat.set_shader_parameter("couverture", meteo())
	sky_mat.set_shader_parameter("vent", vent)
	var haut := ciel(Vector3.UP, dir, alt) * balance * 2.2 + Vector3(0.0006, 0.0008, 0.0016) * nuit
	sky_mat.set_shader_parameter("ciel_haut", haut)
	# lumière ambiante : le ciel lui-même (Godot), avec un peu de bleu nocturne quand il fait noir
	env.ambient_light_energy = lerpf(1.0, 0.4, nuit)
	env.ambient_light_color = Color(0.05, 0.07, 0.12)
	env.ambient_light_sky_contribution = 1.0 - 0.55 * nuit
	# brume : brumes du matin dans les creux, l'air plus clair l'après-midi
	var matin := (1.0 - smoothstep(0.1, 0.45, e)) * smoothstep(-0.1, 0.05, e) * (1.0 if hour < 12.0 else 0.15)
	env.fog_height_density = lerpf(0.0005, 0.003, matin)
	env.fog_density = 0.00005 + 0.00006 * matin
	env.volumetric_fog_density = lerpf(0.0006, 0.002, matin) + 0.0008 * nuit
	env.volumetric_fog_albedo = Color(0.92, 0.9, 0.88)
	env.fog_light_color = Color(Tb.x / mx, Tb.y / mx, Tb.z / mx).lerp(Color(0.08, 0.1, 0.16), nuit)
	env.fog_light_energy = lerpf(0.25, 1.0, day)
	# exposition : plus forte quand la lumière baisse (l'œil s'habitue)
	env.tonemap_exposure = (lerpf(2.3, 1.0, day) + 0.25 * (1.0 - smoothstep(0.05, 0.3, e)) * day) * (1.0 + 0.35 * (1.0 - ombre) * day)
	RenderingServer.global_shader_parameter_set("night", nuit)
	RenderingServer.global_shader_parameter_set("wind_strength", 1.0)
