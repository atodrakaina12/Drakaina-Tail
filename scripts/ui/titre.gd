extends Control
class_name EcranTitre
## L'écran titre de la Refonte : l'emblème et le nom du jeu au-dessus de Magnélia (la caméra la survole au
## soleil couchant), des étincelles dorées qui montent, et le menu : Continuer (si une partie est enregistrée),
## Nouvelle partie, Réglages (son, affichage, commandes), Crédits (auteurs des sons et des musiques), Quitter.

signal nouvelle_partie
signal continuer
signal quitter

const OR := StyleUI.OR
const COULEURS_MAGIE := {"feu": Color(1.0, 0.42, 0.12), "glace": Color(0.55, 0.85, 1.0), "foudre": Color(1.0, 0.9, 0.3), "celeste": Color(0.78, 0.62, 1.0), "tenebres": Color(0.62, 0.25, 0.78)}
var _confirmer: ConfirmationDialog
var _menu: VBoxContainer
var _panneau: Control
var _jeu: Node
var _logo: TextureRect
var _halo: TextureRect
var _t := 0.0
var _part: CPUParticles2D

func construire(partie: Dictionary, version: String, jeu: Node = null, crash := "") -> void:
	_jeu = jeu
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# voiles : sombre à gauche (on lit le menu), assombri en bas
	add_child(_degrade(Vector2(0, 0.5), Vector2(0.6, 0.5), Color(0.01, 0.0, 0.03, 0.82)))
	add_child(_degrade(Vector2(0.5, 1.0), Vector2(0.5, 0.55), Color(0, 0, 0, 0.55)))
	add_child(_etincelles())
	# colonne de gauche : emblème, nom, menu
	var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 10)
	col.anchor_top = 0.5; col.anchor_bottom = 0.5
	col.offset_left = 86; col.offset_right = 86 + 560; col.offset_top = -330; col.offset_bottom = 330
	add_child(col)
	var tete := HBoxContainer.new(); tete.add_theme_constant_override("separation", 18)
	col.add_child(tete)
	var cadre := Control.new(); cadre.custom_minimum_size = Vector2(118, 118)
	tete.add_child(cadre)
	_halo = TextureRect.new(); _halo.texture = _tache_lumineuse()
	_halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _halo.size = Vector2(190, 190); _halo.position = Vector2(-36, -36)
	_halo.modulate = Color(1.0, 0.8, 0.4, 0.5); _halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.add_child(_halo)
	_logo = TextureRect.new(); _logo.texture = load("res://assets/ui/logo.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _logo.size = Vector2(118, 118); _logo.pivot_offset = Vector2(59, 59)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.add_child(_logo)
	var noms := VBoxContainer.new(); noms.add_theme_constant_override("separation", -6); noms.alignment = BoxContainer.ALIGNMENT_CENTER
	tete.add_child(noms)
	var t := StyleUI.etiquette("DRAKAINA", 64, OR, "titre")
	t.add_theme_color_override("font_outline_color", Color(0.14, 0.05, 0.02)); t.add_theme_constant_override("outline_size", 12)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6)); t.add_theme_constant_override("shadow_offset_y", 5)
	noms.add_child(t)
	var t2 := StyleUI.etiquette("TAIL", 64, OR, "titre")
	t2.add_theme_color_override("font_outline_color", Color(0.14, 0.05, 0.02)); t2.add_theme_constant_override("outline_size", 12)
	t2.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6)); t2.add_theme_constant_override("shadow_offset_y", 5)
	noms.add_child(t2)
	var st := StyleUI.etiquette("Le royaume de Fiora", 23, Color(0.96, 0.93, 0.88), "cinzel")
	st.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); st.add_theme_constant_override("outline_size", 5)
	col.add_child(st)
	var filet := ColorRect.new(); filet.color = Color(OR, 0.55); filet.custom_minimum_size = Vector2(430, 2)
	filet.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(filet)
	var esp := Control.new(); esp.custom_minimum_size = Vector2(0, 18); col.add_child(esp)
	_menu = VBoxContainer.new(); _menu.add_theme_constant_override("separation", 10)
	col.add_child(_menu)
	var premier: Button = null
	if not partie.is_empty():
		var p: Dictionary = partie.get("perso", {})
		var bc := _bouton("Continuer", "continuer", true)
		bc.pressed.connect(func(): continuer.emit())
		premier = bc
		var info := HBoxContainer.new(); info.add_theme_constant_override("separation", 8)
		var pt := ColorRect.new(); pt.custom_minimum_size = Vector2(10, 10); pt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pt.color = COULEURS_MAGIE.get(String(p.get("element", "feu")), OR)
		var esp2 := Control.new(); esp2.custom_minimum_size = Vector2(18, 0)
		info.add_child(esp2); info.add_child(pt)
		var li := StyleUI.etiquette("%s  ·  %s" % [String(p.get("nom", "Mage")), String(partie.get("lieu", "royaume de Fiora"))], 16, Color(0.88, 0.88, 0.92))
		li.add_theme_color_override("font_outline_color", Color(0, 0, 0)); li.add_theme_constant_override("outline_size", 4)
		info.add_child(li)
		_menu.add_child(info)
	var bn := _bouton("Nouvelle partie", "nouveau", partie.is_empty())
	bn.pressed.connect(func():
		if partie.is_empty(): nouvelle_partie.emit()
		else: _confirmer.popup_centered())
	if premier == null: premier = bn
	_bouton("Compte", "compte").pressed.connect(func(): _ouvrir_panneau("compte"))
	_bouton("Réglages", "reglages").pressed.connect(func(): _ouvrir_panneau("reglages"))
	_bouton("Crédits", "credits").pressed.connect(func(): _ouvrir_panneau("credits"))
	_bouton("Quitter", "quitter").pressed.connect(func(): quitter.emit())
	if premier: premier.call_deferred("grab_focus")
	# bas de l'écran : version, mention
	var ver := StyleUI.etiquette(version, 14, Color(0.85, 0.85, 0.88, 0.75))
	ver.anchor_top = 1.0; ver.anchor_bottom = 1.0; ver.offset_left = 26; ver.offset_top = -38
	add_child(ver)
	var men := StyleUI.etiquette("Sons et musiques libres  ·  Échap : fermer un panneau", 14, Color(0.85, 0.85, 0.88, 0.6))
	men.anchor_left = 1.0; men.anchor_right = 1.0; men.anchor_top = 1.0; men.anchor_bottom = 1.0
	men.offset_left = -520; men.offset_right = -26; men.offset_top = -38; men.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(men)
	_confirmer = ConfirmationDialog.new()
	_confirmer.title = "Nouvelle partie"
	_confirmer.dialog_text = "Une partie est déjà enregistrée.\nEn commencer une nouvelle la remplacera. Continuer ?"
	_confirmer.ok_button_text = "Nouvelle partie"; _confirmer.cancel_button_text = "Annuler"
	_confirmer.confirmed.connect(func(): nouvelle_partie.emit())
	add_child(_confirmer)
	_entree()
	if crash != "": _avertir_crash(crash)

