class_name GameMenu extends Control
## Menu du jeu en plein écran, comme dans la 1.4 / 1.5 : tableau du château en fond,
## barre de gauche (Aventure, Inventaire, Quêtes, Carte, Amis, Compte, Classement, Sauvegarde,
## Réglages, Reprendre, Quitter) et une page à droite.

signal resume
signal quit
signal open_map
signal settings
signal use_item(id: String)
signal mount_request(kind: String)
signal save_now
signal save_export
signal save_import(text: String)
signal save_delete
signal cloud_restore
signal join_friend(id: String)
signal chat_open(chan: String)

const PAGES := [["aventure", "🏠", "Aventure"], ["inventaire", "🎒", "Inventaire"], ["quetes", "📜", "Quêtes"],
	["carte", "🗺️", "Carte"], ["amis", "🤝", "Amis"], ["compte", "👤", "Compte"], ["classement", "🏅", "Classement"],
	["sauvegarde", "💾", "Sauvegarde"], ["reglages", "⚙️", "Réglages"]]
const FILTERS := [["tout", "Tout"], ["soins", "Soins"], ["food", "Nourriture"], ["drink", "Boissons"], ["quete", "Objets clés"]]
const SEASONS := ["Printemps", "Été", "Automne", "Hiver"]

var P: Partie
var quests: Quests
var C: Compte
var S: Social
var sky: SkyCycle
var place_func: Callable
var page := "aventure"
var inv_tab := 0
var inv_filter := "tout"
var inv_sel := ""
var soc_tab := "amis"
var acc_mode := "login"
var acc_msg := ""
var acc_busy := false
var ranking := []
var confirm_del := ""
var hotbar_ref: Array = []
var title_lbl: Label
var content: VBoxContainer
var scroll: ScrollContainer
var side_btns := {}
var _refresh_queued := false

func _init():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = T15.make_theme()
	var bg := TextureRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists("res://assets/ui/titre.jpg"): bg.texture = load("res://assets/ui/titre.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(0.02, 0.03, 0.1, 0.92), Color(0.03, 0.05, 0.14, 0.7), Color(0.03, 0.05, 0.14, 0.35)])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(1, 0)
	var shade := TextureRect.new(); shade.texture = gt; shade.set_anchors_preset(Control.PRESET_FULL_RECT); shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(shade)
	var row := HBoxContainer.new(); row.set_anchors_preset(Control.PRESET_FULL_RECT); row.add_theme_constant_override("separation", 0)
	add_child(row)
	# barre de gauche
	var side := PanelContainer.new(); side.custom_minimum_size = Vector2(290, 0)
	var ss := T15.box(Color(0.02, 0.03, 0.09, 0.9), Color(0, 0, 0, 0), 0, 0, 0)
	ss.border_color = Color(T15.GOLD, 0.35); ss.border_width_right = 1
	side.add_theme_stylebox_override("panel", ss)
	row.add_child(side)
	var sv := VBoxContainer.new(); sv.add_theme_constant_override("separation", 2); side.add_child(sv)
	var head := MarginContainer.new()
	for k in ["left", "right"]: head.add_theme_constant_override("margin_" + k, 22)
	head.add_theme_constant_override("margin_top", 18); head.add_theme_constant_override("margin_bottom", 12)
	sv.add_child(head)
	var hv := VBoxContainer.new(); hv.add_theme_constant_override("separation", 0); head.add_child(hv)
	hv.add_child(T15.label("DRAKAINA TAIL", 27, "black", T15.GOLD))
	hv.add_child(T15.caps("La légende des fées-dragons", 11, Color(0.9, 0.88, 0.8)))
	for p in PAGES:
		var b := Button.new(); b.text = "  %s   %s" % [p[1], String(p[2]).to_upper()]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override("font", T15.font("caps")); b.add_theme_font_size_override("font_size", 16)
		var pid: String = p[0]
		b.pressed.connect(func(): _click(); go(pid))
		sv.add_child(b)
		side_btns[pid] = b
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; sv.add_child(sp)
	var bm := MarginContainer.new()
	for k in ["left", "right"]: bm.add_theme_constant_override("margin_" + k, 16)
	bm.add_theme_constant_override("margin_bottom", 16)
	sv.add_child(bm)
	var bv := VBoxContainer.new(); bv.add_theme_constant_override("separation", 8); bm.add_child(bv)
	var rb := T15.gold_btn("▶   REPRENDRE", func(): _click(); resume.emit(), 16); rb.custom_minimum_size = Vector2(0, 42); bv.add_child(rb)
	var qb := T15.red_btn("🚪   QUITTER", func(): _click(); quit.emit(), 15); qb.custom_minimum_size = Vector2(0, 38); bv.add_child(qb)
	# page
	var pm := MarginContainer.new(); pm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pm.add_theme_constant_override("margin_left", 34); pm.add_theme_constant_override("margin_right", 34)
	pm.add_theme_constant_override("margin_top", 20); pm.add_theme_constant_override("margin_bottom", 16)
	row.add_child(pm)
	var pv := VBoxContainer.new(); pv.add_theme_constant_override("separation", 10); pm.add_child(pv)
	title_lbl = T15.label("AVENTURE", 40, "title", T15.GOLD)
	title_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6)); title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	pv.add_child(title_lbl)
	pv.add_child(T15.hsep())
	scroll = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(scroll)
	content = VBoxContainer.new(); content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)
	visible = false

