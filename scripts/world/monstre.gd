class_name Monstre extends Node3D
## Un monstre de Fiora (étape 14) : son modèle animé (Bestiaire), ses caractéristiques selon son niveau, et un petit
## cerveau : il erre près de chez lui, repère le joueur, le poursuit, l'attaque (au contact ou de loin), réagit aux coups
## et aux magies (brûlure, ralenti, étourdi), renonce s'il s'éloigne trop de chez lui, et tombe en laissant ses joyaux.
## Pas de corps physique : il suit le sol (relief du monde, ou rayon vers le bas dans un donjon) et contourne les arbres.

signal mort(m: Monstre)

var id := ""
var d: Dictionary = {}
var niveau := 1
var pv := 10.0
var pv_max := 10.0
var atk := 5.0
var def := 1.0
var xp := 1
var jw := 1
var boss := false
var passif := false
var tireur := false
var vol := 0.0
var hauteur := 1.0
var rayon := 0.5
var portee := 1.5
var vitesse := 3.0
var dans_donjon := false
var maison := Vector3.ZERO
var laisse := 28.0
var combat                       # Combat
var etat := "repos"              # repos, erre, poursuit, attaque, touche, retour, mort
var t := 0.0
var t_attaque := 0.0
var t_special := 7.0
var special := false
var cible_erre := Vector3.ZERO
var frappe_faite := false
var duree_attaque := 1.0
var en_colere := false
var ralenti := 0.0
var etourdi := 0.0
var brulure := 0.0
var brulure_dps := 0.0
var _t_brule := 0.0
var face := 0.0
var vol_eff := 0.0
var vivant := true
var quete := ""                  # gardien d'une quête (étape 15)
var modele: Node3D
var ap: AnimationPlayer
var anims := {}
var _maillages: Array[MeshInstance3D] = []
var _t_flash := 0.0
var _anim := ""
var _sol_y := 0.0
var _t_sol := 0.0
var _t_cri := 0.0
static var _mat_flash: StandardMaterial3D
static var _mat_froid: StandardMaterial3D

## les modèles restent en mémoire : l'apparition d'un monstre ne relit plus son fichier
static var _scenes := {}
static func _scene(nom: String) -> PackedScene:
	if not _scenes.has(nom): _scenes[nom] = load("res://assets/monstres/%s.glb" % nom)
	return _scenes[nom]

func setup(id_: String, niv: int, pos: Vector3, donjon_: bool, c) -> void:
	id = id_; d = Bestiaire.M.get(id, Bestiaire.M.loup); niveau = maxi(1, niv); combat = c; dans_donjon = donjon_
	var st := Bestiaire.stats(id, niveau)
	pv_max = float(st.pv); pv = pv_max; atk = float(st.atk); def = float(st.def); xp = int(st.xp); jw = int(st.jw)
	boss = bool(d.get("boss", false)); passif = bool(d.get("passif", false)); tireur = bool(d.get("tir", false))
	vol = float(d.get("vol", 0.0)); vol_eff = vol; hauteur = float(d.h)
	rayon = clampf(hauteur * 0.26, 0.25, 2.4)
	portee = float(d.get("portee", 1.6))
	vitesse = 1.6 + float(d.vit) * 0.32
	laisse = 24.0 if boss else 30.0
	modele = _scene(String(d.modele)).instantiate()
	add_child(modele)
	modele.scale = Vector3.ONE * Bestiaire.echelle(id)
	var aps := modele.find_children("*", "AnimationPlayer", true, false)
	ap = aps[0] if not aps.is_empty() else null      # le poisson volant n'a pas d'animation
	var liste := ap.get_animation_list() if ap else PackedStringArray()
	for role in Bestiaire.ANIMS: anims[role] = Bestiaire.anim(liste, role)
	for role in ["repos", "marche", "course"]:
		if String(anims[role]) != "": ap.get_animation(String(anims[role])).loop_mode = Animation.LOOP_LINEAR
	for mi in modele.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		_maillages.append(m)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if d.has("teinte") and m.mesh:
			for s in m.mesh.get_surface_count():
				var mat := m.get_active_material(s)
				if mat is StandardMaterial3D:
					var mm: StandardMaterial3D = (mat as StandardMaterial3D).duplicate()
					mm.albedo_color = mm.albedo_color * (d.teinte as Color)
					m.set_surface_override_material(s, mm)
	maison = pos
	global_position = pos
	_sol_y = _sol(pos)
	face = randf() * TAU
	t = randf() * 3.0
	_jouer("repos")

