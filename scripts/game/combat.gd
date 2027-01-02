class_name Combat extends Node
## Le combat en temps réel (étape 14) : coups (clic gauche, enchaînement de quatre), sorts de sa magie (1 à 4),
## potion (5), éther (6), esquive (clic droit), choix de la cible (Tab). Dégâts et effets des éléments, monstres vaincus
## (expérience, joyaux, objets trouvés), gardiens des donjons, perte de connaissance et réveil au refuge le plus proche.
## Les villes, villages et guildes sont sûrs : les monstres n'y entrent pas et renoncent à nous y suivre.

signal ko_joueur

var jeu                          # main.gd
var heros := Heros.new()
var monstres: Monstres
var hud: HudCombat
var actif := false
var cible: Monstre = null
var marque: MeshInstance3D
var recharges := [0.0, 0.0, 0.0, 0.0]
var t_objet := 0.0
var combo := 0
var t_combo := 0.0
var geste := ""                  # coup, sort, boire, esquive
var t_geste := 0.0
var duree_geste := 0.0
var coup_prevu := {}
var sort_prevu := {}
var objet_prevu := ""
var file_coup := false
var t_esquive := 0.0
var invulnerable := 0.0
var ko := false
var t_ko := 0.0
var en_ville := false
var _t_ville := 0.0
var t_combat := 0.0
var boss_actif: Monstre = null
var projectiles: Array = []
var _t_info := 0.0
var _t_capture := 0.0
var _niv_donjon := 1

func setup(j) -> void:
	jeu = j
	monstres = Monstres.new(); monstres.name = "Monstres"
	(jeu as Node).add_child(monstres)
	monstres.setup(self)
	hud = HudCombat.new(); hud.name = "HudCombat"
	jeu.interface.add_child(hud)
	hud.construire(self)
	hud.visible = false
	heros.niveau_gagne.connect(_niveau_gagne)
	heros.ko.connect(_ko)

## en jeu : le mage de la partie (dictionnaire enregistré, ou un nouveau mage de cet élément)
func activer(perso: Dictionary, d: Dictionary) -> void:
	heros.depuis_dict(d, String(perso.get("element", "feu")))
	actif = true
	hud.visible = true
	recharges = [0.0, 0.0, 0.0, 0.0]
	ko = false; geste = ""; cible = null
	hud.maj_tout()

func desactiver() -> void:
	actif = false
	hud.visible = false
	monstres.vider()
	_vider_projectiles()
	cible = null; boss_actif = null; t_combat = 0.0
	if marque: marque.visible = false
	var p = jeu.player
	if p: p.bride = 1.0; p.viser = false; p.elan = Vector3.ZERO
	if ko:
		ko = false
		jeu.player.actor.relever(); jeu.player.frozen = false
		hud.ko(false)

# ---------------------------------------------------------------- utilitaires pour les monstres
func position_joueur() -> Vector3:
	return jeu.player.global_position

func peut_etre_vise() -> bool:
	return actif and not ko and not en_ville and not jeu.flying and jeu.etat == "jeu" and jeu.player.boat == null

func nuit() -> bool:
	return jeu.sky.hour > 20.5 or jeu.sky.hour < 5.5

func mouille(x: float, z: float) -> bool:
	return jeu._wet(x, z)

func en_ville_xz(x: float, z: float, marge := 20.0) -> bool:
	if jeu.villes:
		var v: Dictionary = jeu.villes.ville_proche(x, z)
		if not v.is_empty() and Vector2(float(v.cx) - x, float(v.cz) - z).length() < float(v.r) + marge: return true
	var l := WD.lieu_proche(x, z, 140.0 + marge)
	return not l.is_empty() and String(l.get("t", "")) in ["village", "guilde", "port", "ville", "capitale"]

func _actor() -> Actor:
	return jeu.player.actor

func _peut_agir() -> bool:
	if not actif or ko or jeu.etat != "jeu" or jeu.flying or jeu.pause_menu != null: return false
	if jeu.map_ui.visible or jeu.dialogue.ouvert() or jeu.player.boat != null or jeu.player.swimming: return false
	if jeu.get("journal") != null or jeu.get("boutique") != null or jeu.get("menu_mage") != null or jeu.get("menu_social") != null: return false
	if jeu.get("discussion") and jeu.discussion.ouverte: return false
	return true