func _click():
	var s: Sound = get_tree().get_first_node_in_group("son") as Sound
	if s: s.sfx_play("clic", -10.0)

func open(p := "") -> void:
	if p != "": page = p
	if get_parent(): get_parent().move_child(self, -1)
	visible = true
	go(page)

func go(p: String) -> void:
	if p == "carte":
		open_map.emit(); return
	if p == "reglages":
		settings.emit(); return
	page = p
	if p == "classement" and C and C.logged(): _load_ranking()
	if p == "amis" and S and S.started:
		S.load_friends(); S.load_groups()
	refresh()

func refresh() -> void:
	if not visible: return
	for k in side_btns:
		var b: Button = side_btns[k]
		var on: bool = k == page
		var n := T15.box(Color(1, 1, 1, 0.1) if on else Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 16)
		n.content_margin_left = 18; n.content_margin_top = 7; n.content_margin_bottom = 7
		if on: n.border_color = T15.GOLD; n.border_width_left = 3
		var h := T15.box(Color(1, 1, 1, 0.07), Color(0, 0, 0, 0), 0, 0, 16); h.content_margin_left = 18; h.content_margin_top = 7; h.content_margin_bottom = 7
		T15._btn_styles(b, n, h if not on else n, T15.GOLD if on else T15.INK, T15.GOLD)
	for c in content.get_children(): c.queue_free()
	for p in PAGES:
		if p[0] == page: title_lbl.text = String(p[2]).to_upper()
	match page:
		"aventure": _p_aventure()
		"inventaire": _p_inventaire()
		"quetes": _p_quetes()
		"amis": _p_amis()
		"compte": _p_compte()
		"classement": _p_classement()
		"sauvegarde": _p_sauvegarde()

## à appeler quand les données changent (amis, chat, partie…)
func soft_refresh() -> void:
	if not visible or _refresh_queued: return
	_refresh_queued = true
	await get_tree().process_frame
	_refresh_queued = false
	if page in ["amis", "compte", "classement", "aventure"]: refresh()

func _grid(cols: int) -> GridContainer:
	var g := GridContainer.new(); g.columns = cols
	g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 12)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g

func _stat(label: String, value: String, col := T15.INK) -> Control:
	var c := T15.card(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.custom_minimum_size = Vector2(0, 70)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 2); c.add_child(v)
	v.add_child(T15.caps(label, 12))
	v.add_child(T15.label(value, 22, "bold", col))
	return c

func days() -> int:
	return int(P.playtime / 1440.0) if P else 0

func season_text() -> String:
	var d := days() % 28
	return "%s · jour %d/7" % [SEASONS[d / 7], d % 7 + 1]

func hour_text() -> String:
	var h := sky.hour if sky else 9.5
	return "%02d:%02d" % [int(h), int((h - int(h)) * 60.0)]

## ---------- Aventure ----------
func _p_aventure() -> void:
	if P == null: return
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 16); content.add_child(top)
	var el: Dictionary = Partie.ELEMENTS.get(P.element, {"name": "Feu", "col": Color.ORANGE})
	top.add_child(T15.avatar(P.name, P.name + P.element, 64))
	var tv := VBoxContainer.new(); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(tv)
	tv.add_child(T15.label(P.name, 24, "bold", T15.GOLD))
	tv.add_child(T15.label("Mage élémentaire · magie %s · niveau %d" % [String(el.name).to_lower(), P.lvl], 16, "body", T15.DIM))
	var xb := T15.bar(T15.GOLD, 300, 8); xb.max_value = P.need_xp(); xb.value = P.xp; tv.add_child(xb)
	tv.add_child(T15.label("XP %d / %d" % [P.xp, P.need_xp()], 14, "body", T15.DIM))
	var done := 0
	for id in Quests.Q:
		if quests and quests.done(id): done += 1
	var g := _grid(4); content.add_child(g)
	g.add_child(_stat("Joyaux", _num(P.jw), Color(0.75, 0.92, 1.0)))
	g.add_child(_stat("Quêtes", "%d / %d" % [done, Quests.Q.size()]))
	g.add_child(_stat("Montures", "%d / %d" % [P.mounts.size(), (WD.d.mounts as Dictionary).size()]))
	g.add_child(_stat("Lieux découverts", str(P.visited.size())))
	g.add_child(_stat("Lieu", place_func.call() if place_func.is_valid() else "Fiora"))
	g.add_child(_stat("Météo", "Ciel dégagé" if sky == null or sky.night_factor() < 0.5 else "Nuit claire"))
	g.add_child(_stat("Heure", hour_text()))
	g.add_child(_stat("Saison", season_text()))
	var nb := HBoxContainer.new(); nb.add_theme_constant_override("separation", 14); content.add_child(nb)
	for r in [["🍖 Faim", P.faim, Color(0.95, 0.62, 0.25)], ["💧 Soif", P.soif, Color(0.35, 0.72, 1.0)]]:
		nb.add_child(T15.label(r[0], 17, "bold"))
		var b := T15.bar(r[2], 220, 9); b.value = float(r[1]); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; nb.add_child(b)
	content.add_child(T15.section("Équipe"))
	var team := HFlowContainer.new(); team.add_theme_constant_override("h_separation", 12); team.add_theme_constant_override("v_separation", 12)
	content.add_child(team)
	team.add_child(_member_card(P.name, P.name + P.element, "Mage élémentaire", [P.hp, P.max_hp()], [P.mp, P.max_mp()], P.lvl))
	if S and S.in_party():
		for id in S.party.members:
			if id == S.me(): continue
			var gh: Dictionary = S.ghosts.get(id, {})
			var pr: Dictionary = S.prof.get(id, {})
			team.add_child(_member_card(Social.name_of(pr), id, "Membre du groupe" + (" · chef" if S.party.leader == id else ""), gh.get("hp", [0, 0]), gh.get("mp", [0, 0]), int(gh.get("lv", pr.get("lvl", 1)))))
	content.add_child(T15.section("Utiliser un objet"))
	var ug := _grid(4); content.add_child(ug)
	var shown := 0
	for id in ["potion", "hipot", "ether", "hiether", "pain", "eau", "jus", "pomme", "ragout", "lait"]:
		if P.count(id) <= 0 or shown >= 8: continue
		shown += 1
		var it: Dictionary = Partie.ITEMS.get(id, {"n": id, "d": ""})
		var c := T15.card(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ug.add_child(c)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); c.add_child(h)
		h.add_child(T15.label(T15.icon(id), 24))
		var iv := VBoxContainer.new(); iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(iv)
		iv.add_child(T15.label("%s ×%d" % [it.n, P.count(id)], 16, "bold"))
		iv.add_child(T15.wrap(String(it.get("d", "")), 13))
		var iid: String = id
		h.add_child(T15.dark_btn("Utiliser", func(): use_item.emit(iid); refresh(), 13))
	if shown == 0: content.add_child(T15.wrap("Ton sac ne contient aucun objet utilisable.", 16))
	content.add_child(T15.section("Sac"))
	var sb := T15.dark_btn("🎒  Ouvrir l'inventaire (I)", func(): go("inventaire"), 15)
	sb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(sb)

