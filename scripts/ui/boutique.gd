class_name Boutique extends PanelContainer
## Une boutique (étape 16) : l'épicier (objets), l'armurier (équipement du rang de la ville) ou le cocher (voyages).
## Onglet « Vendre » : on revend ce qu'on porte dans son sac (la moitié du prix). Échap ou ✕ : fermer.

signal ferme
var jeu
var c: Dictionary
var type := ""
var onglet := "acheter"
var liste: VBoxContainer
var bourse: Label
var onglets: HBoxContainer

func construire(j, commerce: Dictionary, sorte: String) -> void:
	jeu = j; c = commerce; type = sorte
	add_theme_stylebox_override("panel", StyleUI.panneau())
	anchor_left = 0.5; anchor_right = 0.5; anchor_top = 0.5; anchor_bottom = 0.5
	offset_left = -400; offset_right = 400; offset_top = -300; offset_bottom = 300
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 10)
	add_child(vb)
	var tete := HBoxContainer.new()
	var t := StyleUI.titre(String(c.get("n", "Boutique")), 26); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(t)
	bourse = StyleUI.etiquette("", 20, Color(0.7, 1.0, 0.92), "gras")
	tete.add_child(bourse)
	var bx := StyleUI.bouton("✕", false, 18); bx.custom_minimum_size = Vector2(44, 40)
	bx.pressed.connect(func(): ferme.emit())
	tete.add_child(bx)
	vb.add_child(tete)
	onglets = HBoxContainer.new(); onglets.add_theme_constant_override("separation", 8)
	vb.add_child(onglets)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(760, 440)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	liste = VBoxContainer.new(); liste.add_theme_constant_override("separation", 6); liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(liste)
	remplir()

func _H() -> Heros:
	return jeu.combat.heros

func _ligne(titre: String, sous: String, bouton: String, actif: bool, fait: Callable) -> void:
	var boite := PanelContainer.new()
	boite.add_theme_stylebox_override("panel", StyleUI.boite(Color(0.07, 0.06, 0.1, 0.85), Color(StyleUI.OR, 0.2), 1, 10, 12))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12)
	boite.add_child(h)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(StyleUI.etiquette(titre, 18, StyleUI.OR_CLAIR, "gras"))
	if sous != "": v.add_child(StyleUI.etiquette(sous, 14, StyleUI.TEXTE_DOUX))
	var b := StyleUI.bouton(bouton, actif, 16); b.custom_minimum_size = Vector2(150, 40); b.disabled = not actif
	b.pressed.connect(func():
		fait.call()
		remplir())
	h.add_child(b)
	liste.add_child(boite)

func remplir() -> void:
	for x in liste.get_children(): x.queue_free()
	for x in onglets.get_children(): x.queue_free()
	var H := _H()
	bourse.text = "◆ %d joyaux  " % H.joyaux
	if type != "voyage":
		for o in [["acheter", "Acheter"], ["vendre", "Vendre"]]:
			var b := StyleUI.bouton(String(o[1]), onglet == String(o[0]), 16); b.custom_minimum_size = Vector2(130, 36)
			b.pressed.connect(func():
				onglet = String(o[0])
				SonsMonde.ui("clic")
				remplir())
			onglets.add_child(b)
	if type == "voyage":
		var ici: Vector3 = jeu.player.global_position
		for g in jeu.commerces.gares():
			var l := WD.lieu(String(g.ville))
			if l.is_empty() or Vector2((g.pos as Vector3).x - ici.x, (g.pos as Vector3).z - ici.z).length() < 300.0: continue
			var prix: int = jeu.commerces.prix_voyage(ici, g)
			var km := Vector2((g.pos as Vector3).x - ici.x, (g.pos as Vector3).z - ici.z).length() / 1000.0
			_ligne(String(l.n), "%.1f km · %d joyaux" % [km, prix], "Partir", H.joyaux >= prix, func():
				H.joyaux -= prix; H.change.emit()
				ferme.emit()
				jeu._fondu()
				jeu.teleport((g.pos as Vector3).x + 3.0, (g.pos as Vector3).z + 3.0)
				jeu._toast("Le coche te dépose à %s." % String(l.n)))
		return
	if onglet == "vendre":
		var rien := true
		for id in H.objets:
			if int(H.objets[id]) <= 0 or not Commerces.VIVRES.has(id): continue
			rien = false
			var prix := int(Commerces.VIVRES[id]) / 2
			_ligne(String(Sorts.OBJETS[id].n), "Tu en as %d · revente %d joyaux" % [int(H.objets[id]), prix], "Vendre", true, func():
				H.objets[id] = int(H.objets[id]) - 1; H.joyaux += prix; H.change.emit(); SonsMonde.ui("valider"))
		for id in H.sac:
			if int(H.sac[id]) <= 0: continue
			var porte: bool = id in H.equipe.values()
			rien = false
			var e: Dictionary = Objets.EQUIPEMENTS[id]
			var prix2 := int(e.prix) / 2
			_ligne(String(e.n), "%s%s · revente %d joyaux" % [Objets.description(id), "  (porté)" if porte else "", prix2], "Vendre", not porte, func():
				H.sac[id] = int(H.sac[id]) - 1; H.joyaux += prix2; H.change.emit(); SonsMonde.ui("valider"))
		if rien: liste.add_child(StyleUI.etiquette("Rien à vendre.", 16, StyleUI.TEXTE_DOUX))
		return
	if type == "objets":
		for id in ["potion", "ether", "hipot", "hiether", "plume", "pain", "eau"]:
			var o: Dictionary = Sorts.OBJETS[id]
			var prix := int(Commerces.VIVRES[id])
			var effet := ("Rend %d PV" % int(o.pv)) if o.has("pv") else (("Rend %d PM" % int(o.pm)) if o.has("pm") else "Te relève si tu tombes")
			_ligne("%s — %d joyaux" % [String(o.n), prix], "%s · tu en as %d" % [effet, int(H.objets.get(id, 0))], "Acheter", H.joyaux >= prix, func():
				H.joyaux -= prix; H.objets[id] = int(H.objets.get(id, 0)) + 1; H.change.emit(); SonsMonde.ui("valider"))
	else:
		var rang := int(c.get("rang", 1))
		var ids := []
		for id in Objets.EQUIPEMENTS:
			var e: Dictionary = Objets.EQUIPEMENTS[id]
			if int(e.rang) <= rang and (String(e.type) != "bijou" or int(e.rang) <= rang - 1): ids.append(id)
		ids.sort_custom(func(a, b): return [Objets.EQUIPEMENTS[a].type, int(Objets.EQUIPEMENTS[a].rang)] < [Objets.EQUIPEMENTS[b].type, int(Objets.EQUIPEMENTS[b].rang)])
		for id in ids:
			var e: Dictionary = Objets.EQUIPEMENTS[id]
			var a_deja := int(H.sac.get(id, 0)) > 0
			var porte: bool = id in H.equipe.values()
			var t := "%s — %s" % [String(e.n), Objets.TYPES[String(e.type)]]
			if porte: _ligne(t, Objets.description(id), "Porté ✓", false, func(): pass)
			elif a_deja: _ligne(t, Objets.description(id), "Porter", true, func(): H.equiper(id); SonsMonde.ui("valider"))
			else:
				var prix := int(e.prix)
				_ligne(t + " — %d joyaux" % prix, Objets.description(id), "Acheter et porter", H.joyaux >= prix, func():
					H.joyaux -= prix; H.sac[id] = 1; H.equiper(id); SonsMonde.ui("valider"))

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		ferme.emit()