# ---------------------------------------------------------------- commandes
func _unhandled_input(e: InputEvent) -> void:
	if not _peut_agir(): return
	if e is InputEventKey and (e as InputEventKey).echo: return
	if e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: _t_capture = 0.15; return
		if _t_capture > 0.0: return
	if not (e is InputEventMouseButton or e is InputEventKey) or not e.is_pressed(): return
	if e.is_action_pressed("frapper"): frapper()
	elif e.is_action_pressed("esquiver"): esquiver()
	elif e.is_action_pressed("sort_1"): lancer(0)
	elif e.is_action_pressed("sort_2"): lancer(1)
	elif e.is_action_pressed("sort_3"): lancer(2)
	elif e.is_action_pressed("sort_4"): lancer(3)
	elif e.is_action_pressed("potion"): objet("potion")
	elif e.is_action_pressed("ether"): objet("ether")
	elif e.is_action_pressed("cible"): cibler()
	else: return
	get_viewport().set_input_as_handled()

func _a_cheval() -> bool:
	if jeu.player.mount == null: return false
	if _t_info <= 0.0: info("Descends de ta monture (X) pour te battre."); _t_info = 3.0
	return true

func frapper() -> void:
	if _a_cheval(): return
	if geste in ["sort", "boire", "esquive"]: return
	if geste == "coup":
		if t_geste > duree_geste * 0.3: file_coup = true
		return
	_coup()

const COUPS: Array[String] = ["coup1", "coup2", "coup3", "coup4"]
const COUP_VIT: Array[float] = [1.6, 1.65, 1.5, 1.5]
const COUP_IMPACT: Array[float] = [0.36, 0.42, 0.42, 0.45]
const COUP_K: Array[float] = [1.0, 1.1, 1.3, 1.9]
const COUP_PORTEE: Array[float] = [2.3, 2.4, 2.6, 3.0]

func _coup() -> void:
	if t_combo <= 0.0: combo = 0
	var i := combo % 4
	var dur := _actor().action(COUPS[i], false, COUP_VIT[i])
	if dur <= 0.0: dur = 0.6
	geste = "coup"; t_geste = 0.0; duree_geste = dur
	coup_prevu = {"t": dur * COUP_IMPACT[i], "i": i, "fait": false}
	combo = i + 1; t_combo = dur + 0.45
	if combo >= 4: combo = 0; t_combo = 0.0
	var m := _cible_proche(4.5, 0.0)
	if m: _tourner_vers(m.global_position)
	if m and _plat(m.global_position) - m.rayon > 1.3: jeu.player.elan = _devant() * 4.0
	jeu.player.bride = 0.25
	son("souffle", position_joueur(), -4.0)

func _impact_coup() -> void:
	var i: int = coup_prevu.i
	var p := position_joueur() + Vector3(0, 1.0, 0)
	var fwd := _devant()
	var el := heros.element if i == 3 else ""
	var touches := 0
	for m in monstres.vivants():
		var mm: Monstre = m
		var to := mm.centre() - p
		var dist := Vector2(to.x, to.z).length() - mm.rayon
		if dist > COUP_PORTEE[i]: continue
		if absf(to.y) > mm.hauteur * 0.6 + 1.7: continue
		if i != 3 and Vector2(to.x, to.z).normalized().dot(Vector2(fwd.x, fwd.z)) < 0.3 and dist > 0.5: continue
		var crit := randf() < 0.1
		var deg := heros.attaque() * COUP_K[i] * randf_range(0.9, 1.1) * (1.6 if crit else 1.0)
		toucher(mm, deg, el, crit)
		touches += 1
	var c: Color = Sorts.COULEUR[heros.element]
	var pt := p + fwd * 1.1 + Vector3(0, 0.25, 0)
	if touches > 0:
		Effets.eclat(jeu, pt, c, Sorts.COULEUR2[heros.element], 18 if i < 3 else 40, 0.3, 4.0 if i < 3 else 7.0, 2.5)
		son("impact", pt, -2.0)
	if i == 3: Effets.anneau(jeu, position_joueur(), 3.2, c, 0.35, 0.3)