func _member_card(nm: String, id: String, sub: String, hp, mp, lv: int) -> Control:
	var c := T15.card(); c.custom_minimum_size = Vector2(330, 0)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); c.add_child(h)
	h.add_child(T15.avatar(nm, id, 44))
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 3); h.add_child(v)
	v.add_child(T15.label("%s  · niv. %d" % [nm, lv], 15, "bold"))
	v.add_child(T15.label(sub, 13, "body", T15.DIM))
	for r in [[hp, T15.RED, "PV"], [mp, T15.BLUE, "PM"]]:
		var a: Array = r[0] if r[0] is Array else [0, 0]
		var b := T15.bar(r[1], 230, 12); b.max_value = maxf(1.0, float(a[1]) if a.size() > 1 else 1.0); b.value = float(a[0]) if a.size() > 0 else 0.0
		v.add_child(b)
	return c

static func _num(n: int) -> String:
	var s := str(absi(n)); var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out; s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

## ---------- Inventaire ----------
func _cat(id: String) -> String:
	var it: Dictionary = Partie.ITEMS.get(id, {})
	var c := String(it.get("cat", ""))
	if c == "": return "soins"
	return c

func _p_inventaire() -> void:
	if P == null: return
	var tabs := HBoxContainer.new(); tabs.add_theme_constant_override("separation", 8); content.add_child(tabs)
	var names := ["🎒 Objets", "🐎 Montures", "⚔️ Équipement"]
	for i in 3:
		var ii := i
		tabs.add_child(T15.tab(names[i], inv_tab == i, func(): inv_tab = ii; refresh()))
	var st := HBoxContainer.new(); st.add_theme_constant_override("separation", 18); content.add_child(st)
	st.add_child(T15.label("💎 %s Joyaux" % _num(P.jw), 17, "bold", Color(0.75, 0.92, 1.0)))
	st.add_child(T15.label("🍖 %d %%" % int(P.faim), 17, "bold", Color(1.0, 0.78, 0.55)))
	st.add_child(T15.label("💧 %d %%" % int(P.soif), 17, "bold", Color(0.6, 0.85, 1.0)))
	if inv_tab == 1: _inv_mounts(); return
	if inv_tab == 2: _inv_gear(); return
	var g := P.gear_info()
	var wc := T15.card(Color(0.2, 0.08, 0.3, 0.8), Color(0.75, 0.5, 1.0, 0.45)); content.add_child(wc)
	var wh := HBoxContainer.new(); wh.add_theme_constant_override("separation", 12); wc.add_child(wh)
	wh.add_child(T15.label("🔮", 30))
	var wv := VBoxContainer.new(); wh.add_child(wv)
	wv.add_child(T15.caps("Arme de classe · Mage élémentaire", 11))
	wv.add_child(T15.label(String(g.arme), 19, "bold", T15.GOLD))
	wv.add_child(T15.label("Portée dans le dos", 13, "body", T15.DIM))
	var ch := HFlowContainer.new(); ch.add_theme_constant_override("h_separation", 8); content.add_child(ch)
	for f in FILTERS:
		var fid: String = f[0]
		ch.add_child(T15.chip(f[1], inv_filter == fid, func(): inv_filter = fid; refresh()))
	var keys := P.items.keys()
	keys.sort_custom(func(a, b): return String(Partie.ITEMS.get(a, {"n": a}).n) < String(Partie.ITEMS.get(b, {"n": b}).n))
	var grid := HFlowContainer.new(); grid.add_theme_constant_override("h_separation", 12); grid.add_theme_constant_override("v_separation", 12)
	content.add_child(grid)
	var any := false
	for id in keys:
		if P.count(id) <= 0: continue
		if inv_filter != "tout" and _cat(id) != inv_filter: continue
		any = true
		var it: Dictionary = Partie.ITEMS.get(id, {"n": id, "d": ""})
		var b := Button.new(); b.custom_minimum_size = Vector2(150, 128)
		var on: bool = id == inv_sel
		var n := T15.box(Color(1, 1, 1, 0.1) if on else Color(0.05, 0.07, 0.16, 0.78), T15.GOLD if on else Color(1, 1, 1, 0.22), 12, 2 if on else 1, 10)
		var hv := T15.box(Color(1, 1, 1, 0.12), Color(T15.GOLD, 0.8), 12, 1, 10)
		T15._btn_styles(b, n, hv, T15.INK, T15.INK)
		var iid: String = id
		b.pressed.connect(func(): inv_sel = iid if inv_sel != iid else ""; refresh())
		var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 2)
		b.add_child(v)
		for l in [T15.label(T15.icon(id), 30), T15.label(String(it.n), 14, "bold"), T15.label("× %d" % P.count(id), 13, "body", T15.DIM)]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)
		grid.add_child(b)
	if not any: content.add_child(T15.wrap("Rien dans cette catégorie.", 16))
	if inv_sel != "" and P.count(inv_sel) > 0:
		var it: Dictionary = Partie.ITEMS.get(inv_sel, {"n": inv_sel, "d": ""})
		var dc := T15.card(); content.add_child(dc)
		var dh := HBoxContainer.new(); dh.add_theme_constant_override("separation", 12); dc.add_child(dh)
		dh.add_child(T15.label(T15.icon(inv_sel), 32))
		var dv := VBoxContainer.new(); dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; dh.add_child(dv)
		dv.add_child(T15.label(String(it.n), 19, "bold", T15.GOLD))
		dv.add_child(T15.wrap(String(it.get("d", "")), 15))
		var sid := inv_sel
		if _cat(sid) != "quete" and sid != "plume":
			dh.add_child(T15.gold_btn("Utiliser", func(): use_item.emit(sid); refresh(), 14))
			var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 4); dv.add_child(hb)
			hb.add_child(T15.label("Raccourci :", 14, "body", T15.DIM))
			for k in 4:
				var kk := k
				hb.add_child(T15.chip(str(k + 1), hotbar_ref.size() > k and hotbar_ref[k] == sid, func(): _set_hot(kk, sid), 14))
	# rappel de la barre de raccourcis
	var hl := HFlowContainer.new(); hl.add_theme_constant_override("h_separation", 16); content.add_child(hl)
	for k in hotbar_ref.size():
		var hid: String = hotbar_ref[k]
		if hid == "": continue
		hl.add_child(T15.label("%d  %s %s" % [k + 1, T15.icon(hid), Partie.ITEMS.get(hid, {"n": hid}).n], 14, "body", T15.DIM))

