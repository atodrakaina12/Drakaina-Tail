class_name Fluidite
## La définition de la 3D. Par défaut 100 % : l'image est calculée à la définition exacte de la fenêtre.
## « Automatique » (au choix du joueur) ne baisse que si le jeu descend vraiment sous 50 images par seconde,
## jamais en dessous de 80 %. (La 3.1.0 se fiait au temps de la carte graphique et pouvait pixeliser l'image pour rien.)

const MIN := 0.8
static var echelle := 1.0
static var _t := 0.0
static var _n := 0
static var _lent := 0
static var _bien := 0

## choix du joueur : 0 = automatique, sinon l'échelle fixe en %
static func appliquer(vp: Viewport, choix: int) -> void:
	echelle = 1.0 if choix <= 0 else clampf(choix / 100.0, 0.5, 1.5)
	_t = 0.0; _n = 0; _lent = 0; _bien = 0
	_regler(vp)

static func _regler(vp: Viewport) -> void:
	if vp == null: return
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if echelle < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = echelle

static func maj(jeu: Node, delta: float) -> void:
	if int(Reglages.valeurs.definition) != 0 or String(jeu.vue) != "" or String(jeu.test) != "": return
	_t += delta; _n += 1
	if _t < 2.0: return
	suivre(_n / _t, jeu.get_viewport())
	_t = 0.0; _n = 0

## une mesure toutes les 2 secondes : 3 mauvaises de suite font baisser, 5 bonnes font remonter
static func suivre(ips: float, vp: Viewport) -> void:
	var seuil := 50.0
	if Engine.max_fps > 0: seuil = minf(seuil, Engine.max_fps * 0.85)
	_lent = _lent + 1 if ips < seuil else 0
	_bien = _bien + 1 if ips > seuil * 1.15 else 0
	var e := echelle
	if _lent >= 3: e = maxf(echelle - 0.1, MIN); _lent = 0
	elif _bien >= 5: e = minf(echelle + 0.1, 1.0); _bien = 0
	if is_equal_approx(e, echelle): return
	echelle = e
	_regler(vp)
