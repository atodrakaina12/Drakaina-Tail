class_name Coffres extends Node
## Les coffres des donjons (étape 16) : au fond des salles en cul-de-sac. Une lueur dorée montre ceux qui sont encore
## fermés ; E pour ouvrir : des joyaux, des objets, parfois un bijou. Ce qui est ouvert le reste (enregistré).

var jeu
var ouverts := {}            # donjon -> {indice: true}
var _lueurs: Array = []
var _rng := RandomNumberGenerator.new()
var _t := 0.0

func setup(j) -> void:
	jeu = j
	_rng.randomize()

func _id() -> String:
	return String(jeu.donjon.def.get("id", "?")) if jeu.donjon else ""

## en entrant dans un donjon : une lueur sur chaque coffre fermé
func entrer() -> void:
	sortir()
	if jeu.donjon == null: return
	var o: Dictionary = ouverts.get(_id(), {})
	for i in jeu.donjon.coffres.size():
		if o.has(i): _lueurs.append(null); continue
		var p: Vector3 = jeu.donjon.coffres[i]
		var n := Node3D.new(); jeu.add_child(n); n.global_position = p + Vector3(0, 1.1, 0)
		var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.8, 0.35); l.light_energy = 1.6; l.omni_range = 3.5
		n.add_child(l)
		var part := Effets.particules(14, 1.2, 0.12, Color(1.0, 0.8, 0.3), Color(1.0, 0.95, 0.7))
		part.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; part.emission_sphere_radius = 0.5
		part.direction = Vector3.UP; part.initial_velocity_min = 0.2; part.initial_velocity_max = 0.6; part.gravity = Vector3.ZERO
		n.add_child(part); part.emitting = true
		_lueurs.append(n)

func sortir() -> void:
	for n in _lueurs:
		if n != null and is_instance_valid(n): (n as Node).queue_free()
	_lueurs.clear()

## l'indice du coffre fermé à portée de main (-1 sinon)
func proche() -> int:
	if jeu.donjon == null: return -1
	var p: Vector3 = jeu.player.global_position
	var o: Dictionary = ouverts.get(_id(), {})
	for i in jeu.donjon.coffres.size():
		if o.has(i) or (jeu.donjon is LieuSecret and jeu.donjon.verrou == i): continue
		var c: Vector3 = jeu.donjon.coffres[i]
		if Vector2(c.x - p.x, c.z - p.z).length() < 2.2 and absf(c.y - p.y) < 2.0: return i
	return -1

func ouvrir(i: int) -> void:
	if i < 0 or jeu.donjon == null: return
	var id := _id()
	if not ouverts.has(id): ouverts[id] = {}
	ouverts[id][i] = true
	if jeu.donjon is LieuSecret and i == jeu.donjon.grand: _grand_tresor(i); return
	var H: Heros = jeu.combat.heros
	var niv: int = jeu.combat._niv_donjon
	var b := Objets.butin_coffre(niv, _rng)
	H.joyaux += int(b.joyaux)
	var t := ["%d joyaux" % int(b.joyaux)]
	for k in b.objets:
		H.objets[k] = int(H.objets.get(k, 0)) + int(b.objets[k])
		t.append(Sorts.quantite(String(k), int(b.objets[k])))
	if b.has("equipement"):
		var e := String(b.equipement)
		H.sac[e] = int(H.sac.get(e, 0)) + 1
		t.append(String(Objets.EQUIPEMENTS[e].n))
	H.change.emit()
	var p: Vector3 = jeu.donjon.coffres[i]
	Effets.eclat(jeu, p + Vector3(0, 0.9, 0), Color(1.0, 0.8, 0.3), Color(1, 1, 1), 40, 0.25, 4.0, 4.0)
	jeu.combat.son("victoire", p, -2.0)
	if i < _lueurs.size() and _lueurs[i] != null and is_instance_valid(_lueurs[i]): (_lueurs[i] as Node).queue_free(); _lueurs[i] = null
	jeu._toast("Coffre : " + ", ".join(t) + ".")
	jeu.combat.hud.maj_tout()

## le grand trésor d'un lieu secret : beaucoup de joyaux, une belle expérience et une pièce unique
func _grand_tresor(i: int) -> void:
	var H: Heros = jeu.combat.heros; var s: Dictionary = jeu.donjon.def.secret_lieu
	var j := 4000 + 200 * int(s.niv); H.joyaux += j
	H.objets["hipot"] = int(H.objets.get("hipot", 0)) + 3; H.objets["plume"] = int(H.objets.get("plume", 0)) + 2
	var e := String(s.tresor); H.sac[e] = int(H.sac.get(e, 0)) + 1
	H.gagner_xp(int(Heros.xp_requise(H.niveau) * 1.3))
	var t := "GRAND TRÉSOR : %s (%s), %d joyaux et de l'expérience !" % [String(Objets.EQUIPEMENTS[e].n), Objets.description(e), j]
	if _tous_ouverts() and int(H.sac.get("couronne_secrets", 0)) == 0:
		H.sac["couronne_secrets"] = 1
		t += " Et tu as percé tous les secrets du royaume : la %s est à toi !" % String(Objets.EQUIPEMENTS.couronne_secrets.n)
	H.change.emit()
	var p: Vector3 = jeu.donjon.coffres[i]
	for k in 3: Effets.eclat(jeu, p + Vector3(0, 1.0 + 0.5 * k, 0), Color(1.0, 0.8, 0.3), Color(1, 1, 1), 60, 0.3, 6.0, 5.0)
	jeu.combat.son("victoire", p, 2.0)
	if i < _lueurs.size() and _lueurs[i] != null and is_instance_valid(_lueurs[i]): (_lueurs[i] as Node).queue_free(); _lueurs[i] = null
	jeu._toast(t); jeu.combat.hud.maj_tout()

func _tous_ouverts() -> bool:
	for s: Dictionary in jeu.secrets.liste: if not (ouverts.get(String(s.id), {}) as Dictionary).has(0): return false
	return true

func _process(dt: float) -> void:
	if jeu == null or jeu.donjon == null: return
	_t -= dt
	if _t > 0.0: return
	_t = 0.3
	if proche() >= 0: jeu.combat.info(Touches.nom("interagir") + " : ouvrir le coffre")

func vers_dict() -> Dictionary:
	var d := {}
	for k in ouverts: d[k] = (ouverts[k] as Dictionary).keys()
	return d

func depuis_dict(d: Dictionary) -> void:
	ouverts = {}
	for k in d:
		ouverts[String(k)] = {}
		for i in d[k]: ouverts[String(k)][int(i)] = true