func _set_hot(k: int, id: String) -> void:
	while hotbar_ref.size() < 4: hotbar_ref.append("")
	for i in 4:
		if hotbar_ref[i] == id: hotbar_ref[i] = ""
	hotbar_ref[k] = id
	if P: P.hotbar = hotbar_ref
	refresh()

func _inv_mounts() -> void:
	for k in WD.d.mounts:
		var m: Dictionary = WD.d.mounts[k]
		var owned: bool = P.mounts.has(k)
		var c := T15.card(Color(0.06, 0.08, 0.17, 0.82) if owned else Color(0.03, 0.04, 0.08, 0.6)); content.add_child(c)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); c.add_child(h)
		h.add_child(T15.label("🐎" if k == "cheval" else ("🐺" if k == "loup" else "🐾"), 30))
		var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
		v.add_child(T15.label(String(m.n) + ("   ✦ active" if k == P.mount else ""), 18, "bold", T15.GOLD if k == P.mount else T15.INK))
		v.add_child(T15.wrap("%s · vitesse ×%.2f" % [m.get("d", ""), float(m.get("sp", 1.75))], 14))
		var kk: String = k
		if owned:
			h.add_child(T15.gold_btn("Siffler (X)", func(): mount_request.emit(kk), 14))
		else:
			var where := String(m.get("shop", ""))
			h.add_child(T15.label("Écurie : " + (WD.town_by_id[where].n if WD.town_by_id.has(where) else "?"), 14, "body", T15.DIM))

func _inv_gear() -> void:
	var g := P.gear_info()
	var c := T15.card(); content.add_child(c)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); c.add_child(v)
	v.add_child(T15.label("🪄  Arme : " + String(g.arme), 19, "bold"))
	v.add_child(T15.label("🧥  Tenue : " + String(g.tenue), 19, "bold"))
	v.add_child(T15.label("Attaque +%d  ·  Défense +%d  ·  PV +%d" % [int(g.a), int(g.d), int(g.hp)], 16, "body", T15.DIM))
	v.add_child(T15.label("PV max %d  ·  PM max %d  ·  Niveau %d (%d / %d XP)" % [P.max_hp(), P.max_mp(), P.lvl, P.xp, P.need_xp()], 16, "body", T15.DIM))
	content.add_child(T15.wrap("Les armuriers des villes vendent de meilleures armes et tenues.", 15))

