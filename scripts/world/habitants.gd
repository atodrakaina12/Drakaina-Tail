class_name Habitants extends Node3D
## Les habitants des villes (assets/villes/habitants.json, fait par tools/villes/habitants.py) : seuls ceux qui sont
## près du joueur existent et sont animés. Les passants vont et viennent dans leurs rues, les autres restent à leur
## place (marchands, gardes, prêtres, mages des guildes). On leur parle avec E.

const PRES := 62.0           # distance où ils apparaissent
const LOIN := 80.0           # distance où ils disparaissent
var MAX := 18                 # au plus ; réduit pour les captures (rendu logiciel sans carte graphique)
const CASE := 64.0
var defs := {}               # id -> définition
var cases := {}              # case de 64 m -> [id] (les passants sont rangés dans toutes les cases de leur trajet)
var vivants := {}            # id -> Habitant
var file := []
var _t := 0.0
var _creer := 0.0
var trace := false           # captures : la mémoire après chaque habitant créé
static func rss() -> int:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null: return 0
	for l in f.get_as_text().split("\n"):
		if l.begins_with("VmRSS:"): return int(l.split(":")[1].strip_edges().split(" ")[0]) / 1024
	return 0
var nuit := false            # la nuit, les passants sont rentrés chez eux (les gardes et les mages restent)

func setup() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/habitants.json"))
	if not (d is Dictionary): return
	for vid in d.villes:
		for h in d.villes[vid]:
			h["ville"] = vid
			defs[h.id] = h
			var vues := {}
			var pts: Array = h.get("chemin", [[h.x, h.z]])
			for p in pts:
				var k := Vector2i(floori(float(p[0]) / CASE), floori(float(p[1]) / CASE))
				if vues.has(k): continue
				vues[k] = true
				if not cases.has(k): cases[k] = []
				cases[k].append(h.id)

## un habitant de plus (les personnages des quêtes qui n'ont pas pris la place d'un habitant)
func ajouter(h: Dictionary) -> void:
	defs[String(h.id)] = h
	var k := Vector2i(floori(float(h.x) / CASE), floori(float(h.z) / CASE))
	if not cases.has(k): cases[k] = []
	if not (String(h.id) in cases[k]): cases[k].append(String(h.id))

## distance d'un habitant (pas encore créé) au joueur : sa place, ou le point le plus proche de son trajet
func _distance(h: Dictionary, p: Vector3) -> float:
	if not h.has("chemin"): return Vector2(float(h.x) - p.x, float(h.z) - p.z).length()
	var best := 1e9
	for q in h.chemin: best = minf(best, Vector2(float(q[0]) - p.x, float(q[1]) - p.z).length())
	return best

func update(p: Vector3, delta: float) -> void:
	if jeu and jeu.player: exclus = [(jeu.player as CollisionObject3D).get_rid()]
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		var voulus := []
		var vus := {}
		var c0 := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for id in cases.get(c0 + Vector2i(dx, dz), []):
					if vus.has(id): continue
					vus[id] = true
					if nuit and defs[id].has("chemin") and not vivants.has(id): continue
					var d: float = (vivants[id] as Node3D).global_position.distance_to(p) if vivants.has(id) else _distance(defs[id], p)
					if d < PRES: voulus.append([d, id])
		voulus.sort_custom(func(a, b): return a[0] < b[0])
		voulus = voulus.slice(0, MAX)
		var garder := {}
		for v in voulus: garder[v[1]] = true
		for id in vivants.keys():
			var n: Habitant = vivants[id]
			var rentre := nuit and n.chemin.size() >= 2 and n.global_position.distance_to(p) > 25.0
			if (rentre or not garder.has(id) and n.global_position.distance_to(p) > LOIN) and not n.parle:
				n.queue_free(); vivants.erase(id)
		file.clear()
		for v in voulus:
			if not vivants.has(v[1]): file.append(v[1])
	# une création toutes les deux images : pas d'à-coups en arrivant en ville
	_creer -= delta
	if not file.is_empty() and _creer <= 0.0 and vivants.size() < MAX + 4:
		_creer = 0.03
		var id: String = file.pop_front()
		if not vivants.has(id):
			if trace: print("  création de %s (%s, %s)…" % [id, String(defs[id].look.get("model", "")), String(defs[id].look.get("coiffure", ""))])
			var n := Habitant.new(); n.name = "H_" + id
			add_child(n)
			n.setup(defs[id], p)
			_degager(n)
			vivants[id] = n
			if trace: print("  habitant %s (%s, %s) · mémoire %d Mo" % [id, String(defs[id].look.get("model", "")), String(defs[id].look.get("coiffure", "")), Habitants.rss()])
	for id in vivants: (vivants[id] as Habitant).tick(delta, p)

