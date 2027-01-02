class_name Reglages extends PanelContainer
## Les réglages du jeu, depuis l'écran titre ou le menu de pause (Échap) : le son (musique, ambiances,
## bruitages), l'affichage (plein écran, qualité, synchronisation, images par seconde) et les commandes
## (sensibilité et sens de la souris, touches). Gardés dans user://reglages.json (le son : user://reglages_son.json).

signal ferme

const FICHIER := "user://reglages.json"
const ECHELLES := [[100, "100 % (nette)"], [130, "130 % (très nette)"], [0, "Automatique"], [85, "85 %"], [75, "75 %"], [60, "60 %"]]
static var valeurs := {"plein_ecran": false, "qualite": 2, "vsync": true, "images_max": 0, "definition": 100, "sensibilite": 1.0, "inverser": false}
const QUALITES := ["Basse", "Moyenne", "Haute", "Ultra"]
const IMAGES := [[0, "Illimitées"], [30, "30"], [60, "60"], [120, "120"], [144, "144"]]

static func charger() -> void:
	if not FileAccess.file_exists(FICHIER): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	if not (d is Dictionary): return
	for k in valeurs.keys():
		if (d as Dictionary).has(k):
			var v = d[k]
			if valeurs[k] is bool: valeurs[k] = bool(v)
			elif valeurs[k] is int: valeurs[k] = int(v)
			else: valeurs[k] = float(v)

static func sauver() -> void:
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(valeurs))

## applique tout (au démarrage et après chaque changement) ; jeu = la scène principale (main.gd)
static func appliquer(jeu: Node, affichage := true) -> void:
	if affichage and DisplayServer.get_name() != "headless":
		var plein := bool(valeurs.plein_ecran)
		var mode := DisplayServer.window_get_mode()
		if plein and mode != DisplayServer.WINDOW_MODE_FULLSCREEN: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not plein and mode == DisplayServer.WINDOW_MODE_FULLSCREEN: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(valeurs.vsync) else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(valeurs.images_max)
	if jeu and jeu.is_inside_tree(): Fluidite.appliquer(jeu.get_viewport(), int(valeurs.definition))
	if jeu:
		if jeu.has_method("regler_qualite"): jeu.regler_qualite(int(valeurs.qualite))
		var rig = jeu.get("rig")
		if rig:
			rig.sens = 0.0026 * float(valeurs.sensibilite)
			rig.invert_y = bool(valeurs.inverser)

var jeu: Node
var _pages := {}
var _onglets := {}

func construire(j: Node, largeur := 660.0) -> void:
	jeu = j
	add_theme_stylebox_override("panel", StyleUI.panneau())
	custom_minimum_size = Vector2(largeur, 500)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 14)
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
	for o in [["son", "Son", "son"], ["affichage", "Affichage", "reglages"], ["commandes", "Commandes", "credits"]]:
		var b := StyleUI.bouton_icone(String(o[1]), String(o[2]), false, 18)
		b.toggle_mode = true; b.custom_minimum_size = Vector2(190, 46)
		var id := String(o[0])
		b.pressed.connect(func(): _montrer(id))
		ligne.add_child(b); _onglets[id] = b
	var sep := HSeparator.new(); sep.add_theme_color_override("separator", Color(StyleUI.OR, 0.35)); vb.add_child(sep)
	var corps := MarginContainer.new(); corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(corps)
	_pages["son"] = _page_son(); _pages["affichage"] = _page_affichage(); _pages["commandes"] = _page_commandes()
	for k in _pages: corps.add_child(_pages[k])
	_montrer("son")

func _montrer(id: String) -> void:
	for k in _pages:
		(_pages[k] as Control).visible = k == id
		(_onglets[k] as Button).button_pressed = k == id

func fermer() -> void:
	sauver(); SonsMonde.sauver_reglages()
	ferme.emit()

func _unhandled_input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		fermer()

# ---------------------------------------------------------------- pages
func _ligne(texte: String, aide := "") -> HBoxContainer:
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 16)
	var vl := VBoxContainer.new(); vl.custom_minimum_size = Vector2(250, 0); vl.add_theme_constant_override("separation", 0)
	vl.add_child(StyleUI.etiquette(texte, 19, StyleUI.TEXTE, "gras"))
	if aide != "": vl.add_child(StyleUI.etiquette(aide, 14, StyleUI.TEXTE_DOUX))
	hb.add_child(vl)
	return hb

func _curseur(parent: Control, texte: String, aide: String, v0: float, mini: float, maxi: float, pas: float, pour_cent: bool, quand: Callable) -> void:
	var hb := _ligne(texte, aide)
	var sl := HSlider.new(); sl.min_value = mini; sl.max_value = maxi; sl.step = pas; sl.value = v0
	sl.custom_minimum_size = Vector2(250, 30); sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var val := StyleUI.etiquette("", 17, StyleUI.OR_CLAIR, "gras"); val.custom_minimum_size = Vector2(70, 0)
	var ecrire := func(v: float): val.text = ("%d %%" % roundi(v * 100.0)) if pour_cent else ("× %.1f" % v)
	ecrire.call(v0)
	sl.value_changed.connect(func(v: float):
		ecrire.call(v)
		quand.call(v))
	sl.drag_ended.connect(func(_c: bool): SonsMonde.ui("valider"))
	hb.add_child(sl); hb.add_child(val)
	parent.add_child(hb)