## ---------- Quêtes ----------
func _p_quetes() -> void:
	if quests == null: return
	var main := []; var side := []; var done := []
	for id in Quests.Q:
		if quests.active(id):
			if Quests.Q[id].main: main.append(id)
			else: side.append(id)
		elif quests.done(id): done.append(id)
	content.add_child(T15.section("Quête principale"))
	if main.is_empty():
		var nm := quests.next_main()
		var c := T15.card(); content.add_child(c)
		c.add_child(T15.wrap(("%s : parle à %s (« ! » doré)" % [Quests.Q[nm].t, quests.npc_name(Quests.Q[nm].g)]) if nm != "" else "Chapitre 1 terminé. La suite de l'histoire arrive dans les prochaines mises à jour.", 16, T15.INK))
	for id in main: content.add_child(_quest_card(id, "Chapitre %d · %s" % [Quests.Q[id].ch, Quests.Q[id].t], true))
	content.add_child(T15.section("Quêtes secondaires"))
	if side.is_empty(): content.add_child(T15.wrap("Aucune en cours. Les habitants avec un « ! » argenté ont des missions pour toi.", 16))
	for id in side: content.add_child(_quest_card(id, Quests.Q[id].t, false))
	content.add_child(T15.section("Terminées · %d / %d" % [done.size(), Quests.Q.size()]))
	var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 8); fl.add_theme_constant_override("v_separation", 8); content.add_child(fl)
	for id in done: fl.add_child(T15.chip("✔ " + String(Quests.Q[id].t), false, func(): pass, 14, "body"))

func _quest_card(id: String, t: String, main: bool) -> Control:
	var c := T15.card(Color(0.1, 0.07, 0.02, 0.8) if main else T15.CARD, Color(T15.GOLD, 0.5) if main else T15.LINE);
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 4); c.add_child(v)
	v.add_child(T15.caps("Quête principale" if main else "Quête secondaire", 11, T15.GOLD if main else T15.DIM))
	v.add_child(T15.label(t, 19, "bold"))
	v.add_child(T15.wrap(quests.step_text(id), 15, T15.INK))
	return c

## ---------- Amis (social) ----------
func _need_login(text: String) -> bool:
	if C and C.logged() and not C.offline: return false
	var c := T15.card(); content.add_child(c)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); c.add_child(v)
	v.add_child(T15.wrap(text if not (C and C.offline) else "Mode hors ligne : le serveur du jeu est injoignable pour le moment.", 17, T15.INK))
	var b := T15.gold_btn("Se connecter", func(): go("compte"), 15); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(b)
	return true

func _p_amis() -> void:
	if _need_login("Connecte-toi à ton compte Drakaina Tail pour retrouver tes amis, discuter et jouer en groupe."): return
	var head := HBoxContainer.new(); head.add_theme_constant_override("separation", 10); content.add_child(head)
	head.add_child(T15.avatar(str(C.prof.get("pseudo", "?")), C.uid(), 40))
	var hv := VBoxContainer.new(); hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(hv)
	hv.add_child(T15.label(C.tag_text(), 20, "bold", T15.GOLD))
	hv.add_child(T15.label("Donne ce pseudo complet à tes amis pour qu'ils t'ajoutent.", 14, "body", T15.DIM))
	head.add_child(T15.dark_btn("📋 Copier", func(): DisplayServer.clipboard_set(C.tag_text()); _toast("Pseudo copié : " + C.tag_text()), 13))
	var tabs := HBoxContainer.new(); tabs.add_theme_constant_override("separation", 6); content.add_child(tabs)
	var nreq := S.req_in.size()
	for t in [["amis", "Amis (%d)" % S.friends.size()], ["groupe", "Groupe"], ["demandes", "Demandes" + (" (%d)" % nreq if nreq else "")], ["ajouter", "Ajouter"], ["discussions", "Discussions"]]:
		var tid: String = t[0]
		tabs.add_child(T15.chip(t[1], soc_tab == tid, func(): soc_tab = tid; refresh(), 15))
	match soc_tab:
		"amis": _soc_amis()
		"groupe": _soc_groupe()
		"demandes": _soc_demandes()
		"ajouter": _soc_ajouter()
		"discussions": _soc_discussions()

func _person_row(p: Dictionary, sub: String) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
	var id := str(p.get("id", ""))
	var av := T15.avatar(str(p.get("pseudo", "?")), id, 38); h.add_child(av)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 0); h.add_child(v)
	var on := S.is_online(p)
	v.add_child(T15.label(("🟢 " if on else "⚪ ") + Social.name_of(p), 17, "bold"))
	v.add_child(T15.label(sub, 13, "body", T15.DIM))
	return h

func _soc_amis() -> void:
	content.add_child(T15.caps("Mes amis · %d" % S.friends.size(), 13, T15.GOLD))
	if S.friends.is_empty():
		content.add_child(T15.wrap("Tu n'as pas encore d'amis. Ajoute-les avec leur pseudo complet (par exemple Lyra#4821).", 16))
		var b := T15.gold_btn("Ajouter un ami", func(): soc_tab = "ajouter"; refresh(), 14); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		content.add_child(b)
		return
	var list := S.friends.duplicate()
	list.sort_custom(func(a, b): return int(S.is_online(a.p)) > int(S.is_online(b.p)))
	for e in list:
		var p: Dictionary = e.p
		var id := str(p.get("id", ""))
		var c := T15.card(); content.add_child(c)
		var on := S.is_online(p)
		var gh: Dictionary = S.ghosts.get(id, {})
		var where := ""
		if not gh.is_empty() and S.now() - float(gh.t) < 15.0:
			where = " · " + WD.place_name(float(gh.x), float(gh.z))
		var h := _person_row(p, ("En ligne" if on else "Hors ligne") + " · niv. %d" % int(gh.get("lv", p.get("lvl", 1))) + where)
		c.add_child(h)
		h.add_child(T15.dark_btn("💬", func(): chat_open.emit(S.dm_chan(id)), 15, "body"))
		if on:
			h.add_child(T15.dark_btn("👥 Inviter", func(): S.invite(id), 13))
			h.add_child(T15.gold_btn("Rejoindre", func(): join_friend.emit(id), 13))
		var fid = e.f.id
		var key := "f%s" % str(fid)
		h.add_child(T15.red_btn("Sûr ?" if confirm_del == key else "✕", func(): _del_friend(key, fid), 13))

