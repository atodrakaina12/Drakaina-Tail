class_name MenuSocial extends PanelContainer
## Le menu des amis (touche O, étape 17) : le compte, les amis (Pseudo#1234, en ligne ou non, demandes), le groupe
## de jeu (jusqu'à 6, un chef), les guildes (des groupes de discussion à soi) et le classement des mages.

signal ferme
var jeu
var S: Social
var C: Compte
var onglet := "amis"
var corps: VBoxContainer
var onglets: HBoxContainer

func construire(j, depart := "amis") -> void:
	jeu = j; S = jeu.social; C = jeu.compte; onglet = depart
	add_theme_stylebox_override("panel", StyleUI.panneau())
	anchor_left = 0.5; anchor_right = 0.5; anchor_top = 0.5; anchor_bottom = 0.5
	offset_left = -430; offset_right = 430; offset_top = -320; offset_bottom = 320
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 10)
	add_child(vb)
	var tete := HBoxContainer.new()
	var t := StyleUI.titre("Amis et guildes", 28); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(t)
	var bx := StyleUI.bouton("✕", false, 18); bx.custom_minimum_size = Vector2(44, 40)
	bx.pressed.connect(func(): ferme.emit())
	tete.add_child(bx)
	vb.add_child(tete)
	onglets = HBoxContainer.new(); onglets.add_theme_constant_override("separation", 6)
	vb.add_child(onglets)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(800, 480)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	corps = VBoxContainer.new(); corps.add_theme_constant_override("separation", 8); corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(corps)
	vb.add_child(StyleUI.etiquette("O ou Échap : fermer  ·  T : discuter", 14, StyleUI.TEXTE_DOUX))
	S.changed.connect(_maj); S.party_changed.connect(_maj); C.session_changed.connect(_maj)
	remplir()

func _maj() -> void:
	if is_inside_tree() and onglet != "compte": remplir()

func _section(t: String) -> void:
	corps.add_child(StyleUI.etiquette(t, 19, StyleUI.OR, "cinzel"))

func _texte(t: String, c := StyleUI.TEXTE_DOUX) -> void:
	var l := StyleUI.etiquette(t, 15, c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size = Vector2(760, 0)
	corps.add_child(l)

func _personne(titre: String, sous: String, boutons: Array, point := Color(0, 0, 0, 0)) -> void:
	var boite := PanelContainer.new()
	boite.add_theme_stylebox_override("panel", StyleUI.boite(Color(0.07, 0.06, 0.1, 0.85), Color(StyleUI.OR, 0.2), 1, 10, 10))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
	boite.add_child(h)
	if point.a > 0.0:
		var pt := ColorRect.new(); pt.color = point; pt.custom_minimum_size = Vector2(10, 10); pt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pt)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(StyleUI.etiquette(titre, 17, StyleUI.OR_CLAIR, "gras"))
	if sous != "": v.add_child(StyleUI.etiquette(sous, 13, StyleUI.TEXTE_DOUX))
	for b in boutons:
		var bt := StyleUI.bouton(String(b[0]), bool(b[2]) if b.size() > 2 else false, 14); bt.custom_minimum_size = Vector2(110, 36)
		var f: Callable = b[1]
		bt.pressed.connect(func(): SonsMonde.ui("clic"); f.call())
		h.add_child(bt)
	corps.add_child(boite)

func remplir() -> void:
	for c in corps.get_children(): c.queue_free()
	for c in onglets.get_children(): c.queue_free()
	for o in [["compte", "Compte"], ["amis", "Amis"], ["groupe", "Groupe"], ["guildes", "Guildes"], ["classement", "Classement"]]:
		var b := StyleUI.bouton(String(o[1]), onglet == String(o[0]), 15); b.custom_minimum_size = Vector2(150, 36)
		b.pressed.connect(func(): onglet = String(o[0]); SonsMonde.ui("clic"); remplir())
		onglets.add_child(b)
	if onglet == "compte":
		var p := PanneauCompte.new(); corps.add_child(p); p.construire(jeu)
		p.reprendre.connect(func(partie: Dictionary): jeu.reprendre_en_ligne(partie))
		return
	if not C.logged():
		_texte("Connecte-toi à ton compte Drakaina Tail (onglet « Compte ») pour retrouver tes amis, discuter et jouer en groupe.", StyleUI.TEXTE)
		return
	if C.offline:
		_texte("Le serveur du jeu est injoignable pour le moment : tes amis et la discussion reviendront dès que la connexion sera rétablie.", StyleUI.TEXTE)
		return
	match onglet:
		"amis": _amis()
		"groupe": _groupe()
		"guildes": _guildes()
		"classement": _classement()

