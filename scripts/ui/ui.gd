class_name GameUI extends CanvasLayer
## Interface : chargement, menu principal, création du mage, PV/PM, mini-carte, grande carte,
## inventaire, boutiques, auberge, diligence, réglages complets, dialogues, journal.

signal new_game
signal continue_game
signal creator_changed(look: Dictionary)
signal creator_done(data: Dictionary)
signal creator_back
signal quality_changed(q: int)
signal settings_changed
signal quit_requested
signal dialogue_advance
signal choice_made(id: String)
signal resume
signal use_item(id: String)
signal mount_request(kind: String)
signal buy(id: String, n: int)
signal travel(town: String)
signal buy_gear(t: int)
signal buy_mount(kind: String)
signal save_delete
signal save_import(text: String)
signal panel_closed

const GOLD := Color(0.96, 0.8, 0.42)
const INK := Color(0.98, 0.95, 0.88)
const DIM := Color(0.86, 0.83, 0.76)
const DEFAULTS := {
	"qualite": 2, "distance": 1.0, "vegetation": 1.0, "echelle": 1.0, "ombres": true, "ao": true, "lueur": true,
	"ombres_q": 1, "brouillard": 1.0, "fov": 64.0, "fps_max": 0, "vsync": true, "luminosite": 1.0, "contraste": 1.0,
	"saturation": 1.0, "pc_faible": false,
	"son": true, "volume": 0.9, "musique": 0.7, "musique_menu": true, "musique_jeu": true, "effets": 0.85,
	"sens": 1.0, "inverser_y": false, "reactivite": 14.0, "distance_cam": 4.6, "rotation_clavier": true,
	"minicarte": true, "suivi": true, "quetes_affichees": 4, "noms": 1, "notifications": true, "taille_ui": 1.0,
	"fps": false, "taille_texte": 1.0, "jauges": true,
	"sauvegarde_auto": true, "roulis": 1.0,
}
var cfg := DEFAULTS.duplicate()
var loading: Control
var load_bar: ProgressBar
var load_label: Label
var title: Control
var creator: Control
var settings_panel: Control
var how_panel: Control
var hud: Control
var menu: Control
var journal: Control
var panel: Control           # inventaire, boutique, diligence…
var bigmap: Maps.BigMap
var minimap: Maps.MiniMap
var dlg: Control
var dlg_name: Label
var dlg_text: RichTextLabel
var dlg_choices: HFlowContainer
var dlg_more: Label
var clock: Label
var place: Label
var pname: Label
var hp_bar: ProgressBar
var mp_bar: ProgressBar
var xp_bar: ProgressBar
var hp_txt: Label
var mp_txt: Label
var jw_lbl: Label
var needs_box: Control
var faim_bar: ProgressBar
var soif_bar: ProgressBar
var fps: Label
var hint: Label
var prompt: Label
var tracker: VBoxContainer
var compass: Label
var toasts: VBoxContainer
var cont_btn: Button
var hint_t := 26.0
var sky: SkyCycle
var qbtns := []
var look := {}
var cname := "Mage"
var celement := "feu"
var cmodel := "fille"
var model_names := []
var part_rows := {}
var typing := 0.0
var full_text := ""
var open_journal_req := false
var P: Partie

## ---------- outils ----------
func _panel_style(alpha := 0.84) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.05, 0.11, alpha)
	s.border_color = Color(GOLD, 0.75); s.set_border_width_all(2)
	s.set_corner_radius_all(12)
	s.shadow_color = Color(0, 0, 0, 0.45); s.shadow_size = 12
	s.content_margin_left = 22; s.content_margin_right = 22; s.content_margin_top = 16; s.content_margin_bottom = 16
	return s

func _btn(text: String, cb: Callable, size := 22, cta := false) -> Button:
	var b := Button.new(); b.text = text
	b.add_theme_font_size_override("font_size", size)
	var n := StyleBoxFlat.new(); n.set_corner_radius_all(10)
	n.bg_color = Color(0.78, 0.36, 0.12, 0.95) if cta else Color(0.17, 0.12, 0.24, 0.94)
	n.border_color = Color(GOLD, 0.8 if cta else 0.5); n.set_border_width_all(2 if cta else 1)
	n.content_margin_left = 16; n.content_margin_right = 16; n.content_margin_top = 8; n.content_margin_bottom = 8
	var h := n.duplicate(); h.bg_color = Color(0.92, 0.46, 0.16, 1.0) if cta else Color(0.32, 0.23, 0.44, 0.98); h.border_color = GOLD
	var dsb := n.duplicate(); dsb.bg_color = Color(0.12, 0.1, 0.15, 0.7); dsb.border_color = Color(1, 1, 1, 0.12)
	b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", h); b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", h); b.add_theme_stylebox_override("disabled", dsb)
	b.add_theme_color_override("font_color", INK); b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.pressed.connect(func(): _click(); cb.call())
	return b

func _click():
	var s: Sound = get_tree().get_first_node_in_group("son") as Sound
	if s: s.sfx_play("clic", -10.0)

func _label(text: String, size: int, col := INK, outline := 6) -> Label:
	var l := Label.new(); l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85)); l.add_theme_constant_override("outline_size", outline)
	return l

func _wrap(text: String, size: int, w: float, col := DIM) -> Label:
	var l := _label(text, size, col, 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size = Vector2(w, 0)
	return l

func _bar(col: Color, w: float, h: float) -> ProgressBar:
	var b := ProgressBar.new(); b.custom_minimum_size = Vector2(w, h); b.show_percentage = false
	var fb := StyleBoxFlat.new(); fb.bg_color = col; fb.set_corner_radius_all(int(h * 0.5))
	var bb := StyleBoxFlat.new(); bb.bg_color = Color(0, 0, 0, 0.55); bb.set_corner_radius_all(int(h * 0.5))
	bb.border_color = Color(1, 1, 1, 0.18); bb.set_border_width_all(1)
	b.add_theme_stylebox_override("fill", fb); b.add_theme_stylebox_override("background", bb)
	return b

func _swatch(col: Color, cb: Callable) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(34, 34)
	var s := StyleBoxFlat.new(); s.bg_color = col; s.set_corner_radius_all(17); s.border_color = Color(1, 1, 1, 0.5); s.set_border_width_all(2)
	var h := s.duplicate(); h.border_color = GOLD; h.set_border_width_all(3)
	b.add_theme_stylebox_override("normal", s); b.add_theme_stylebox_override("hover", h); b.add_theme_stylebox_override("pressed", h); b.add_theme_stylebox_override("focus", h)
	if col == Color.WHITE:
		b.text = "∅"; b.add_theme_color_override("font_color", Color(0.2, 0.15, 0.3)); b.tooltip_text = "Couleur d'origine"
	b.pressed.connect(cb)
	return b

func _center_panel(w: float) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _panel_style(0.93))
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.5; p.anchor_bottom = 0.5
	p.offset_left = -w * 0.5; p.offset_right = w * 0.5; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.offset_top = -10; p.offset_bottom = 10
	return p