func centre() -> Vector3:
	return global_position + Vector3(0, hauteur * 0.5, 0)

func faible(element: String) -> bool:
	return element != "" and element == String(d.get("faible", ""))

func nom() -> String:
	return String(d.get("n", id))

# ---------------------------------------------------------------- cerveau
func _physics_process(dt: float) -> void:
	if not vivant or combat == null: return
	t += dt; t_attaque -= dt; _t_cri -= dt
	_effets(dt)
	if not vivant: return
	var jp: Vector3 = combat.position_joueur()
	var dist := _plat(jp)
	if etourdi > 0.0:
		_jouer("touche", 0.5)
		_poser(dt)
		return
	var k := 0.45 if ralenti > 0.0 else 1.0
	match etat:
		"repos", "erre":
			if _voit_joueur(dist):
				_en_garde()
			elif etat == "repos":
				_jouer("repos")
				if t > 3.0 + fmod(float(get_instance_id() % 7), 3.0):
					var a := randf() * TAU
					cible_erre = maison + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 8.0)
					etat = "erre"; t = 0.0
			else:
				_jouer("marche")
				if not _aller(cible_erre, vitesse * 0.32 * k, dt) or _plat(cible_erre) < 0.6 or t > 9.0:
					etat = "repos"; t = 0.0
		"poursuit":
			if not combat.peut_etre_vise() or _plat(maison) > laisse or dist > 48.0:
				_rentrer()
			else:
				_vise_joueur(jp, dt)
				if boss:
					t_special -= dt
					if t_special <= 0.0 and dist < 16.0: _grand_coup(jp); return
				if tireur:
					if dist < 4.5: _jouer("course"); _aller(global_position + (global_position - jp).normalized() * 3.0, vitesse * 0.6 * k, dt)
					elif dist < portee:
						if t_attaque <= 0.0: _attaquer()
						else: _jouer("repos")
					else: _jouer("course"); _aller(jp, vitesse * k, dt)
				elif dist <= portee + rayon + 0.35:
					if t_attaque <= 0.0: _attaquer()
					else: _jouer("repos")
				else:
					_jouer("course"); _aller(jp, vitesse * k, dt)
		"attaque":
			if t < duree_attaque * 0.4: _vise_joueur(jp, dt)
			if not frappe_faite and t >= duree_attaque * (0.62 if special else 0.45):
				frappe_faite = true
				_frapper(jp, dist)
			if t >= duree_attaque:
				etat = "poursuit"; t = 0.0; special = false
		"touche":
			if t > 0.4: etat = "poursuit"; t = 0.0
		"retour":
			_jouer("course")
			pv = minf(pv_max, pv + pv_max * 0.25 * dt)
			if not _aller(maison, vitesse, dt) or _plat(maison) < 1.5 or t > 20.0:
				etat = "repos"; t = 0.0; en_colere = false
				if t > 20.0: global_position = maison
	_poser(dt)