func _amis() -> void:
	_section("Ajouter un ami")
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8)
	var champ := LineEdit.new(); champ.placeholder_text = "Pseudo#1234"; champ.custom_minimum_size = Vector2(300, 38)
	h.add_child(champ)
	var msg := StyleUI.etiquette("", 14, Color(1.0, 0.8, 0.6))
	var b := StyleUI.bouton("Ajouter", true, 15); b.custom_minimum_size = Vector2(120, 38)
	b.pressed.connect(func():
		var r: String = await S.add_friend(champ.text)
		if is_instance_valid(msg): msg.text = r if r != "" else "Demande envoyée !")
	h.add_child(b); h.add_child(msg)
	corps.add_child(h)
	_texte("Ton pseudo à donner à tes amis : %s" % C.tag_text(), StyleUI.OR_CLAIR)
	if not S.req_in.is_empty():
		_section("Demandes reçues")
		for e in S.req_in:
			var fid = e.f.id
			_personne(Social.name_of(e.p), "veut être ton ami", [["Accepter", func(): S.accept(fid), true], ["Refuser", func(): S.remove(fid)]])
	if not S.req_out.is_empty():
		_section("Demandes envoyées")
		for e in S.req_out:
			var fid2 = e.f.id
			_personne(Social.name_of(e.p), "en attente de réponse", [["Annuler", func(): S.remove(fid2)]])
	_section("Tes amis (%d)" % S.friends.size())
	if S.friends.is_empty(): _texte("Pas encore d'amis : ajoute-les avec leur Pseudo#1234.")
	for e in S.friends:
		var p: Dictionary = e.p
		var id := String(p.get("id", ""))
		var en_ligne := S.is_online(p)
		var g: Dictionary = S.ghosts.get(id, {})
		var ou := ""
		if en_ligne: ou = "en ligne" + ("  ·  dans cette version" if String(g.get("monde", "")) == "refonte" else "  ·  dans une autre version")
		else: ou = "hors ligne"
		var bt := [["Discuter", func(): jeu.ouvrir_discussion(S.dm_chan(id))]]
		if en_ligne: bt.append(["Inviter", func(): S.invite(id)])
		if en_ligne and String(g.get("monde", "")) == "refonte": bt.append(["Rejoindre", func(): jeu.rejoindre_ami(id)])
		var fid3 = e.f.id
		bt.append(["Retirer", func(): S.remove(fid3)])
		_personne(Social.name_of(p), "niveau %d · %s" % [int(p.get("lvl", 1)), ou], bt, Color(0.35, 0.9, 0.45) if en_ligne else Color(0.45, 0.45, 0.5))

func _groupe() -> void:
	if not S.invites_got.is_empty():
		_section("Invitations")
		for from in S.invites_got:
			var f := String(from)
			_personne(Social.name_of(S.prof.get(f, {})), "t'invite dans son groupe", [["Accepter", func(): S.answer_invite(f, true), true], ["Refuser", func(): S.answer_invite(f, false)]])
	_section("Ton groupe")
	var membres: Array = S.party.members
	if membres.size() <= 1:
		_texte("Tu joues seul. Invite des amis en ligne (onglet « Amis ») : jusqu'à %d mages par groupe." % Social.MAX_PARTY)
		return
	for id in membres:
		var i := String(id)
		var p: Dictionary = C.prof if i == S.me() else S.prof.get(i, {"pseudo": "?"})
		var chef := i == String(S.party.leader)
		var bt := []
		if S.is_leader() and i != S.me(): bt = [["Chef", func(): S.promote(i)], ["Exclure", func(): S.kick(i)]]
		_personne(Social.name_of(p) + ("  ♛" if chef else "") + ("  (toi)" if i == S.me() else ""), "niveau %d" % int(p.get("lvl", 1)), bt)
	var q := StyleUI.bouton("Quitter le groupe", false, 15); q.custom_minimum_size = Vector2(200, 40)
	q.pressed.connect(func(): S.leave_party())
	corps.add_child(q)

func _guildes() -> void:
	_section("Fonder une guilde")
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8)
	var champ := LineEdit.new(); champ.placeholder_text = "Nom de la guilde"; champ.custom_minimum_size = Vector2(320, 38); champ.max_length = 40
	h.add_child(champ)
	var b := StyleUI.bouton("Fonder", true, 15); b.custom_minimum_size = Vector2(120, 38)
	b.pressed.connect(func(): S.create_group(champ.text))
	h.add_child(b)
	corps.add_child(h)
	_section("Tes guildes (%d)" % S.groups.size())
	if S.groups.is_empty(): _texte("Une guilde, c'est un groupe d'amis avec sa propre discussion. Fondes-en une et ajoutes-y tes amis.")
	for g in S.groups:
		var gg: Dictionary = g
		var membres: Array = gg.get("group_members", [])
		var noms := []
		for m in membres: noms.append(String(S.prof.get(String(m.user_id), {"pseudo": "?"}).get("pseudo", "?")))
		var bt := [["Discuter", func(): jeu.ouvrir_discussion("grp:" + str(gg.id))], ["Quitter", func(): S.leave_group(gg)]]
		_personne(String(gg.get("name", "Guilde")) + ("  ♛" if String(gg.get("owner", "")) == S.me() else ""), "%d membre%s : %s" % [membres.size(), "s" if membres.size() > 1 else "", ", ".join(noms)], bt)
		if String(gg.get("owner", "")) == S.me() and not S.friends.is_empty():
			var ajout := HBoxContainer.new(); ajout.add_theme_constant_override("separation", 6)
			var choix := OptionButton.new(); choix.custom_minimum_size = Vector2(260, 34)
			var ids := []
			for e in S.friends:
				choix.add_item(Social.name_of(e.p)); ids.append(String(e.p.get("id", "")))
			ajout.add_child(choix)
			var ba := StyleUI.bouton("Ajouter à la guilde", false, 14); ba.custom_minimum_size = Vector2(190, 34)
			ba.pressed.connect(func(): if choix.selected >= 0: S.group_add(gg.id, String(ids[choix.selected])))
			ajout.add_child(ba)
			corps.add_child(ajout)

func _classement() -> void:
	_section("Les mages les plus forts")
	var L: Array = await C.leaderboard()
	if not is_inside_tree() or onglet != "classement": return
	var k := 0
	for p in L:
		k += 1
		_texte("%d.  %s  —  niveau %d" % [k, Social.name_of(p), int(p.get("lvl", 1))], StyleUI.OR_CLAIR if String(p.get("id", "")) == S.me() else StyleUI.TEXTE)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).physical_keycode
		var champ := get_viewport().gui_get_focus_owner() is LineEdit
		if k == KEY_ESCAPE or (e.is_action_pressed("social") and not champ):
			get_viewport().set_input_as_handled()
			ferme.emit()