func _interrupteur(parent: Control, texte: String, aide: String, v0: bool, quand: Callable) -> void:
	var hb := _ligne(texte, aide)
	var cb := CheckButton.new(); cb.button_pressed = v0
	cb.text = "Oui" if v0 else "Non"
	var f := StyleUI.police("gras")
	if f: cb.add_theme_font_override("font", f)
	cb.add_theme_font_size_override("font_size", 17)
	cb.toggled.connect(func(on: bool):
		cb.text = "Oui" if on else "Non"
		SonsMonde.ui("clic")
		quand.call(on))
	hb.add_child(cb)
	parent.add_child(hb)

func _page_son() -> Control:
	var p := VBoxContainer.new(); p.add_theme_constant_override("separation", 18)
	for k in [["Musique", "Musique", "Titre, campagne, villes, donjons, mer"], ["Ambiance", "Ambiances", "Oiseaux, vent, eau, villes, grottes"], ["Effets", "Bruitages", "Pas, monture, barque, interface"]]:
		var cle := String(k[0])
		_curseur(p, String(k[1]), String(k[2]), float(SonsMonde.volumes.get(cle, 0.8)), 0.0, 1.0, 0.05, true, func(v: float):
			SonsMonde.volumes[cle] = v
			SonsMonde.appliquer_volumes())
	p.add_child(StyleUI.etiquette("Tous les sons et toutes les musiques sont libres (CC0 ou CC BY) : leurs auteurs sont dans « Crédits ».", 14, StyleUI.TEXTE_DOUX))
	return p

func _page_affichage() -> Control:
	var p := VBoxContainer.new(); p.add_theme_constant_override("separation", 18)
	_interrupteur(p, "Plein écran", "Aussi avec F11", bool(valeurs.plein_ecran), func(on: bool):
		valeurs.plein_ecran = on; appliquer(jeu))
	var hq := _ligne("Qualité graphique", "Baisse-la si le jeu saccade (F2 en jeu)")
	var groupe := ButtonGroup.new()
	for q in QUALITES.size():
		var b := StyleUI.bouton(QUALITES[q], false, 16); b.toggle_mode = true; b.button_group = groupe
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.custom_minimum_size = Vector2(84, 40)
		b.button_pressed = q == int(valeurs.qualite)
		var qq := q
		b.pressed.connect(func(): valeurs.qualite = qq; appliquer(jeu, false))
		hq.add_child(b)
	p.add_child(hq)
	var he := _ligne("Définition de la 3D", "Plus bas que 100 % : plus fluide, mais moins net")
	var oe := OptionButton.new(); oe.custom_minimum_size = Vector2(180, 40)
	var fe := StyleUI.police("gras")
	if fe: oe.add_theme_font_override("font", fe)
	oe.add_theme_font_size_override("font_size", 17)
	for k in ECHELLES.size():
		oe.add_item(String(ECHELLES[k][1]), k)
		if int(ECHELLES[k][0]) == int(valeurs.definition): oe.select(k)
	oe.item_selected.connect(func(i: int):
		valeurs.definition = int(ECHELLES[i][0]); appliquer(jeu, false); SonsMonde.ui("clic"))
	he.add_child(oe)
	p.add_child(he)
	_interrupteur(p, "Synchronisation verticale", "Évite les déchirures de l'image", bool(valeurs.vsync), func(on: bool):
		valeurs.vsync = on; appliquer(jeu))
	var hi := _ligne("Images par seconde", "Limite pour moins chauffer l'ordinateur")
	var ob := OptionButton.new(); ob.custom_minimum_size = Vector2(180, 40)
	var f := StyleUI.police("gras")
	if f: ob.add_theme_font_override("font", f)
	ob.add_theme_font_size_override("font_size", 17)
	for k in IMAGES.size():
		ob.add_item(String(IMAGES[k][1]), k)
		if int(IMAGES[k][0]) == int(valeurs.images_max): ob.select(k)
	ob.item_selected.connect(func(i: int):
		valeurs.images_max = int(IMAGES[i][0]); appliquer(jeu, false); SonsMonde.ui("clic"))
	hi.add_child(ob)
	p.add_child(hi)
	return p

func _page_commandes() -> Control:
	var p := VBoxContainer.new(); p.add_theme_constant_override("separation", 14)
	_curseur(p, "Sensibilité de la souris", "Vitesse de la caméra", float(valeurs.sensibilite), 0.3, 2.5, 0.1, false, func(v: float):
		valeurs.sensibilite = v; appliquer(jeu, false))
	_interrupteur(p, "Inverser la souris", "Haut et bas de la caméra", bool(valeurs.inverser), func(on: bool):
		valeurs.inverser = on; appliquer(jeu, false))
	var g := GridContainer.new(); g.columns = 4
	g.add_theme_constant_override("h_separation", 18); g.add_theme_constant_override("v_separation", 4)
	for k in [["Z Q S D", "se déplacer"], ["Maj", "courir"], ["Espace", "sauter"], ["Ctrl / V", "marcher"],
			["E", "parler, barque"], ["X", "siffler ta monture"], ["M", "carte"], ["F", "voler"],
			["Échap", "menu"], ["F11", "plein écran"], ["[ ]", "changer l'heure"], ["P", "figer l'heure"],
			["Clic gauche", "frapper (4 coups)"], ["1 2 3 4", "sorts"], ["5 / 6", "potion / éther"], ["Clic droit", "esquiver"],
			["Tab", "choisir la cible"], ["J", "journal des quêtes"], ["I", "sac et équipement"], ["O", "amis et guildes"], ["T", "discuter"], ["Alt", "montrer la souris"]]:
		g.add_child(StyleUI.etiquette(String(k[0]), 16, StyleUI.OR_CLAIR, "gras"))
		g.add_child(StyleUI.etiquette(String(k[1]), 16, StyleUI.TEXTE))
	p.add_child(g)
	return p