func _num(n: int) -> String:
	var s := str(n); var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out; s = s.substr(0, s.length() - 3)
	return s + out

## ---------- construction ----------
func _ready():
	layer = 10
	_load_cfg()
	_build_loading()
	_build_hud()
	_build_dialogue()
	toasts = VBoxContainer.new(); toasts.anchor_left = 0.5; toasts.anchor_right = 0.5; toasts.offset_left = -360; toasts.offset_right = 360
	toasts.offset_top = 104; toasts.alignment = BoxContainer.ALIGNMENT_BEGIN; toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toasts)
	bigmap = Maps.BigMap.new(); bigmap.visible = false; add_child(bigmap)
	bigmap.closed.connect(func(): close_map())

func _build_loading():
	loading = ColorRect.new(); (loading as ColorRect).color = Color(0.04, 0.03, 0.07)
	loading.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(loading)
	if ResourceLoader.exists("res://assets/ui/titre.jpg"):
		var tex := TextureRect.new(); tex.texture = load("res://assets/ui/titre.jpg")
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.set_anchors_preset(Control.PRESET_FULL_RECT); tex.modulate = Color(1, 1, 1, 0.5)
		loading.add_child(tex)
	var vb := VBoxContainer.new(); vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.anchor_left = 0.5; vb.anchor_right = 0.5; vb.anchor_top = 0.5; vb.anchor_bottom = 0.5
	vb.offset_left = -330; vb.offset_right = 330; vb.offset_top = -120; vb.offset_bottom = 120
	loading.add_child(vb)
	var t := _label("DRAKAINA TAIL", 72, GOLD, 10); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(t)
	var st := _label("La légende des fées-dragons", 24); st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(st)
	load_bar = _bar(GOLD, 640, 16)
	vb.add_child(load_bar)
	load_label = _label("Préparation…", 18); load_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(load_label)

func set_progress(step: String, f: float):
	load_label.text = step
	load_bar.value = f * 100.0

## ---------- menu principal ----------
func show_title(has_save: bool):
	loading.visible = false
	hud.visible = false
	if title: title.queue_free()
	title = Control.new(); title.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(title)
	var grad := GradientTexture2D.new(); var gr := Gradient.new()
	gr.set_color(0, Color(0.02, 0.01, 0.05, 0.85)); gr.set_color(1, Color(0.02, 0.01, 0.05, 0.0))
	grad.gradient = gr; grad.fill_from = Vector2(0, 0); grad.fill_to = Vector2(1, 0)
	var side := TextureRect.new(); side.texture = grad; side.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side.anchor_bottom = 1.0; side.anchor_right = 0.55; side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(side)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 10)
	vb.anchor_top = 0.5; vb.anchor_bottom = 0.5; vb.offset_left = 90; vb.offset_right = 600; vb.offset_top = -330; vb.offset_bottom = 300
	title.add_child(vb)
	if ResourceLoader.exists("res://assets/ui/logo.png"):
		var lg := TextureRect.new(); lg.texture = load("res://assets/ui/logo.png"); lg.custom_minimum_size = Vector2(110, 110)
		lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT; lg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		vb.add_child(lg)
	vb.add_child(_label("DRAKAINA TAIL", 76, GOLD, 12))
	vb.add_child(_label("La légende des fées-dragons", 26))
	vb.add_child(_wrap("Le royaume de Fiora en entier : Magnélia et ses canaux, Hargane, Crocéa, Givrelune, Sablor, Edoria, les îles de l'ouest… 74 villes et villages à parcourir à pied, à cheval ou en bateau.", 17, 500, Color(0.9, 0.87, 0.8)))
	var sp := Control.new(); sp.custom_minimum_size = Vector2(0, 10); vb.add_child(sp)
	vb.add_child(_btn("Nouvelle aventure", func(): new_game.emit(), 26, true))
	cont_btn = _btn("Continuer l'aventure", func(): continue_game.emit(), 24)
	cont_btn.disabled = not has_save
	vb.add_child(cont_btn)
	vb.add_child(_btn("Comment jouer", func(): _show_how(), 22))
	vb.add_child(_btn("Réglages", func(): show_settings(), 22))
	vb.add_child(_btn("Quitter le jeu", func(): quit_requested.emit(), 22))
	var foot := _label("Jeu de fan non officiel, inspiré de Fairy Tail de Hiro Mashima.  ·  v" + str(ProjectSettings.get_setting("application/config/version")), 14, Color(1, 1, 1, 0.6), 4)
	foot.anchor_top = 1.0; foot.anchor_bottom = 1.0; foot.offset_left = 90; foot.offset_top = -42
	title.add_child(foot)
	for c in vb.get_children():
		if c is Button:
			(c as Button).custom_minimum_size = Vector2(420, 0); (c as Button).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

func hide_title():
	if title: title.queue_free(); title = null

