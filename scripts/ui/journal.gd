class_name Journal extends PanelContainer
## Le journal des quêtes (touche J) : les quêtes en cours (la principale d'abord), leur objectif et leur récompense,
## un bouton pour suivre l'une d'elles ; les quêtes à prendre et qui les propose ; les quêtes terminées et l'équipe.

signal ferme
var quetes: Quetes
var liste: VBoxContainer

func construire(q: Quetes) -> void:
	quetes = q
	add_theme_stylebox_override("panel", StyleUI.panneau())
	anchor_left = 0.5; anchor_right = 0.5; anchor_top = 0.5; anchor_bottom = 0.5
	offset_left = -430; offset_right = 430; offset_top = -310; offset_bottom = 310
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 10)
	add_child(vb)
	var tete := HBoxContainer.new()
	var t := StyleUI.titre("Journal des quêtes", 30); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(t)
	var bx := StyleUI.bouton("✕", false, 18); bx.custom_minimum_size = Vector2(44, 40)
	bx.pressed.connect(func(): ferme.emit())
	tete.add_child(bx)
	vb.add_child(tete)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(800, 500)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	liste = VBoxContainer.new(); liste.add_theme_constant_override("separation", 8)
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(liste)
	vb.add_child(StyleUI.etiquette("J ou Échap : fermer", 14, StyleUI.TEXTE_DOUX))
	remplir()

func _section(t: String) -> void:
	var l := StyleUI.etiquette(t, 20, StyleUI.OR, "cinzel")
	liste.add_child(l)

func _ligne(texte: String, taille := 16, c := StyleUI.TEXTE) -> Label:
	var l := StyleUI.etiquette(texte, taille, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	return l

func remplir() -> void:
	for c in liste.get_children(): c.queue_free()
	var Q := quetes.Q
	_section("En cours")
	var a := quetes.actives()
	if a.is_empty(): liste.add_child(_ligne("Aucune quête en cours. Parle à ceux qui portent un « ! » doré.", 16, StyleUI.TEXTE_DOUX))
	for qid in a:
		var d: Dictionary = Q[qid]
		var boite := PanelContainer.new()
		boite.add_theme_stylebox_override("panel", StyleUI.boite(Color(0.07, 0.06, 0.1, 0.85), Color(StyleUI.OR, 0.6 if qid == quetes.suivie else 0.2), 1, 10, 12))
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12)
		boite.add_child(h)
		var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var genre := ("Quête principale · chapitre %d" % int(d.ch)) if int(d.get("main", 0)) == 1 else "Quête secondaire"
		v.add_child(_ligne("%s · niveau conseillé %d" % [genre, int(d.rl)], 13, StyleUI.TEXTE_DOUX))
		v.add_child(_ligne(String(d.t), 19, StyleUI.OR_CLAIR))
		v.add_child(_ligne(quetes.objectif(qid), 16))
		v.add_child(_ligne("Étape %d sur %d · récompense : %s" % [int(quetes.etat[qid].e) + 1, (d.steps as Array).size(), quetes.recompense(qid)], 13, StyleUI.TEXTE_DOUX))
		var b := StyleUI.bouton("Suivie ✓" if qid == quetes.suivie else "Suivre", qid == quetes.suivie, 16)
		b.custom_minimum_size = Vector2(120, 40)
		b.pressed.connect(func():
			quetes.suivie = qid
			SonsMonde.ui("valider")
			remplir())
		h.add_child(b)
		liste.add_child(boite)
	_section("À prendre")
	var dispo := []
	for qid in Q:
		if quetes.disponible(qid): dispo.append(qid)
	dispo.sort_custom(func(x, y): return [1 - int(Q[x].get("main", 0)), int(Q[x].rl)] < [1 - int(Q[y].get("main", 0)), int(Q[y].rl)])
	if dispo.is_empty(): liste.add_child(_ligne("Rien pour l'instant : termine tes quêtes en cours.", 16, StyleUI.TEXTE_DOUX))
	for qid in dispo.slice(0, 14):
		var d: Dictionary = Q[qid]
		var g: Dictionary = quetes.pnj.get(String(d.g), {})
		var ou := String(g.get("ville", ""))
		var l := WD.lieu(ou)
		var txt := "%s%s — auprès de %s%s · niveau %d" % ["★ " if int(d.get("main", 0)) == 1 else "", String(d.t), String(g.get("n", "?")),
			(" (%s)" % String(l.n)) if not l.is_empty() else "", int(d.rl)]
		liste.add_child(_ligne(txt, 15))
	if dispo.size() > 14: liste.add_child(_ligne("… et %d autres." % (dispo.size() - 14), 14, StyleUI.TEXTE_DOUX))
	_section("Terminées")
	var eq := ", ".join(quetes.compagnons.map(func(c): return String(c).capitalize())) if not quetes.compagnons.is_empty() else "personne pour l'instant"
	liste.add_child(_ligne("%d quêtes sur %d · éclats de lacrima : %d sur %d · ton équipe : %s" % [quetes.faites.size(), Q.size(), quetes.eclats_pris.size(), quetes.eclats.size(), eq], 15))

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).physical_keycode
		if e.is_action_pressed("journal") or k == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			ferme.emit()
