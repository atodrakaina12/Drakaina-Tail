class_name GameUI extends CanvasLayer
## Toute l'interface : chargement, menu principal, création du mage, réglages, jeu, dialogues, journal.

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

const GOLD := Color(0.96, 0.8, 0.42)
const INK := Color(0.98, 0.95, 0.88)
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
var dlg: Control
var dlg_name: Label
var dlg_text: RichTextLabel
var dlg_choices: HBoxContainer
var dlg_more: Label
var clock: Label
var place: Label
var stats: Label
var xpbar: ProgressBar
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
var cfg := {"qualite": 2, "musique": 0.7, "effets": 0.85, "ambiance": 0.8, "voix": true, "voix_vol": 80, "sens": 1.0}
var look := {}
var cname := "Mage"
var celement := "feu"
var cmodel := "fille"
var model_names := []
var part_rows := {}
var typing := 0.0
var full_text := ""
var open_journal_req := false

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
	n.content_margin_left = 18; n.content_margin_right = 18; n.content_margin_top = 9; n.content_margin_bottom = 9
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
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _panel_style(0.92))
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.5; p.anchor_bottom = 0.5
	p.offset_left = -w * 0.5; p.offset_right = w * 0.5; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.offset_top = -10; p.offset_bottom = 10
	return p

## ---------- construction ----------
func _ready():
	layer = 10
	_load_cfg()
	_build_loading()
	_build_hud()
	_build_dialogue()
	toasts = VBoxContainer.new(); toasts.anchor_left = 0.5; toasts.anchor_right = 0.5; toasts.offset_left = -360; toasts.offset_right = 360
	toasts.offset_top = 92; toasts.alignment = BoxContainer.ALIGNMENT_BEGIN; toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toasts)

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
	load_bar = ProgressBar.new(); load_bar.custom_minimum_size = Vector2(640, 16); load_bar.show_percentage = false
	var fb := StyleBoxFlat.new(); fb.bg_color = GOLD; fb.set_corner_radius_all(6)
	var bb := StyleBoxFlat.new(); bb.bg_color = Color(1, 1, 1, 0.12); bb.set_corner_radius_all(6)
	load_bar.add_theme_stylebox_override("fill", fb); load_bar.add_theme_stylebox_override("background", bb)
	vb.add_child(load_bar)
	load_label = _label("Préparation…", 18); load_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(load_label)

func set_progress(step: String, f: float):
	load_label.text = step
	load_bar.value = f * 100.0

## ---------- menu principal ----------
func show_title(has_save: bool):
	loading.visible = false
	if title: title.queue_free()
	title = Control.new(); title.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(title)
	var grad := GradientTexture2D.new(); var gr := Gradient.new()
	gr.set_color(0, Color(0.02, 0.01, 0.05, 0.85)); gr.set_color(1, Color(0.02, 0.01, 0.05, 0.0))
	grad.gradient = gr; grad.fill_from = Vector2(0, 0); grad.fill_to = Vector2(1, 0)
	var side := TextureRect.new(); side.texture = grad; side.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side.anchor_bottom = 1.0; side.anchor_right = 0.55; side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(side)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 12)
	vb.anchor_top = 0.5; vb.anchor_bottom = 0.5; vb.offset_left = 90; vb.offset_right = 600; vb.offset_top = -330; vb.offset_bottom = 300
	vb.add_theme_constant_override("separation", 10)
	title.add_child(vb)
	if ResourceLoader.exists("res://assets/ui/logo.png"):
		var lg := TextureRect.new(); lg.texture = load("res://assets/ui/logo.png"); lg.custom_minimum_size = Vector2(110, 110)
		lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT; lg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		vb.add_child(lg)
	vb.add_child(_label("DRAKAINA TAIL", 76, GOLD, 12))
	vb.add_child(_label("La légende des fées-dragons", 26))
	var tag := _label("Deviens une légende de la guilde : Magnélia, son fleuve et ses ponts, ses habitants et leurs quêtes, de jour comme de nuit.", 17, Color(0.9, 0.87, 0.8), 4)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tag.custom_minimum_size = Vector2(500, 0); vb.add_child(tag)
	var sp := Control.new(); sp.custom_minimum_size = Vector2(0, 10); vb.add_child(sp)
	vb.add_child(_btn("Nouvelle aventure", func(): new_game.emit(), 26, true))
	cont_btn = _btn("Continuer l'aventure", func(): continue_game.emit(), 24)
	cont_btn.disabled = not has_save
	vb.add_child(cont_btn)
	vb.add_child(_btn("Comment jouer", func(): _show_how(), 22))
	vb.add_child(_btn("Réglages", func(): _show_settings(), 22))
	vb.add_child(_btn("Quitter le jeu", func(): quit_requested.emit(), 22))
	var foot := _label("Jeu de fan non officiel, inspiré de Fairy Tail de Hiro Mashima.", 14, Color(1, 1, 1, 0.6), 4)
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
	how_panel = _center_panel(760); add_child(how_panel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); how_panel.add_child(v)
	v.add_child(_label("Comment jouer", 34, GOLD))
	var txt := RichTextLabel.new(); txt.bbcode_enabled = true; txt.fit_content = true; txt.custom_minimum_size = Vector2(700, 0)
	txt.add_theme_font_size_override("normal_font_size", 18); txt.add_theme_font_size_override("bold_font_size", 18)
	txt.text = "[b]Se déplacer :[/b] ZQSD (ou WASD), la souris tourne la caméra, molette pour le zoom.\n[b]Courir :[/b] tu cours par défaut. [b]Maj[/b] pour sprinter, [b]Ctrl[/b] pour marcher (V pour basculer).\n[b]Sauter :[/b] Espace.   [b]Parler, ramasser :[/b] E.\n[b]« ! » doré :[/b] quête principale · [b]« ! » argenté :[/b] quête secondaire · [b]« ? » :[/b] quelqu'un t'attend.\n[b]Journal de quêtes :[/b] J.   [b]Masquer le suivi :[/b] Tab.   [b]Menu :[/b] Échap.\n[b]Souris libre :[/b] garde Alt appuyé.   [b]Plein écran :[/b] F11.   [b]Images par seconde :[/b] F3.\nLa flèche en haut de l'écran montre la direction et la distance de ton objectif.\nLa partie se sauvegarde toute seule : à chaque quête et toutes les minutes."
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

