class_name Fluidite
## La fluidité automatique : quand la carte graphique n'arrive plus à suivre, la 3D est calculée dans une définition
## un peu plus petite (agrandie ensuite par FSR, l'interface reste nette) ; elle remonte dès qu'il y a de la marge.

const MIN := 0.6
static var echelle := 1.0
static var _t := 0.0
static var _somme := 0.0
static var _n := 0
static var _calme := 0.0
static var _mesure := false

## choix du joueur : 0 = automatique, sinon l'échelle fixe en %
static func appliquer(vp: Viewport, choix: int) -> void:
	echelle = 1.0 if choix <= 0 else clampf(choix / 100.0, 0.4, 1.0)
	_regler(vp)

static func _regler(vp: Viewport) -> void:
	if vp == null or DisplayServer.get_name() == "headless": return
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if echelle > 0.99 else Viewport.SCALING_3D_MODE_FSR
	vp.scaling_3d_scale = echelle

static func maj(jeu: Node, delta: float) -> void:
	if DisplayServer.get_name() == "headless" or String(jeu.vue) != "" or String(jeu.test) != "": return
	if int(Reglages.valeurs.echelle) != 0: return
	var vp := jeu.get_viewport()
	var rid := vp.get_viewport_rid()
	if not _mesure:
		_mesure = true
		RenderingServer.viewport_set_measure_render_time(rid, true)
		return
	_somme += RenderingServer.viewport_get_measured_render_time_gpu(rid); _n += 1
	_t += delta
	if _t < 1.5: return
	var gpu := _somme / maxf(_n, 1)
	_t = 0.0; _somme = 0.0; _n = 0
	if gpu <= 0.0: return
	# la cible : la fréquence de l'écran (ou la limite choisie), entre 60 et 120 images par seconde
	var ips := DisplayServer.screen_get_refresh_rate()
	if ips <= 0.0: ips = 60.0
	if Engine.max_fps > 0: ips = minf(ips, Engine.max_fps)
	var budget := 1000.0 / clampf(ips, 30.0, 120.0)
	var e := echelle
	if gpu > budget * 0.92:
		_calme = 0.0
		e = clampf(echelle * sqrt(budget * 0.8 / gpu), MIN, 1.0)
	elif gpu < budget * 0.55 and echelle < 1.0:
		_calme += 1.5
		if _calme >= 6.0: e = minf(echelle + 0.1, 1.0); _calme = 0.0
	else: _calme = 0.0
	e = snappedf(e, 0.05)
	if absf(e - echelle) < 0.04: return
	echelle = e
	_regler(vp)
