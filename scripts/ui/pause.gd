class_name MenuPause extends Control
## Le menu de pause (Échap en jeu) : Reprendre, Réglages, Sauvegarder et revenir à l'écran titre, Quitter le jeu.
## Le jeu est en pause derrière (la musique continue). Avant, Échap deux fois de suite fermait le jeu.

signal reprendre
signal vers_titre
signal quitter

var jeu: Node
var _pan: PanelContainer
var _reglages: Reglages

func construire(j: Node, sous_titre: String) -> void:
	jeu = j
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var voile := ColorRect.new(); voile.color = Color(0.0, 0.0, 0.02, 0.55)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile)
	_pan = PanelContainer.new()
	_pan.add_theme_stylebox_override("panel", StyleUI.panneau())
	_pan.anchor_left = 0.5; _pan.anchor_right = 0.5; _pan.anchor_top = 0.5; _pan.anchor_bottom = 0.5
	_pan.offset_left = -240; _pan.offset_right = 240; _pan.offset_top = -250; _pan.offset_bottom = 250
	add_child(_pan)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 12)
	_pan.add_child(vb)
	var logo := TextureRect.new(); logo.texture = load("res://assets/ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 74)
	vb.add_child(logo)
	var t := StyleUI.titre("Pause", 36); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var st := StyleUI.etiquette(sous_titre, 16, StyleUI.TEXTE_DOUX); st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(st)
	var esp := Control.new(); esp.custom_minimum_size = Vector2(0, 6); vb.add_child(esp)
	for b in [["Reprendre", "reprendre", true, func(): reprendre.emit()],
			["Réglages", "reglages", false, _ouvrir_reglages],
			["Sauvegarder et revenir au titre", "titre", false, func(): vers_titre.emit()],
			["Quitter le jeu", "quitter", false, func(): quitter.emit()]]:
		var bt := StyleUI.bouton_icone(String(b[0]), String(b[1]), bool(b[2]), 19)
		bt.custom_minimum_size = Vector2(420, 52)
		bt.pressed.connect(b[3])
		vb.add_child(bt)
		if bool(b[2]): bt.call_deferred("grab_focus")
	var note := StyleUI.etiquette("La partie se sauvegarde toute seule. Échap : reprendre.", 14, StyleUI.TEXTE_DOUX)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(note)

func _ouvrir_reglages() -> void:
	if _reglages: return
	_pan.visible = false
	_reglages = Reglages.new()
	add_child(_reglages)
	_reglages.construire(jeu)
	_reglages.anchor_left = 0.5; _reglages.anchor_right = 0.5; _reglages.anchor_top = 0.5; _reglages.anchor_bottom = 0.5
	_reglages.offset_left = -460; _reglages.offset_right = 460; _reglages.offset_top = -325; _reglages.offset_bottom = 325
	_reglages.ferme.connect(func():
		_reglages.queue_free(); _reglages = null
		_pan.visible = true)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("menu") and _reglages == null:
		get_viewport().set_input_as_handled()
		reprendre.emit()
