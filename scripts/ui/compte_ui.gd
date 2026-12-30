class_name PanneauCompte extends VBoxContainer
## Le compte Drakaina Tail (étape 17) : le même que pour la 1.5 et la 2.2.1 (Supabase). Connexion, inscription
## (pseudo et e-mail), mot de passe oublié ; une fois connecté : le pseudo Pseudo#1234, la sauvegarde en ligne
## (la partie de la Refonte, envoyée à chaque enregistrement) et la déconnexion. Le mot de passe ne sort jamais du jeu
## que vers le serveur des comptes.

signal reprendre(partie: Dictionary)      # reprendre la partie enregistrée en ligne
var jeu
var C: Compte
var mode := "connexion"
var msg: Label
var _en_cours := false

func construire(j) -> void:
	jeu = j; C = jeu.compte
	add_theme_constant_override("separation", 10)
	C.session_changed.connect(remplir)
	remplir()

func _champ(nom: String, secret := false, texte := "") -> LineEdit:
	add_child(StyleUI.etiquette(nom, 15, StyleUI.TEXTE_DOUX))
	var l := LineEdit.new(); l.secret = secret; l.text = texte; l.custom_minimum_size = Vector2(420, 40)
	var f := StyleUI.police("texte")
	if f: l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_stylebox_override("normal", StyleUI.boite(Color(0.07, 0.06, 0.1, 0.95), Color(StyleUI.OR, 0.35), 1, 8, 10))
	l.add_theme_stylebox_override("focus", StyleUI.boite(Color(0.09, 0.08, 0.13, 0.95), Color(StyleUI.OR, 0.8), 1, 8, 10))
	add_child(l)
	return l

func remplir() -> void:
	for c in get_children(): c.queue_free()
	if C == null: return
	if C.logged():
		_connecte()
		return
	var onglets := HBoxContainer.new(); onglets.add_theme_constant_override("separation", 8)
	for o in [["connexion", "Se connecter"], ["inscription", "Créer un compte"], ["oubli", "Mot de passe oublié"]]:
		var b := StyleUI.bouton(String(o[1]), mode == String(o[0]), 15); b.custom_minimum_size = Vector2(170, 36)
		b.pressed.connect(func(): mode = String(o[0]); SonsMonde.ui("clic"); remplir())
		onglets.add_child(b)
	add_child(onglets)
	add_child(StyleUI.etiquette("Le même compte que pour Drakaina Tail 1.5 et 2.2.1 : tes amis et tes discussions te suivent.", 14, StyleUI.TEXTE_DOUX))
	var pseudo: LineEdit = null
	if mode == "inscription": pseudo = _champ("Pseudo (3 à 16 lettres, chiffres, - ou _)")
	var mail := _champ("E-mail", false, C.last_mail())
	var mdp: LineEdit = null
	if mode != "oubli": mdp = _champ("Mot de passe" + (" (8 caractères minimum, avec des lettres et des chiffres)" if mode == "inscription" else ""), true)
	var garder := CheckBox.new(); garder.text = "Rester connecté sur cet ordinateur"; garder.button_pressed = C.keep
	garder.add_theme_font_size_override("font_size", 15)
	if mode != "oubli": add_child(garder)
	var go := StyleUI.bouton({"connexion": "Se connecter", "inscription": "Créer mon compte", "oubli": "Envoyer le lien"}[mode], true, 18)
	go.custom_minimum_size = Vector2(260, 46)
	add_child(go)
	msg = StyleUI.etiquette("", 15, Color(1.0, 0.75, 0.6)); msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; msg.custom_minimum_size = Vector2(440, 0)
	add_child(msg)
	go.pressed.connect(func(): _valider(pseudo, mail, mdp, garder))
	if mdp: mdp.text_submitted.connect(func(_t): _valider(pseudo, mail, mdp, garder))

func _valider(pseudo: LineEdit, mail: LineEdit, mdp: LineEdit, garder: CheckBox) -> void:
	if _en_cours: return
	_en_cours = true
	msg.text = "…"
	var r := ""
	match mode:
		"connexion": r = await C.login(mail.text, mdp.text, garder.button_pressed)
		"inscription":
			r = await C.signup(pseudo.text, mail.text, mdp.text, garder.button_pressed)
			if r == "CONFIRM": r = "Compte créé ! Confirme-le avec le lien reçu par e-mail (regarde aussi les spams), puis connecte-toi."; mode = "connexion"
		"oubli":
			r = await C.forgot(mail.text)
			if r == "": r = "Si un compte existe avec cette adresse, un lien pour changer le mot de passe vient de partir."
	_en_cours = false
	if not is_inside_tree(): return
	if r != "" and msg: msg.text = r
	if r == "": SonsMonde.ui("valider")

func _connecte() -> void:
	add_child(StyleUI.titre(C.tag_text(), 26))
	add_child(StyleUI.etiquette(("Connecté (%s)" % String((C.s.get("user", {}) as Dictionary).get("email", ""))) + ("  ·  serveur injoignable : hors ligne" if C.offline else ""), 15, StyleUI.TEXTE_DOUX))
	var etat := StyleUI.etiquette("Sauvegarde en ligne : …", 16, StyleUI.TEXTE)
	etat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; etat.custom_minimum_size = Vector2(440, 0)
	add_child(etat)
	var ligne := HBoxContainer.new(); ligne.add_theme_constant_override("separation", 8)
	add_child(ligne)
	var out := StyleUI.bouton("Se déconnecter", false, 16); out.custom_minimum_size = Vector2(180, 40)
	out.pressed.connect(func(): jeu.social.stop(); C.logout())
	ligne.add_child(out)
	var cur := await C.cloud_get()
	if not is_inside_tree(): return
	var d = cur.get("data", {})
	var p = d.get("refonte", null) if d is Dictionary else null
	if p is Dictionary and not (p as Dictionary).is_empty():
		var h: Dictionary = p.get("heros", {})
		etat.text = "Sauvegarde en ligne : %s, niveau %d, %s (envoyée le %s)." % [String(p.get("perso", {}).get("nom", "Mage")), int(h.get("niveau", 1)),
			String(p.get("lieu", "Fiora")), String(cur.get("updated_at", "?")).substr(0, 16).replace("T", " à ")]
		var b := StyleUI.bouton("Reprendre cette partie", true, 16); b.custom_minimum_size = Vector2(240, 40)
		b.pressed.connect(func(): reprendre.emit(p))
		ligne.add_child(b)
	else:
		etat.text = "Pas encore de partie de la Refonte en ligne : elle partira à ton prochain enregistrement."