## ---------- comment jouer ----------
func _show_how():
	if how_panel: how_panel.queue_free()
	how_panel = _center_panel(800); add_child(how_panel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); how_panel.add_child(v)
	v.add_child(_label("Comment jouer", 34, GOLD))
	var txt := RichTextLabel.new(); txt.bbcode_enabled = true; txt.fit_content = true; txt.custom_minimum_size = Vector2(740, 0)
	txt.add_theme_font_size_override("normal_font_size", 18); txt.add_theme_font_size_override("bold_font_size", 18)
	txt.text = "[b]Se déplacer :[/b] ZQSD (ou WASD), la souris tourne la caméra, molette pour le zoom.\n[b]Courir :[/b] tu cours par défaut. [b]Maj[/b] pour sprinter, [b]Ctrl[/b] pour marcher (V pour basculer).\n[b]Sauter :[/b] Espace.   [b]Parler, ramasser, monter en bateau :[/b] E.\n[b]Monture :[/b] X pour monter à cheval ou descendre.\n[b]Carte :[/b] M.   [b]Inventaire :[/b] I.   [b]Journal de quêtes :[/b] J.   [b]Masquer le suivi :[/b] Tab.   [b]Menu :[/b] Échap.\n[b]« ! » doré :[/b] quête principale · [b]« ! » argenté :[/b] quête secondaire · [b]« ? » :[/b] quelqu'un t'attend.\n[b]Souris libre en jeu :[/b] garde Alt appuyé.   [b]Plein écran :[/b] F11.   [b]Images par seconde :[/b] F3.\nLes cochers t'emmènent de ville en ville, les aubergistes te rendent tes PV et PM, les épiciers vendent potions et repas.\nL'étoile dorée de la mini-carte et la colonne de lumière montrent ton objectif.\nLa partie se sauvegarde toute seule : à chaque quête et toutes les minutes."
	v.add_child(txt)
	v.add_child(_btn("Fermer", func(): how_panel.queue_free(); how_panel = null, 20))

## ---------- réglages ----------
func _load_cfg():
	var c := ConfigFile.new()
	if c.load("user://reglages.cfg") == OK:
		for k in cfg: cfg[k] = c.get_value("reglages", k, cfg[k])

func save_cfg():
	var c := ConfigFile.new()
	for k in cfg: c.set_value("reglages", k, cfg[k])
	c.save("user://reglages.cfg")

func _setc(key: String, v):
	cfg[key] = v; save_cfg(); settings_changed.emit()

func _row_slider(box: Control, text: String, key: String, lo: float, hi: float, step: float, fmt := "%.2f"):
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); box.add_child(h)
	var l := _label(text, 17, INK, 3); l.custom_minimum_size = Vector2(300, 0); h.add_child(l)
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = step; s.value = float(cfg[key]); s.custom_minimum_size = Vector2(320, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var val := _label(fmt % float(cfg[key]), 15, DIM, 3); val.custom_minimum_size = Vector2(60, 0)
	s.value_changed.connect(func(x): val.text = fmt % x; _setc(key, x))
	h.add_child(s); h.add_child(val)

func _row_check(box: Control, text: String, key: String):
	var c := CheckButton.new(); c.text = text; c.button_pressed = bool(cfg[key])
	c.add_theme_font_size_override("font_size", 17); c.add_theme_color_override("font_color", INK)
	c.toggled.connect(func(on): _setc(key, on))
	box.add_child(c)

func _row_choice(box: Control, text: String, key: String, names: Array, values: Array):
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); box.add_child(h)
	var l := _label(text, 17, INK, 3); l.custom_minimum_size = Vector2(300, 0); h.add_child(l)
	var ob := OptionButton.new(); ob.add_theme_font_size_override("font_size", 16)
	for i in names.size(): ob.add_item(names[i], i)
	var cur := values.find(cfg[key])
	ob.selected = maxi(cur, 0)
	ob.item_selected.connect(func(i): _setc(key, values[i]))
	h.add_child(ob)

func show_settings():
	if settings_panel: settings_panel.queue_free()
	settings_panel = _center_panel(820); add_child(settings_panel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); settings_panel.add_child(v)
	v.add_child(_label("Réglages", 34, GOLD))
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(770, clampf(get_viewport().get_visible_rect().size.y / float(cfg.taille_ui) - 250.0, 240.0, 520.0))
	tabs.add_theme_font_size_override("font_size", 17)
	v.add_child(tabs)
	var mk := func(name_: String) -> VBoxContainer:
		var sc := ScrollContainer.new(); sc.name = name_; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		tabs.add_child(sc)
		var b := VBoxContainer.new(); b.add_theme_constant_override("separation", 6); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(b)
		return b
	# graphismes
	var g: VBoxContainer = mk.call("Graphismes")
	g.add_child(_label("Préréglage", 18, GOLD))
	var qh := HBoxContainer.new(); qh.add_theme_constant_override("separation", 6); g.add_child(qh)
	qbtns.clear()
	for i in 4:
		var qb := _btn(["Basse", "Moyenne", "Haute", "Ultra"][i], func(): _set_q(i), 16)
		qh.add_child(qb); qbtns.append(qb)
	_set_q_buttons()
	_row_check(g, "Mode PC très faible (tout au minimum)", "pc_faible")
	_row_slider(g, "Distance d'affichage", "distance", 0.5, 1.6, 0.05)
	_row_slider(g, "Densité de végétation", "vegetation", 0.3, 1.5, 0.05)
	_row_slider(g, "Échelle de rendu", "echelle", 0.5, 1.0, 0.05)
	_row_check(g, "Ombres", "ombres")
	_row_choice(g, "Qualité des ombres", "ombres_q", ["Basse", "Moyenne", "Haute"], [0, 1, 2])
	_row_check(g, "Occlusion ambiante", "ao")
	_row_check(g, "Lueur (halo des lumières)", "lueur")
	_row_slider(g, "Visibilité du brouillard", "brouillard", 0.2, 2.0, 0.05)
	_row_slider(g, "Champ de vision", "fov", 50.0, 95.0, 1.0, "%.0f°")
	_row_choice(g, "Images par seconde max.", "fps_max", ["Illimité", "30", "60", "120", "144"], [0, 30, 60, 120, 144])
	_row_check(g, "Synchronisation verticale", "vsync")
	_row_slider(g, "Luminosité", "luminosite", 0.6, 1.5, 0.02)
	_row_slider(g, "Contraste", "contraste", 0.7, 1.4, 0.02)
	_row_slider(g, "Saturation", "saturation", 0.5, 1.6, 0.02)
	var fsb := _btn("Plein écran (F11)", func(): toggle_fullscreen(), 16); fsb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; g.add_child(fsb)
	# son
	var s: VBoxContainer = mk.call("Son")
	_row_check(s, "Son activé", "son")
	_row_slider(s, "Volume général", "volume", 0.0, 1.0, 0.05)
	_row_slider(s, "Volume de la musique", "musique", 0.0, 1.0, 0.05)
	_row_check(s, "Musique du menu", "musique_menu")
	_row_check(s, "Musique en jeu", "musique_jeu")
	_row_slider(s, "Sons de l'interface et des quêtes", "effets", 0.0, 1.0, 0.05)
	# caméra et contrôles
	var c: VBoxContainer = mk.call("Caméra et contrôles")
	_row_slider(c, "Sensibilité de la souris", "sens", 0.3, 2.5, 0.05)
	_row_check(c, "Inverser l'axe vertical", "inverser_y")
	_row_slider(c, "Réactivité de la caméra", "reactivite", 4.0, 24.0, 0.5, "%.1f")
	_row_slider(c, "Distance de la caméra", "distance_cam", 2.5, 10.0, 0.1, "%.1f m")
	_row_check(c, "Tourner la caméra avec les flèches", "rotation_clavier")
	c.add_child(_wrap("Touches : ZQSD se déplacer · Maj sprint · Ctrl marcher · Espace sauter · E parler · X monture · M carte · I inventaire · J journal · Tab suivi · Alt souris libre · F11 plein écran · F3 images/s.", 15, 720))
	# interface
	var u: VBoxContainer = mk.call("Interface")
	_row_check(u, "Mini-carte et horloge", "minicarte")
	_row_check(u, "Suivi des quêtes", "suivi")
	_row_slider(u, "Quêtes secondaires affichées", "quetes_affichees", 1, 6, 1, "%d")
	_row_choice(u, "Noms au-dessus des habitants", "noms", ["Jamais", "De près", "Toujours"], [0, 1, 2])
	_row_check(u, "Notifications", "notifications")
	_row_check(u, "Jauges de faim et de soif", "jauges")
	_row_slider(u, "Taille de l'interface", "taille_ui", 0.75, 1.4, 0.05)
	_row_slider(u, "Taille du texte des dialogues", "taille_texte", 0.8, 1.5, 0.05)
	_row_check(u, "Compteur d'images par seconde", "fps")
	# partie
	var p: VBoxContainer = mk.call("Partie")
	_row_check(p, "Sauvegarde automatique (chaque minute)", "sauvegarde_auto")
	_row_slider(p, "Roulis du bateau", "roulis", 0.0, 1.5, 0.05)
	p.add_child(_label("Sauvegarde", 18, GOLD))
	var hb := HFlowContainer.new(); hb.add_theme_constant_override("h_separation", 8); p.add_child(hb)
	hb.add_child(_btn("Exporter (copier)", func(): _export_save(), 16))
	hb.add_child(_btn("Importer (coller)", func(): save_import.emit(DisplayServer.clipboard_get()), 16))
	hb.add_child(_btn("Effacer la sauvegarde", func(): _confirm("Effacer définitivement ta sauvegarde ?", func(): save_delete.emit()), 16))
	p.add_child(_wrap("Exporter copie ta partie dans le presse-papiers (pour la garder ou la changer d'ordinateur). Importer remplace ta partie par celle du presse-papiers.", 15, 720))
	var hb2 := HBoxContainer.new(); hb2.add_theme_constant_override("separation", 10); v.add_child(hb2)
	hb2.add_child(_btn("Réglages par défaut", func(): cfg = DEFAULTS.duplicate(); save_cfg(); settings_changed.emit(); quality_changed.emit(int(cfg.qualite)); show_settings(), 17))
	hb2.add_child(_btn("Fermer", func(): settings_panel.queue_free(); settings_panel = null; panel_closed.emit(), 17, true))