func _del_friend(key: String, fid) -> void:
	if confirm_del != key:
		confirm_del = key; refresh(); return
	confirm_del = ""
	await S.remove(fid)
	refresh()

func _soc_groupe() -> void:
	if not S.in_party():
		content.add_child(T15.wrap("Tu n'es dans aucun groupe. Invite un ami en ligne depuis l'onglet Amis (👥 Inviter), ou utilise « Rejoindre » pour aller jouer à côté de lui. Un groupe compte jusqu'à 6 joueurs.", 16))
		return
	content.add_child(T15.caps("Mon groupe · %d / 6" % (S.party.members as Array).size(), 13, T15.GOLD))
	for id in S.party.members:
		var p: Dictionary = S.prof.get(id, {"id": id, "pseudo": "?"})
		if id == S.me(): p = C.prof.duplicate(); p["id"] = id
		var c := T15.card(); content.add_child(c)
		var lead: bool = S.party.leader == id
		var h := _person_row(p, ("👑 Chef du groupe" if lead else "Membre") + (" · toi" if id == S.me() else ""))
		c.add_child(h)
		if S.is_leader() and id != S.me():
			var mid: String = id
			h.add_child(T15.dark_btn("👑 Chef", func(): S.promote(mid), 13))
			h.add_child(T15.red_btn("Expulser", func(): S.kick(mid), 13))
	var b := T15.red_btn("Quitter le groupe", func(): S.leave_party(), 14); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(b)

func _soc_demandes() -> void:
	content.add_child(T15.caps("Reçues · %d" % S.req_in.size(), 13, T15.GOLD))
	if S.req_in.is_empty(): content.add_child(T15.wrap("Aucune demande reçue.", 15))
	for e in S.req_in:
		var c := T15.card(); content.add_child(c)
		var h := _person_row(e.p, "veut devenir ton ami")
		c.add_child(h)
		var fid = e.f.id
		h.add_child(T15.gold_btn("Accepter", func(): S.accept(fid), 13))
		h.add_child(T15.dark_btn("Refuser", func(): S.remove(fid), 13))
	content.add_child(T15.caps("Envoyées · %d" % S.req_out.size(), 13, T15.GOLD))
	if S.req_out.is_empty(): content.add_child(T15.wrap("Aucune demande en attente.", 15))
	for e in S.req_out:
		var c := T15.card(); content.add_child(c)
		var h := _person_row(e.p, "en attente de réponse")
		c.add_child(h)
		var fid = e.f.id
		h.add_child(T15.dark_btn("Annuler", func(): S.remove(fid), 13))

func _soc_ajouter() -> void:
	var c := T15.card(); content.add_child(c)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); c.add_child(v)
	v.add_child(T15.label("Ajouter un ami", 19, "bold", T15.GOLD))
	v.add_child(T15.wrap("Écris son pseudo complet avec son numéro, par exemple Lyra#4821.", 15))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h)
	var le := LineEdit.new(); le.placeholder_text = "Pseudo#1234"; le.custom_minimum_size = Vector2(300, 40); le.max_length = 24
	h.add_child(le)
	var msg := T15.wrap(acc_msg, 15, Color(1.0, 0.75, 0.6)); v.add_child(msg)
	var send := func():
		var r := await S.add_friend(le.text)
		if r == "": le.text = ""; msg.text = ""
		else: msg.text = r
	h.add_child(T15.gold_btn("Envoyer", send, 14))
	le.text_submitted.connect(func(_t): send.call())
	v.add_child(T15.hsep())
	v.add_child(T15.label("Ton pseudo : " + C.tag_text(), 16, "bold"))