func lancer(i: int) -> void:
	if _a_cheval(): return
	var s := Sorts.sort(heros.element, i)
	if heros.niveau < int(s.niv):
		info("%s : appris au niveau %d." % [String(s.n), int(s.niv)]); return
	if float(recharges[i]) > 0.0: return
	if geste == "coup" and t_geste > duree_geste * 0.25: _finir_geste()
	if geste != "": return
	if not heros.depenser_pm(float(s.pm)):
		info("Pas assez de PM pour %s (%d)." % [String(s.n), int(s.pm)]); son("vide", position_joueur(), -8.0); return
	recharges[i] = float(s.rech) * heros.recharge_k()
	var bouge: bool = jeu.player.spd > 0.8
	var dur := _actor().action(String(s.geste), bouge, float(s.vitesse))
	if dur <= 0.0: dur = 0.7
	geste = "sort"; t_geste = 0.0; duree_geste = dur
	var cb := _choisir_cible(maxf(float(s.portee), 14.0))
	sort_prevu = {"i": i, "s": s, "t": dur * float(s.lancer), "fait": false, "cible": cb}
	if cb: _tourner_vers(cb.global_position)
	jeu.player.bride = 0.5 if bouge else 0.0
	Effets.eclat(jeu, _main(), Sorts.COULEUR[heros.element], Sorts.COULEUR2[heros.element], 14, 0.25, 1.5, 1.5)
	son("incantation", position_joueur(), -6.0)

func objet(nom: String) -> void:
	if t_objet > 0.0 or geste in ["coup", "sort", "esquive", "boire"]: return
	if int(heros.objets.get(nom, 0)) <= 0:
		info("Tu n'as plus de %s." % ("potion" if nom == "potion" else "éther")); return
	if nom == "potion" and heros.pv >= heros.pv_max() - 0.5: info("Tu es en pleine forme."); return
	if nom == "ether" and heros.pm >= heros.pm_max() - 0.5: info("Tes PM sont au plus haut."); return
	heros.objets[nom] = int(heros.objets[nom]) - 1
	t_objet = 1.4
	var dur := _actor().action("boire", true, 1.7)
	geste = "boire"; t_geste = 0.0; duree_geste = maxf(dur, 0.6)
	objet_prevu = nom
	jeu.player.bride = 0.6
	hud.maj_tout()

func esquiver() -> void:
	if _a_cheval(): return
	if t_esquive > 0.0 or geste == "esquive" or not jeu.player.is_on_floor(): return
	if geste != "": _finir_geste()
	var inp := Input.get_vector("gauche", "droite", "avancer", "reculer")
	var p = jeu.player
	var anim := "esquive"
	var dir: Vector3
	if inp.length() > 0.2:
		var yaw: float = jeu.rig.yaw
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw)); var right := Vector3(cos(yaw), 0, -sin(yaw))
		dir = (right * inp.x - fwd * inp.y).normalized()
		p.facing = atan2(dir.x, dir.z)
	else:
		dir = -_devant(); anim = "esquive_ar"
	p.elan = dir * 9.5
	p.bride = 0.0
	invulnerable = 0.45; t_esquive = 0.8
	var dur := _actor().action(anim, false, 1.0)
	geste = "esquive"; t_geste = 0.0; duree_geste = maxf(dur, 0.4)
	son("esquive", position_joueur(), -6.0)

## Tab : la cible suivante devant soi (ou plus de cible)
func cibler() -> void:
	var cam: Camera3D = jeu.rig.cam
	var fwd := -cam.global_transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
	var liste := []
	for m in monstres.vivants():
		var mm: Monstre = m
		var v := mm.global_position - position_joueur()
		var dist := Vector2(v.x, v.z).length()
		if dist > 34.0: continue
		var dot := Vector2(v.x, v.z).normalized().dot(Vector2(fwd.x, fwd.z))
		if dot < 0.2 and dist > 6.0: continue
		liste.append([dist * (1.6 - dot), mm])
	liste.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	if liste.is_empty():
		cible = null; return
	var idx := 0
	if cible and is_instance_valid(cible):
		for k in liste.size():
			if liste[k][1] == cible: idx = (k + 1) % (liste.size() + 1); break
	cible = liste[idx][1] if idx < liste.size() else null
	if cible: SonsMonde.ui("survol")

# ---------------------------------------------------------------- chaque image
func _process(dt: float) -> void:
	if not actif: return
	_t_info -= dt; _t_capture -= dt
	for k in 4: recharges[k] = maxf(0.0, float(recharges[k]) - dt)
	t_objet -= dt; t_esquive -= dt; invulnerable -= dt; t_combo -= dt
	if ko:
		t_ko += dt
		# une plume du phénix relève sur place
		if t_ko > 2.2 and int(heros.objets.get("plume", 0)) > 0: _plume()
		elif t_ko > 4.0: _reveil()
		hud.maj(dt)
		return
	_t_ville -= dt
	if _t_ville <= 0.0:
		_t_ville = 0.5
		var p := position_joueur()
		en_ville = jeu.donjon is Interieur or jeu.donjon == null and en_ville_xz(p.x, p.z, 10.0)
	if jeu.etat == "jeu":
		monstres.maj(dt, position_joueur(), nuit())
		heros.recuperer(dt)
	_gestes(dt)
	_cible_et_camera(dt)
	_musique(dt)
	hud.maj(dt)