func _export_save():
	if FileAccess.file_exists(Partie.SAVE):
		DisplayServer.clipboard_set(FileAccess.get_file_as_string(Partie.SAVE))
		toast("Partie copiée dans le presse-papiers.", "")
	else:
		toast("Aucune sauvegarde à exporter.", "")

func _confirm(text: String, ok: Callable):
	var d := ConfirmationDialog.new(); d.dialog_text = text
	d.ok_button_text = "Oui"; d.cancel_button_text = "Annuler"
	add_child(d); d.popup_centered()
	d.confirmed.connect(func(): d.queue_free(); ok.call())
	d.canceled.connect(func(): d.queue_free())

func _set_q(i: int):
	cfg.qualite = i
	save_cfg()
	_set_q_buttons()
	quality_changed.emit(i)
	settings_changed.emit()

func _set_q_buttons():
	for i in qbtns.size():
		(qbtns[i] as Button).modulate = Color(1, 0.88, 0.5) if i == int(cfg.qualite) else Color(1, 1, 1)

## ---------- création du mage ----------
func show_creator(models: Array, start_look: Dictionary):
	hide_title()
	model_names = models
	look = start_look.duplicate()
	cmodel = look.get("model", "fille")
	if creator: creator.queue_free()
	creator = PanelContainer.new(); (creator as PanelContainer).add_theme_stylebox_override("panel", _panel_style(0.88))
	creator.anchor_bottom = 1.0; creator.offset_left = 28; creator.offset_top = 28; creator.offset_right = 28 + 540; creator.offset_bottom = -28
	add_child(creator)
	var outer := VBoxContainer.new(); outer.add_theme_constant_override("separation", 10); creator.add_child(outer)
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(sc)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 7); v.custom_minimum_size = Vector2(480, 0); sc.add_child(v)
	v.add_child(_label("Ton mage", 34, GOLD))
	v.add_child(_label("Nom", 18))
	var le := LineEdit.new(); le.text = cname; le.max_length = 12; le.add_theme_font_size_override("font_size", 22)
	le.text_changed.connect(func(t): cname = t)
	v.add_child(le)
	v.add_child(_label("Élément magique", 18))
	var eh := HBoxContainer.new(); eh.add_theme_constant_override("separation", 5); v.add_child(eh)
	var einfo := _wrap("", 15, 490, Color(0.88, 0.85, 0.78)); einfo.custom_minimum_size = Vector2(490, 40)
	for e in Partie.ELEMENTS:
		var key: String = e
		var d: Dictionary = Partie.ELEMENTS[e]
		var b := _btn(d.name, func(): celement = key; einfo.text = d.info; _refresh_elems(eh), 15)
		b.set_meta("el", key)
		eh.add_child(b)
	v.add_child(einfo)
	einfo.text = Partie.ELEMENTS[celement].info
	_refresh_elems(eh)
	v.add_child(_label("Personnage", 18))
	var mh := HBoxContainer.new(); mh.add_theme_constant_override("separation", 6); v.add_child(mh)
	for m in models:
		var mm: Array = m
		var b := _btn(mm[1], func(): cmodel = mm[0]; look["model"] = cmodel; _emit_look(); _refresh_parts(), 17)
		mh.add_child(b)
	part_rows.clear()
	for part in [["Cheveux", "cheveux", Actor.HAIRS], ["Yeux", "yeux", Actor.EYES], ["Peau", "peau", Actor.SKINS], ["Tenue", "tenue", Actor.CLOTHES], ["Accessoires et chaussures", "accents", Actor.CLOTHES]]:
		var key: String = part[1]
		var box := VBoxContainer.new(); v.add_child(box)
		box.add_child(_label(part[0], 18))
		var row := HFlowContainer.new(); row.add_theme_constant_override("h_separation", 6); box.add_child(row)
		for c in part[2]:
			var col: Color = c
			row.add_child(_swatch(col, func(): look[key] = col; _emit_look()))
		var note := _label("Non modifiable sur ce personnage", 14, Color(1, 1, 1, 0.5), 2); box.add_child(note)
		part_rows[key] = [row, note]
	v.add_child(_label("Taille", 18))
	var hs := HSlider.new(); hs.min_value = 0.9; hs.max_value = 1.1; hs.step = 0.01; hs.value = float(look.get("taille", 1.0)); hs.custom_minimum_size = Vector2(480, 24)
	hs.value_changed.connect(func(x): look["taille"] = x; _emit_look())
	v.add_child(hs)
	v.add_child(_label("Fais glisser la souris sur le personnage pour le tourner.", 14, Color(1, 1, 1, 0.6), 2))
	var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 8); outer.add_child(bh)
	bh.add_child(_btn("Aléatoire", func(): _random_look(), 18))
	bh.add_child(_btn("Retour", func(): creator.queue_free(); creator = null; creator_back.emit(), 18))
	var go := _btn("Partir à l'aventure", func(): _creator_ok(), 22, true); go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(go)
	_refresh_parts()
	_emit_look()

