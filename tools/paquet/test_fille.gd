extends SceneTree
## Vérification complète côté Fille, sur le jeu publié (lancé hors du dossier du projet) :
## chaque coiffure, chaque trait du visage, chaque couleur, chaque marque, la silhouette, la magie, « Au hasard »,
## « Terminer », l'entrée en jeu, « Continuer » pour chaque coiffure, et la vraie partie envoyée par le joueur.

var main: Node
var ok := true
var nb := 0

func _init() -> void:
	Sauvegarde.fichier = "user://essai_fille.json"
	Sauvegarde.effacer()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	Compte.interdit = true      # aucun contact avec le serveur pendant l'essai
	_lancer()

func _echec(t: String) -> void:
	print("ÉCHEC : ", t); ok = false

func _images(n: int) -> void:
	for i in n: await process_frame

func _attendre(s: float) -> void:
	await create_timer(s).timeout

func _verifier_acteur(a: Actor, coiffure: String, quoi: String) -> void:
	nb += 1
	if a == null or not is_instance_valid(a) or a.model == null:
		_echec("%s : pas de personnage" % quoi); return
	if a.model_name != "fille" or not a.model.scene_file_path.ends_with("fille.vrm"):
		_echec("%s : modèle %s (%s)" % [quoi, a.model_name, a.model.scene_file_path])
	if a.coiffure_id != coiffure:
		_echec("%s : coiffure « %s » au lieu de « %s »" % [quoi, a.coiffure_id, coiffure])
	var greffes := a.model.find_children("Coiffure_*", "MeshInstance3D", true, false).size()
	var native := Actor.coiffure_native("fille", coiffure)
	if native and greffes > 0: _echec("%s : mèches greffées en trop" % quoi)
	if not native and greffes == 0: _echec("%s : coiffure greffée absente" % quoi)
	# des cheveux visibles : les surfaces de cheveux d'origine, ou les mèches greffées
	var cheveux := greffes
	for mi in a.model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible or m.name.begins_with("Coiffure_"): continue
		var caches: Array = m.get_meta("surfaces_cachees", [])
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat and Coiffure.est_cheveux(mat.resource_name) and not (i in caches): cheveux += 1
	if cheveux == 0: _echec("%s : aucun cheveu visible" % quoi)
	if a.skel == null or a.skel.get_bone_count() < 50: _echec("%s : squelette incomplet" % quoi)