func _show_settings():
	if settings_panel: settings_panel.queue_free()
	settings_panel = _center_panel(640); add_child(settings_panel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); settings_panel.add_child(v)
	v.add_child(_label("Réglages", 34, GOLD))
	v.add_child(_label("Qualité graphique", 18))
	var qh := HBoxContainer.new(); qh.add_theme_constant_override("separation", 6); v.add_child(qh)
	qbtns.clear()
	for i in 4:
		var qb := _btn(["Basse", "Moyenne", "Haute", "Ultra"][i], func(): _set_q(i), 17)
		qh.add_child(qb); qbtns.append(qb)
	_set_q_buttons()
	for e in [["Musique", "musique"], ["Ambiance (nature, ville)", "ambiance"], ["Effets", "effets"]]:
		var key: String = e[1]
		v.add_child(_label(e[0], 18))
		var s := HSlider.new(); s.min_value = 0.0; s.max_value = 1.0; s.step = 0.05; s.value = float(cfg[key]); s.custom_minimum_size = Vector2(560, 24)
		s.value_changed.connect(func(x): cfg[key] = x; save_cfg(); settings_changed.emit())
		v.add_child(s)
	var vc := CheckButton.new(); vc.text = "Voix des habitants (voix françaises de Windows)"; vc.button_pressed = bool(cfg.voix)
	vc.add_theme_font_size_override("font_size", 18); vc.add_theme_color_override("font_color", INK)
	vc.toggled.connect(func(on): cfg.voix = on; save_cfg(); settings_changed.emit())
	v.add_child(vc)
	var vs := HSlider.new(); vs.min_value = 0; vs.max_value = 100; vs.step = 5; vs.value = float(cfg.voix_vol); vs.custom_minimum_size = Vector2(560, 24)
	vs.value_changed.connect(func(x): cfg.voix_vol = int(x); save_cfg(); settings_changed.emit())
	v.add_child(vs)
	v.add_child(_label("Sensibilité de la souris", 18))
	var ss := HSlider.new(); ss.min_value = 0.3; ss.max_value = 2.5; ss.step = 0.05; ss.value = float(cfg.sens); ss.custom_minimum_size = Vector2(560, 24)
	ss.value_changed.connect(func(x): cfg.sens = x; save_cfg(); settings_changed.emit())
	v.add_child(ss)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 10); v.add_child(hb)
	hb.add_child(_btn("Plein écran (F11)", func(): toggle_fullscreen(), 18))
	hb.add_child(_btn("Fermer", func(): settings_panel.queue_free(); settings_panel = null, 18))