func _gestes(dt: float) -> void:
	if geste == "": return
	t_geste += dt
	var p = jeu.player
	match geste:
		"coup":
			if not bool(coup_prevu.fait) and t_geste >= float(coup_prevu.t):
				coup_prevu.fait = true; _impact_coup()
			if file_coup and t_geste >= duree_geste * 0.6:
				file_coup = false; geste = ""; _coup(); return
			if t_geste >= duree_geste * 0.82: _finir_geste(p.spd > 0.5 or Input.get_vector("gauche", "droite", "avancer", "reculer").length() > 0.1)
		"sort":
			if not bool(sort_prevu.fait) and t_geste >= float(sort_prevu.t):
				sort_prevu.fait = true; _lancer_sort()
			if t_geste >= duree_geste * 0.9: _finir_geste(true)
		"boire":
			if objet_prevu != "" and t_geste >= duree_geste * 0.45:
				var o: Dictionary = Sorts.OBJETS[objet_prevu]
				if o.has("pv"): heros.soigner(float(o.pv)); Effets.nombre(jeu, position_joueur() + Vector3(0, 2.1, 0), "+%d PV" % int(o.pv), Color(0.5, 1.0, 0.5))
				if o.has("pm"): heros.rendre_pm(float(o.pm)); Effets.nombre(jeu, position_joueur() + Vector3(0, 2.1, 0), "+%d PM" % int(o.pm), Color(0.5, 0.75, 1.0))
				Effets.eclat(jeu, position_joueur() + Vector3(0, 1.0, 0), Color(0.4, 1.0, 0.5) if o.has("pv") else Color(0.4, 0.7, 1.0), Color(1, 1, 1), 24, 0.3, 2.0, 1.5)
				son("boire", position_joueur(), -6.0)
				objet_prevu = ""
			if t_geste >= duree_geste: _finir_geste()
		"esquive":
			if t_geste >= duree_geste: _finir_geste()

func _finir_geste(couper := false) -> void:
	geste = ""; file_coup = false
	jeu.player.bride = 1.0; jeu.player.viser = false
	if couper: _actor().arreter_action()

func _devant() -> Vector3:
	var f: float = jeu.player.facing
	return Vector3(sin(f), 0, cos(f))

func _main() -> Vector3:
	return position_joueur() + Vector3(0, 1.35, 0) + _devant() * 0.45

func _plat(p: Vector3) -> float:
	var j := position_joueur()
	return Vector2(p.x - j.x, p.z - j.z).length()

func _tourner_vers(p: Vector3) -> void:
	var v := p - position_joueur()
	if Vector2(v.x, v.z).length() < 0.05: return
	jeu.player.viser = true
	jeu.player.viser_angle = atan2(v.x, v.z)

## le monstre le plus proche devant soi (dans le regard de la caméra si dot_min > 0)
func _cible_proche(portee: float, dot_min: float) -> Monstre:
	var best: Monstre = null; var bd := 1e9
	var cam: Camera3D = jeu.rig.cam
	var fwd := -cam.global_transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
	for m in monstres.vivants():
		var mm: Monstre = m
		var v := mm.global_position - position_joueur()
		var dist := Vector2(v.x, v.z).length() - mm.rayon
		if dist > portee: continue
		var dot := Vector2(v.x, v.z).normalized().dot(Vector2(fwd.x, fwd.z))
		if dot < dot_min and dist > 2.0: continue
		var score := dist * (1.5 - dot)
		if score < bd: bd = score; best = mm
	return best

func _choisir_cible(portee: float) -> Monstre:
	if cible and is_instance_valid(cible) and cible.vivant and _plat(cible.global_position) < portee + 6.0: return cible
	return _cible_proche(portee, 0.45)

func _cible_et_camera(dt: float) -> void:
	if cible and (not is_instance_valid(cible) or not cible.vivant or _plat(cible.global_position) > 42.0): cible = null
	if marque == null:
		marque = Effets.marque_cible(jeu)
	marque.visible = cible != null
	if cible:
		marque.global_position = Vector3(cible.global_position.x, cible.global_position.y - cible.vol_eff + 0.06, cible.global_position.z)
		var s := cible.rayon * 1.5 + 0.3
		marque.scale = Vector3(s, 0.4, s)
		marque.rotation.y += dt * 1.5
		# la caméra garde la cible en vue (sans prendre la main)
		var v := cible.global_position - position_joueur()
		var voulu := atan2(-v.x, -v.z)
		var diff := wrapf(voulu - float(jeu.rig.yaw), -PI, PI)
		if absf(diff) > 0.45 and jeu.rig.enabled and not jeu.rig.menu_open:
			jeu.rig.yaw += diff * (1.0 - exp(-dt * 2.2)) * 0.6

