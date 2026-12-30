extends Control
class_name EcranTitre
## L'écran titre de la Refonte : le nom du jeu au-dessus de Magnélia (la caméra la survole),
## « Continuer » (si une partie est enregistrée), « Nouvelle partie », « Son » (volumes de la musique,
## des ambiances et des bruitages), « Crédits » (auteurs des sons et des musiques) et « Quitter ».

signal nouvelle_partie
signal continuer
signal quitter

const OR := Color(0.95, 0.78, 0.35)
var _confirmer: ConfirmationDialog

func _style(fond: Color, bord := Color(0, 0, 0, 0), largeur := 0, rayon := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = fond
	s.border_color = bord; s.set_border_width_all(largeur)
	s.set_corner_radius_all(rayon)
	s.content_margin_left = 22; s.content_margin_right = 22; s.content_margin_top = 10; s.content_margin_bottom = 10
	return s

func _bouton(t: String, principal := false) -> Button:
	var b := Button.new(); b.text = t
	b.custom_minimum_size = Vector2(360, 52)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_stylebox_override("normal", _style(Color(0.95, 0.78, 0.35, 0.92) if principal else Color(0.02, 0.02, 0.04, 0.62), OR if principal else Color(1, 1, 1, 0.18), 1))
	b.add_theme_stylebox_override("hover", _style(Color(1.0, 0.86, 0.46, 1.0) if principal else Color(0.1, 0.09, 0.14, 0.82), OR, 2))
	b.add_theme_stylebox_override("pressed", _style(Color(0.85, 0.66, 0.25, 1.0), OR, 2))
	b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), OR, 1))
	b.add_theme_color_override("font_color", Color(0.08, 0.06, 0.04) if principal else Color(0.95, 0.95, 0.97))
	b.add_theme_color_override("font_hover_color", Color(0.05, 0.04, 0.03) if principal else Color.WHITE)
	b.add_theme_font_size_override("font_size", 21)
	b.mouse_entered.connect(func(): SonsMonde.ui("survol"))
	b.pressed.connect(func(): SonsMonde.ui("clic"))
	return b

func construire(partie: Dictionary, version: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# un voile sombre à gauche pour lire le titre et les boutons
	var dg := Gradient.new(); dg.colors = PackedColorArray([Color(0, 0, 0, 0.72), Color(0, 0, 0, 0.0)]); dg.offsets = PackedFloat32Array([0.0, 1.0])
	var gt := GradientTexture2D.new(); gt.gradient = dg; gt.fill_from = Vector2(0, 0.5); gt.fill_to = Vector2(0.62, 0.5); gt.width = 256; gt.height = 8
	var tr := TextureRect.new(); tr.texture = gt; tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT); tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 12)
	vb.anchor_top = 0.5; vb.anchor_bottom = 0.5; vb.offset_left = 90; vb.offset_top = -260; vb.offset_right = 760; vb.offset_bottom = 300
	add_child(vb)
	var t := Label.new(); t.text = "DRAKAINA TAIL"
	t.add_theme_font_size_override("font_size", 78); t.add_theme_color_override("font_color", OR)
	t.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02)); t.add_theme_constant_override("outline_size", 14)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6)); t.add_theme_constant_override("shadow_offset_y", 5)
	vb.add_child(t)
	var st := Label.new(); st.text = "La Refonte  ·  le royaume de Fiora"
	st.add_theme_font_size_override("font_size", 24); st.add_theme_color_override("font_color", Color(0.94, 0.92, 0.88))
	st.add_theme_color_override("font_outline_color", Color(0, 0, 0)); st.add_theme_constant_override("outline_size", 6)
	vb.add_child(st)
	var esp := Control.new(); esp.custom_minimum_size = Vector2(0, 30); vb.add_child(esp)
	if not partie.is_empty():
		var p: Dictionary = partie.get("perso", {})
		var bc := _bouton("Continuer", true)
		bc.pressed.connect(func(): continuer.emit())
		vb.add_child(bc)
		var info := Label.new()
		info.text = "%s  ·  %s" % [String(p.get("nom", "Mage")), String(partie.get("lieu", "royaume de Fiora"))]
		info.add_theme_font_size_override("font_size", 15); info.add_theme_color_override("font_color", Color(0.85, 0.85, 0.88))
		info.add_theme_color_override("font_outline_color", Color(0, 0, 0)); info.add_theme_constant_override("outline_size", 4)
		vb.add_child(info)
	var bn := _bouton("Nouvelle partie", partie.is_empty())
	bn.pressed.connect(func():
		if partie.is_empty(): nouvelle_partie.emit()
		else: _confirmer.popup_centered())
	vb.add_child(bn)
	var bs := _bouton("Son")
	bs.pressed.connect(func(): _ouvrir_panneau("son"))
	vb.add_child(bs)
	var bcr := _bouton("Crédits")
	bcr.pressed.connect(func(): _ouvrir_panneau("credits"))
	vb.add_child(bcr)
	var bq := _bouton("Quitter")
	bq.pressed.connect(func(): quitter.emit())
	vb.add_child(bq)
	var ver := Label.new(); ver.text = version
	ver.anchor_top = 1.0; ver.anchor_bottom = 1.0; ver.offset_left = 24; ver.offset_top = -40
	ver.add_theme_font_size_override("font_size", 14); ver.add_theme_color_override("font_color", Color(0.85, 0.85, 0.88, 0.8))
	add_child(ver)
	_confirmer = ConfirmationDialog.new()
	_confirmer.title = "Nouvelle partie"
	_confirmer.dialog_text = "Une partie est déjà enregistrée.\nEn commencer une nouvelle la remplacera. Continuer ?"
	_confirmer.ok_button_text = "Nouvelle partie"; _confirmer.cancel_button_text = "Annuler"
	_confirmer.confirmed.connect(func(): nouvelle_partie.emit())
	add_child(_confirmer)

