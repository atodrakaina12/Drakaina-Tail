class_name GameUI extends CanvasLayer
## Écran de chargement, choix du personnage, interface en jeu et menu Échap.

signal chosen(model: String)
signal quality_changed(q: int)
signal quit_requested

const GOLD := Color(0.93, 0.78, 0.42)
var loading: Control
var load_bar: ProgressBar
var load_label: Label
var select: Control
var hud: Control
var menu: Control
var clock: Label
var place: Label
var fps: Label
var hint: Label
var hint_t := 22.0
var sky: SkyCycle
var qbtns := []
var cur_quality := 2

func _panel_style(alpha := 0.82) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.05, 0.1, alpha)
	s.border_color = Color(GOLD, 0.7); s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.content_margin_left = 18; s.content_margin_right = 18; s.content_margin_top = 14; s.content_margin_bottom = 14
	return s

func _btn(text: String, cb: Callable, size := 22) -> Button:
	var b := Button.new(); b.text = text
	b.add_theme_font_size_override("font_size", size)
	var n := StyleBoxFlat.new(); n.bg_color = Color(0.16, 0.12, 0.22, 0.95); n.set_corner_radius_all(8)
	n.border_color = Color(GOLD, 0.55); n.set_border_width_all(1)
	n.content_margin_left = 16; n.content_margin_right = 16; n.content_margin_top = 8; n.content_margin_bottom = 8
	var h := n.duplicate(); h.bg_color = Color(0.3, 0.22, 0.4, 0.98); h.border_color = GOLD
	b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", h); b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
	b.pressed.connect(cb)
	return b

func _label(text: String, size: int, col := Color(0.98, 0.95, 0.88)) -> Label:
	var l := Label.new(); l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); l.add_theme_constant_override("outline_size", 6)
	return l

func _ready():
	layer = 10
	# --- chargement ---
	loading = ColorRect.new(); (loading as ColorRect).color = Color(0.04, 0.03, 0.07)
	loading.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(loading)
	var tex := TextureRect.new()
	if ResourceLoader.exists("res://assets/ui/titre.jpg"):
		tex.texture = load("res://assets/ui/titre.jpg")
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.set_anchors_preset(Control.PRESET_FULL_RECT); tex.modulate = Color(1, 1, 1, 0.55)
		loading.add_child(tex)
	var vb := VBoxContainer.new(); vb.set_anchors_preset(Control.PRESET_CENTER); vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.custom_minimum_size = Vector2(620, 220); vb.position = Vector2(-310, -40)
	loading.add_child(vb)
	var t := _label("DRAKAINA TAIL", 64, GOLD); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(t)
	var st := _label("Aperçu Godot · Magnélia", 22); st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(st)
	load_bar = ProgressBar.new(); load_bar.custom_minimum_size = Vector2(600, 18); load_bar.show_percentage = false
	var fb := StyleBoxFlat.new(); fb.bg_color = GOLD; fb.set_corner_radius_all(6)
	var bb := StyleBoxFlat.new(); bb.bg_color = Color(1, 1, 1, 0.12); bb.set_corner_radius_all(6)
	load_bar.add_theme_stylebox_override("fill", fb); load_bar.add_theme_stylebox_override("background", bb)
	vb.add_child(load_bar)
	load_label = _label("Préparation…", 18); load_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(load_label)
	# --- interface en jeu ---
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.visible = false
	add_child(hud)
	var tl := VBoxContainer.new(); tl.position = Vector2(24, 18); hud.add_child(tl)
	place = _label("Magnélia", 30, GOLD); tl.add_child(place)
	clock = _label("09:30", 20); tl.add_child(clock)
	fps = _label("", 16); fps.position = Vector2(24, 120); fps.visible = false; hud.add_child(fps)
	hint = _label("ZQSD / WASD : se déplacer   ·   Souris : caméra   ·   Maj : sprint   ·   Ctrl : marcher (V : bascule)\nEspace : sauter   ·   Molette : zoom   ·   Alt : souris libre   ·   Échap : menu   ·   F11 : plein écran", 17)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.anchor_left = 0.1; hint.anchor_right = 0.9; hint.anchor_top = 1.0; hint.anchor_bottom = 1.0
	hint.offset_top = -96; hint.offset_bottom = -20
	hud.add_child(hint)
	# --- menu Échap ---
	menu = PanelContainer.new(); (menu as PanelContainer).add_theme_stylebox_override("panel", _panel_style(0.9))
	menu.set_anchors_preset(Control.PRESET_CENTER); menu.custom_minimum_size = Vector2(460, 0); menu.position = Vector2(-230, -250)
	menu.visible = false; add_child(menu)
	var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", 12); menu.add_child(mv)
	var mt := _label("Menu", 34, GOLD); mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; mv.add_child(mt)
	mv.add_child(_btn("Reprendre", func(): toggle_menu(false)))
	mv.add_child(_label("Qualité graphique", 18))
	var qh := HBoxContainer.new(); qh.add_theme_constant_override("separation", 6); mv.add_child(qh)
	for i in 4:
		var qb := _btn(["Basse", "Moyenne", "Haute", "Ultra"][i], func(): _set_q(i), 17)
		qh.add_child(qb); qbtns.append(qb)
	mv.add_child(_label("Heure du jour", 18))
	var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 6); mv.add_child(th)
	for e in [["Matin", 8.0], ["Midi", 13.0], ["Soir", 18.6], ["Nuit", 23.0]]:
		var hr: float = e[1]
		th.add_child(_btn(e[0], func(): if sky: sky.hour = hr, 17))
	mv.add_child(_btn("Plein écran (F11)", func(): toggle_fullscreen()))
	mv.add_child(_label("Aperçu du passage à Godot : le monde, la ville et les déplacements.\nQuêtes, combats, comptes et amis arrivent dans les prochaines versions.", 15, Color(0.85, 0.82, 0.76)))
	mv.add_child(_btn("Quitter le jeu", func(): quit_requested.emit()))

