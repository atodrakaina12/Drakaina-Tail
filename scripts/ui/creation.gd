extends Control
class_name Creation
## Création du personnage, façon GTA : le personnage sur un podium dans un studio éclairé, et à gauche
## les réglages par catégories (base, corps, visage, couleurs, tenue, marque de guilde, magie, nom).
## On le fait tourner en glissant la souris (ou Q / E), la molette rapproche ; la caméra va au visage
## quand on règle le visage ou les couleurs, et vers la marque quand on la place.
## « Terminer » renvoie le personnage (signal termine) ; « Retour » revient à l'écran titre.

signal termine(perso: Dictionary)
signal retour

const OR := Color(0.95, 0.78, 0.35)
const MODELES := [["fille", "Fille"], ["homme", "Garçon"]]
const ELEMENTS := [
	["feu", "Feu", Color(1.0, 0.42, 0.12), "La magie des chasseurs de dragons de feu : des poings brûlants et un souffle de flammes."],
	["glace", "Glace", Color(0.55, 0.85, 1.0), "Façonner la glace : des armes, des boucliers, et l'ennemi figé sur place."],
	["foudre", "Foudre", Color(1.0, 0.9, 0.3), "La vitesse de l'éclair : des frappes rapides et des décharges qui étourdissent."],
	["celeste", "Céleste", Color(0.78, 0.62, 1.0), "Les clés des esprits célestes : appeler des alliés, soigner et protéger."],
	["tenebres", "Ténèbres", Color(0.62, 0.25, 0.78), "L'ombre et la nuit : des malédictions, voler la vie, frapper par surprise."],
]
const PLACES := [["main_droite", "Main droite"], ["main_gauche", "Main gauche"], ["epaule_droite", "Épaule droite"], ["epaule_gauche", "Épaule gauche"],
	["bras_droit", "Bras droit"], ["bras_gauche", "Bras gauche"], ["cou", "Cou"], ["ventre", "Ventre"], ["dos", "Dos"], ["cuisse_gauche", "Cuisse gauche"], ["aucune", "Aucune"]]
const CROCS := [[0, "Aucun"], [1, "Petits"], [2, "Moyens"], [3, "Grands"]]
const PRENOMS_F := ["Lyra", "Aïko", "Mirella", "Sélène", "Nayla", "Eléa", "Kaori", "Ilona", "Maëva", "Roxane", "Yuna", "Célia", "Ondine", "Saki"]
const PRENOMS_M := ["Kaël", "Ryo", "Aldric", "Tobias", "Silas", "Ezio", "Hiro", "Lucan", "Marek", "Nolan", "Kenji", "Elias", "Darius", "Sora"]
const CATS := [["base", "Base"], ["corps", "Corps"], ["visage", "Visage"], ["cheveux", "Cheveux"], ["couleurs", "Couleurs"],
	["tenue", "Tenue"], ["marque", "Marque"], ["magie", "Magie"], ["nom", "Nom"]]
## l'ordre des coiffures dans le panneau
const COIFFURES := ["fille", "fille_libres", "fille_mi", "vita", "homme"]

var studio: Node3D
var cam: Camera3D
var acteur: Actor
var aura: MeshInstance3D
var aura_mat: StandardMaterial3D
var aura_lum: OmniLight3D
var look := {}
var nom := ""
var element := "feu"
var cat := "base"
var _maj_attente := -1.0         # > 0 : mise à jour du visage dans un instant (curseurs des traits)
var contenu: VBoxContainer
var boutons_cat := {}
var etiquette_nom: Label
var _yaw := 0.0
var _pitch := -0.06
var _dist := 3.4
var _cible := Vector3(0, 0.9, 0)
var _v_yaw := 0.0
var _v_pitch := -0.06
var _v_dist := 3.4
var _v_cible := Vector3(0, 0.9, 0)
var _glisse := false
var _rng := RandomNumberGenerator.new()
var _h_tete := 1.4

# ---------------------------------------------------------------- ouverture, fermeture
func ouvrir(parent: Node, o: Vector3, depart := {}) -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	look = Actor.look_complet(depart.get("look", {"model": "fille"}))
	nom = String(depart.get("nom", ""))
	element = String(depart.get("element", "feu"))
	_studio(parent, o)
	_changer_modele(String(look.model))
	_interface()
	_categorie("base")

func fermer() -> void:
	if studio: studio.queue_free()
	queue_free()