# ---------------------------------------------------------------- ne jamais rester coincé dans un escalier ou un mur (3.3.2)
static var exclus: Array[RID] = []     # le joueur
var jeu: Node

## un corps solide (mur, perron, escalier, étal, tronc) à l'endroit où se tiendrait quelqu'un ?
func bloque(x: float, z: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new(); c.radius = 0.34; c.height = 1.45
	q.shape = c; q.exclude = exclus
	q.transform = Transform3D(Basis.IDENTITY, Vector3(x, WD.h(x, z) + 0.32 + 0.725, z))
	for r in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if r.collider is StaticBody3D and String(r.collider.name) != "SolPhysique": return true
	return false

## à découvert : rien au-dessus (ni toit, ni marche, ni dalle) ; sinon on pourrait le poser à l'intérieur d'un bâtiment
func _decouvert(x: float, z: float) -> bool:
	var h := WD.h(x, z); var esp := get_world_3d().direct_space_state
	for d: Vector2 in [Vector2.ZERO, Vector2(0.35, 0), Vector2(-0.35, 0), Vector2(0, 0.35), Vector2(0, -0.35)]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x + d.x, h + 60.0, z + d.y), Vector3(x + d.x, h + 0.35, z + d.y))
		q.exclude = exclus
		var r := esp.intersect_ray(q)
		if not r.is_empty() and r.collider is StaticBody3D and String(r.collider.name) != "SolPhysique": return false
	return true

## la place libre la plus proche
func place_libre(x: float, z: float) -> Vector2:
	if not bloque(x, z): return Vector2(x, z)
	for i in range(1, 46):
		var r := i * 0.4
		for k in 16:
			var a := k * TAU / 16.0 + i * 0.3
			var px := x + cos(a) * r; var pz := z + sin(a) * r
			if jeu and jeu._wet(px, pz): continue
			if not bloque(px, pz) and _decouvert(px, pz): return Vector2(px, pz)
	return Vector2(x, z)

func _degager(n: Habitant) -> void:
	if n.chemin.size() >= 2 or bool(n.def.get("degage", false)): return
	n.def["degage"] = true
	var p := place_libre(float(n.def.x), float(n.def.z))
	n.def.x = p.x; n.def.z = p.y
	n.global_position = Vector3(p.x, WD.h(p.x, p.y), p.y)

## l'habitant le plus proche, à portée de voix
func proche(p: Vector3, rmax := 2.8) -> Habitant:
	var best: Habitant = null; var bd := rmax
	for id in vivants:
		var n: Habitant = vivants[id]
		var d := Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length()
		if d < bd and absf(n.global_position.y - p.y) < 2.5: bd = d; best = n
	return best

func vider() -> void:
	for id in vivants: (vivants[id] as Node).queue_free()
	vivants.clear(); file.clear(); _t = 0.0


