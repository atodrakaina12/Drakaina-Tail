class_name BoiteDiscussion extends Control
## La discussion en bas à gauche (étape 17) : le canal général (avec les joueurs de toutes les versions), les messages
## privés entre amis et la discussion de chaque guilde. T ou Entrée : écrire ; Échap : fermer.

signal ferme
var S: Social
var C: Compte
var chan := "general"
var ouverte := false
var barre: Label
var cadre: PanelContainer
var puces: HBoxContainer
var liste: VBoxContainer
var defile: ScrollContainer
var saisie: LineEdit

func _init() -> void:
	anchor_top = 1.0; anchor_bottom = 1.0
	offset_left = 14; offset_right = 434; offset_top = -470; offset_bottom = -120
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre = StyleUI.etiquette("", 14, Color(0.95, 0.92, 1.0), "gras")
	barre.anchor_top = 1.0; barre.anchor_bottom = 1.0; barre.offset_top = -26; barre.offset_right = 420
	barre.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); barre.add_theme_constant_override("outline_size", 4)
	barre.clip_text = true
	add_child(barre)
	cadre = PanelContainer.new(); cadre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cadre.add_theme_stylebox_override("panel", StyleUI.boite(Color(0.035, 0.03, 0.055, 0.9), Color(StyleUI.OR, 0.5), 1, 12, 10))
	cadre.visible = false
	add_child(cadre)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); cadre.add_child(v)
	var tete := HBoxContainer.new()
	var ps := ScrollContainer.new(); ps.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ps.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ps.custom_minimum_size = Vector2(0, 34)
	puces = HBoxContainer.new(); puces.add_theme_constant_override("separation", 4); ps.add_child(puces)
	tete.add_child(ps)
	var bx := StyleUI.bouton("✕", false, 14); bx.custom_minimum_size = Vector2(34, 32)
	bx.pressed.connect(fermer)
	tete.add_child(bx)
	v.add_child(tete)
	defile = ScrollContainer.new(); defile.size_flags_vertical = Control.SIZE_EXPAND_FILL; defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(defile)
	liste = VBoxContainer.new(); liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL; liste.add_theme_constant_override("separation", 5)
	defile.add_child(liste)
	saisie = LineEdit.new(); saisie.placeholder_text = "Écris un message… (Entrée pour envoyer)"; saisie.max_length = 300
	saisie.custom_minimum_size = Vector2(0, 36)
	saisie.text_submitted.connect(_envoyer)
	v.add_child(saisie)
	visible = false

func setup(s: Social, c: Compte) -> void:
	S = s; C = c
	S.chat_changed.connect(func(ch: String): if ch == chan or not ouverte: maj())
	S.changed.connect(maj)
	C.session_changed.connect(maj)

func ouvrir(ch := "") -> void:
	if ch != "": chan = ch
	ouverte = true
	S.open_chan = chan; S.unread.erase(chan)
	cadre.visible = true; barre.visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not S.msgs.has(chan): S.history(chan)
	maj()
	saisie.grab_focus()

func fermer() -> void:
	ouverte = false
	S.open_chan = ""
	cadre.visible = false; barre.visible = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	saisie.release_focus()
	maj()
	ferme.emit()

func _envoyer(t: String) -> void:
	t = t.strip_edges()
	saisie.text = ""
	if t == "": fermer(); return
	await S.send_msg(chan, t)
	if ouverte: saisie.grab_focus()

func nom_canal(ch: String) -> String:
	if ch == "general": return "Général"
	if ch.begins_with("dm:"):
		var ids := ch.substr(3).split(":")
		var autre := ids[0] if ids[0] != S.me() else (ids[1] if ids.size() > 1 else "")
		return "@" + String(S.prof.get(autre, {"pseudo": "?"}).get("pseudo", "?"))
	if ch.begins_with("grp:"):
		for g in S.groups:
			if "grp:" + str(g.id) == ch: return "⚑ " + String(g.name)
		return "⚑ Guilde"
	return ch

func maj() -> void:
	if S == null: return
	visible = C != null and C.logged() and not C.offline
	if not visible: return
	var n := S.unread_total()
	var L: Array = S.msgs.get(chan, [])
	var dernier := ""
	if not L.is_empty():
		var m: Dictionary = L[-1]
		dernier = "%s : %s" % [String(S.prof.get(str(m.sender), {"pseudo": "?"}).get("pseudo", "?")), str(m.body)]
	barre.text = "T : discuter  ·  %s%s   %s" % [nom_canal(chan), (" (%d)" % n) if n > 0 else "", dernier]
	if not ouverte: return
	for c in puces.get_children(): c.queue_free()
	var canaux := ["general"]
	for k in S.msgs: if not canaux.has(k): canaux.append(k)
	for k in S.unread: if not canaux.has(k): canaux.append(k)
	for g in S.groups:
		var gk := "grp:" + str(g.id)
		if not canaux.has(gk): canaux.append(gk)
	if not canaux.has(chan): canaux.append(chan)
	for ch in canaux:
		var u := int(S.unread.get(ch, 0))
		var cc: String = ch
		var b := StyleUI.bouton(nom_canal(ch) + (" •%d" % u if u > 0 else ""), ch == chan, 13); b.custom_minimum_size = Vector2(0, 30)
		b.pressed.connect(func(): ouvrir(cc))
		puces.add_child(b)
	for c in liste.get_children(): c.queue_free()
	if L.is_empty(): liste.add_child(StyleUI.etiquette("Aucun message pour le moment. Dis bonjour !" if S.msgs.has(chan) else "Chargement…", 14, StyleUI.TEXTE_DOUX))
	for m in L:
		var p: Dictionary = S.prof.get(str(m.sender), {"pseudo": "?", "id": str(m.sender)})
		var moi: bool = str(m.sender) == S.me()
		if moi and not C.prof.is_empty(): p = C.prof
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0)
		v.add_child(StyleUI.etiquette(Social.name_of(p) + ("  (toi)" if moi else ""), 13, StyleUI.OR if not moi else Color(0.7, 0.9, 1.0), "gras"))
		var corps := StyleUI.etiquette(str(m.body), 14, Color(0.95, 0.93, 0.98))
		corps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; corps.custom_minimum_size = Vector2(380, 0)
		v.add_child(corps)
		liste.add_child(v)
	await get_tree().process_frame
	if is_instance_valid(defile): defile.scroll_vertical = int(defile.get_v_scroll_bar().max_value)

func _unhandled_input(e: InputEvent) -> void:
	if ouverte and e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		fermer()