func set_progress(step: String, f: float):
	load_label.text = step
	load_bar.value = f * 100.0

func show_select(models: Array):
	loading.visible = false
	select = PanelContainer.new(); (select as PanelContainer).add_theme_stylebox_override("panel", _panel_style(0.86))
	select.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); select.position = Vector2(-430, -250); select.custom_minimum_size = Vector2(860, 0)
	add_child(select)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); select.add_child(v)
	var t := _label("Choisis ton personnage", 32, GOLD); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 14); v.add_child(h)
	for m in models:
		var mm: Array = m
		h.add_child(_btn(mm[1], func(): select.queue_free(); chosen.emit(mm[0]), 24))
	var info := _label("Tu apparais sur la grande place de Magnélia, au pied de la guilde Drakaina.", 17, Color(0.88, 0.85, 0.78))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(info)

func start_game():
	if loading: loading.visible = false
	hud.visible = true
	_set_q_buttons()

func _set_q(i: int):
	cur_quality = i
	_set_q_buttons()
	quality_changed.emit(i)

func _set_q_buttons():
	for i in qbtns.size():
		(qbtns[i] as Button).modulate = Color(1, 0.9, 0.55) if i == cur_quality else Color(1, 1, 1)

func toggle_menu(open: bool):
	menu.visible = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED

func toggle_fullscreen():
	var m := DisplayServer.window_get_mode()
	if m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _process(delta: float) -> void:
	if sky:
		var h := int(sky.hour); var mi := int((sky.hour - h) * 60.0)
		clock.text = "%02d:%02d  ·  %s" % [h, mi, "Jour" if sky.night_factor() < 0.5 else "Nuit"]
	if fps.visible: fps.text = "%d i/s" % Engine.get_frames_per_second()
	if hud.visible and hint_t > 0.0:
		hint_t -= delta
		hint.modulate.a = clampf(hint_t / 3.0, 0.0, 1.0)
