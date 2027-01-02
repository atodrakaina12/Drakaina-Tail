class_name Reglages extends PanelContainer
## Les réglages du jeu, depuis l'écran titre ou le menu de pause (Échap) : graphismes (préréglages et détail de chaque
## effet), écran, son, commandes (souris, manette, toutes les touches) et confort de jeu. Tout s'applique aussitôt.
## Gardés dans user://reglages.json (le son : user://reglages_son.json).

signal ferme

const FICHIER := "user://reglages.json"
const ECHELLES := [[100, "100 % (nette)"], [130, "130 % (très nette)"], [150, "150 % (la plus nette)"], [0, "Automatique"], [85, "85 %"], [75, "75 %"], [60, "60 %"]]
const QUALITES := ["Basse", "Moyenne", "Haute", "Ultra"]
const NIVEAUX := [[0, "Bas"], [1, "Moyen"], [2, "Haut"], [3, "Ultra"]]
const IMAGES := [[0, "Illimitées"], [30, "30"], [60, "60"], [90, "90"], [120, "120"], [144, "144"], [165, "165"], [240, "240"]]
const ECRANS := [[0, "Fenêtre"], [1, "Plein écran"], [2, "Plein écran exclusif"]]
const TAILLES := [[0, "Libre"], [1280, "1280 × 720"], [1600, "1600 × 900"], [1920, "1920 × 1080"], [2560, "2560 × 1440"]]
const SYNCHRO := [[1, "Oui"], [0, "Non"], [2, "Adaptative"]]
const LISSAGES := [[0, "Aucun"], [1, "Léger (SMAA)"], [2, "Complet (TAA + SMAA)"], [3, "Maximum (MSAA × 4)"]]
const JOURNEES := [[24, "24 minutes"], [48, "48 minutes"], [96, "1 h 36"], [12, "12 minutes"], [0, "Le temps est figé"]]
const SAUVES := [[45, "Toutes les 45 s"], [120, "Toutes les 2 min"], [300, "Toutes les 5 min"]]

## ce que chaque préréglage choisit (Basse, Moyenne, Haute, Ultra)
const PREREGLAGES := {"ombres": [0, 1, 2, 3], "decor": [0, 1, 2, 3], "herbe": [0, 1, 2, 3], "forets": [0, 1, 2, 3], "nuages": [0, 1, 2, 3], "lissage": [1, 2, 2, 2],
	"textures": [1, 2, 4, 4], "occlusion": [false, true, true, true], "rebonds": [false, false, true, true], "reflets": [false, false, true, true], "brume": [false, false, true, true],
	"globale": [false, false, false, true], "hd": [false, false, true, true], "details": [false, true, true, true], "halo": [true, true, true, true]}

const DEPART := {"plein_ecran": false, "ecran": 0, "taille": 0, "qualite": 2, "vsync": true, "synchro": 1, "images_max": 0, "images_fond": true, "definition": 100, "sensibilite": 1.0, "inverser": false,
	"perso": false, "hd": true, "details": true, "ombres": 2, "decor": 2, "herbe": 2, "forets": 2, "nuages": 2, "lissage": 2, "textures": 4, "occlusion": true, "rebonds": true, "reflets": true, "brume": true, "globale": false, "halo": true,
	"luminosite": 1.0, "contraste": 1.0, "couleurs": 1.0, "champ": 64.0, "interface": 1.0,
	"son_fond": false, "sens_manette": 1.0, "inverser_x": false, "touches": {},
	"aide": true, "infos": true, "ips": false, "camera": 4.6, "souplesse": 14.0, "journee": 24, "sauve": 45, "noms": true}
static var valeurs := DEPART.duplicate(true)

static func charger() -> void:
	if not FileAccess.file_exists(FICHIER): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	if not (d is Dictionary): return
	depuis(d)