func _bouton(texte: String, icone: String, principal := false) -> Button:
	var b := StyleUI.bouton_icone(texte, icone, principal, 21)
	b.custom_minimum_size = Vector2(430, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# au survol, le bouton glisse un peu vers la droite
	b.mouse_entered.connect(func(): _glisser(b, 10.0))
	b.mouse_exited.connect(func(): _glisser(b, 0.0))
	b.focus_entered.connect(func(): _glisser(b, 10.0))
	b.focus_exited.connect(func(): _glisser(b, 0.0))
	_menu.add_child(b)
	return b

func _glisser(b: Button, dx: float) -> void:
	var tw := b.create_tween()
	tw.tween_property(b, "position:x", dx, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## le menu apparaît : le titre, puis les boutons un à un
func _entree() -> void:
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.6)
	var k := 0
	for c in _menu.get_children():
		var ci := c as Control
		ci.modulate.a = 0.0
		var t2 := create_tween()
		t2.tween_interval(0.25 + 0.07 * k)
		t2.tween_property(ci, "modulate:a", 1.0, 0.35)
		k += 1

func _process(delta: float) -> void:
	_t += delta
	if _part: _part.position = Vector2(520, size.y + 40)
	if _logo: _logo.rotation = sin(_t * 0.6) * 0.03
	if _halo: _halo.modulate.a = 0.38 + 0.16 * sin(_t * 1.4)

func _degrade(de: Vector2, a: Vector2, c: Color) -> TextureRect:
	var g := Gradient.new(); g.colors = PackedColorArray([c, Color(c.r, c.g, c.b, 0.0)]); g.offsets = PackedFloat32Array([0.0, 1.0])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_from = de; gt.fill_to = a; gt.width = 256; gt.height = 256
	var tr := TextureRect.new(); tr.texture = gt; tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT); tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