func _musique(dt: float) -> void:
	t_combat -= dt
	boss_actif = null
	for m in monstres.vivants():
		var mm: Monstre = m
		if mm.etat in ["poursuit", "attaque", "touche"] and _plat(mm.global_position) < 40.0:
			t_combat = 5.0
			if mm.boss: boss_actif = mm

func en_combat() -> bool:
	return actif and t_combat > 0.0

# ---------------------------------------------------------------- sorts
func _lancer_sort() -> void:
	var s: Dictionary = sort_prevu.s
	var el := heros.element
	var c: Color = Sorts.COULEUR[el]; var c2: Color = Sorts.COULEUR2[el]
	var cb: Monstre = sort_prevu.cible
	if cb and (not is_instance_valid(cb) or not cb.vivant): cb = _choisir_cible(float(s.portee))
	var crit := randf() < 0.08
	var deg := heros.magie() * float(s.puis) * randf_range(0.92, 1.08) * (1.6 if crit else 1.0)
	var depart := _main()
	match String(s.forme):
		"tir":
			if el == "foudre":
				var fin := (cb.centre() if cb else depart + _devant() * 22.0)
				Effets.eclair(jeu, depart, fin, c)
				if cb: toucher(cb, deg, el, crit)
				son("tonnerre", fin, -4.0)
			else:
				_projectile(depart, cb, deg, el, crit)
				son("tir_" + el, depart, -3.0)
		"zone":
			var r := float(s.rayon)
			Effets.tourbillon(jeu, position_joueur(), r * 0.45, c, c2, 1.0)
			Effets.anneau(jeu, position_joueur(), r, c, 0.6, 0.25)
			for m in monstres.vivants():
				var mm: Monstre = m
				if _plat(mm.global_position) - mm.rayon <= r and absf(mm.global_position.y - position_joueur().y) < 6.0:
					if el == "foudre": Effets.eclair(jeu, mm.centre() + Vector3(0, 9, 0), mm.centre(), c, 0.3)
					elif el in ["celeste", "tenebres"]: Effets.colonne(jeu, mm.global_position, 1.2, c, c2, 0.4)
					toucher(mm, deg, el, crit)
			son("zone_" + el, position_joueur(), -2.0)
		"lance":
			var dir := _devant()
			if cb: dir = (cb.centre() - depart); dir.y = clampf(dir.y, -2.0, 2.0); dir = dir.normalized()
			var fin := depart + dir * float(s.portee)
			Effets.faisceau(jeu, depart, fin, c, 0.55, 0.45)
			Effets.faisceau(jeu, depart, fin, c2, 0.2, 0.35)
			for m in monstres.vivants():
				var mm: Monstre = m
				var q := Geometry3D.get_closest_point_to_segment(mm.centre(), depart, fin)
				if q.distance_to(mm.centre()) <= mm.rayon + float(s.rayon):
					Effets.eclat(jeu, mm.centre(), c, c2, 20, 0.35, 4.0, 2.0)
					toucher(mm, deg, el, crit)
			son("lance_" + el, depart, -2.0)
		"frappe":
			var pos := (cb.global_position if cb else position_joueur() + _devant() * 12.0)
			if not cb: pos.y = WD.h(pos.x, pos.z) if jeu.donjon == null else position_joueur().y
			else: pos.y -= cb.vol_eff
			var r := float(s.rayon)
			Effets.alerte(jeu, pos, r, 0.45)
			await get_tree().create_timer(0.45, false).timeout
			if not actif: return
			Effets.colonne(jeu, pos, r, c, c2, 0.8)
			Effets.tourbillon(jeu, pos, r * 0.6, c, c2, 0.6, 60)
			for m in monstres.vivants():
				var mm: Monstre = m
				if Vector2(mm.global_position.x - pos.x, mm.global_position.z - pos.z).length() - mm.rayon <= r and absf(mm.global_position.y - pos.y) < 8.0:
					toucher(mm, deg, el, crit)
			son("frappe_" + el, pos, 0.0)