func _lancer() -> void:
	await _images(4)
	if main.etat != "titre": _echec("pas d'écran titre (%s)" % main.etat)
	main._nouvelle_partie()
	await _images(5)
	var cr: Creation = main.creation
	if cr == null or cr.acteur == null:
		_echec("pas de création"); _fin(); return
	_verifier_acteur(cr.acteur, "", "départ")
	# toutes les catégories ont leurs réglages
	for c in Creation.CATS:
		cr._categorie(c[0]); await _images(1)
		nb += 1
		if cr.contenu.get_child_count() == 0: _echec("catégorie vide : " + c[0])
	# chaque coiffure sur la Fille
	for id in Creation.COIFFURES:
		cr._categorie("cheveux")
		cr.look.coiffure = "" if id == "fille" else id
		cr._changer_modele("fille"); cr._categorie("cheveux")
		await _attendre(0.45); await _images(2)
		_verifier_acteur(cr.acteur, "" if id == "fille" else id, "coiffure « %s »" % id)
		# sa couleur (toutes les teintes)
		for col in Actor.HAIRS:
			cr.look.cheveux = col; cr._maj()
		await _images(1)
	cr.look.coiffure = ""; cr._changer_modele("fille"); await _attendre(0.45); await _images(1)
	# chaque trait du visage, aux deux extrêmes
	var face := cr.acteur.model.find_child("Face", true, false) as MeshInstance3D
	var orig: Mesh = face.mesh
	for t in Visage.TRAITS:
		for v in [-1.0, 1.0, 0.0]:
			cr.look[t] = v; cr._maj(); nb += 1
			face = cr.acteur.model.find_child("Face", true, false) as MeshInstance3D
			if v != 0.0 and face.mesh == orig: _echec("trait « %s » sans effet" % t)
		await _images(1)
	if face.mesh != orig: _echec("visage pas revenu à l'origine")
	for k in ["yeux_taille", "regard", "sourcils", "bouche", "sourire"]:
		for v in [-1.0, 1.0, 0.0]:
			cr.look[k] = v; cr._maj(); nb += 1
		await _images(1)
	for cc in 4:
		cr.look.crocs = cc; cr._maj(); nb += 1
	# toutes les couleurs
	for k in ["peau", "yeux", "haut", "details", "bas", "chaussures"]:
		var pal: Array = Actor.SKINS if k == "peau" else (Actor.EYES if k == "yeux" else Actor.CLOTHES)
		for col in pal:
			cr.look[k] = col; cr._maj(); nb += 1
		await _images(1)
	# chaque emplacement de la marque, chaque couleur
	cr._categorie("marque")
	for p in Creation.PLACES:
		cr.look.marque = p[0]; cr._maj(); cr._cadrer(); nb += 1
		await _images(1)
	for col in Actor.MARQUES:
		cr.look.marque_couleur = col; cr._maj(); nb += 1
	# silhouette aux extrêmes
	for k in ["taille", "corpulence", "carrure", "tete"]:
		for v in ([0.9, 1.1, 1.0] if k == "taille" else [-1.0, 1.0, 0.0]):
			cr.look[k] = v; cr._maj(); nb += 1
		await _images(1)
	# chaque magie, le nom
	for e in Creation.ELEMENTS:
		cr.element = e[0]; cr._maj_aura(); cr._maj_nom(); cr._categorie("magie"); nb += 1
	cr._categorie("nom"); cr.nom = "Lyra"; cr._maj_nom()
	# « Au hasard », dix fois (il peut aussi changer la coiffure)
	for i in 10:
		cr._hasard(); await _attendre(0.45); await _images(1)
		nb += 1
		if cr.acteur == null or cr.acteur.model == null: _echec("« Au hasard » : plus de personnage")
	# un personnage précis, puis « Terminer »
	cr.look.model = "fille"; cr.look.coiffure = "fille_mi"; cr._changer_modele("fille")
	await _attendre(0.45)
	cr.look.machoire = 0.5; cr.look.nez = -0.4; cr.look.cheveux = Actor.HAIRS[6]; cr.look.marque = "epaule_gauche"
	cr.element = "glace"; cr.nom = "Lyra"; cr._maj()
	await _images(2)
	cr.termine.emit(cr.perso())
	for i in 120: await physics_frame
	nb += 1
	if main.etat != "jeu": _echec("pas en jeu après « Terminer » (%s)" % main.etat)
	_verifier_acteur(main.player.actor, "fille_mi", "en jeu")
	print("en jeu : habitants ", main.habitants.vivants.size())
	# « Continuer » avec chaque coiffure de la Fille
	for id in Creation.COIFFURES:
		var c: String = "" if id == "fille" else String(id)
		var sv := Sauvegarde.charger()
		(sv.perso.look as Dictionary)["coiffure"] = c
		Sauvegarde.enregistrer(sv)
		main.player.changer_modele("homme"); main.perso_actuel = {}
		main.etat = "titre"; main._ouvrir_titre()
		await _images(3)
		main._continuer()
		for i in 40: await physics_frame
		_verifier_acteur(main.player.actor, c, "« Continuer » coiffure « %s »" % id)
		if main.etat != "jeu": _echec("« Continuer » coiffure « %s » : pas en jeu" % id)
	# la vraie partie envoyée par le joueur (Fille de base, à Magnélia)
	var f := FileAccess.open("/tmp/diag/fille/partie_joueur.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		var w := FileAccess.open(Sauvegarde.fichier, FileAccess.WRITE)
		w.store_string(JSON.stringify(d)); w.close()
		main.player.changer_modele("homme"); main.perso_actuel = {}
		main.etat = "titre"; main._ouvrir_titre()
		await _images(3)
		main._continuer()
		for i in 120: await physics_frame
		nb += 1
		var p: Vector3 = main.player.global_position
		print("partie du joueur : ", main.perso_actuel.get("nom", "?"), " · modèle ", main.player.actor.model_name, " · à (%.0f, %.0f) · habitants %d" % [p.x, p.z, main.habitants.vivants.size()])
		_verifier_acteur(main.player.actor, "", "partie du joueur")
		if main.etat != "jeu": _echec("partie du joueur : pas en jeu")
		if Vector2(p.x - (-4510.28), p.z - (-92.95)).length() > 8.0: _echec("partie du joueur : pas revenue à sa place")
	else:
		print("(pas de partie de joueur à reprendre : /tmp/diag/fille/partie_joueur.json)")
	_fin()

func _fin() -> void:
	Sauvegarde.effacer()
	print("vérifications : %d" % nb)
	print("TEST FILLE : ", "OK" if ok else "ÉCHEC")
	quit()