func _tache_lumineuse() -> GradientTexture2D:
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 1.0])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5); gt.width = 128; gt.height = 128
	return gt

## des étincelles dorées qui montent lentement sur la gauche de l'écran
func _etincelles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 70; p.lifetime = 7.0; p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(520, 10)
	p.position = Vector2(520, 1120)
	p.direction = Vector2(0, -1); p.spread = 18.0
	p.initial_velocity_min = 40.0; p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, -4)
	p.scale_amount_min = 1.2; p.scale_amount_max = 3.4
	p.texture = _tache_lumineuse()
	p.scale_amount_min = 0.05; p.scale_amount_max = 0.14
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.8, 0.4, 0.0), Color(1.0, 0.82, 0.45, 0.85), Color(1.0, 0.6, 0.3, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	p.color_ramp = g
	var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	_part = p
	return p

# ---------------------------------------------------------------- panneaux : réglages, crédits
func _ouvrir_panneau(quoi: String) -> void:
	_fermer_panneau()
	if quoi == "reglages":
		var r := Reglages.new()
		add_child(r)
		r.construire(_jeu)
		r.ferme.connect(_fermer_panneau)
		_panneau = r
	elif quoi == "compte" and _jeu and _jeu.get("compte"):
		var pan := PanelContainer.new()
		pan.add_theme_stylebox_override("panel", StyleUI.panneau())
		pan.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(pan)
		var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 12)
		pan.add_child(vb)
		var tete := HBoxContainer.new(); vb.add_child(tete)
		var tt := StyleUI.titre("Compte", 32); tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tete.add_child(tt)
		var bx := StyleUI.bouton("✕", false, 18); bx.alignment = HORIZONTAL_ALIGNMENT_CENTER; bx.custom_minimum_size = Vector2(44, 40)
		bx.pressed.connect(_fermer_panneau)
		tete.add_child(bx)
		var pc := PanneauCompte.new(); vb.add_child(pc); pc.construire(_jeu)
		pc.reprendre.connect(func(partie: Dictionary): _jeu.reprendre_en_ligne(partie))
		_panneau = pan
		pan.anchor_left = 0.5; pan.anchor_right = 0.5; pan.anchor_top = 0.5; pan.anchor_bottom = 0.5
		pan.offset_left = -20.0; pan.offset_right = 540.0; pan.offset_top = -280.0; pan.offset_bottom = 280.0
		return
	else:
		var pan := PanelContainer.new()
		pan.add_theme_stylebox_override("panel", StyleUI.panneau())
		pan.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(pan)
		var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 12)
		pan.add_child(vb)
		var tete := HBoxContainer.new(); vb.add_child(tete)
		var tt := StyleUI.titre("Crédits", 32); tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tete.add_child(tt)
		var bx := StyleUI.bouton("✕", false, 18); bx.alignment = HORIZONTAL_ALIGNMENT_CENTER; bx.custom_minimum_size = Vector2(44, 40)
		bx.pressed.connect(_fermer_panneau)
		tete.add_child(bx)
		vb.add_child(StyleUI.etiquette("Les sons, les musiques, les monstres et les gestes du jeu, et leurs auteurs. Merci à eux !", 16, StyleUI.TEXTE_DOUX))
		var rt := RichTextLabel.new()
		rt.custom_minimum_size = Vector2(760, 470)
		rt.scroll_active = true; rt.selection_enabled = true
		var f := StyleUI.police("texte")
		if f: rt.add_theme_font_override("normal_font", f)
		rt.add_theme_font_size_override("normal_font_size", 15)
		rt.add_theme_color_override("default_color", Color(0.9, 0.9, 0.93))
		var txt := FileAccess.get_file_as_string("res://assets/sons/CREDITS.txt")
		var txt2 := FileAccess.get_file_as_string("res://assets/monstres/CREDITS.txt")
		txt2 += "\n\n" + FileAccess.get_file_as_string("res://assets/interieur/CREDITS.txt") + "\n\n" + FileAccess.get_file_as_string("res://assets/secrets/CREDITS.txt")
		rt.text = (txt + "\n\n" + txt2) if txt != "" else "(crédits introuvables)"
		vb.add_child(rt)
		_panneau = pan
	# à droite du menu, centré verticalement
	_panneau.anchor_left = 0.5; _panneau.anchor_right = 0.5; _panneau.anchor_top = 0.5; _panneau.anchor_bottom = 0.5
	var w := 920.0 if quoi == "reglages" else 820.0
	var h := 650.0 if quoi == "reglages" else 600.0
	var dx := 250.0 if quoi != "reglages" else 175.0
	_panneau.offset_left = -w * 0.5 + dx; _panneau.offset_right = w * 0.5 + dx
	_panneau.offset_top = -h * 0.5; _panneau.offset_bottom = h * 0.5
	_panneau.modulate.a = 0.0
	create_tween().tween_property(_panneau, "modulate:a", 1.0, 0.18)
	SonsMonde.ui("ouvrir")