static func depuis(d: Dictionary) -> void:
	for k in valeurs.keys():
		if d.has(k):
			var v = d[k]
			if valeurs[k] is bool: valeurs[k] = bool(v)
			elif valeurs[k] is int: valeurs[k] = int(v)
			elif valeurs[k] is Dictionary: valeurs[k] = (v as Dictionary).duplicate() if v is Dictionary else {}
			else: valeurs[k] = float(v)
	# un fichier d'avant la 3.2 : le préréglage choisi donne le détail, le plein écran et la synchronisation se traduisent
	if not d.has("ombres"): preregler(int(valeurs.qualite))
	elif not d.has("hd"): valeurs.hd = PREREGLAGES.hd[int(valeurs.qualite)]; valeurs.details = PREREGLAGES.details[int(valeurs.qualite)]
	if not d.has("ecran"): valeurs.ecran = 1 if bool(valeurs.plein_ecran) else 0
	if not d.has("synchro"): valeurs.synchro = 1 if bool(valeurs.vsync) else 0

static func sauver() -> void:
	valeurs.plein_ecran = int(valeurs.ecran) > 0; valeurs.vsync = int(valeurs.synchro) > 0
	if essai: return
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(valeurs))

static func preregler(q: int) -> void:
	q = clampi(q, 0, 3)
	valeurs.qualite = q; valeurs.perso = false
	for k in PREREGLAGES: valeurs[k] = PREREGLAGES[k][q]

static var essai := false       # les essais ne touchent pas au fichier du joueur
static var _faits := {}         # ce qui est déjà appliqué (refaire les forêts coûte cher)
static func _change(k: String, v) -> bool:
	if _faits.get(k, null) == v: return false
	_faits[k] = v
	return true

## applique tout (au démarrage et après chaque changement) ; jeu = la scène principale (main.gd)
static func appliquer(jeu: Node, affichage := true) -> void:
	var v := valeurs
	if affichage and DisplayServer.get_name() != "headless":
		var voulu: int = [DisplayServer.WINDOW_MODE_MAXIMIZED, DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN][clampi(int(v.ecran), 0, 2)]
		var mode := DisplayServer.window_get_mode()
		if int(v.ecran) > 0:
			if mode != voulu: DisplayServer.window_set_mode(voulu as DisplayServer.WindowMode)
		elif int(v.taille) > 0:
			if mode != DisplayServer.WINDOW_MODE_WINDOWED: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var t := Vector2i(int(v.taille), int(v.taille) * 9 / 16)
			if DisplayServer.window_get_size() != t:
				DisplayServer.window_set_size(t)
				var r := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
				DisplayServer.window_set_position(r.position + Vector2i(maxi(0, (r.size.x - t.x) / 2), maxi(30, (r.size.y - t.y) / 2)))
		elif mode in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		DisplayServer.window_set_vsync_mode([DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE][clampi(int(v.synchro), 0, 2)])
	Engine.max_fps = int(v.images_max)
	Touches.appliquer(v.touches)
	if jeu == null: return
	if jeu.is_inside_tree():
		var vp := jeu.get_viewport()
		Fluidite.appliquer(vp, int(v.definition))
		var l := int(v.lissage)
		vp.use_taa = l == 2
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if l in [0, 3] else Viewport.SCREEN_SPACE_AA_SMAA
		vp.msaa_3d = Viewport.MSAA_4X if l == 3 else Viewport.MSAA_DISABLED
		vp.anisotropic_filtering_level = clampi(int(v.textures), 0, 4) as Viewport.AnisotropicFiltering
		if jeu.get_window(): jeu.get_window().content_scale_factor = clampf(float(v.interface), 0.7, 1.5)
	if jeu.has_method("regler_qualite"): jeu.regler_qualite(int(v.qualite))
	graphismes(jeu)
	var rig = jeu.get("rig")
	if rig:
		rig.sens = 0.0026 * float(v.sensibilite)
		rig.sens_manette = float(v.sens_manette)
		rig.invert_y = bool(v.inverser); rig.invert_x = bool(v.inverser_x)
		rig.smooth = float(v.souplesse)
		if _change("camera", float(v.camera)): rig.want_dist = float(v.camera); rig.base_dist = float(v.camera)
		if rig.cam: rig.cam.fov = float(v.champ)
	if jeu.has_method("regler_interface"): jeu.regler_interface()