func _refresh_elems(eh: HBoxContainer):
	for b in eh.get_children():
		(b as Button).modulate = Color(1, 0.85, 0.45) if b.get_meta("el") == celement else Color(1, 1, 1)

func _refresh_parts():
	for k in part_rows:
		var ok = cmodel == "fille" or cmodel == "homme" or k == "peau" or k == "tenue"
		(part_rows[k][0] as Control).visible = ok
		(part_rows[k][1] as Control).visible = not ok

func _emit_look():
	look["model"] = cmodel
	creator_changed.emit(look.duplicate())

func _random_look():
	cmodel = (model_names[randi() % model_names.size()] as Array)[0]
	look = {"model": cmodel, "cheveux": Actor.HAIRS[randi() % Actor.HAIRS.size()], "yeux": Actor.EYES[randi() % Actor.EYES.size()],
		"peau": Actor.SKINS[randi() % Actor.SKINS.size()], "tenue": Actor.CLOTHES[randi() % Actor.CLOTHES.size()],
		"accents": Actor.CLOTHES[randi() % Actor.CLOTHES.size()], "taille": randf_range(0.94, 1.06)}
	_refresh_parts()
	_emit_look()

func _creator_ok():
	var nm := cname.strip_edges()
	if nm == "": nm = "Mage"
	look["model"] = cmodel
	creator.queue_free(); creator = null
	creator_done.emit({"name": nm, "element": celement, "look": look.duplicate()})

