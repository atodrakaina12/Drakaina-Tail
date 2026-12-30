extends Control
class_name EcranTitre
## L'écran titre de la Refonte : le nom du jeu au-dessus de Magnélia (la caméra la survole),
## « Continuer » (si une partie est enregistrée), « Nouvelle partie » et « Quitter ».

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