## le détail des graphismes, par-dessus le préréglage
static func graphismes(jeu: Node) -> void:
	var v := valeurs
	var sky = jeu.get("sky")
	if sky and sky.env:
		var e: Environment = sky.env
		var o := clampi(int(v.ombres), 0, 3)
		if _change("ombres", o): RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][o], true)
		if sky.sun: sky.sun.directional_shadow_max_distance = [90.0, 150.0, 220.0, 300.0][o]
		if sky.sky_mat: sky.sky_mat.set_shader_parameter("pas_nuages", [14, 22, 36, 52][clampi(int(v.nuages), 0, 3)])
		e.ssao_enabled = bool(v.occlusion); e.ssil_enabled = bool(v.rebonds); e.ssr_enabled = bool(v.reflets)
		e.volumetric_fog_enabled = bool(v.brume); e.sdfgi_enabled = bool(v.globale); e.glow_enabled = bool(v.halo)
		e.adjustment_brightness = float(v.luminosite); e.adjustment_contrast = 1.08 * float(v.contraste); e.adjustment_saturation = 1.05 * float(v.couleurs)
		if int(v.journee) > 0: sky.speed = 24.0 / (float(v.journee) * 60.0)
		if String(jeu.get("vue")) == "" and String(jeu.get("test")) == "" and _change("journee", int(v.journee)): sky.frozen = int(v.journee) == 0
	var terrain = jeu.get("terrain")
	if terrain and _change("hd", bool(v.hd)): appliquer_hd(jeu)
	var det = jeu.get("details")
	if det and _change("details", bool(v.details)):
		det.actif = bool(v.details)
		if not det.actif: det.vider()
	if terrain and _change("decor", int(v.decor)): terrain.set_quality(int(v.decor))
	var couvert = jeu.get("couvert")
	if couvert and _change("herbe", int(v.herbe)): couvert.set_quality(int(v.herbe))
	var foret = jeu.get("foret")
	if foret and _change("forets", int(v.forets)): foret.set_quality(int(v.forets))

## les matières fines (ou simples) sur le sol, les murs et dans les intérieurs ; rappelé quand elles ont fini de charger
static func appliquer_hd(jeu: Node) -> void:
	jeu.terrain.matieres(bool(valeurs.hd))
	for nd in [jeu.get("villes"), jeu.get("sites")]: if nd and nd.mat: Villes.facades(nd.mat)
	Interieur._matieres.clear(); Interieur._tailles.clear(); Interieur._hd.clear()

## main.gd a déjà construit le monde à cette qualité : rien à refaire si le détail est le même
static func deja(q: int) -> void:
	for k in ["decor", "herbe", "forets", "ombres"]: _faits[k] = q

var jeu: Node
var _pages := {}
var _onglets := {}
var _page := "graphismes"
var _corps: MarginContainer
var _attend := ""                # l'action dont on attend la nouvelle touche
var _boutons := {}               # action -> bouton
var _msg: Label

func construire(j: Node, largeur := 900.0) -> void:
	jeu = j
	add_theme_stylebox_override("panel", StyleUI.panneau())
	custom_minimum_size = Vector2(largeur, 600)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 12)
	add_child(vb)
	var tete := HBoxContainer.new()
	vb.add_child(tete)
	var t := StyleUI.titre("Réglages", 32); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(t)
	var bx := StyleUI.bouton("✕", false, 18); bx.alignment = HORIZONTAL_ALIGNMENT_CENTER
	bx.custom_minimum_size = Vector2(44, 40); bx.tooltip_text = "Fermer (Échap)"
	bx.pressed.connect(fermer)
	tete.add_child(bx)
	# onglets
	var ligne := HBoxContainer.new(); ligne.add_theme_constant_override("separation", 8)
	vb.add_child(ligne)
	for o in [["graphismes", "Graphismes", "nouveau"], ["ecran", "Écran", "ecran"], ["son", "Son", "son"], ["commandes", "Commandes", "credits"], ["jeu", "Jeu", "reglages"]]:
		var b := StyleUI.bouton_icone(String(o[1]), String(o[2]), false, 17)
		b.toggle_mode = true; b.custom_minimum_size = Vector2(0, 46); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id := String(o[0])
		b.pressed.connect(func(): _montrer(id))
		ligne.add_child(b); _onglets[id] = b
	var sep := HSeparator.new(); sep.add_theme_color_override("separator", Color(StyleUI.OR, 0.35)); vb.add_child(sep)
	_corps = MarginContainer.new(); _corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_corps)
	var pied := HBoxContainer.new(); vb.add_child(pied)
	_msg = StyleUI.etiquette("Chaque changement s'applique tout de suite et reste enregistré.", 15, StyleUI.TEXTE_DOUX); _msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pied.add_child(_msg)
	var br := StyleUI.bouton("Rétablir cette page", false, 15); br.pressed.connect(_retablir); pied.add_child(br)
	_refaire()