func _fermer_panneau() -> void:
	if _panneau and is_instance_valid(_panneau):
		_panneau.queue_free()
		SonsMonde.ui("fermer")
	_panneau = null

func ouvrir_panneau(quoi: String) -> void:
	_ouvrir_panneau(quoi)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("menu") and _panneau and is_instance_valid(_panneau) and not (_panneau is Reglages):
		get_viewport().set_input_as_handled()
		_fermer_panneau()

# ---------------------------------------------------------------- le jeu s'est fermé tout seul la dernière fois
func _avertir_crash(etape: String) -> void:
	var pan := PanelContainer.new()
	var sb := StyleUI.panneau(); sb.border_color = Color(1.0, 0.55, 0.35, 0.8)
	pan.add_theme_stylebox_override("panel", sb)
	pan.anchor_left = 1.0; pan.anchor_right = 1.0; pan.anchor_top = 0.0; pan.anchor_bottom = 0.0
	pan.offset_left = -560; pan.offset_right = -26; pan.offset_top = 26; pan.offset_bottom = 230
	add_child(pan)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 10)
	pan.add_child(vb)
	vb.add_child(StyleUI.etiquette("Le jeu s'est fermé tout seul la dernière fois", 19, Color(1.0, 0.75, 0.55), "gras"))
	var l := StyleUI.etiquette("C'était pendant : %s. Désolé ! Si ça recommence, ouvre le journal et envoie le fichier « godot.log » : il dit ce qui s'est passé." % etape + (" Les matières haute définition sont coupées pour cette fois (Réglages > Graphismes pour les remettre)." if etape in ["matières haute définition", "démarrage"] else ""), 15, StyleUI.TEXTE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size = Vector2(500, 0)
	vb.add_child(l)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	var bj := StyleUI.bouton("Ouvrir le journal", false, 16); bj.alignment = HORIZONTAL_ALIGNMENT_CENTER; bj.custom_minimum_size = Vector2(220, 40)
	bj.pressed.connect(func(): OS.shell_open(ProjectSettings.globalize_path("user://logs")))
	hb.add_child(bj)
	var bo := StyleUI.bouton("Compris", true, 16); bo.alignment = HORIZONTAL_ALIGNMENT_CENTER; bo.custom_minimum_size = Vector2(140, 40)
	bo.pressed.connect(func(): pan.queue_free())
	hb.add_child(bo)