func perso() -> Dictionary:
	if _modele_attente != "": look.model = _modele_attente
	var n := nom.strip_edges()
	if n == "": n = "Mage"
	return {"nom": n, "element": element, "look": look.duplicate()}

# ---------------------------------------------------------------- le studio
func _studio(parent: Node, o: Vector3) -> void:
	studio = Node3D.new(); studio.name = "Studio"
	parent.add_child(studio)
	studio.global_position = o
	# sol sombre et brillant, podium cerclé d'or
	var sol := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 10.0; cm.bottom_radius = 10.0; cm.height = 0.2; cm.radial_segments = 64
	sol.mesh = cm; sol.position = Vector3(0, -0.1, 0)
	var ms := StandardMaterial3D.new(); ms.albedo_color = Color(0.035, 0.035, 0.05); ms.roughness = 0.22; ms.metallic = 0.4
	sol.material_override = ms; studio.add_child(sol)
	var pod := MeshInstance3D.new(); var pm := CylinderMesh.new()
	pm.top_radius = 1.15; pm.bottom_radius = 1.2; pm.height = 0.16; pm.radial_segments = 64
	pod.mesh = pm; pod.position = Vector3(0, 0.08, 0)
	var mp := StandardMaterial3D.new(); mp.albedo_color = Color(0.09, 0.085, 0.1); mp.roughness = 0.35; mp.metallic = 0.2
	pod.material_override = mp; studio.add_child(pod)
	var anneau := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 1.13; tm.outer_radius = 1.19; tm.rings = 64
	anneau.mesh = tm; anneau.position = Vector3(0, 0.16, 0)
	var ma := StandardMaterial3D.new(); ma.albedo_color = OR; ma.emission_enabled = true; ma.emission = OR; ma.emission_energy_multiplier = 1.6
	anneau.material_override = ma; studio.add_child(anneau)
	# fond : une grande sphère vue de l'intérieur, dégradé sombre et halo derrière le personnage
	var fond := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 28.0; sm.height = 56.0
	fond.mesh = sm
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 d = normalize(lp);
	float h = d.y;
	vec3 c = mix(vec3(0.012, 0.012, 0.02), vec3(0.06, 0.055, 0.1), smoothstep(-0.05, 0.7, h));
	float halo = pow(max(dot(d, normalize(vec3(0.0, 0.12, -1.0))), 0.0), 6.0);
	c += vec3(0.16, 0.12, 0.22) * halo;
	ALBEDO = c;
}"""
	var fm := ShaderMaterial.new(); fm.shader = sh; fond.material_override = fm
	fond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	studio.add_child(fond)
	# lumières : principale chaude, d'appoint froide, contre-jour, dessus
	# la principale est directionnelle, comme le soleil en jeu : les matériaux MToon des personnages sont faits pour elle
	var cle := DirectionalLight3D.new(); cle.light_color = Color(1.0, 0.95, 0.88); cle.light_energy = 1.2
	# sans ombre portée : de si près, l'ombre des mèches ferait des taches carrées sur le visage
	cle.shadow_enabled = false
	studio.add_child(cle)
	cle.look_at_from_position(o + Vector3(2.3, 3.3, 2.8), o + Vector3(0, 1.0, 0), Vector3.UP)
	# une flaque de lumière chaude sur le sol, autour du podium
	var flaque := SpotLight3D.new(); flaque.light_color = Color(1.0, 0.9, 0.78); flaque.light_energy = 5.0; flaque.spot_range = 9.0; flaque.spot_angle = 24.0
	flaque.shadow_enabled = true   # l'ombre du personnage sur le podium
	studio.add_child(flaque)
	flaque.look_at_from_position(o + Vector3(0.0, 6.0, 0.6), o, Vector3.FORWARD)
	var appoint := OmniLight3D.new(); appoint.light_color = Color(0.75, 0.83, 1.0); appoint.light_energy = 2.4; appoint.omni_range = 9.0
	appoint.position = Vector3(-2.6, 1.7, 2.2); studio.add_child(appoint)
	var contre := SpotLight3D.new(); contre.light_color = Color(0.82, 0.86, 1.0); contre.light_energy = 6.0; contre.spot_range = 10.0; contre.spot_angle = 30.0
	studio.add_child(contre)
	contre.look_at_from_position(o + Vector3(-1.6, 3.0, -2.8), o + Vector3(0, 1.2, 0), Vector3.UP)
	var dessus := OmniLight3D.new(); dessus.light_energy = 0.6; dessus.omni_range = 7.0; dessus.position = Vector3(0, 4.2, 0.5); studio.add_child(dessus)
	var visage := OmniLight3D.new(); visage.light_color = Color(1.0, 0.96, 0.92); visage.light_energy = 1.2; visage.omni_range = 4.5; visage.position = Vector3(0.3, 1.7, 1.9)
	studio.add_child(visage)
	# l'aura de la magie choisie : un anneau au sol et une lueur
	aura = MeshInstance3D.new(); var ta := TorusMesh.new(); ta.inner_radius = 0.62; ta.outer_radius = 0.7; ta.rings = 48
	aura.mesh = ta; aura.position = Vector3(0, 0.18, 0)
	aura_mat = StandardMaterial3D.new(); aura_mat.emission_enabled = true; aura_mat.emission_energy_multiplier = 3.0; aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aura.material_override = aura_mat; studio.add_child(aura)
	aura_lum = OmniLight3D.new(); aura_lum.omni_range = 1.8; aura_lum.light_energy = 0.7; aura_lum.position = Vector3(0, 0.35, 0)
	studio.add_child(aura_lum)
	cam = Camera3D.new(); cam.fov = 38.0; cam.near = 0.05; cam.far = 80.0
	studio.add_child(cam)
	cam.current = true

var _t_modele := -10.0           # dernier changement de modèle ou de coiffure (s)
var _modele_attente := ""         # un changement demandé trop tôt après le précédent : fait un peu plus tard

func _changer_modele(m: String) -> void:
	# on ne recharge pas le personnage plusieurs fois par seconde (clics rapides, « Au hasard » répété)
	var t := Time.get_ticks_msec() * 0.001
	if acteur and t - _t_modele < 0.35:
		_modele_attente = m
		look.model = m
		return
	_modele_attente = ""
	_t_modele = t
	if acteur: acteur.queue_free()
	acteur = Actor.new(); acteur.name = "Apercu"
	studio.add_child(acteur)
	acteur.position = Vector3(0, 0.16, 0)
	look.model = m
	# une tenue d'un autre modèle ne lui va pas : on revient à la sienne
	if String(look.get("tenue", "")) != "" and not (String(look.tenue) in Actor.tenues_de(m)): look.tenue = ""
	acteur.setup(m, String(look.get("coiffure", "")), String(look.get("tenue", "")))
	acteur.apply_look(look)
	var hb := acteur.skel.find_bone("Head")
	_h_tete = (acteur.skel.get_bone_global_rest(hb).origin.y if hb >= 0 else 1.4) * float(look.taille) + 0.16
	_maj_aura()

func _maj() -> void:
	_maj_attente = -1.0
	if acteur and is_instance_valid(acteur): acteur.apply_look(look)
	var hb := acteur.skel.find_bone("Head") if acteur and is_instance_valid(acteur) else -1
	if hb >= 0: _h_tete = acteur.skel.get_bone_global_rest(hb).origin.y * float(look.taille) + 0.16
	_maj_nom()
	_cadrer()

## le nom et la magie en haut à droite (sans toucher au personnage)
func _maj_nom() -> void:
	if etiquette_nom: etiquette_nom.text = (nom if nom.strip_edges() != "" else "Sans nom") + "  ·  " + _nom_element(element)

func _maj_aura() -> void:
	var c := Color.WHITE
	for e in ELEMENTS:
		if e[0] == element: c = e[2]
	aura_mat.albedo_color = c; aura_mat.emission = c
	aura_lum.light_color = c

func _nom_element(id: String) -> String:
	for e in ELEMENTS:
		if e[0] == id: return e[1]
	return id

# ---------------------------------------------------------------- caméra
func _cadrer() -> void:
	match cat:
		"cheveux":
			_dist = 1.45; _cible = Vector3(0, _h_tete - 0.12, 0); _pitch = -0.06
			if absf(wrapf(_yaw, -PI, PI)) < 0.3: _yaw = 0.75
		"visage", "couleurs":
			_dist = 0.95; _cible = Vector3(0, _h_tete + 0.02, 0); _pitch = -0.03
			if absf(wrapf(_yaw, -PI, PI)) > 1.2: _yaw = 0.0
		"marque":
			var place: Array = Actor.PLACES_MARQUE.get(String(look.marque), [])
			if place.is_empty() or acteur == null:
				_dist = 3.4; _cible = Vector3(0, _h_tete * 0.62, 0)
			else:
				var p := acteur.position_marque() - studio.global_position
				_cible = p; _dist = 0.95 if float(place[3]) < 0.1 else 1.25; _pitch = -0.05
				var off: Vector3 = place[1]
				if String(place[2]) == "derriere": _yaw = PI
				elif String(place[2]) == "devant": _yaw = 0.0
				elif off.x < 0.0: _yaw = -1.1
				else: _yaw = 1.1
		_:
			_dist = 3.5 * float(look.taille); _cible = Vector3(0, _h_tete * 0.6, 0); _pitch = -0.05

## la caméra va tout de suite à sa place (captures)
func instantane() -> void:
	_cadrer()
	_v_yaw = _yaw; _v_pitch = _pitch; _v_dist = _dist; _v_cible = _cible

func _process(delta: float) -> void:
	if _modele_attente != "" and Time.get_ticks_msec() * 0.001 - _t_modele >= 0.35:
		_changer_modele(_modele_attente)
		_categorie(cat)
	if _maj_attente > 0.0:
		_maj_attente -= delta
		if _maj_attente <= 0.0: _maj()
	if cam == null: return
	if Input.is_key_pressed(KEY_Q): _yaw -= delta * 1.8
	if Input.is_key_pressed(KEY_E): _yaw += delta * 1.8
	var k := 1.0 - exp(-delta * 6.0)
	_v_yaw = lerp_angle(_v_yaw, _yaw, k)
	_v_pitch = lerpf(_v_pitch, _pitch, k)
	_v_dist = lerpf(_v_dist, _dist, k)
	_v_cible = _v_cible.lerp(_cible, k)
	var o := studio.global_position
	var c := o + _v_cible
	var dirc := Vector3(sin(_v_yaw) * cos(_v_pitch), -sin(_v_pitch), cos(_v_yaw) * cos(_v_pitch))
	# un peu à droite du personnage : le panneau des réglages est à gauche
	var droite := Vector3(cos(_v_yaw), 0.0, -sin(_v_yaw))
	cam.global_position = c + dirc * _v_dist - droite * (_v_dist * 0.18)
	cam.look_at(c - droite * (_v_dist * 0.18), Vector3.UP)
	if acteur: acteur.drive(delta, 0.0, 0.0, 0.0, false)
	if aura:
		var t := Time.get_ticks_msec() * 0.001
		aura_mat.emission_energy_multiplier = 2.4 + 0.8 * sin(t * 2.2)
		aura.rotation.y = t * 0.4

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT: _glisse = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed: _dist = maxf(_dist * 0.9, 0.6)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed: _dist = minf(_dist * 1.1, 6.0)
	elif e is InputEventMouseMotion and _glisse:
		var mm := e as InputEventMouseMotion
		_yaw -= mm.relative.x * 0.008
		_pitch = clampf(_pitch + mm.relative.y * 0.004, -0.5, 0.35)

# ---------------------------------------------------------------- interface
func _style(fond: Color, bord := Color(0, 0, 0, 0), largeur := 0, rayon := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = fond
	s.border_color = bord; s.set_border_width_all(largeur)
	s.set_corner_radius_all(rayon)
	s.content_margin_left = 10; s.content_margin_right = 10; s.content_margin_top = 6; s.content_margin_bottom = 6
	return s

func _bouton(t: String, principal := false) -> Button:
	var b := Button.new(); b.text = t
	b.add_theme_stylebox_override("normal", _style(Color(0.95, 0.78, 0.35, 0.9) if principal else Color(1, 1, 1, 0.07), OR if principal else Color(1, 1, 1, 0.12), 1))
	b.add_theme_stylebox_override("hover", _style(Color(1.0, 0.85, 0.45, 1.0) if principal else Color(1, 1, 1, 0.16), OR, 1))
	b.add_theme_stylebox_override("pressed", _style(Color(0.85, 0.66, 0.25, 1.0) if principal else Color(0.95, 0.78, 0.35, 0.3), OR, 1))
	b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), OR, 1))
	b.add_theme_color_override("font_color", Color(0.08, 0.06, 0.04) if principal else Color(0.92, 0.92, 0.95))
	b.add_theme_color_override("font_hover_color", Color(0.05, 0.04, 0.03) if principal else Color.WHITE)
	b.add_theme_font_size_override("font_size", 17 if principal else 15)
	b.pressed.connect(func(): SonsMonde.ui("valider" if principal else "clic"))
	return b

func _etiquette(t: String, taille := 15, c := Color(0.9, 0.9, 0.93)) -> Label:
	var l := Label.new(); l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _interface() -> void:
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", _style(Color(0.035, 0.03, 0.05, 0.9), Color(0.95, 0.78, 0.35, 0.55), 1, 10))
	pan.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pan)
	pan.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	pan.offset_left = 18; pan.offset_top = 18; pan.offset_bottom = -18; pan.offset_right = 18 + 440
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 8)
	pan.add_child(vb)
	vb.add_child(_etiquette("CRÉATION DU PERSONNAGE", 24, OR))
	vb.add_child(_etiquette("Drakaina Tail · nouvelle partie", 13, Color(0.65, 0.65, 0.7)))
	var grille := GridContainer.new(); grille.columns = 3
	grille.add_theme_constant_override("h_separation", 6); grille.add_theme_constant_override("v_separation", 6)
	vb.add_child(grille)
	for c in CATS:
		var b := _bouton(c[1]); b.custom_minimum_size = Vector2(132, 32)
		b.toggle_mode = true
		var id: String = c[0]
		b.pressed.connect(func(): _categorie(id))
		grille.add_child(b); boutons_cat[id] = b
	vb.add_child(HSeparator.new())
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	contenu = VBoxContainer.new(); contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenu.add_theme_constant_override("separation", 10)
	sc.add_child(contenu)
	vb.add_child(HSeparator.new())
	var bas := HBoxContainer.new(); bas.add_theme_constant_override("separation", 8)
	vb.add_child(bas)
	var br := _bouton("Retour"); br.pressed.connect(func(): retour.emit()); bas.add_child(br)
	var bh := _bouton("Au hasard"); bh.pressed.connect(_hasard); bas.add_child(bh)
	var bt := _bouton("Terminer", true); bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bt.pressed.connect(func(): termine.emit(perso())); bas.add_child(bt)
	# en haut à droite : le nom et la magie ; en bas à droite : l'aide
	etiquette_nom = _etiquette("", 24, OR)
	etiquette_nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	etiquette_nom.add_theme_color_override("font_outline_color", Color(0, 0, 0)); etiquette_nom.add_theme_constant_override("outline_size", 6)
	add_child(etiquette_nom)
	etiquette_nom.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	etiquette_nom.offset_left = -620; etiquette_nom.offset_right = -28; etiquette_nom.offset_top = 22; etiquette_nom.offset_bottom = 60
	var aide := _etiquette("Glisser : tourner le personnage   ·   Q / E : tourner   ·   Molette : rapprocher", 14, Color(0.75, 0.75, 0.8))
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(aide)
	aide.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	aide.offset_left = -820; aide.offset_right = -28; aide.offset_top = -44; aide.offset_bottom = -16
	_maj()

func _vider() -> void:
	for c in contenu.get_children(): c.queue_free()

func _categorie(id: String) -> void:
	cat = id
	for k in boutons_cat: (boutons_cat[k] as Button).button_pressed = k == id
	_vider()
	match id:
		"base": _p_base()
		"corps": _p_corps()
		"visage": _p_visage()
		"cheveux": _p_cheveux()
		"couleurs": _p_couleurs()
		"tenue": _p_tenue()
		"marque": _p_marque()
		"magie": _p_magie()
		"nom": _p_nom()
	_cadrer()

func _section(t: String) -> void:
	contenu.add_child(_etiquette(t.to_upper(), 14, OR))

func _note(t: String) -> void:
	contenu.add_child(_etiquette(t, 13, Color(0.62, 0.62, 0.68)))

## curseur réglé de mini à maxi, avec ses deux extrêmes écrits en dessous
func _curseur(t: String, cle: String, mini: float, maxi: float, g: String, d: String, lourd := false) -> void:
	var vb := VBoxContainer.new()
	vb.add_child(_etiquette(t, 15))
	var s := HSlider.new(); s.min_value = mini; s.max_value = maxi; s.step = 0.01; s.value = float(look.get(cle, 0.0))
	s.custom_minimum_size = Vector2(380, 22)
	# on n'applique pas le look à chaque cran du curseur : au plus une dizaine de fois par seconde
	var attente := 0.14 if lourd else 0.07
	s.value_changed.connect(func(v):
		look[cle] = v
		if _maj_attente <= 0.0: _maj_attente = attente)
	vb.add_child(s)
	var hb := HBoxContainer.new()
	var lg := _etiquette(g, 12, Color(0.6, 0.6, 0.66)); lg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ld := _etiquette(d, 12, Color(0.6, 0.6, 0.66)); ld.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; ld.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(lg); hb.add_child(ld); vb.add_child(hb)
	contenu.add_child(vb)

## choix parmi des options : ◀ nom ▶
func _choix(t: String, options: Array, actuel, rappel: Callable) -> void:
	var vb := VBoxContainer.new()
	vb.add_child(_etiquette(t, 15))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	var i := 0
	for k in options.size():
		if options[k][0] == actuel: i = k
	var l := _etiquette(String(options[i][1]), 17, Color.WHITE); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var etat := {"i": i}
	var bg := _bouton("◀"); var bd := _bouton("▶")
	var change := func(pas: int):
		etat.i = posmod(int(etat.i) + pas, options.size())
		l.text = String(options[etat.i][1])
		rappel.call(options[etat.i][0])
	bg.pressed.connect(func(): change.call(-1))
	bd.pressed.connect(func(): change.call(1))
	hb.add_child(bg); hb.add_child(l); hb.add_child(bd)
	vb.add_child(hb)
	contenu.add_child(vb)

## nuancier : une rangée de pastilles de couleur (la première garde la couleur d'origine)
func _nuancier(t: String, cle: String, palette: Array, origine := true) -> void:
	var vb := VBoxContainer.new()
	vb.add_child(_etiquette(t, 15))
	var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 6); fl.add_theme_constant_override("v_separation", 6)
	var pastilles := []
	for k in palette.size():
		var c: Color = palette[k]
		var b := Button.new(); b.custom_minimum_size = Vector2(34, 34)
		var choisi := (look[cle] as Color).is_equal_approx(c)
		var fond := c if not (origine and k == 0) else Color(0.25, 0.25, 0.28)
		b.add_theme_stylebox_override("normal", _style(fond, OR if choisi else Color(1, 1, 1, 0.25), 3 if choisi else 1, 17))
		b.add_theme_stylebox_override("hover", _style(fond.lightened(0.15), Color.WHITE, 2, 17))
		b.add_theme_stylebox_override("pressed", _style(fond, OR, 3, 17))
		if origine and k == 0:
			b.text = "×"; b.tooltip_text = "Couleur d'origine du modèle"
			b.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
		b.pressed.connect(func():
			SonsMonde.ui("survol")
			look[cle] = c
			for j in pastilles.size():
				var pc: Color = palette[j]
				var f2 := pc if not (origine and j == 0) else Color(0.25, 0.25, 0.28)
				var ok := j == palette.find(c)
				(pastilles[j] as Button).add_theme_stylebox_override("normal", _style(f2, OR if ok else Color(1, 1, 1, 0.25), 3 if ok else 1, 17))
			_maj())
		pastilles.append(b)
		fl.add_child(b)
	vb.add_child(fl)
	contenu.add_child(vb)

# ---------------------------------------------------------------- les catégories
func _p_base() -> void:
	_section("Personnage de base")
	_note("La silhouette et la tenue viennent du modèle ; tu choisis ensuite le visage, la coiffure et toutes les couleurs.")
	var grille := GridContainer.new(); grille.columns = 2
	grille.add_theme_constant_override("h_separation", 8); grille.add_theme_constant_override("v_separation", 8)
	for m in MODELES:
		var id: String = m[0]
		if not Actor.modele_dispo(id): continue
		var b := _bouton(String(m[1]), id == String(look.model)); b.custom_minimum_size = Vector2(190, 52)
		b.pressed.connect(func():
			_changer_modele(id)
			_categorie("base"))
		grille.add_child(b)
	contenu.add_child(grille)

func _p_corps() -> void:
	_section("Silhouette")
	_curseur("Taille", "taille", 0.9, 1.1, "Petit", "Grand")
	_curseur("Corpulence", "corpulence", -1.0, 1.0, "Mince", "Costaud")
	_curseur("Carrure", "carrure", -1.0, 1.0, "Épaules étroites", "Épaules larges")
	_curseur("Tête", "tete", -1.0, 1.0, "Petite", "Grande")

func _p_visage() -> void:
	if not acteur.supports("visage"):
		_note("Le visage de ce modèle ne se règle pas encore. Choisis Fille ou Garçon pour le modifier.")
		return
	_section("Traits du visage")
	_curseur("Largeur du visage", "visage_largeur", -1.0, 1.0, "Fin", "Large", true)
	_curseur("Mâchoire", "machoire", -1.0, 1.0, "Douce", "Carrée", true)
	_curseur("Menton", "menton", -1.0, 1.0, "Court", "Long", true)
	_curseur("Joues", "joues", -1.0, 1.0, "Creuses", "Rondes", true)
	_curseur("Nez", "nez", -1.0, 1.0, "Petit", "Grand", true)
	_section("Yeux")
	_curseur("Taille des yeux", "yeux_taille", 0.0, 1.0, "Normaux", "Grands")
	_curseur("Écart des yeux", "yeux_ecart", -1.0, 1.0, "Rapprochés", "Écartés", true)
	_curseur("Hauteur des yeux", "yeux_hauteur", -1.0, 1.0, "Bas", "Haut", true)
	_curseur("Regard", "regard", -1.0, 1.0, "Doux", "Décidé")
	_section("Sourcils")
	_curseur("Forme des sourcils", "sourcils", -1.0, 1.0, "Inquiets", "Froncés")
	_section("Bouche")
	_curseur("Taille de la bouche", "bouche", -1.0, 1.0, "Petite", "Grande")
	_curseur("Coins de la bouche", "sourire", -1.0, 1.0, "Boudeuse", "Souriante")
	_choix("Crocs", CROCS, int(look.crocs), func(v): look.crocs = int(v); _maj())

func _p_cheveux() -> void:
	_section("Coiffure")
	_note("Chaque coiffure se pose sur la Fille comme sur le Garçon, et les mèches bougent quand tu cours.")
	var grille := GridContainer.new(); grille.columns = 2
	grille.add_theme_constant_override("h_separation", 8); grille.add_theme_constant_override("v_separation", 8)
	var actuelle := String(look.get("coiffure", ""))
	if actuelle == "": actuelle = String(look.model)
	for id in COIFFURES:
		if not Actor.COIFFURES.has(id): continue
		var d: Dictionary = Actor.COIFFURES[id]
		if d.has("kit") and not ResourceLoader.exists(String(d.kit)): continue
		if d.has("source") and not Actor.modele_dispo(String(d.source)): continue
		var b := _bouton(String(d.nom), id == actuelle); b.custom_minimum_size = Vector2(190, 46)
		b.pressed.connect(func():
			look.coiffure = "" if id == String(look.model) else id
			_changer_modele(String(look.model))
			_categorie("cheveux"))
		grille.add_child(b)
	contenu.add_child(grille)
	_section("Couleur")
	_nuancier("Couleur des cheveux (et des sourcils)", "cheveux", Actor.HAIRS)

func _p_couleurs() -> void:
	_section("Peau")
	_nuancier("Teint", "peau", Actor.SKINS)
	if acteur.supports("cheveux"):
		_section("Cheveux")
		_nuancier("Couleur des cheveux (et des sourcils)", "cheveux", Actor.HAIRS)
		_section("Yeux")
		_nuancier("Couleur des yeux", "yeux", Actor.EYES)

func _p_tenue() -> void:
	var tenues := Actor.tenues_de(String(look.model))
	if tenues.size() > 1:
		_section("Tenue")
		_note("Choisis tes vêtements, puis leurs couleurs.")
		var grille := GridContainer.new(); grille.columns = 2
		grille.add_theme_constant_override("h_separation", 8); grille.add_theme_constant_override("v_separation", 8)
		var actuelle := String(look.get("tenue", ""))
		if actuelle == "" or not (actuelle in tenues): actuelle = tenues[0]
		for id in tenues:
			var t_id: String = id
			var b := _bouton(String((Actor.TENUES[t_id] as Dictionary).nom), t_id == actuelle); b.custom_minimum_size = Vector2(190, 48)
			b.pressed.connect(func():
				look.tenue = "" if Actor.tenue_native(t_id) else t_id
				_changer_modele(String(look.model))
				_categorie("tenue"))
			grille.add_child(b)
		contenu.add_child(grille)
	_section("Couleurs de la tenue")
	_nuancier("Haut", "haut", Actor.CLOTHES)
	if acteur.supports("visage"):
		_nuancier("Détails du haut", "details", Actor.CLOTHES)
		_nuancier("Bas", "bas", Actor.CLOTHES)
		_nuancier("Chaussures", "chaussures", Actor.CLOTHES)

func _p_marque() -> void:
	_section("Marque de guilde")
	_note("La marque de Drakaina Tail, comme les mages de Fairy Tail : choisis où elle est et sa couleur.")
	_choix("Emplacement", PLACES, String(look.marque), func(v): look.marque = String(v); _maj())
	_nuancier("Couleur de la marque", "marque_couleur", Actor.MARQUES, false)

func _p_magie() -> void:
	_section("Type de magie")
	for e in ELEMENTS:
		var id: String = e[0]
		var b := _bouton("%s" % e[1], id == element); b.custom_minimum_size = Vector2(380, 40)
		b.add_theme_color_override("font_color", (e[2] as Color) if id != element else Color(0.08, 0.06, 0.04))
		b.pressed.connect(func():
			element = id
			_maj_aura(); _maj_nom()
			_categorie("magie"))
		contenu.add_child(b)
		if id == element: _note(String(e[3]))
	_note("La magie servira dans les combats (étape 14).")

func _p_nom() -> void:
	_section("Nom du mage")
	var le := LineEdit.new(); le.text = nom; le.max_length = 16; le.placeholder_text = "Ton nom"
	le.custom_minimum_size = Vector2(380, 40)
	le.add_theme_font_size_override("font_size", 18)
	le.text_changed.connect(func(t): nom = t; _maj_nom())
	contenu.add_child(le)
	var b := _bouton("Un prénom au hasard")
	b.pressed.connect(func():
		var f := String(look.model) == "fille"
		var lst: Array = PRENOMS_F if f else PRENOMS_M
		nom = lst[_rng.randi_range(0, lst.size() - 1)]
		le.text = nom; _maj_nom())
	contenu.add_child(b)
	_note("Seize lettres au plus. Tu pourras le voir au-dessus de ta tête quand tes amis te verront (étape 17).")

func _hasard() -> void:
	var r := _rng
	look.taille = r.randf_range(0.94, 1.06)
	for k in ["corpulence", "carrure", "tete", "regard", "sourcils", "bouche", "sourire"]: look[k] = r.randf_range(-0.6, 0.6)
	look.yeux_taille = r.randf_range(0.0, 0.7)
	for k in Visage.TRAITS: look[k] = r.randf_range(-0.55, 0.55)
	var ancienne := String(look.get("coiffure", "")) + "|" + String(look.get("tenue", ""))
	var tns := Actor.tenues_de(String(look.model))
	if not tns.is_empty():
		var tn: String = tns[r.randi_range(0, tns.size() - 1)]
		look.tenue = "" if Actor.tenue_native(tn) else tn
	var c: String = COIFFURES[r.randi_range(0, COIFFURES.size() - 1)]
	look.coiffure = "" if c == String(look.model) else c
	look.crocs = [0, 0, 0, 1, 2, 3][r.randi_range(0, 5)]
	look.peau = Actor.SKINS[r.randi_range(1, 7)]
	look.cheveux = Actor.HAIRS[r.randi_range(1, Actor.HAIRS.size() - 1)]
	look.yeux = Actor.EYES[r.randi_range(1, Actor.EYES.size() - 1)]
	for k in ["haut", "details", "bas", "chaussures"]: look[k] = Actor.CLOTHES[r.randi_range(0, Actor.CLOTHES.size() - 1)]
	look.marque = PLACES[r.randi_range(0, PLACES.size() - 2)][0]
	look.marque_couleur = Actor.MARQUES[r.randi_range(0, Actor.MARQUES.size() - 1)]
	element = ELEMENTS[r.randi_range(0, ELEMENTS.size() - 1)][0]
	if String(look.coiffure) + "|" + String(look.get("tenue", "")) != ancienne: _changer_modele(String(look.model))
	var f := String(look.model) == "fille"
	var lst: Array = PRENOMS_F if f else PRENOMS_M
	nom = lst[r.randi_range(0, lst.size() - 1)]
	_maj_aura()
	_maj()
	_categorie(cat)