func _refaire() -> void:
	_attend = ""; _boutons.clear()
	for c in _corps.get_children(): _corps.remove_child(c); c.queue_free()
	_pages = {"graphismes": _page_graphismes(), "ecran": _page_ecran(), "son": _page_son(), "commandes": _page_commandes(), "jeu": _page_jeu()}
	for k in _pages:
		var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var mg := MarginContainer.new(); mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mg.add_theme_constant_override("margin_right", 18); mg.add_theme_constant_override("margin_bottom", 10)
		mg.add_child(_pages[k]); sc.add_child(mg); _corps.add_child(sc); _pages[k] = sc
	_montrer(_page)

func _montrer(id: String) -> void:
	_page = id; _attend = ""
	for k in _pages:
		(_pages[k] as Control).visible = k == id
		(_onglets[k] as Button).button_pressed = k == id

func fermer() -> void:
	sauver(); SonsMonde.sauver_reglages()
	ferme.emit()

const PAR_PAGE := {"graphismes": ["qualite", "definition", "perso"], "ecran": ["ecran", "taille", "synchro", "images_max", "images_fond", "luminosite", "contraste", "couleurs", "champ", "interface", "ips"], "son": ["son_fond"],
	"commandes": ["sensibilite", "inverser", "inverser_x", "sens_manette", "touches"], "jeu": ["aide", "infos", "noms", "camera", "souplesse", "journee", "sauve"]}
func _retablir() -> void:
	for k in PAR_PAGE[_page]: valeurs[k] = DEPART[k].duplicate() if DEPART[k] is Dictionary else DEPART[k]
	if _page == "graphismes": preregler(int(DEPART.qualite))
	if _page == "son": SonsMonde.volumes = SonsMonde.DEPART.duplicate(); SonsMonde.appliquer_volumes()
	appliquer(jeu, _page == "ecran")
	sauver(); SonsMonde.sauver_reglages()
	_refaire()
	_msg.text = "Page remise comme au départ."

# ---------------------------------------------------------------- saisie d'une touche
func _input(e: InputEvent) -> void:
	if _attend == "" or not is_visible_in_tree(): return
	if not (e is InputEventKey or e is InputEventMouseButton) or not e.is_pressed(): return
	get_viewport().set_input_as_handled()
	if e is InputEventKey and (e as InputEventKey).echo: return
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]: return
	var a := _attend; _attend = ""
	if e is InputEventKey and ((e as InputEventKey).physical_keycode == KEY_ESCAPE or (e as InputEventKey).keycode == KEY_ESCAPE):
		_msg.text = "Touche inchangée."
	else:
		var c := "m%d" % (e as InputEventMouseButton).button_index if e is InputEventMouseButton else "p%d" % ((e as InputEventKey).physical_keycode if (e as InputEventKey).physical_keycode != 0 else (e as InputEventKey).keycode)
		_msg.text = attribuer(a, c)
		appliquer(jeu, false); sauver()
		SonsMonde.ui("valider")
	_ecrire_touches()