func _plat(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()

func _voit_joueur(dist: float) -> bool:
	if not combat.peut_etre_vise(): return false
	if passif and not en_colere: return false
	var r := 11.0
	if combat.nuit(): r = 14.0
	if dans_donjon: r = 13.0
	if boss: r = 17.0
	if dist > r: return false
	if dans_donjon and absf(combat.position_joueur().y - global_position.y) > 5.0: return false
	return true

func _en_garde() -> void:
	etat = "poursuit"; t = 0.0
	en_colere = true
	t_attaque = maxf(t_attaque, 0.4)
	if _t_cri <= 0.0: combat.son_monstre(self, "cri"); _t_cri = 6.0

func _rentrer() -> void:
	etat = "retour"; t = 0.0

func _vise_joueur(jp: Vector3, dt: float) -> void:
	var v := jp - global_position
	if Vector2(v.x, v.z).length() > 0.05: face = lerp_angle(face, atan2(v.x, v.z), 1.0 - exp(-dt * 8.0))

func _attaquer() -> void:
	var role := "attaque"
	if String(anims.attaque2) != "" and randf() < 0.35: role = "attaque2"
	var n := String(anims[role]) if String(anims[role]) != "" else String(anims.attaque)
	var l := ap.get_animation(n).length if n != "" and ap else 1.0
	var voulu := 1.35 if boss else 1.0
	var vit := clampf(l / voulu, 0.7, 2.2)
	duree_attaque = l / vit
	etat = "attaque"; t = 0.0; frappe_faite = false; special = false
	t_attaque = duree_attaque + (randf_range(1.5, 2.1) if boss else randf_range(1.7, 2.6))
	_jouer(role, vit, true)
	combat.son_monstre(self, "attaque")

func _frapper(jp: Vector3, dist: float) -> void:
	if special:
		combat.zone_monstre(self, _cible_special, 5.5, atk * 1.6)
		return
	var deg := atk * 0.7 * randf_range(0.85, 1.15)
	if tireur:
		combat.projectile_monstre(self, centre() + Vector3(sin(face), 0, cos(face)) * rayon, deg)
		return
	var v := jp - global_position
	var devant := Vector2(v.x, v.z).normalized().dot(Vector2(sin(face), cos(face))) > 0.25
	if dist <= portee + rayon + 0.95 and devant and absf(jp.y - global_position.y) < hauteur + 1.5:
		combat.blesser_joueur(deg, self)

var _cible_special := Vector3.ZERO
## le gardien prépare un grand coup : un cercle rouge marque l'endroit, on a le temps de s'écarter
func _grand_coup(jp: Vector3) -> void:
	t_special = randf_range(8.0, 11.0)
	_cible_special = jp
	var n := String(anims.attaque2) if String(anims.attaque2) != "" else String(anims.attaque)
	var l := ap.get_animation(n).length if n != "" and ap else 1.0
	duree_attaque = 1.9
	etat = "attaque"; t = 0.0; frappe_faite = false; special = true
	t_attaque = 2.4
	_jouer("attaque2" if String(anims.attaque2) != "" else "attaque", clampf(l / 1.9, 0.5, 2.0), true)
	combat.alerte_zone(jp, 5.5, duree_attaque * 0.62)
	combat.son_monstre(self, "cri")

# ---------------------------------------------------------------- coups reçus
func subir(v: float, element: String, depuis: Vector3) -> float:
	if not vivant: return 0.0
	var k := 1.5 if faible(element) else 1.0
	var deg := maxf(1.0, v * k - def * 0.5)
	pv -= deg
	_t_flash = 0.09
	en_colere = true
	if pv <= 0.0:
		_mourir()
		return deg
	if etat in ["repos", "erre", "retour"]: _en_garde()
	match element:
		"feu": brulure = 3.0; brulure_dps = deg * 0.1
		"glace": ralenti = 3.0
		"foudre": etourdi = maxf(etourdi, 0.25 if boss else 0.8)
	if etat != "attaque" and not boss and randf() < 0.55:
		etat = "touche"; t = 0.0
		_jouer("touche", 1.3, true)
		var r := global_position - depuis; r.y = 0.0
		if r.length() > 0.01: _aller(global_position + r.normalized() * 2.0, 6.0, 0.06)
	return deg

func _mourir() -> void:
	vivant = false; etat = "mort"
	pv = 0.0
	_jouer("mort", 1.0, true)
	for m in _maillages: m.material_overlay = null
	mort.emit(self)
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(self, "global_position:y", global_position.y - hauteur * 0.6 - 0.4, 1.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

func _effets(dt: float) -> void:
	ralenti = maxf(0.0, ralenti - dt); etourdi = maxf(0.0, etourdi - dt)
	if brulure > 0.0:
		brulure -= dt; _t_brule -= dt
		if _t_brule <= 0.0:
			_t_brule = 0.6
			pv -= brulure_dps * 0.6
			combat.brulure_monstre(self, brulure_dps * 0.6)
			if pv <= 0.0: _mourir(); return
	if _mat_flash == null:
		_mat_flash = StandardMaterial3D.new(); _mat_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _mat_flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat_flash.albedo_color = Color(1, 0.9, 0.8, 0.55)
		_mat_froid = _mat_flash.duplicate(); _mat_froid.albedo_color = Color(0.3, 0.55, 1.0, 0.35)
	var voulu: StandardMaterial3D = null
	if _t_flash > 0.0: _t_flash -= dt; voulu = _mat_flash
	elif ralenti > 0.0: voulu = _mat_froid
	for m in _maillages:
		if m.material_overlay != voulu: m.material_overlay = voulu

# ---------------------------------------------------------------- déplacements
func _aller(vers: Vector3, v: float, dt: float) -> bool:
	var dir := vers - global_position; dir.y = 0.0
	if dir.length() < 0.05: return false
	dir = dir.normalized()
	for a: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var dd := dir.rotated(Vector3.UP, a)
		var np := global_position + dd * v * dt
		if _libre(np, dd):
			global_position.x = np.x; global_position.z = np.z
			if etat != "touche": face = lerp_angle(face, atan2(dd.x, dd.z), 1.0 - exp(-dt * 9.0))
			return true
	return false

func _libre(p: Vector3, dir: Vector3) -> bool:
	if dans_donjon:
		var w := get_world_3d()
		if w == null: return true
		var a := global_position + Vector3(0, 0.7, 0)
		var q := PhysicsRayQueryParameters3D.create(a, p + Vector3(0, 0.7, 0) + dir * rayon * 0.8)
		q.collision_mask = 1
		return w.direct_space_state.intersect_ray(q).is_empty()
	if not Foret.libre(p.x, p.z, minf(rayon * 0.5, 0.8)): return false
	if combat.mouille(p.x, p.z): return false
	return true

func _sol(p: Vector3) -> float:
	if not dans_donjon: return WD.h(p.x, p.z)
	var w := get_world_3d()
	if w == null: return p.y
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.8, 0), p - Vector3(0, 6.0, 0))
	q.collision_mask = 1
	var r := w.direct_space_state.intersect_ray(q)
	return float((r.position as Vector3).y) if not r.is_empty() else p.y