func _projectile(depart: Vector3, cb: Monstre, deg: float, el: String, crit: bool) -> void:
	var n := Effets.boule(jeu, Sorts.COULEUR[el], Sorts.COULEUR2[el], 0.45)
	n.global_position = depart
	var dir := (cb.centre() - depart).normalized() if cb else _devant()
	if not cb:
		var cam: Camera3D = jeu.rig.cam
		var vise := -cam.global_transform.basis.z
		dir = Vector3(dir.x, clampf(vise.y + 0.12, -0.4, 0.4), dir.z).normalized()
	projectiles.append({"n": n, "v": dir * 26.0, "deg": deg, "el": el, "crit": crit, "vie": 1.6, "cible": cb, "joueur": true})

func projectile_monstre(m: Monstre, depart: Vector3, deg: float) -> void:
	var c := Color(0.7, 0.25, 1.0) if not m.boss else Color(1.0, 0.35, 0.15)
	var n := Effets.boule(jeu, c, Color(1.0, 0.8, 1.0), 0.4 if not m.boss else 0.8)
	n.global_position = depart
	var but := position_joueur() + Vector3(0, 1.1, 0)
	projectiles.append({"n": n, "v": (but - depart).normalized() * (13.0 if not m.boss else 16.0), "deg": deg, "el": "", "crit": false, "vie": 2.2, "cible": null, "joueur": false, "c": c, "de": m})
	son("tir_monstre", depart, -6.0)

func _physics_process(dt: float) -> void:
	if projectiles.is_empty(): return
	var reste := []
	for p in projectiles:
		var n: Node3D = p.n
		if not is_instance_valid(n): continue
		p.vie = float(p.vie) - dt
		var cb = p.cible
		if bool(p.joueur) and cb and is_instance_valid(cb) and (cb as Monstre).vivant:
			var voulu: Vector3 = ((cb as Monstre).centre() - n.global_position).normalized() * (p.v as Vector3).length()
			p.v = (p.v as Vector3).lerp(voulu, 1.0 - exp(-dt * 7.0))
		n.global_position += (p.v as Vector3) * dt
		var fini := float(p.vie) <= 0.0
		if bool(p.joueur):
			for m in monstres.vivants():
				var mm: Monstre = m
				if n.global_position.distance_to(mm.centre()) < mm.rayon + 0.55:
					toucher(mm, float(p.deg), String(p.el), bool(p.crit))
					Effets.eclat(jeu, n.global_position, Sorts.COULEUR[String(p.el)], Sorts.COULEUR2[String(p.el)], 30, 0.4, 5.0, 3.0)
					son("explosion", n.global_position, -4.0)
					fini = true; break
		else:
			if not ko and n.global_position.distance_to(position_joueur() + Vector3(0, 1.0, 0)) < 0.75:
				blesser_joueur(float(p.deg), p.get("de"))
				Effets.eclat(jeu, n.global_position, p.c, Color(1, 1, 1), 20, 0.3, 3.0, 2.0)
				fini = true
		if not fini and jeu.donjon == null and n.global_position.y < WD.h(n.global_position.x, n.global_position.z):
			Effets.eclat(jeu, n.global_position, Color(1, 0.8, 0.5), Color(1, 1, 1), 12, 0.3, 2.0, 1.0); fini = true
		if fini: n.queue_free()
		else: reste.append(p)
	projectiles = reste

func _vider_projectiles() -> void:
	for p in projectiles:
		if is_instance_valid(p.n): (p.n as Node).queue_free()
	projectiles.clear()

# ---------------------------------------------------------------- dégâts
func toucher(m: Monstre, deg: float, el: String, crit: bool) -> void:
	if not is_instance_valid(m) or not m.vivant: return
	var faible := m.faible(el)
	var v := m.subir(deg, el, position_joueur())
	heros.t_calme = 0.0
	var texte := "%d" % roundi(v)
	if crit: texte += " !"
	var c := Color(1.0, 0.95, 0.6)
	if faible: c = Color(1.0, 0.55, 0.15); texte = "%s  faiblesse" % texte
	Effets.nombre(jeu, m.centre() + Vector3(0, m.hauteur * 0.5 + 0.3, 0), texte, c, crit or faible)
	if el == "celeste": heros.rendre_pm(2.0)
	elif el == "tenebres": heros.soigner(v * 0.12)
	if cible == null or not is_instance_valid(cible): cible = m
	hud.montrer_cible(m)

func brulure_monstre(m: Monstre, v: float) -> void:
	Effets.nombre(jeu, m.centre() + Vector3(0, m.hauteur * 0.5, 0), "%d" % maxi(1, roundi(v)), Color(1.0, 0.5, 0.2))
	Effets.eclat(jeu, m.centre(), Color(1.0, 0.45, 0.1), Color(1.0, 0.85, 0.3), 8, 0.25, 1.5, 0.0)