## donne la touche c à l'action a ; si une autre l'avait, elles échangent
static func attribuer(a: String, c: String) -> String:
	var avant := Touches.code(Touches.principal(a))
	# une même touche peut être notée par sa place ou par son nom (Maj, Espace…)
	var autre := Touches.prise(c, a)
	if autre == "" and c[0] == "p": autre = Touches.prise("k" + c.substr(1), a)
	valeurs.touches[a] = c
	var t := "« %s » : %s." % [Touches.libelle(a), Touches.nom_ev(Touches.evenement(c))]
	if autre != "":
		valeurs.touches[autre] = avant
		t += " « %s » prend l'ancienne touche (%s)." % [Touches.libelle(autre), Touches.nom_ev(Touches.evenement(avant))]
	return t

func _ecrire_touches() -> void:
	for a in _boutons: (_boutons[a] as Button).text = Touches.nom(a) if a != _attend else "Appuie…"

func _unhandled_input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		fermer()

# ---------------------------------------------------------------- éléments
func _ligne(texte: String, aide := "") -> HBoxContainer:
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 16)
	var vl := VBoxContainer.new(); vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; vl.add_theme_constant_override("separation", 0)
	vl.add_child(StyleUI.etiquette(texte, 18, StyleUI.TEXTE, "gras"))
	if aide != "": vl.add_child(StyleUI.etiquette(aide, 14, StyleUI.TEXTE_DOUX))
	hb.add_child(vl)
	return hb

func _section(parent: Control, t: String) -> void:
	var l := StyleUI.etiquette(t, 16, StyleUI.OR, "gras")
	if parent.get_child_count() > 0:
		var v := Control.new(); v.custom_minimum_size.y = 4; parent.add_child(v)
	parent.add_child(l)

func _curseur(parent: Control, texte: String, aide: String, v0: float, mini: float, maxi: float, pas: float, format: String, quand: Callable) -> void:
	var hb := _ligne(texte, aide)
	var sl := HSlider.new(); sl.min_value = mini; sl.max_value = maxi; sl.step = pas; sl.value = v0
	sl.custom_minimum_size = Vector2(260, 30); sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var val := StyleUI.etiquette("", 17, StyleUI.OR_CLAIR, "gras"); val.custom_minimum_size = Vector2(74, 0); val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var ecrire := func(v: float): val.text = ("%d %%" % roundi(v * 100.0)) if format == "%" else format % v
	ecrire.call(v0)
	sl.value_changed.connect(func(v: float):
		ecrire.call(v)
		quand.call(v))
	sl.drag_ended.connect(func(_c: bool): SonsMonde.ui("valider"))
	hb.add_child(sl); hb.add_child(val)
	parent.add_child(hb)

func _valeur(parent: Control, texte: String, aide: String, cle: String, mini: float, maxi: float, pas: float, format: String) -> void:
	_curseur(parent, texte, aide, float(valeurs[cle]), mini, maxi, pas, format, func(v: float): valeurs[cle] = v; appliquer(jeu, false))

func _interrupteur(parent: Control, texte: String, aide: String, cle: String, detail := false) -> void:
	var hb := _ligne(texte, aide)
	var cb := CheckButton.new(); cb.button_pressed = bool(valeurs[cle])
	cb.text = "Oui" if cb.button_pressed else "Non"
	var f := StyleUI.police("gras")
	if f: cb.add_theme_font_override("font", f)
	cb.add_theme_font_size_override("font_size", 17)
	cb.toggled.connect(func(on: bool):
		cb.text = "Oui" if on else "Non"
		SonsMonde.ui("clic")
		valeurs[cle] = on
		if detail: _personnalise()
		appliquer(jeu, false))
	hb.add_child(cb)
	parent.add_child(hb)

func _choix(parent: Control, texte: String, aide: String, cle: String, liste: Array, detail := false, affichage := false) -> void:
	var hb := _ligne(texte, aide)
	var ob := OptionButton.new(); ob.custom_minimum_size = Vector2(230, 38)
	var f := StyleUI.police("gras")
	if f: ob.add_theme_font_override("font", f)
	ob.add_theme_font_size_override("font_size", 16)
	for k in liste.size():
		ob.add_item(String(liste[k][1]), k)
		if int(liste[k][0]) == int(valeurs[cle]): ob.select(k)
	ob.item_selected.connect(func(i: int):
		valeurs[cle] = int(liste[i][0])
		if detail: _personnalise()
		appliquer(jeu, affichage); SonsMonde.ui("clic"))
	hb.add_child(ob)
	parent.add_child(hb)