func _soc_discussions() -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); content.add_child(h)
	h.add_child(T15.dark_btn("🌍 Discussion générale", func(): chat_open.emit("general"), 14, "body"))
	var c := T15.card(); content.add_child(c)
	var cv := HBoxContainer.new(); cv.add_theme_constant_override("separation", 8); c.add_child(cv)
	var le := LineEdit.new(); le.placeholder_text = "Nom du nouveau groupe de discussion"; le.custom_minimum_size = Vector2(320, 38); le.max_length = 40
	cv.add_child(le)
	cv.add_child(T15.gold_btn("Créer", func(): await S.create_group(le.text); refresh(), 14))
	if S.groups.is_empty(): content.add_child(T15.wrap("Aucun groupe de discussion. Crée-en un pour parler avec plusieurs amis à la fois.", 15))
	for g in S.groups:
		var gc := T15.card(); content.add_child(gc)
		var gv := VBoxContainer.new(); gv.add_theme_constant_override("separation", 6); gc.add_child(gv)
		var gh := HBoxContainer.new(); gh.add_theme_constant_override("separation", 8); gv.add_child(gh)
		var mem: Array = g.get("group_members", [])
		var t := T15.label("💬 %s  ·  %d membre%s" % [g.name, mem.size(), "s" if mem.size() > 1 else ""], 17, "bold")
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gh.add_child(t)
		var gid = g.id; var gd: Dictionary = g
		gh.add_child(T15.dark_btn("Ouvrir", func(): chat_open.emit("grp:" + str(gid)), 13))
		gh.add_child(T15.red_btn("Supprimer" if str(g.owner) == S.me() else "Quitter", func(): await S.leave_group(gd); refresh(), 13))
		if str(g.owner) == S.me():
			var ah := HFlowContainer.new(); ah.add_theme_constant_override("h_separation", 6); gv.add_child(ah)
			ah.add_child(T15.label("Ajouter :", 14, "body", T15.DIM))
			var ids := []
			for m in mem: ids.append(str(m.user_id))
			for e in S.friends:
				var fid := str(e.p.get("id", ""))
				if ids.has(fid): continue
				ah.add_child(T15.chip("+ " + str(e.p.get("pseudo", "?")), false, func(): await S.group_add(gid, fid); refresh(), 13, "body"))

## ---------- Compte ----------
func _p_compte() -> void:
	if C == null: return
	if C.logged():
		var c := T15.card(); content.add_child(c)
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); c.add_child(v)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
		h.add_child(T15.avatar(str(C.prof.get("pseudo", "?")), C.uid(), 52))
		var hv := VBoxContainer.new(); h.add_child(hv)
		hv.add_child(T15.label(("Hors ligne · " if C.offline else "Connecté : ") + C.tag_text(), 20, "bold", T15.GOLD))
		hv.add_child(T15.label(str((C.s.get("user", {}) as Dictionary).get("email", "")), 15, "body", T15.DIM))
		var cs := {"": "Sauvegarde en ligne : elle sera envoyée à ta prochaine sauvegarde.", "ok": "Sauvegarde en ligne : à jour ✔", "envoi": "Sauvegarde en ligne : envoi…", "erreur": "Sauvegarde en ligne : échec de l'envoi, nouvel essai plus tard."}
		v.add_child(T15.label(cs.get(C.cloud, ""), 15, "body", T15.INK))
		var bh := HFlowContainer.new(); bh.add_theme_constant_override("h_separation", 8); bh.add_theme_constant_override("v_separation", 8); v.add_child(bh)
		bh.add_child(T15.gold_btn("☁ Envoyer ma partie maintenant", func(): save_now.emit(), 13))
		bh.add_child(T15.dark_btn("⬇ Reprendre la partie en ligne", func(): cloud_restore.emit(), 13))
		bh.add_child(T15.red_btn("Se déconnecter", func(): C.logout(); refresh(), 13))
		content.add_child(T15.wrap("Ton compte est le même que dans la version 1.5 : tes amis, tes discussions et ton classement sont partagés. La partie de la version Godot est gardée à part dans ta sauvegarde en ligne, sans effacer celle de la 1.5.", 15))
		return
	var tabs := HBoxContainer.new(); tabs.add_theme_constant_override("separation", 8); content.add_child(tabs)
	tabs.add_child(T15.tab("Connexion", acc_mode == "login", func(): acc_mode = "login"; acc_msg = ""; refresh()))
	tabs.add_child(T15.tab("Créer un compte", acc_mode == "signup", func(): acc_mode = "signup"; acc_msg = ""; refresh()))
	var c := T15.card(); c.custom_minimum_size = Vector2(520, 0); c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; content.add_child(c)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); c.add_child(v)
	var ps := LineEdit.new(); ps.placeholder_text = "Pseudo (3 à 16 lettres ou chiffres)"; ps.max_length = 16
	var mail := LineEdit.new(); mail.placeholder_text = "E-mail"; mail.text = C.last_mail()
	var pw := LineEdit.new(); pw.placeholder_text = "Mot de passe"; pw.secret = true
	for le in [ps, mail, pw]: (le as LineEdit).custom_minimum_size = Vector2(0, 42)
	if acc_mode == "forgot":
		v.add_child(T15.label("Mot de passe oublié", 19, "bold", T15.GOLD))
		v.add_child(T15.wrap("Écris l'e-mail de ton compte : tu recevras un lien pour choisir un nouveau mot de passe.", 15))
		v.add_child(mail)
	else:
		if acc_mode == "signup": v.add_child(T15.caps("Pseudo", 12)); v.add_child(ps)
		v.add_child(T15.caps("E-mail", 12)); v.add_child(mail)
		v.add_child(T15.caps("Mot de passe", 12)); v.add_child(pw)
	var keep := CheckBox.new(); keep.text = "Rester connecté sur ce PC"; keep.button_pressed = C.keep
	if acc_mode != "forgot": v.add_child(keep)
	var msg := T15.wrap(acc_msg, 15, Color(1.0, 0.78, 0.6)); v.add_child(msg)
	var label: String = {"login": "SE CONNECTER", "signup": "CRÉER MON COMPTE", "forgot": "ENVOYER LE LIEN"}[acc_mode]
	var go_btn := T15.gold_btn(label, func(): _acc_submit(ps.text, mail.text, pw.text, keep.button_pressed), 15)
	go_btn.custom_minimum_size = Vector2(0, 44); go_btn.disabled = acc_busy
	v.add_child(go_btn)
	pw.text_submitted.connect(func(_t): _acc_submit(ps.text, mail.text, pw.text, keep.button_pressed))
	var links := HBoxContainer.new(); links.add_theme_constant_override("separation", 12); v.add_child(links)
	if acc_mode == "login": links.add_child(T15.dark_btn("Mot de passe oublié ?", func(): acc_mode = "forgot"; acc_msg = ""; refresh(), 13, "body"))
	else: links.add_child(T15.dark_btn("← Retour à la connexion", func(): acc_mode = "login"; acc_msg = ""; refresh(), 13, "body"))
	content.add_child(T15.wrap("Le même compte que dans la version 1.5 du jeu. Sans compte, tu peux jouer hors ligne : ta partie reste sur ce PC.", 14))