# ---------------------------------------------------------------- panneaux : son, crédits
var _panneau: PanelContainer

func _ouvrir_panneau(quoi: String) -> void:
	if _panneau: _panneau.queue_free(); _panneau = null
	_panneau = PanelContainer.new()
	_panneau.add_theme_stylebox_override("panel", _style(Color(0.03, 0.03, 0.05, 0.9), Color(0.95, 0.78, 0.35, 0.7), 1, 10))
	_panneau.anchor_left = 0.5; _panneau.anchor_right = 0.5; _panneau.anchor_top = 0.5; _panneau.anchor_bottom = 0.5
	var w := 600.0 if quoi == "son" else 860.0
	var h := 330.0 if quoi == "son" else 640.0
	var dx := 290.0 if quoi == "son" else 170.0
	_panneau.offset_left = -w * 0.5 + dx; _panneau.offset_right = w * 0.5 + dx
	_panneau.offset_top = -h * 0.5; _panneau.offset_bottom = h * 0.5
	add_child(_panneau)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 14)
	_panneau.add_child(vb)
	var t := Label.new(); t.text = "Son" if quoi == "son" else "Crédits des sons et des musiques"
	t.add_theme_font_size_override("font_size", 28); t.add_theme_color_override("font_color", OR)
	vb.add_child(t)
	if quoi == "son":
		var gr := GridContainer.new(); gr.columns = 3
		gr.add_theme_constant_override("h_separation", 18); gr.add_theme_constant_override("v_separation", 14)
		vb.add_child(gr)
		for k in [["Musique", "Musique"], ["Ambiance", "Ambiances"], ["Effets", "Bruitages"]]:
			var l := Label.new(); l.text = String(k[1]); l.custom_minimum_size = Vector2(130, 0)
			l.add_theme_font_size_override("font_size", 19); l.add_theme_color_override("font_color", Color(0.95, 0.95, 0.97))
			gr.add_child(l)
			var sl := HSlider.new(); sl.min_value = 0.0; sl.max_value = 1.0; sl.step = 0.05
			sl.value = float(SonsMonde.volumes.get(k[0], 0.8)); sl.custom_minimum_size = Vector2(290, 28)
			sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var cle := String(k[0])
			var pc := Label.new(); pc.text = "%d %%" % roundi(sl.value * 100.0); pc.custom_minimum_size = Vector2(60, 0)
			pc.add_theme_font_size_override("font_size", 17); pc.add_theme_color_override("font_color", Color(0.85, 0.85, 0.88))
			sl.value_changed.connect(func(v: float):
				SonsMonde.volumes[cle] = v
				SonsMonde.appliquer_volumes()
				pc.text = "%d %%" % roundi(v * 100.0))
			sl.drag_ended.connect(func(_c: bool):
				SonsMonde.sauver_reglages()
				if cle != "Musique": SonsMonde.ui("valider"))
			gr.add_child(sl); gr.add_child(pc)
		var note := Label.new()
		note.text = "Ambiances : nature, villes, donjons  ·  Bruitages : pas, monture, barque, interface\nTous les sons et les musiques sont libres (CC0 ou CC BY) : voir « Crédits »."
		note.add_theme_font_size_override("font_size", 14); note.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
		vb.add_child(note)
	else:
		var rt := RichTextLabel.new()
		rt.custom_minimum_size = Vector2(w - 40.0, h - 140.0)
		rt.scroll_active = true; rt.selection_enabled = true
		rt.add_theme_font_size_override("normal_font_size", 14)
		rt.add_theme_color_override("default_color", Color(0.9, 0.9, 0.93))
		var txt := FileAccess.get_file_as_string("res://assets/sons/CREDITS.txt")
		rt.text = txt if txt != "" else "(crédits introuvables)"
		vb.add_child(rt)
	var bf := _bouton("Fermer")
	bf.custom_minimum_size = Vector2(160, 44)
	bf.pressed.connect(func(): _panneau.queue_free(); _panneau = null)
	vb.add_child(bf)