var _quals: Array[Button] = []
func _personnalise() -> void:
	valeurs.perso = true
	for b in _quals: b.button_pressed = false
	_msg.text = "Qualité personnalisée."

# ---------------------------------------------------------------- pages
func _colonne() -> VBoxContainer:
	var p := VBoxContainer.new(); p.add_theme_constant_override("separation", 10)
	return p

func _page_graphismes() -> Control:
	var p := _colonne()
	var hq := _ligne("Qualité d'ensemble", "Règle tout d'un coup (%s en jeu). Haute : bien pour une carte récente" % Touches.nom("qualite"))
	_quals.clear()
	for q in QUALITES.size():
		var b := StyleUI.bouton(QUALITES[q], false, 16); b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.custom_minimum_size = Vector2(88, 40)
		b.button_pressed = q == int(valeurs.qualite) and not bool(valeurs.perso)
		var qq := q
		b.pressed.connect(func():
			preregler(qq); appliquer(jeu, false); _refaire.call_deferred())
		hq.add_child(b); _quals.append(b)
	p.add_child(hq)
	_choix(p, "Définition de la 3D", "Sous 100 % : plus fluide mais moins net ; au-dessus : plus net", "definition", ECHELLES)
	_choix(p, "Lissage des contours", "Enlève les escaliers sur les bords", "lissage", LISSAGES, true)
	_section(p, "Le monde")
	if Hd.ACTIVES: _interrupteur(p, "Matières haute définition", "Sols, murs et grottes très fins. Demande une carte graphique de 6 Go ou plus", "hd", true)
	_interrupteur(p, "Petits détails", "Fleurs, enseignes, lanternes, fumées, papillons, oiseaux…", "details", true)
	_choix(p, "Ombres du soleil", "Finesse et distance", "ombres", NIVEAUX, true)
	_choix(p, "Relief au loin", "Finesse des montagnes et des collines", "decor", NIVEAUX, true)
	_choix(p, "Herbe et fleurs", "Densité et distance", "herbe", NIVEAUX, true)
	_choix(p, "Forêts", "Distance des arbres détaillés", "forets", NIVEAUX, true)
	_choix(p, "Nuages", "Finesse des nuages", "nuages", NIVEAUX, true)
	_choix(p, "Netteté des textures", "Sols et murs vus de biais", "textures", [[0, "Simple"], [1, "× 2"], [2, "× 4"], [3, "× 8"], [4, "× 16"]], true)
	_section(p, "La lumière")
	_interrupteur(p, "Ombres de contact", "Assombrit les coins et le pied des objets", "occlusion", true)
	_interrupteur(p, "Lumière qui rebondit", "Les couleurs se renvoient d'une surface à l'autre", "rebonds", true)
	_interrupteur(p, "Reflets", "Sur l'eau et les sols brillants", "reflets", true)
	_interrupteur(p, "Brume et rayons", "Brume en volume, rais de lumière", "brume", true)
	_interrupteur(p, "Éclairage global", "Le plus beau, mais le plus lourd", "globale", true)
	_interrupteur(p, "Halo des lumières", "Un léger éclat autour des flammes et de la magie", "halo", true)
	return p

func _page_ecran() -> Control:
	var p := _colonne()
	_choix(p, "Affichage", "%s en jeu" % Touches.nom("plein_ecran"), "ecran", ECRANS, false, true)
	_choix(p, "Taille de la fenêtre", "Quand le jeu n'est pas en plein écran", "taille", TAILLES, false, true)
	_choix(p, "Synchronisation verticale", "Évite les déchirures de l'image", "synchro", SYNCHRO, false, true)
	_choix(p, "Images par seconde", "Limite pour moins chauffer l'ordinateur", "images_max", IMAGES)
	_interrupteur(p, "Ralentir en arrière-plan", "30 images par seconde quand tu es sur une autre fenêtre", "images_fond")
	_interrupteur(p, "Afficher les images par seconde", "En haut à droite", "ips")
	_section(p, "L'image")
	_valeur(p, "Luminosité", "", "luminosite", 0.7, 1.4, 0.02, "%")
	_valeur(p, "Contraste", "", "contraste", 0.8, 1.25, 0.01, "%")
	_valeur(p, "Couleurs", "Plus ou moins vives", "couleurs", 0.0, 1.5, 0.05, "%")
	_valeur(p, "Champ de vision", "Plus grand : on voit plus large", "champ", 50.0, 95.0, 1.0, "%d°")
	_valeur(p, "Taille de l'interface", "Textes, menus et barres", "interface", 0.8, 1.3, 0.05, "%")
	return p

