class_name MenuMage extends PanelContainer
## Le menu du mage (touche I) : le sac (potions, éthers, vivres, à utiliser), l'équipement (bâton, tenue, bijou) et la
## fiche du personnage (niveau, PV, PM, attaque, magie, défense, joyaux, monstres vaincus, quêtes, équipe).

signal ferme
var jeu
var onglet := "sac"
var liste: VBoxContainer
var onglets: HBoxContainer

func construire(j) -> void:
	jeu = j
	add_theme_stylebox_override("panel", StyleUI.panneau())
	anchor_left = 0.5; anchor_right = 0.5; anchor_top = 0.5; anchor_bottom = 0.5
	offset_left = -420; offset_right = 420; offset_top = -310; offset_bottom = 310
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 10)
	add_child(vb)
	var tete := HBoxContainer.new()
	var t := StyleUI.titre(String(jeu.perso_actuel.get("nom", "Mage")), 28); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(t)
	var bx := StyleUI.bouton("✕", false, 18); bx.custom_minimum_size = Vector2(44, 40)
	bx.pressed.connect(func(): ferme.emit())
	tete.add_child(bx)
	vb.add_child(tete)
	onglets = HBoxContainer.new(); onglets.add_theme_constant_override("separation", 8)
	vb.add_child(onglets)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(780, 460)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	liste = VBoxContainer.new(); liste.add_theme_constant_override("separation", 6); liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(liste)
	vb.add_child(StyleUI.etiquette("I ou Échap : fermer", 14, StyleUI.TEXTE_DOUX))
	remplir()

func _H() -> Heros:
	return jeu.combat.heros

func _ligne(titre: String, sous: String, bouton := "", actif := true, fait := Callable()) -> void:
	var boite := PanelContainer.new()
	boite.add_theme_stylebox_override("panel", StyleUI.boite(Color(0.07, 0.06, 0.1, 0.85), Color(StyleUI.OR, 0.2), 1, 10, 12))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12)
	boite.add_child(h)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(StyleUI.etiquette(titre, 18, StyleUI.OR_CLAIR, "gras"))
	if sous != "": v.add_child(StyleUI.etiquette(sous, 14, StyleUI.TEXTE_DOUX))
	if bouton != "":
		var b := StyleUI.bouton(bouton, actif, 16); b.custom_minimum_size = Vector2(130, 40); b.disabled = not actif
		b.pressed.connect(func():
			fait.call()
			remplir())
		h.add_child(b)
	liste.add_child(boite)

func remplir() -> void:
	for x in liste.get_children(): x.queue_free()
	for x in onglets.get_children(): x.queue_free()
	for o in [["sac", "Sac"], ["equipement", "Équipement"], ["fiche", "Personnage"]]:
		var b := StyleUI.bouton(String(o[1]), onglet == String(o[0]), 16); b.custom_minimum_size = Vector2(150, 36)
		b.pressed.connect(func():
			onglet = String(o[0]); SonsMonde.ui("clic"); remplir())
		onglets.add_child(b)
	var H := _H()
	match onglet:
		"sac":
			var rien := true
			for id in ["potion", "hipot", "ether", "hiether", "pain", "eau", "plume"]:
				var n := int(H.objets.get(id, 0))
				if n <= 0: continue
				rien = false
				var o: Dictionary = Sorts.OBJETS[id]
				var effet := ("Rend %d PV" % int(o.pv)) if o.has("pv") else (("Rend %d PM" % int(o.pm)) if o.has("pm") else "Te relève tout seul si tu tombes")
				var utile := (o.has("pv") and H.pv < H.pv_max()) or (o.has("pm") and H.pm < H.pm_max())
				_ligne("%s × %d" % [String(o.n), n], effet, "Utiliser" if id != "plume" else "", utile, func():
					H.objets[id] = n - 1
					if o.has("pv"): H.soigner(float(o.pv))
					if o.has("pm"): H.rendre_pm(float(o.pm))
					SonsMonde.ui("valider"))
			if rien: liste.add_child(StyleUI.etiquette("Ton sac est vide. Les épiciers vendent des potions et des éthers.", 16, StyleUI.TEXTE_DOUX))
		"equipement":
			for slot in ["arme", "tenue", "bijou"]:
				var id := String(H.equipe.get(slot, ""))
				if id == "": _ligne("%s : rien" % Objets.TYPES[slot], "Les armuriers en vendent ; les coffres des donjons cachent des bijoux.")
				else: _ligne("%s : %s" % [Objets.TYPES[slot], String(Objets.EQUIPEMENTS[id].n)], Objets.description(id), "Ôter", true, func(): H.oter(slot))
			var autres := []
			for id in H.sac:
				if int(H.sac[id]) > 0 and not (id in H.equipe.values()): autres.append(id)
			if not autres.is_empty(): liste.add_child(StyleUI.etiquette("Dans ton sac", 18, StyleUI.OR, "cinzel"))
			for id in autres:
				var e: Dictionary = Objets.EQUIPEMENTS[id]
				_ligne("%s — %s" % [String(e.n), Objets.TYPES[String(e.type)]], Objets.description(id), "Porter", true, func(): H.equiper(id))
		"fiche":
			var el := String(Sorts.NOMS.get(H.element, H.element))
			_ligne("Mage de %s · niveau %d" % [el, H.niveau], "%d / %d points d'expérience" % [H.xp, Heros.xp_requise(H.niveau)])
			_ligne("PV %d / %d · PM %d / %d" % [ceili(H.pv), roundi(H.pv_max()), floori(H.pm), roundi(H.pm_max())], "Attaque %d · magie %d · défense %d" % [roundi(H.attaque()), roundi(H.magie()), roundi(H.defense())])
			var total := 0
			for k in H.vaincus: total += int(H.vaincus[k])
			_ligne("%d joyaux" % H.joyaux, "%d monstres vaincus" % total)
			var q = jeu.get("quetes")
			if q:
				var eq := ", ".join((q as Quetes).compagnons.map(func(x): return String(x).capitalize())) if not (q as Quetes).compagnons.is_empty() else "personne pour l'instant"
				_ligne("%d quêtes terminées sur %d" % [(q as Quetes).faites.size(), (q as Quetes).Q.size()], "Ton équipe : %s" % eq)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).physical_keycode
		if e.is_action_pressed("sac") or k == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			ferme.emit()