func _set_q(i: int):
	cfg.qualite = i
	save_cfg()
	_set_q_buttons()
	quality_changed.emit(i)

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
	var einfo := _label("", 15, Color(0.88, 0.85, 0.78), 3); einfo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; einfo.custom_minimum_size = Vector2(490, 40)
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

## ---------- jeu ----------
func _build_hud():
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.visible = false
	add_child(hud)
	var tl := VBoxContainer.new(); tl.position = Vector2(26, 18); tl.add_theme_constant_override("separation", 2); hud.add_child(tl)
	place = _label("Magnélia", 30, GOLD, 8); tl.add_child(place)
	clock = _label("09:30", 19); tl.add_child(clock)
	stats = _label("", 19); tl.add_child(stats)
	xpbar = ProgressBar.new(); xpbar.custom_minimum_size = Vector2(240, 8); xpbar.show_percentage = false
	var fb := StyleBoxFlat.new(); fb.bg_color = Color(0.45, 0.8, 1.0); fb.set_corner_radius_all(4)
	var bb := StyleBoxFlat.new(); bb.bg_color = Color(0, 0, 0, 0.45); bb.set_corner_radius_all(4)
	xpbar.add_theme_stylebox_override("fill", fb); xpbar.add_theme_stylebox_override("background", bb)
	tl.add_child(xpbar)
	fps = _label("", 16); fps.position = Vector2(26, 170); fps.visible = false; hud.add_child(fps)
	tracker = VBoxContainer.new(); tracker.anchor_left = 1.0; tracker.anchor_right = 1.0; tracker.offset_left = -400; tracker.offset_right = -24
	tracker.offset_top = 22; tracker.add_theme_constant_override("separation", 4); tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(tracker)
	compass = _label("", 22, GOLD, 8); compass.anchor_left = 0.5; compass.anchor_right = 0.5; compass.offset_left = -300; compass.offset_right = 300
	compass.offset_top = 18; compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(compass)
	prompt = _label("", 22, INK, 8); prompt.anchor_left = 0.5; prompt.anchor_right = 0.5; prompt.anchor_top = 1.0; prompt.anchor_bottom = 1.0
	prompt.offset_left = -400; prompt.offset_right = 400; prompt.offset_top = -190; prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(prompt)
	hint = _label("ZQSD : se déplacer · Souris : caméra · Maj : sprint · Ctrl : marcher · Espace : sauter · E : parler · J : journal · Tab : quêtes · Échap : menu", 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.anchor_left = 0.1; hint.anchor_right = 0.9; hint.anchor_top = 1.0; hint.anchor_bottom = 1.0; hint.offset_top = -64; hint.offset_bottom = -16
	hud.add_child(hint)
	menu = _center_panel(460); menu.visible = false; add_child(menu)
	var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", 12); menu.add_child(mv)
	var mt := _label("Menu", 34, GOLD); mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; mv.add_child(mt)
	mv.add_child(_btn("Reprendre", func(): resume.emit(), 22, true))
	mv.add_child(_btn("Journal de quêtes (J)", func(): open_journal_req = true; resume.emit(), 20))
	mv.add_child(_btn("Réglages", func(): _show_settings(), 20))
	mv.add_child(_btn("Comment jouer", func(): _show_how(), 20))
	mv.add_child(_btn("Sauvegarder et quitter", func(): quit_requested.emit(), 20))

func start_game():
	hide_title()
	loading.visible = false
	hud.visible = true
	hint_t = 26.0

func set_stats(p: Partie):
	stats.text = "Niv. %d  ·  %s J  ·  %s, mage %s" % [p.lvl, _num(p.jw), p.name, _el_adj(p.element)]
	xpbar.max_value = p.need_xp(); xpbar.value = p.xp

func _el_adj(e: String) -> String:
	return {"feu": "de feu", "glace": "de glace", "foudre": "de foudre", "celeste": "céleste", "tenebres": "des ténèbres"}.get(e, "")

func _num(n: int) -> String:
	var s := str(n); var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out; s = s.substr(0, s.length() - 3)
	return s + out

func set_tracker(qs: Quests, hidden: bool):
	for c in tracker.get_children(): c.queue_free()
	if hidden: return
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
		v.add_child(_label("Ch. %d · %s" % [Quests.Q[main].ch, Quests.Q[main].t], 18, INK, 4))
		var o := _label(qs.step_text(main), 15, Color(0.88, 0.85, 0.78), 3); o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; o.custom_minimum_size = Vector2(330, 0); v.add_child(o)
	else:
		var nm := qs.next_main()
		if nm != "":
			v.add_child(_label(Quests.Q[nm].t, 18, INK, 4))
			var o := _label("Parle à %s (« ! » doré)" % Quests.NPCS[Quests.Q[nm].g].n, 15, Color(0.88, 0.85, 0.78), 3); o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; o.custom_minimum_size = Vector2(330, 0); v.add_child(o)
		else:
			v.add_child(_label("Chapitre terminé : la suite arrive bientôt !", 16, INK, 4))
	if side.size() > 0:
		v.add_child(_label("Quêtes secondaires", 15, Color(0.8, 0.86, 1.0), 4))
		for id in side.slice(0, 4):
			v.add_child(_label(Quests.Q[id].t, 16, INK, 3))
			var o := _label(qs.step_text(id), 14, Color(0.85, 0.83, 0.78), 3); o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; o.custom_minimum_size = Vector2(330, 0); v.add_child(o)
		if side.size() > 4: v.add_child(_label("+ %d autre(s) (J)" % (side.size() - 4), 14))

func toast(text: String, kind := ""):
	var big := kind in ["finie", "niveau", "quete"]
	var l := _label(text, 22 if big else 19, GOLD if big else INK, 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toasts.add_child(l)
	var tw := create_tween()
	tw.tween_interval(3.6); tw.tween_property(l, "modulate:a", 0.0, 0.8); tw.tween_callback(l.queue_free)

## ---------- dialogue ----------
func _build_dialogue():
	dlg = PanelContainer.new(); (dlg as PanelContainer).add_theme_stylebox_override("panel", _panel_style(0.9))
	dlg.anchor_left = 0.5; dlg.anchor_right = 0.5; dlg.anchor_top = 1.0; dlg.anchor_bottom = 1.0
	dlg.offset_left = -480; dlg.offset_right = 480; dlg.offset_top = -270; dlg.offset_bottom = -70
	dlg.visible = false; add_child(dlg)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); dlg.add_child(v)
	dlg_name = _label("", 24, GOLD, 6); v.add_child(dlg_name)
	dlg_text = RichTextLabel.new(); dlg_text.bbcode_enabled = false; dlg_text.fit_content = true; dlg_text.custom_minimum_size = Vector2(900, 70)
	dlg_text.add_theme_font_size_override("normal_font_size", 21); dlg_text.add_theme_color_override("default_color", INK)
	dlg_text.scroll_active = false
	v.add_child(dlg_text)
	dlg_choices = HBoxContainer.new(); dlg_choices.add_theme_constant_override("separation", 10); v.add_child(dlg_choices)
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
		dlg_choices.add_child(_btn(ch[0], func(): choice_made.emit(cid), 18, cid != ""))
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
		v.add_child(_label(("%s — parle à %s (« ! » doré)" % [Quests.Q[nm].t, Quests.NPCS[Quests.Q[nm].g].n]) if nm != "" else "Chapitre 1 terminé. La suite de l'histoire arrive dans les prochaines mises à jour.", 17))
	for id in main:
		v.add_child(_label("Chapitre %d · %s" % [Quests.Q[id].ch, Quests.Q[id].t], 18))
		v.add_child(_label("   " + qs.step_text(id), 16, Color(0.88, 0.85, 0.78)))
	v.add_child(_label("Quêtes secondaires en cours", 19, Color(0.8, 0.86, 1.0)))
	if side.is_empty(): v.add_child(_label("Aucune. Les habitants avec un « ! » argenté ont des missions pour toi.", 16))
	for id in side:
		v.add_child(_label(Quests.Q[id].t, 18))
		v.add_child(_label("   " + qs.step_text(id), 16, Color(0.88, 0.85, 0.78)))
	v.add_child(_label("Quêtes terminées : %d / %d" % [done, Quests.Q.size()], 16, Color(1, 1, 1, 0.65)))
	var inv := []
	for it in qs.P.items:
		inv.append("%d × %s" % [qs.P.items[it], Partie.ITEMS[it].n])
	v.add_child(_label("Sac : " + (", ".join(inv) if inv.size() > 0 else "vide"), 16, Color(1, 1, 1, 0.75)))
	v.add_child(_btn("Fermer (J)", func(): journal.queue_free(); journal = null, 18))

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