func _page_son() -> Control:
	var p := _colonne(); p.add_theme_constant_override("separation", 16)
	for k in [["General", "Volume général", "Tout le jeu"], ["Musique", "Musique", "Titre, campagne, villes, donjons, mer"], ["Ambiance", "Ambiances", "Oiseaux, vent, eau, villes, grottes"],
			["Effets", "Bruitages", "Pas, combats, monture, barque"], ["Interface", "Menus", "Boutons et dialogues"]]:
		var cle := String(k[0])
		_curseur(p, String(k[1]), String(k[2]), float(SonsMonde.volumes.get(cle, 0.8)), 0.0, 1.0, 0.05, "%", func(v: float):
			SonsMonde.volumes[cle] = v
			SonsMonde.appliquer_volumes())
	_interrupteur(p, "Couper le son en arrière-plan", "Silence quand tu es sur une autre fenêtre", "son_fond")
	p.add_child(StyleUI.etiquette("Tous les sons et toutes les musiques sont libres (CC0 ou CC BY) : leurs auteurs sont dans « Crédits ».", 14, StyleUI.TEXTE_DOUX))
	return p

func _page_commandes() -> Control:
	var p := _colonne()
	_valeur(p, "Sensibilité de la souris", "Vitesse de la caméra", "sensibilite", 0.2, 3.0, 0.05, "× %.2f")
	_interrupteur(p, "Inverser haut et bas", "Souris et manette", "inverser")
	_interrupteur(p, "Inverser gauche et droite", "Souris et manette", "inverser_x")
	_valeur(p, "Sensibilité de la manette", "Stick droit", "sens_manette", 0.3, 2.5, 0.05, "× %.2f")
	p.add_child(StyleUI.etiquette("Pour changer une touche : clique dessus, puis appuie sur la nouvelle (Échap : annuler). Alt montre la souris, Échap ouvre le menu.", 14, StyleUI.TEXTE_DOUX))
	for c in Touches.LISTE:
		_section(p, String(c[0]))
		var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 6)
		for a in c[1]:
			var l := StyleUI.etiquette(String(a[1]), 16); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g.add_child(l)
			var b := StyleUI.bouton("", false, 15); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.custom_minimum_size = Vector2(132, 34)
			var act := String(a[0])
			b.pressed.connect(func(): _attend = act; _msg.text = "Nouvelle touche pour « %s »…" % Touches.libelle(act); _ecrire_touches())
			g.add_child(b); _boutons[act] = b
		p.add_child(g)
	_ecrire_touches()
	return p

func _page_jeu() -> Control:
	var p := _colonne()
	_section(p, "À l'écran")
	_interrupteur(p, "Rappel des touches", "La ligne d'aide en bas de l'écran", "aide")
	_interrupteur(p, "Lieu, heure et position", "En haut à gauche", "infos")
	_interrupteur(p, "Nom des habitants", "Au-dessus de leur tête quand tu es près", "noms")
	_section(p, "La caméra")
	_valeur(p, "Distance de la caméra", "La molette la change aussi en jeu", "camera", 2.0, 10.0, 0.2, "%.1f m")
	_valeur(p, "Souplesse de la caméra", "Petit : douce ; grand : collée au personnage", "souplesse", 5.0, 30.0, 1.0, "%d")
	_section(p, "La partie")
	_choix(p, "Durée d'une journée", "Temps réel pour 24 heures dans le royaume", "journee", JOURNEES)
	_choix(p, "Sauvegarde automatique", "En plus de celle du menu et des auberges", "sauve", SAUVES)
	return p