## ---------- jeu : HUD ----------
func _build_hud():
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.visible = false
	add_child(hud)
	# portrait : nom, niveau, PV, PM, XP, joyaux
	var pf := PanelContainer.new(); var ps := _panel_style(0.6)
	ps.content_margin_left = 14; ps.content_margin_right = 14; ps.content_margin_top = 10; ps.content_margin_bottom = 10
	pf.add_theme_stylebox_override("panel", ps); pf.position = Vector2(20, 16); pf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(pf)
	var pv := VBoxContainer.new(); pv.add_theme_constant_override("separation", 4); pf.add_child(pv)
	pname = _label("Mage", 21, GOLD, 6); pv.add_child(pname)
	for row in [["PV", Color(0.86, 0.22, 0.22)], ["PM", Color(0.25, 0.52, 0.98)]]:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); pv.add_child(h)
		h.add_child(_label(row[0], 15, INK, 4))
		var b := _bar(row[1], 210, 15); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)
		var tl := _label("", 14, INK, 4); tl.custom_minimum_size = Vector2(70, 0); h.add_child(tl)
		if row[0] == "PV": hp_bar = b; hp_txt = tl
		else: mp_bar = b; mp_txt = tl
	var xh := HBoxContainer.new(); xh.add_theme_constant_override("separation", 8); pv.add_child(xh)
	xh.add_child(_label("XP", 13, DIM, 4))
	xp_bar = _bar(Color(0.95, 0.78, 0.3), 210, 7); xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; xh.add_child(xp_bar)
	jw_lbl = _label("", 15, Color(0.75, 0.92, 1.0), 4); pv.add_child(jw_lbl)
	var nb := HBoxContainer.new(); nb.add_theme_constant_override("separation", 8); pv.add_child(nb)
	needs_box = nb
	nb.add_child(_label("Faim", 12, DIM, 3))
	faim_bar = _bar(Color(0.9, 0.6, 0.25), 70, 6); faim_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; nb.add_child(faim_bar)
	nb.add_child(_label("Soif", 12, DIM, 3))
	soif_bar = _bar(Color(0.35, 0.75, 0.95), 70, 6); soif_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; nb.add_child(soif_bar)
	# lieu et heure (en haut, au centre)
	var top := VBoxContainer.new(); top.anchor_left = 0.5; top.anchor_right = 0.5; top.offset_left = -330; top.offset_right = 330
	top.offset_top = 12; top.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_theme_constant_override("separation", 0)
	hud.add_child(top)
	place = _label("Magnélia", 26, GOLD, 8); place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; top.add_child(place)
	clock = _label("09:30", 16); clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; top.add_child(clock)
	compass = _label("", 19, GOLD, 7); compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; top.add_child(compass)
	# mini-carte et suivi (à droite)
	var right := VBoxContainer.new(); right.anchor_left = 1.0; right.anchor_right = 1.0; right.offset_left = -400; right.offset_right = -20
	right.offset_top = 16; right.add_theme_constant_override("separation", 8); right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(right)
	minimap = Maps.MiniMap.new(); minimap.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(minimap)
	tracker = VBoxContainer.new(); tracker.add_theme_constant_override("separation", 4); tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(tracker)
	fps = _label("", 15); fps.anchor_top = 1.0; fps.anchor_bottom = 1.0; fps.offset_left = 20; fps.offset_top = -34; fps.visible = false; hud.add_child(fps)
	prompt = _label("", 22, INK, 8); prompt.anchor_left = 0.5; prompt.anchor_right = 0.5; prompt.anchor_top = 1.0; prompt.anchor_bottom = 1.0
	prompt.offset_left = -400; prompt.offset_right = 400; prompt.offset_top = -190; prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(prompt)
	hint = _label("ZQSD : se déplacer · Souris : caméra · Maj : sprint · E : parler · X : cheval · M : carte · I : inventaire · J : quêtes · Échap : menu", 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.anchor_left = 0.1; hint.anchor_right = 0.9; hint.anchor_top = 1.0; hint.anchor_bottom = 1.0; hint.offset_top = -64; hint.offset_bottom = -16
	hud.add_child(hint)
	menu = _center_panel(460); menu.visible = false; add_child(menu)
	var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", 12); menu.add_child(mv)
	var mt := _label("Menu", 34, GOLD); mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; mv.add_child(mt)
	mv.add_child(_btn("Reprendre", func(): resume.emit(), 22, true))
	mv.add_child(_btn("Inventaire (I)", func(): resume.emit(); show_inventory(), 20))
	mv.add_child(_btn("Carte du monde (M)", func(): resume.emit(); open_map_req = true, 20))
	mv.add_child(_btn("Journal de quêtes (J)", func(): open_journal_req = true; resume.emit(), 20))
	mv.add_child(_btn("Réglages", func(): show_settings(), 20))
	mv.add_child(_btn("Comment jouer", func(): _show_how(), 20))
	mv.add_child(_btn("Sauvegarder et quitter", func(): quit_requested.emit(), 20))

var open_map_req := false

func start_game(p: Partie):
	P = p
	hide_title()
	loading.visible = false
	hud.visible = true
	hint_t = 26.0
	apply_cfg_ui()

func apply_cfg_ui():
	minimap.visible = bool(cfg.minicarte)
	clock.visible = bool(cfg.minicarte)
	needs_box.visible = bool(cfg.jauges)
	fps.visible = bool(cfg.fps)
	toasts.visible = bool(cfg.notifications)
	get_tree().root.content_scale_factor = float(cfg.taille_ui)
	dlg_text.add_theme_font_size_override("normal_font_size", int(21 * float(cfg.taille_texte)))

func set_stats(p: Partie):
	P = p
	pname.text = "%s  ·  Niv. %d  ·  mage %s" % [p.name, p.lvl, _el_adj(p.element)]
	hp_bar.max_value = p.max_hp(); hp_bar.value = p.hp
	mp_bar.max_value = p.max_mp(); mp_bar.value = p.mp
	hp_txt.text = "%d/%d" % [p.hp, p.max_hp()]
	mp_txt.text = "%d/%d" % [p.mp, p.max_mp()]
	xp_bar.max_value = p.need_xp(); xp_bar.value = p.xp
	jw_lbl.text = "◆ %s joyaux" % _num(p.jw)
	faim_bar.value = p.faim; soif_bar.value = p.soif

func _el_adj(e: String) -> String:
	return {"feu": "de feu", "glace": "de glace", "foudre": "de foudre", "celeste": "céleste", "tenebres": "des ténèbres"}.get(e, "")

func set_tracker(qs: Quests, hidden: bool):
	for c in tracker.get_children(): c.queue_free()
	if hidden or not bool(cfg.suivi): return
	var acts := qs.actives()
	var main := ""
	var side := []
	for id in acts:
		if Quests.Q[id].main: main = id
		else: side.append(id)
	var box := PanelContainer.new(); box.add_theme_stylebox_override("panel", _panel_style(0.55)); box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tracker.add_child(box)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); box.add_child(v)
	v.add_child(_label("Quête principale", 15, GOLD, 4))
	if main != "":
		v.add_child(_label("Ch. %d · %s" % [Quests.Q[main].ch, Quests.Q[main].t], 17, INK, 4))
		v.add_child(_wrap(qs.step_text(main), 15, 330, Color(0.88, 0.85, 0.78)))
	else:
		var nm := qs.next_main()
		if nm != "":
			v.add_child(_label(Quests.Q[nm].t, 17, INK, 4))
			v.add_child(_wrap("Parle à %s (« ! » doré)" % qs.npc_name(Quests.Q[nm].g), 15, 330, Color(0.88, 0.85, 0.78)))
		else:
			v.add_child(_label("Chapitre terminé : la suite arrive bientôt !", 16, INK, 4))
	var nshow := int(cfg.quetes_affichees)
	if side.size() > 0:
		v.add_child(_label("Quêtes secondaires", 15, Color(0.8, 0.86, 1.0), 4))
		for id in side.slice(0, nshow):
			v.add_child(_label(Quests.Q[id].t, 16, INK, 3))
			v.add_child(_wrap(qs.step_text(id), 14, 330, Color(0.85, 0.83, 0.78)))
		if side.size() > nshow: v.add_child(_label("+ %d autre(s) (J)" % (side.size() - nshow), 14))