func _acc_submit(ps: String, mail: String, pw: String, keep: bool) -> void:
	if acc_busy: return
	if mail.strip_edges() == "": acc_msg = "Écris ton e-mail."; refresh(); return
	acc_busy = true; acc_msg = "Connexion au serveur du jeu…"; refresh()
	var r := ""
	match acc_mode:
		"login": r = await C.login(mail, pw, keep)
		"signup": r = await C.signup(ps, mail, pw, keep)
		"forgot":
			r = await C.forgot(mail)
			if r == "": r = "OKMAIL"
	acc_busy = false
	if r == "CONFIRM": acc_mode = "login"; acc_msg = "Compte créé ! Confirme ton e-mail (regarde ta boîte mail et les spams), puis connecte-toi."
	elif r == "OKMAIL": acc_mode = "login"; acc_msg = "Si un compte existe avec cet e-mail, tu vas recevoir un lien pour changer ton mot de passe."
	else: acc_msg = r
	refresh()

## ---------- Classement ----------
func _load_ranking() -> void:
	ranking = await C.leaderboard()
	if page == "classement": refresh()

func _p_classement() -> void:
	if _need_login("Connecte-toi pour voir le classement des mages de Fiora."): return
	content.add_child(T15.caps("Les 50 mages de plus haut niveau", 13, T15.GOLD))
	if ranking.is_empty(): content.add_child(T15.wrap("Chargement…", 15)); return
	var i := 0
	for p in ranking:
		i += 1
		var me: bool = str(p.get("id", "")) == C.uid()
		var c := T15.card(Color(0.25, 0.18, 0.05, 0.85) if me else T15.CARD, Color(T15.GOLD, 0.7) if me else T15.LINE, 10, 10)
		content.add_child(c)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); c.add_child(h)
		var medal: String = ["🥇", "🥈", "🥉"][i - 1] if i <= 3 else "%d." % i
		var rk := T15.label(medal, 18, "bold", T15.GOLD); rk.custom_minimum_size = Vector2(44, 0); h.add_child(rk)
		h.add_child(T15.avatar(str(p.get("pseudo", "?")), str(p.get("id", "")), 32))
		var n := T15.label(Social.name_of(p), 17, "bold"); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(n)
		h.add_child(T15.label("Niv. %d" % int(p.get("lvl", 1)), 17, "bold", Color(0.75, 0.92, 1.0)))

## ---------- Sauvegarde ----------
func _p_sauvegarde() -> void:
	if P == null: return
	var c := T15.card(); content.add_child(c)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); c.add_child(v)
	v.add_child(T15.label("%s · niveau %d" % [P.name, P.lvl], 20, "bold", T15.GOLD))
	var mins := int(P.playtime / 60.0)
	v.add_child(T15.label("Temps de jeu : %d h %02d · %s" % [mins / 60, mins % 60, season_text()], 15, "body", T15.DIM))
	v.add_child(T15.label("La partie se sauvegarde toute seule (quêtes, achats, voyages, en quittant).", 15, "body", T15.DIM))
	if C and C.logged(): v.add_child(T15.label("☁ Liée au compte " + C.tag_text(), 15, "body", T15.INK))
	var bh := HFlowContainer.new(); bh.add_theme_constant_override("h_separation", 8); bh.add_theme_constant_override("v_separation", 8); content.add_child(bh)
	bh.add_child(T15.gold_btn("💾 Sauvegarder maintenant", func(): save_now.emit(); _toast("Partie sauvegardée."), 14))
	bh.add_child(T15.dark_btn("📤 Exporter (copier)", func(): save_export.emit(), 14))
	var imp := LineEdit.new(); imp.placeholder_text = "Colle ici une sauvegarde exportée"; imp.custom_minimum_size = Vector2(320, 40)
	content.add_child(imp)
	var ih := HBoxContainer.new(); ih.add_theme_constant_override("separation", 8); content.add_child(ih)
	ih.add_child(T15.dark_btn("📥 Importer", func(): if imp.text.strip_edges() != "": save_import.emit(imp.text), 14))
	ih.add_child(T15.red_btn("Sûr ? Tout sera effacé" if confirm_del == "save" else "🗑 Effacer la partie", func(): _del_save(), 14))

func _del_save() -> void:
	if confirm_del != "save":
		confirm_del = "save"; refresh(); return
	confirm_del = ""
	save_delete.emit()

func _toast(t: String) -> void:
	var ui = get_parent()
	if ui and ui.has_method("toast"): ui.toast(t, "gold")