class Habitant extends Node3D:
	var def: Dictionary
	var acteur: Actor
	var chemin := PackedVector2Array()
	var i := 0
	var sens := 1
	var pause := 0.0
	var vitesse := 1.15
	var parle := false
	var cap := 0.0
	var etiquette: Label3D
	var marque: Label3D              # « ! » ou « ? » des quêtes
	var _ressorts := -1               # cheveux et vêtements qui bougent : 1 de près, 0 de loin
	var _retard := 0.0                # temps d'animation à rattraper
	var _tour := randi() % 8
	var _t_sol := 0.0
	var _sol := INF                   # hauteur du sol sous ses pieds, marches et ponts compris

	func nom() -> String:
		return String(def.get("n", "Habitant"))

	func setup(d: Dictionary, joueur: Vector3) -> void:
		def = d
		acteur = Actor.new(); acteur.name = "Corps"; add_child(acteur)
		var look: Dictionary = d.get("look", {})
		acteur.setup(String(look.get("model", "fille")), String(look.get("coiffure", "")), String(look.get("tenue", "")))
		acteur.apply_look(look)
		var p0 := Vector2(float(d.x), float(d.z))
		if d.has("chemin"):
			for q in d.chemin: chemin.append(Vector2(float(q[0]), float(q[1])))
			# il apparaît sur son trajet, plutôt loin du joueur (pas sous son nez)
			var best := 0; var bd := -1.0
			for k in chemin.size():
				var dj := chemin[k].distance_to(Vector2(joueur.x, joueur.z))
				var score := dj if dj < 45.0 else 90.0 - dj
				if score > bd: bd = score; best = k
			i = best; p0 = chemin[best]
			sens = 1 if best < chemin.size() - 1 else -1
			vitesse = randf_range(0.95, 1.35)
		global_position = Vector3(p0.x, WD.h(p0.x, p0.y), p0.y)
		cap = float(d.get("a", 0.0))
		acteur.rotation.y = cap
		acteur.mode_habitant()
		etiquette = Label3D.new(); etiquette.name = "Nom"
		etiquette.text = nom()
		etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		etiquette.font_size = 44; etiquette.pixel_size = 0.004; etiquette.outline_size = 10
		etiquette.modulate = Color(1.0, 0.93, 0.72) if String(d.get("r", "")) in ["guilde", "mage"] else Color(0.95, 0.95, 0.95)
		etiquette.position = Vector3(0, 1.95 * float(look.get("taille", 1.0)), 0)
		etiquette.no_depth_test = false
		etiquette.visible = false
		add_child(etiquette)

	## « ! » (une quête à proposer), « ? » (on l'attend), « » : rien
	func marquer(t: String) -> void:
		if t == "":
			if marque: marque.visible = false
			return
		if marque == null:
			marque = Label3D.new(); marque.name = "Quete"
			marque.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			marque.font_size = 120; marque.pixel_size = 0.006; marque.outline_size = 22
			marque.modulate = Color(1.0, 0.82, 0.25); marque.outline_modulate = Color(0.25, 0.12, 0.0)
			marque.font = load("res://assets/fonts/CinzelDecorative-Black.ttf")
			marque.position = Vector3(0, 2.55 * float(def.get("look", {}).get("taille", 1.0)), 0)
			add_child(marque)
		marque.text = t
		marque.visible = true

	func tick(delta: float, pj: Vector3) -> void:
		if marque and marque.visible: marque.position.y = 2.55 * float(def.get("look", {}).get("taille", 1.0)) + sin(Time.get_ticks_msec() * 0.003) * 0.08
		var d := global_position.distance_to(pj)
		etiquette.visible = d < 10.0 and bool(Reglages.valeurs.noms)
		var r := 1 if d < 12.0 else 0
		if r != _ressorts: _ressorts = r; acteur.set_lod(r == 1)
		acteur.porter_ombre(d < (32.0 if acteur._ombre else 28.0))
		var v := 0.0
		if parle:
			var to := pj - global_position
			cap = lerp_angle(cap, atan2(to.x, to.z), 1.0 - exp(-delta * 6.0))
		elif chemin.size() >= 2:
			if pause > 0.0:
				pause -= delta
			else:
				var pos := Vector2(global_position.x, global_position.z)
				var to := chemin[i] - pos
				var dist := to.length()
				if dist < 0.35:
					i += sens
					if i >= chemin.size() or i < 0:
						sens = -sens; i = clampi(i + 2 * sens, 0, chemin.size() - 1)
						pause = randf_range(1.5, 6.0)
				else:
					var dir := to / dist
					# il ralentit et s'écarte un peu s'il croise le joueur
					var vers_j := Vector2(pj.x, pj.z) - pos
					var vit := vitesse
					if vers_j.length() < 1.6 and vers_j.dot(dir) > 0.0: vit *= 0.3
					pos += dir * minf(dist, vit * delta)
					cap = lerp_angle(cap, atan2(dir.x, dir.y), 1.0 - exp(-delta * 5.0))
					global_position = Vector3(pos.x, _hauteur(pos, delta, d), pos.y)
					v = vit
		acteur.rotation.y = cap
		_retard += delta; _tour += 1
		# de loin, l'animation avance une image sur deux ou sur quatre ; hors de la vue, presque jamais
		var pas := 1 if d < 16.0 else (2 if d < 34.0 else 4)
		if d > 5.0:
			var cam := get_viewport().get_camera_3d()
			if cam and not cam.is_position_in_frustum(global_position + Vector3(0, 1, 0)) and not cam.is_position_in_frustum(global_position + Vector3(0, 1.9, 0)): pas = 12
		if _tour % pas == 0:
			acteur.drive(_retard, v, 0.0, 0.0, false)
			acteur.tree.advance(_retard)
			_retard = 0.0

	## les passants montent les marches et les ponts au lieu de passer au travers
	func _hauteur(pos: Vector2, delta: float, d: float) -> float:
		var h := WD.h(pos.x, pos.y)
		if d > 45.0: _sol = h; return h
		_t_sol -= delta
		if _t_sol <= 0.0 or _sol == INF:
			_t_sol = 0.08
			var haut := maxf(h, global_position.y)
			var q := PhysicsRayQueryParameters3D.create(Vector3(pos.x, haut + 1.3, pos.y), Vector3(pos.x, h - 0.5, pos.y))
			q.exclude = Habitants.exclus
			var r := get_world_3d().direct_space_state.intersect_ray(q)
			_sol = maxf(h, (r.position as Vector3).y) if not r.is_empty() and r.collider is StaticBody3D and (r.normal as Vector3).y > 0.6 else h
		return move_toward(global_position.y, _sol, delta * (1.6 + 4.0 * absf(_sol - global_position.y)))