func toast(text: String, kind := ""):
	var big := kind in ["finie", "niveau", "quete"]
	var l := _label(text, 22 if big else 19, GOLD if big else INK, 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toasts.add_child(l)
	var tw := create_tween()
	tw.tween_interval(3.6); tw.tween_property(l, "modulate:a", 0.0, 0.8); tw.tween_callback(l.queue_free)

## ---------- grande carte ----------
func open_map(p: Vector3, f: float, tgt: Variant):
	hud.visible = false
	bigmap.open_at(p, f, tgt)

func close_map():
	bigmap.visible = false
	hud.visible = true
	panel_closed.emit()

## ---------- inventaire ----------
func _close_panel():
	if panel: panel.queue_free(); panel = null
	panel_closed.emit()

func _panel_frame(w: float, title_text: String) -> VBoxContainer:
	if panel: panel.queue_free()
	panel = _center_panel(w); add_child(panel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); panel.add_child(v)
	v.add_child(_label(title_text, 32, GOLD))
	return v

func show_inventory(tab := 0):
	if P == null: return
	var v := _panel_frame(760, "Inventaire")
	var tabs := TabContainer.new(); tabs.custom_minimum_size = Vector2(710, clampf(get_viewport().get_visible_rect().size.y / float(cfg.taille_ui) - 220.0, 240.0, 440.0)); tabs.add_theme_font_size_override("font_size", 17)
	v.add_child(tabs)
	# objets
	var so := ScrollContainer.new(); so.name = "Objets"; so.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; tabs.add_child(so)
	var ov := VBoxContainer.new(); ov.add_theme_constant_override("separation", 6); ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL; so.add_child(ov)
	var keys := P.items.keys()
	keys.sort_custom(func(a, b): return String(Partie.ITEMS.get(a, {"n": a}).n) < String(Partie.ITEMS.get(b, {"n": b}).n))
	var any := false
	for id in keys:
		if P.count(id) <= 0: continue
		any = true
		var it: Dictionary = Partie.ITEMS.get(id, {"n": id, "d": ""})
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); ov.add_child(h)
		var nm := _label("%d × %s" % [P.count(id), it.n], 18, INK, 3); nm.custom_minimum_size = Vector2(280, 0); h.add_child(nm)
		var d := _label(String(it.get("d", "")), 15, DIM, 3); d.custom_minimum_size = Vector2(250, 0); h.add_child(d)
		if it.get("cat", "") != "quete" and id != "plume":
			var iid: String = id
			h.add_child(_btn("Utiliser", func(): use_item.emit(iid); show_inventory(0), 15))
	if not any: ov.add_child(_label("Ton sac est vide.", 17, DIM))
	# montures
	var sm := ScrollContainer.new(); sm.name = "Montures"; tabs.add_child(sm)
	var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", 8); mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sm.add_child(mv)
	for k in P.mounts:
		var m: Dictionary = WD.d.mounts.get(k, {"n": k, "d": ""})
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); mv.add_child(h)
		var col := VBoxContainer.new(); col.custom_minimum_size = Vector2(500, 0); h.add_child(col)
		col.add_child(_label(m.n + ("  (active)" if k == P.mount else ""), 19, GOLD if k == P.mount else INK, 3))
		col.add_child(_wrap("%s  ·  vitesse ×%.2f" % [m.get("d", ""), float(m.get("sp", 1.75))], 15, 500))
		var kk: String = k
		h.add_child(_btn("Monter (X)", func(): mount_request.emit(kk); _close_panel(), 16, true))
	mv.add_child(_wrap("D'autres montures s'achètent dans les écuries (Givrelune, Sablor, le village des Forgerons…).", 15, 680))
	# équipement
	var se := VBoxContainer.new(); se.name = "Équipement"; se.add_theme_constant_override("separation", 8); tabs.add_child(se)
	var g := P.gear_info()
	se.add_child(_label("Arme : " + String(g.arme), 19))
	se.add_child(_label("Tenue : " + String(g.tenue), 19))
	se.add_child(_label("Attaque +%d  ·  Défense +%d  ·  PV +%d" % [int(g.a), int(g.d), int(g.hp)], 17, DIM))
	se.add_child(_label("PV max %d  ·  PM max %d  ·  Niveau %d (%d / %d XP)" % [P.max_hp(), P.max_mp(), P.lvl, P.xp, P.need_xp()], 17, DIM))
	se.add_child(_wrap("Les armuriers des villes vendent de meilleures armes et tenues.", 15, 680))
	tabs.current_tab = tab
	v.add_child(_btn("Fermer (I)", func(): _close_panel(), 18))

## ---------- boutiques, auberge, diligence, armurier, écurie ----------
var shop_args := []
func show_shop(title_text: String, ids: Array):
	shop_args = [title_text, ids]
	var v := _panel_frame(720, title_text)
	v.add_child(_label("Tes joyaux : %s" % _num(P.jw), 17, Color(0.75, 0.92, 1.0)))
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(670, 380); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var lv := VBoxContainer.new(); lv.add_theme_constant_override("separation", 6); lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(lv)
	for id in ids:
		var it: Dictionary = Partie.ITEMS[id]
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); lv.add_child(h)
		var nm := _label(String(it.n), 18, INK, 3); nm.custom_minimum_size = Vector2(220, 0); h.add_child(nm)
		var d := _label(String(it.get("d", "")), 14, DIM, 3); d.custom_minimum_size = Vector2(190, 0); h.add_child(d)
		var pr := _label("%d J" % int(it.p), 16, Color(0.75, 0.92, 1.0), 3); pr.custom_minimum_size = Vector2(70, 0); h.add_child(pr)
		var iid: String = id
		for n in [1, 5]:
			var b := _btn("× %d" % n, func(): buy.emit(iid, n), 15)
			b.disabled = P.jw < int(it.p) * n
			h.add_child(b)
	v.add_child(_btn("Fermer", func(): _close_panel(), 18))

func show_travel(here: String, cost: int):
	var v := _panel_frame(760, "Diligence")
	v.add_child(_label("Chaque voyage coûte %d joyaux  ·  tu en as %s" % [cost, _num(P.jw)], 17, Color(0.75, 0.92, 1.0)))
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(710, 420); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 8); fl.add_theme_constant_override("v_separation", 8)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(fl)
	var dests := []
	for t in WD.towns:
		if t.get("coach", false) and t.id != here: dests.append(t)
	dests.sort_custom(func(a, b): return String(a.n) < String(b.n))
	for t in dests:
		var tid: String = t.id
		var b := _btn(String(t.n).split(",")[0], func(): travel.emit(tid), 16)
		b.disabled = P.jw < cost
		fl.add_child(b)
	v.add_child(_btn("Fermer", func(): _close_panel(), 18))

func show_gear(max_tier: int):
	var v := _panel_frame(760, "Armurerie")
	v.add_child(_label("Ton équipement : %s et %s" % [P.gear_info().arme, P.gear_info().tenue], 17, DIM))
	for g in WD.d.gear:
		var t := int(g.t)
		if t > max_tier: continue
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
		var nm := _label("%s + %s" % [g.arme, g.tenue], 17, INK if t > P.gear else DIM, 3); nm.custom_minimum_size = Vector2(380, 0); h.add_child(nm)
		h.add_child(_label("Att +%d Déf +%d PV +%d" % [int(g.a), int(g.d), int(g.hp)], 14, DIM, 3))
		var tt := t
		var b := _btn("%s J" % _num(int(g.p)) if t > P.gear else "Acquis", func(): buy_gear.emit(tt), 15)
		b.disabled = t <= P.gear or P.jw < int(g.p)
		h.add_child(b)
	v.add_child(_btn("Fermer", func(): _close_panel(), 18))