func blesser_joueur(v: float, m) -> void:
	if ko or not actif: return
	var tete := position_joueur() + Vector3(0, 2.0, 0)
	if invulnerable > 0.0:
		Effets.nombre(jeu, tete, "Esquivé", Color(0.85, 0.9, 1.0)); return
	var d := maxf(1.0, v - heros.defense() * 0.5) * randf_range(0.92, 1.08)
	heros.blesser(d)
	Effets.nombre(jeu, tete, "-%d" % roundi(d), Color(1.0, 0.3, 0.25), d > heros.pv_max() * 0.2)
	hud.flash_degats()
	if geste == "" and not ko and jeu.player.mount == null: _actor().action("touche", true, 1.5)
	son("aie", position_joueur(), -5.0)
	if m and is_instance_valid(m) and (m as Monstre).vivant and cible == null: cible = m

## un gardien frappe le sol : un cercle d'alerte, puis le coup tombe
func alerte_zone(pos: Vector3, rayon: float, duree: float) -> void:
	var p := pos
	if jeu.donjon != null: p.y = position_joueur().y
	else: p.y = WD.h(p.x, p.z)
	Effets.alerte(jeu, p, rayon, duree)

func zone_monstre(m: Monstre, pos: Vector3, rayon: float, deg: float) -> void:
	Effets.colonne(jeu, Vector3(pos.x, position_joueur().y if jeu.donjon else WD.h(pos.x, pos.z), pos.z), rayon * 0.6, Color(1.0, 0.3, 0.1), Color(1.0, 0.75, 0.4), 0.6)
	son("frappe_feu", pos, 2.0)
	if Vector2(pos.x - position_joueur().x, pos.z - position_joueur().z).length() <= rayon: blesser_joueur(deg, m)

# ---------------------------------------------------------------- victoire, niveau, perte de connaissance
func _monstre_mort(m: Monstre) -> void:
	var nom := m.nom()
	heros.vaincus[m.id] = int(heros.vaincus.get(m.id, 0)) + 1
	heros.joyaux += m.jw
	heros.gagner_xp(m.xp)
	var haut := m.centre() + Vector3(0, m.hauteur * 0.5 + 0.8, 0)
	Effets.nombre(jeu, haut, "+%d XP" % m.xp, Color(1.0, 0.85, 0.35))
	Effets.nombre(jeu, haut + Vector3(0, 0.5, 0), "+%d joyaux" % m.jw, Color(0.6, 1.0, 0.9))
	Effets.eclat(jeu, m.centre(), Color(1.0, 0.85, 0.4), Color(1, 1, 1), 24, 0.3, 3.0, 2.0)
	son("victoire", m.centre(), -6.0)
	var trouve := ""
	var r := randf()
	if m.boss:
		heros.objets["hipot"] = int(heros.objets.get("hipot", 0)) + 1
		heros.objets["ether"] = int(heros.objets.get("ether", 0)) + 2
		trouve = "une grande potion et deux éthers"
		if randf() < 0.35: heros.objets["plume"] = int(heros.objets.get("plume", 0)) + 1; trouve += " et une plume du phénix"
		# un bijou, parfois
		if randf() < 0.5:
			var bijoux := []
			for id in Objets.EQUIPEMENTS:
				if String(Objets.EQUIPEMENTS[id].type) == "bijou" and int(Objets.EQUIPEMENTS[id].rang) <= 2 + m.niveau / 8: bijoux.append(id)
			if not bijoux.is_empty():
				var b := String(bijoux[randi() % bijoux.size()])
				heros.sac[b] = int(heros.sac.get(b, 0)) + 1
				trouve += ", et un bijou : " + String(Objets.EQUIPEMENTS[b].n)
		jeu._toast("%s est vaincu ! Tu gagnes %d joyaux et %d points d'expérience, et tu trouves %s." % [nom, m.jw, m.xp, trouve])
	elif r < 0.16:
		heros.objets["potion"] = int(heros.objets.get("potion", 0)) + 1; trouve = "Potion trouvée"
	elif r < 0.24:
		heros.objets["ether"] = int(heros.objets.get("ether", 0)) + 1; trouve = "Éther trouvé"
	if trouve != "" and not m.boss: info(trouve + " !")
	if m == cible: cible = null
	if jeu.get("quetes"): jeu.quetes.monstre_vaincu(m)
	hud.maj_tout()

