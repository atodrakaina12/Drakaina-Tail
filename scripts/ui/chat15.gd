class_name ChatBox extends Control
## Discussion en bas à gauche, comme dans la 1.5 : canal général, messages privés entre amis,
## groupes de discussion. T pour écrire, Échap pour fermer.

signal closed

var S: Social
var C: Compte
var chan := "general"
var opened := false
var bar: Button
var box: PanelContainer
var chips: HBoxContainer
var list: VBoxContainer
var scroll: ScrollContainer
var input: LineEdit

func _init():
	anchor_top = 1.0; anchor_bottom = 1.0
	offset_left = 14; offset_right = 404; offset_top = -420; offset_bottom = -70
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar = Button.new(); bar.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bar.anchor_top = 1.0; bar.anchor_bottom = 1.0; bar.offset_top = -34; bar.offset_right = 300
	bar.add_theme_font_override("font", T15.font("bold")); bar.add_theme_font_size_override("font_size", 13)
	bar.clip_text = true
	var n = T15.box(Color(0.16, 0.06, 0.19, 0.86), Color(T15.GOLD, 0.35), 12, 1, 10)
	var h = T15.box(Color(0.24, 0.09, 0.28, 0.95), Color(T15.GOLD, 0.7), 12, 1, 10)
	T15._btn_styles(bar, n, h, Color(0.95, 0.91, 1.0), T15.GOLD)
	bar.pressed.connect(func(): open_chan(chan))
	add_child(bar)
	box = PanelContainer.new(); box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_stylebox_override("panel", T15.box(Color(0.12, 0.05, 0.15, 0.94), Color(T15.GOLD, 0.55), 16, 1, 0))
	box.visible = false
	add_child(box)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); box.add_child(v)
	var head := HBoxContainer.new(); head.add_theme_constant_override("separation", 6)
	var hm := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]: hm.add_theme_constant_override("margin_" + k, 8)
	hm.add_child(head); v.add_child(hm)
	var cs := ScrollContainer.new(); cs.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cs.custom_minimum_size = Vector2(0, 34)
	head.add_child(cs)
	chips = HBoxContainer.new(); chips.add_theme_constant_override("separation", 6); cs.add_child(chips)
	head.add_child(T15.dark_btn("✕", func(): close(), 14, "bold"))
	v.add_child(T15.hsep())
	scroll = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lm := MarginContainer.new(); lm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in ["left", "right"]: lm.add_theme_constant_override("margin_" + k, 10)
	lm.add_child(scroll); v.add_child(lm)
	list = VBoxContainer.new(); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	var im := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]: im.add_theme_constant_override("margin_" + k, 8)
	v.add_child(im)
	var ih := HBoxContainer.new(); ih.add_theme_constant_override("separation", 6); im.add_child(ih)
	input = LineEdit.new(); input.placeholder_text = "Écris un message…"; input.max_length = 300; input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size = Vector2(0, 36)
	ih.add_child(input)
	input.text_submitted.connect(func(t): _send(t))
	ih.add_child(T15.gold_btn("➤", func(): _send(input.text), 14))
	visible = false

func is_open() -> bool:
	return opened

func setup(s: Social, c: Compte) -> void:
	S = s; C = c
	S.chat_changed.connect(_on_chat)
	S.changed.connect(refresh)
	C.session_changed.connect(refresh)

func _on_chat(ch: String) -> void:
	if ch == chan or not opened: refresh()

func open_chan(ch: String) -> void:
	chan = ch
	opened = true
	S.open_chan = ch
	S.unread.erase(ch)
	box.visible = true; bar.visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not S.msgs.has(ch): S.history(ch)
	refresh()
	input.grab_focus()

func close() -> void:
	opened = false
	S.open_chan = ""
	box.visible = false; bar.visible = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	input.release_focus()
	refresh()
	closed.emit()

func _send(t: String) -> void:
	t = t.strip_edges()
	if t == "": return
	input.text = ""
	await S.send_msg(chan, t)
	input.grab_focus()

func _chan_name(ch: String) -> String:
	if ch == "general": return "🌍 Général"
	if ch.begins_with("dm:"):
		var ids := ch.substr(3).split(":")
		var other := ids[0] if ids[0] != S.me() else (ids[1] if ids.size() > 1 else "")
		return "💬 " + str(S.prof.get(other, {"pseudo": "?"}).get("pseudo", "?"))
	if ch.begins_with("grp:"):
		for g in S.groups:
			if "grp:" + str(g.id) == ch: return "👥 " + str(g.name)
		return "👥 Groupe"
	return ch

func refresh() -> void:
	if S == null: return
	visible = C != null and C.logged() and not C.offline
	if not visible: return
	# barre repliée : dernier message et non lus
	var n = S.unread_total()
	var L: Array = S.msgs.get(chan, [])
	var lastm := ""
	if not L.is_empty():
		var m: Dictionary = L[-1]
		lastm = "%s : %s" % [str(S.prof.get(str(m.sender), {"pseudo": "?"}).get("pseudo", "?")), str(m.body)]
	bar.text = "💬 %s%s   %s" % [_chan_name(chan), (" (%d)" % n) if n > 0 else "", lastm]
	if not opened: return
	for c in chips.get_children(): c.queue_free()
	var chans := ["general"]
	for k in S.msgs:
		if not chans.has(k): chans.append(k)
	for k in S.unread:
		if not chans.has(k): chans.append(k)
	for g in S.groups:
		var gk := "grp:" + str(g.id)
		if not chans.has(gk): chans.append(gk)
	if not chans.has(chan): chans.append(chan)
	for ch in chans:
		var u := int(S.unread.get(ch, 0))
		var cc: String = ch
		chips.add_child(T15.chip(_chan_name(ch) + (" •%d" % u if u > 0 else ""), ch == chan, func(): open_chan(cc), 13))
	for c in list.get_children(): c.queue_free()
	if L.is_empty():
		list.add_child(T15.wrap("Aucun message pour le moment. Dis bonjour !" if S.msgs.has(chan) else "Chargement…", 14))
	for m in L:
		var p: Dictionary = S.prof.get(str(m.sender), {"pseudo": "?", "id": str(m.sender)})
		if str(m.sender) == S.me() and C and not C.prof.is_empty(): p = C.prof
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8)
		row.add_child(T15.avatar(str(p.get("pseudo", "?")), str(m.sender), 26))
		var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 0)
		var mine: bool = str(m.sender) == S.me()
		v.add_child(T15.label(Social.name_of(p) + ("  (toi)" if mine else ""), 13, "bold", T15.GOLD if not mine else Color(0.7, 0.9, 1.0)))
		var b = T15.wrap(str(m.body), 14, Color(0.95, 0.92, 1.0)); v.add_child(b)
		row.add_child(v)
		list.add_child(row)
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