func show_stable():
	var v := _panel_frame(760, "Écurie")
	v.add_child(_label("Tes joyaux : %s" % _num(P.jw), 17, Color(0.75, 0.92, 1.0)))
	for k in WD.d.mounts:
		var m: Dictionary = WD.d.mounts[k]
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
		var col := VBoxContainer.new(); col.custom_minimum_size = Vector2(500, 0); h.add_child(col)
		col.add_child(_label(String(m.n), 18, INK, 3))
		col.add_child(_wrap("%s  ·  vitesse ×%.2f" % [m.get("d", ""), float(m.get("sp", 1.75))], 14, 500))
		var kk: String = k
		var price: int = Monture.PRICES.get(k, 0)
		if P.mounts.has(k):
			h.add_child(_btn("Monter", func(): mount_request.emit(kk); _close_panel(), 15, true))
		else:
			var b := _btn("%s J" % _num(price), func(): buy_mount.emit(kk), 15)
			b.disabled = P.jw < price
			h.add_child(b)
	v.add_child(_btn("Fermer", func(): _close_panel(), 18))

## ---------- dialogue ----------
func _build_dialogue():
	dlg = PanelContainer.new(); (dlg as PanelContainer).add_theme_stylebox_override("panel", _panel_style(0.9))
	dlg.anchor_left = 0.5; dlg.anchor_right = 0.5; dlg.anchor_top = 1.0; dlg.anchor_bottom = 1.0
	dlg.offset_left = -520; dlg.offset_right = 520; dlg.offset_top = -200; dlg.offset_bottom = -26
	dlg.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dlg.visible = false; add_child(dlg)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); dlg.add_child(v)
	dlg_name = _label("", 24, GOLD, 6); v.add_child(dlg_name)
	dlg_text = RichTextLabel.new(); dlg_text.bbcode_enabled = false; dlg_text.fit_content = true; dlg_text.custom_minimum_size = Vector2(960, 52)
	dlg_text.add_theme_font_size_override("normal_font_size", 21); dlg_text.add_theme_color_override("default_color", INK)
	dlg_text.scroll_active = false
	v.add_child(dlg_text)
	dlg_choices = HFlowContainer.new(); dlg_choices.add_theme_constant_override("h_separation", 10); dlg_choices.add_theme_constant_override("v_separation", 8); v.add_child(dlg_choices)
	dlg_more = _label("E / Espace : suite", 14, Color(1, 1, 1, 0.55), 3); dlg_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; v.add_child(dlg_more)
	dlg.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: dialogue_advance.emit())

func show_line(who: String, text: String, choices: Array):
	dlg.visible = true
	dlg_name.text = who
	full_text = text
	dlg_text.text = text
	dlg_text.visible_characters = 0
	typing = 0.0
	for c in dlg_choices.get_children(): c.queue_free()
	for ch in choices:
		var cid: String = ch[1]
		dlg_choices.add_child(_btn(ch[0], func(): choice_made.emit(cid), 18, cid != "" and not cid.begins_with("svc:")))
	dlg_more.visible = choices.is_empty()

func line_complete() -> bool:
	return dlg_text.visible_characters < 0 or dlg_text.visible_characters >= full_text.length()

func finish_line():
	dlg_text.visible_characters = -1

func hide_dialogue():
	dlg.visible = false

## ---------- journal ----------
func toggle_journal(qs: Quests):
	if journal:
		journal.queue_free(); journal = null; return
	journal = _center_panel(720); add_child(journal)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); journal.add_child(v)
	v.add_child(_label("Journal de quêtes", 32, GOLD))
	var main := []; var side := []; var done := 0
	for id in Quests.Q:
		if qs.active(id):
			if Quests.Q[id].main: main.append(id)
			else: side.append(id)
		if qs.done(id): done += 1
	v.add_child(_label("Quête principale", 19, GOLD))
	if main.is_empty():
		var nm := qs.next_main()
		v.add_child(_wrap(("%s — parle à %s (« ! » doré)" % [Quests.Q[nm].t, qs.npc_name(Quests.Q[nm].g)]) if nm != "" else "Chapitre 1 terminé. La suite de l'histoire arrive dans les prochaines mises à jour.", 17, 660, INK))
	for id in main:
		v.add_child(_label("Chapitre %d · %s" % [Quests.Q[id].ch, Quests.Q[id].t], 18))
		v.add_child(_wrap("   " + qs.step_text(id), 16, 660))
	v.add_child(_label("Quêtes secondaires en cours", 19, Color(0.8, 0.86, 1.0)))
	if side.is_empty(): v.add_child(_wrap("Aucune. Les habitants avec un « ! » argenté ont des missions pour toi.", 16, 660))
	for id in side:
		v.add_child(_label(Quests.Q[id].t, 18))
		v.add_child(_wrap("   " + qs.step_text(id), 16, 660))
	v.add_child(_label("Quêtes terminées : %d / %d" % [done, Quests.Q.size()], 16, Color(1, 1, 1, 0.65)))
	v.add_child(_btn("Fermer (J)", func(): journal.queue_free(); journal = null; panel_closed.emit(), 18))

func toggle_menu(open: bool):
	menu.visible = open
	if not open:
		if settings_panel: settings_panel.queue_free(); settings_panel = null
		if how_panel: how_panel.queue_free(); how_panel = null

func toggle_fullscreen():
	var m := DisplayServer.window_get_mode()
	if m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

## un panneau qui a besoin de la souris est-il ouvert ?
func blocking() -> bool:
	return menu.visible or panel != null or journal != null or settings_panel != null or how_panel != null or bigmap.visible or dlg.visible

func _process(delta: float) -> void:
	if sky and hud.visible:
		var h := int(sky.hour); var mi := int((sky.hour - h) * 60.0)
		clock.text = "%02d:%02d  ·  %s" % [h, mi, "Jour" if sky.night_factor() < 0.5 else "Nuit"]
	if fps.visible: fps.text = "%d i/s" % Engine.get_frames_per_second()
	if hud.visible and hint_t > 0.0:
		hint_t -= delta
		hint.modulate.a = clampf(hint_t / 3.0, 0.0, 1.0)
	if dlg.visible and not line_complete():
		typing += delta * 55.0
		dlg_text.visible_characters = int(typing)