func _poser(dt: float) -> void:
	_t_sol -= dt
	if _t_sol <= 0.0 or not dans_donjon:
		_t_sol = 0.12
		_sol_y = _sol(Vector3(global_position.x, (global_position.y - vol_eff) if dans_donjon else global_position.y, global_position.z))
	var h_vol := vol
	if vol > 0.0 and etat == "attaque": h_vol = minf(vol, 1.0)
	vol_eff = lerpf(vol_eff, h_vol, 1.0 - exp(-dt * 3.0))
	var y := _sol_y + vol_eff
	if vol > 0.0: y += sin(t * 2.2 + float(get_instance_id() % 13)) * 0.18
	global_position.y = lerpf(global_position.y, y, 1.0 - exp(-dt * 14.0)) if absf(global_position.y - y) < 3.0 else y
	rotation.y = face

func _jouer(role: String, vitesse_anim := 1.0, relancer := false) -> void:
	if ap == null:
		# sans animation : il penche quand il frappe ou tombe
		if role == "mort": modele.rotation.z = lerpf(modele.rotation.z, 1.4, 0.5)
		return
	var n := String(anims.get(role, ""))
	if n == "": n = String(anims.get("repos", ""))
	if n == "": return
	if n == _anim and not relancer: return
	_anim = n
	ap.play(n, 0.18, vitesse_anim)
	if relancer: ap.seek(0.0, true)