func _niveau_gagne(n: int) -> void:
	var nouveau := ""
	for i in 4:
		if int(Sorts.NIVEAUX[i]) == n: nouveau = String(Sorts.sort(heros.element, i).n) + " (touche %d)" % (i + 1)
	hud.niveau(n, nouveau)
	Effets.colonne(jeu, position_joueur(), 1.6, Color(1.0, 0.85, 0.4), Color(1.0, 1.0, 0.85), 1.0)
	son("niveau", position_joueur(), 0.0)
	if geste == "" and not en_combat(): _actor().action("joie", true, 1.0)

func _ko() -> void:
	if ko: return
	ko = true; t_ko = 0.0
	_finir_geste()
	cible = null
	jeu.player.frozen = true; jeu.player.elan = Vector3.ZERO
	_actor().tomber()
	hud.ko(true)
	son("ko", position_joueur(), 0.0)
	for m in monstres.vivants(): (m as Monstre).etat = "retour"
	ko_joueur.emit()

func _plume() -> void:
	ko = false
	heros.objets["plume"] = int(heros.objets.get("plume", 0)) - 1
	heros.pv = heros.pv_max() * 0.5
	jeu.player.actor.relever()
	jeu.player.frozen = false
	hud.ko(false)
	invulnerable = 2.0
	Effets.colonne(jeu, position_joueur(), 1.8, Color(1.0, 0.55, 0.2), Color(1.0, 0.95, 0.7), 1.0)
	son("niveau", position_joueur(), -4.0)
	info("La plume du phénix te relève ! (il t'en reste %d)" % int(heros.objets.get("plume", 0)))
	heros.change.emit()
	hud.maj_tout()

## on se réveille au refuge le plus proche (ou à l'entrée du donjon), avec la moitié de ses forces
func _reveil() -> void:
	ko = false
	var perte := int(heros.joyaux * 0.1)
	heros.joyaux -= perte
	heros.pv = heros.pv_max() * 0.5; heros.pm = maxf(heros.pm, heros.pm_max() * 0.5)
	jeu.player.actor.relever()
	jeu.player.frozen = false
	hud.ko(false)
	var ou := ""
	if jeu.donjon:
		jeu._placer(jeu.donjon.depart, jeu.donjon.regard)
		ou = "à l'entrée du donjon"
		monstres.peupler_donjon(jeu.donjon, _niv_donjon)
	else:
		monstres.vider()
		var p := position_joueur()
		var best := {}; var bd := 1e18
		for l in WD.lieux:
			if not (String(l.get("t", "")) in ["ville", "village", "capitale", "guilde", "port"]): continue
			var dd := Vector2(float(l.x) - p.x, float(l.z) - p.z).length_squared()
			if dd < bd: bd = dd; best = l
		if not best.is_empty():
			jeu.teleport(float(best.x) + 6.0, float(best.z) + 6.0)
			ou = "à %s" % String(best.n)
	jeu._toast("Tu reprends connaissance %s. Tu as perdu %d joyaux." % [ou, perte])
	heros.change.emit()

# ---------------------------------------------------------------- donjons
func entrer_donjon(dj: Donjon, dehors: Vector3) -> void:
	if not actif: return
	var lv := String(WD.region_at(dehors.x, dehors.z).get("lv", "1-3")).split("-")
	_niv_donjon = int(lv[lv.size() - 1]) + 1
	monstres.peupler_donjon(dj, _niv_donjon)
	# le gardien d'une quête attend au fond, à la place du gardien habituel
	if jeu.get("quetes"):
		var gq: Array = jeu.quetes.gardien_du_donjon(dj.def)
		if not gq.is_empty():
			if monstres.gardien and is_instance_valid(monstres.gardien):
				monstres.liste.erase(monstres.gardien); monstres.gardien.queue_free()
			var g := monstres.apparaitre(String(gq[1]), maxi(int(gq[2]), _niv_donjon + 2), dj.gardien + Vector3(0, 0.4, 0), true)
			g.quete = String(gq[0])
			monstres.gardien = g

func sortir_donjon() -> void:
	monstres.vider()
	_vider_projectiles()
	cible = null

# ---------------------------------------------------------------- sons et messages
func son(nom: String, p: Vector3, vol := 0.0) -> void:
	if jeu.sons: jeu.sons.combat(nom, p, vol)

func son_monstre(m: Monstre, quoi: String) -> void:
	if jeu.sons: jeu.sons.combat("m_%s_%s" % [String(m.d.get("son", "loup")), quoi], m.centre(), 0.0 if m.boss else -3.0, 0.75 if m.boss else (1.35 if m.hauteur < 0.9 else 1.0))

func info(t: String) -> void:
	hud.info(t)
