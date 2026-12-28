class_name Folk extends Node3D
## Les 404 habitants de la 1.5.0 (aubergistes, épiciers, cochers, passeurs, gardes, villageois…),
## à leur place dans chaque ville ; seuls ceux proches du joueur sont créés (et animés).

const NEAR := 70.0
const FAR := 85.0
const MAX_LIVE := 26
static var by_id := {}       # id -> données de la 1.5.0
var live := {}               # id -> Habitant
var timer := 0.0
var marker_func: Callable
var show_names := 1          # 0 jamais, 1 de près, 2 toujours
var queue := []

const FEM := ["ière", "euse", "esse", "rice", "ante", "ienne", "enne", "Dame", "Reine", "Princesse", "Sœur", "Mère", "Grand-mère", "Petite", "Fille", "Habitante", "Gardienne", "Actrice", "Postière", "Madame", "Lady", "Duchesse", "Prêtresse", "Sorcière", "Mina", "Lisa", "Célia", "Elsa", "Hélia"]

static func load_data():
	if not by_id.is_empty(): return
	for n in WD.d.npcs: by_id[n.id] = n

static func name_of(id: String) -> String:
	return String(by_id[id].n) if by_id.has(id) else id

static func data_pos(id: String) -> Vector3:
	if not by_id.has(id): return Vector3.ZERO
	var n: Dictionary = by_id[id]
	return Vector3(n.x, WD.h(n.x, n.z), n.z)

static func gender(n: Dictionary) -> String:
	if n.has("vrm"): return "fille" if n.vrm == "fille" else "homme"
	if n.has("L") and n.L.has("sex"): return "fille" if n.L.sex == "femme" else "homme"
	var nm: String = n.n
	var first := nm.split(" ")[0]
	for k in FEM:
		if first.ends_with(k) or nm.begins_with(k) or (k.length() > 3 and nm.contains(" " + k)): return "fille"
	if first.ends_with("ier") or first.ends_with("eur") or first.ends_with("ier") or first.begins_with("Maître") or first.begins_with("Garde"):
		return "homme"
	return "fille" if absi(hash(n.id)) % 2 == 0 else "homme"

## répliques selon le métier quand la 1.5.0 n'en donne pas
static func role_lines(n: Dictionary) -> Array:
	if n.has("say"): return n.say
	var t := String(WD.town_by_id[n.town].n) if n.town != null and WD.town_by_id.has(n.town) else "Fiora"
	if n.has("shop"):
		if n.shop == "food": return ["Du pain chaud, des fruits, de l'eau fraîche… De quoi tenir la route !", "Rien de tel qu'un bon repas avant une mission."]
		return ["Potions, éthers, plumes de phénix… Tout ce qu'il faut pour partir en mission.", "Mes prix sont les plus honnêtes de %s !" % t]
	if n.has("inn"): return ["Une chambre pour la nuit ? Les lits sont moelleux et la soupe est chaude.", "Repose-toi : tu repartiras en pleine forme."]
	if n.has("coach"): return ["Mes chevaux connaissent toutes les routes du royaume.", "Où veux-tu aller ? Je t'y emmène pour quelques joyaux."]
	if n.has("gear"): return ["Une bonne tenue peut te sauver la vie.", "Regarde mes armes et mes tenues, elles sont solides."]
	if n.has("boat"): return ["Ma barque est prête. La mer est calme aujourd'hui.", "Je peux te faire traverser, si tu veux."]
	if n.has("stable"): return ["Mes montures sont les plus rapides de Fiora.", "Un cheval, un loup des neiges, un chameau… Il y en a pour tous les voyages."]
	return ["Bienvenue à %s !" % t, "Il fait bon vivre à %s." % t, "Tu es de la guilde Drakaina Tail ? Ça se voit !"]

func setup() -> void:
	load_data()

func update(p: Vector3, delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		timer = 0.5
		var want := []
		for id in by_id:
			var n: Dictionary = by_id[id]
			var dx: float = n.x - p.x; var dz: float = n.z - p.z
			if absf(dx) < NEAR and absf(dz) < NEAR:
				var d := sqrt(dx * dx + dz * dz)
				if d < NEAR: want.append([d, id])
		want.sort_custom(func(a, b): return a[0] < b[0])
		want = want.slice(0, MAX_LIVE)
		var keep := {}
		for w in want: keep[w[1]] = true
		for id in live.keys():
			var h: Habitant = live[id]
			if not keep.has(id) and h.global_position.distance_to(p) > FAR:
				h.queue_free(); live.erase(id)
		queue.clear()
		for w in want:
			if not live.has(w[1]): queue.append(w[1])
	# deux créations par image au plus (pas d'à-coups)
	var made := 0
	while not queue.is_empty() and made < 2 and live.size() < MAX_LIVE + 4:
		var id: String = queue.pop_front()
		if live.has(id): continue
		var h := Habitant.new(); h.name = "H_" + id
		add_child(h)
		h.setup(by_id[id])
		if marker_func.is_valid(): h.set_marker(marker_func.call(id))
		live[id] = h
		made += 1
	for id in live:
		(live[id] as Habitant).update_view(p, show_names)

func refresh_markers():
	if not marker_func.is_valid(): return
	for id in live: (live[id] as Habitant).set_marker(marker_func.call(id))

func pos_of(id: String) -> Vector3:
	if live.has(id): return (live[id] as Node3D).global_position
	return data_pos(id)

func nearest(p: Vector3, max_d := 2.8) -> Habitant:
	var best: Habitant = null; var bd := max_d
	for id in live:
		var h: Habitant = live[id]
		var d := h.global_position.distance_to(p)
		if d < bd: bd = d; best = h
	return best

func clear_all():
	for id in live: (live[id] as Node).queue_free()
	live.clear(); queue.clear(); timer = 0.0


class Habitant extends Node3D:
	var id := ""
	var d: Dictionary
	var actor: Actor
	var name_lbl: Label3D
	var role_lbl: Label3D
	var mark: Label3D
	var base_angle := 0.0
	var facing := 0.0
	var talk_target := Vector3.INF
	var t := 0.0
	var home := Vector3.ZERO
	var wander := 0.0
	var goal := Vector3.INF
	var pause := 0.0
	var body: AnimatableBody3D
	var top := 2.0
	var rng := RandomNumberGenerator.new()

	func setup(data: Dictionary):
		d = data; id = data.id
		rng.seed = hash(id)
		actor = Actor.new(); add_child(actor)
		var model := Folk.gender(d)
		actor.setup(model)
		var lk := {"taille": float(d.get("vh", 1.0))}
		var lo: Dictionary = d.get("look", {})
		if lo.has("robe"): lk["tenue"] = Color(lo.robe)
		if lo.has("robe2"): lk["accents"] = Color(lo.robe2)
		if lo.has("hair"): lk["cheveux"] = Color(lo.hair)
		if d.has("L"):
			var L: Dictionary = d.L
			if L.has("skin"): lk["peau"] = Color(L.skin)
			if L.has("hairC"): lk["cheveux"] = Color(L.hairC)
			if L.has("eyeC"): lk["yeux"] = Color(L.eyeC)
		actor.apply_look(lk)
		actor.tree.active = false
		actor.ap.play("m/idle")
		actor.ap.seek(rng.randf() * 2.0, true)
		home = Vector3(d.x, WD.h(d.x, d.z), d.z)
		global_position = home
		base_angle = float(d.get("ry", 0.0)); facing = base_angle
		actor.rotation.y = facing
		if d.has("hx0") and not d.has("shop") and not d.has("inn") and not d.has("coach") and not d.has("gear"):
			wander = clampf(float(d.get("wt", 2.0)), 1.5, 5.0)
			pause = rng.randf_range(1.0, 5.0)
		top = 1.95 * float(d.get("vh", 1.0)) + 0.12
		name_lbl = Label3D.new(); name_lbl.text = d.n
		name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; name_lbl.position = Vector3(0, top, 0)
		name_lbl.font_size = 40; name_lbl.pixel_size = 0.0036; name_lbl.outline_size = 12
		name_lbl.modulate = Color(1, 0.95, 0.8); name_lbl.visible = false
		add_child(name_lbl)
		var role := ""
		if d.has("shop"): role = "Épicerie" if d.shop == "food" else "Objets"
		elif d.has("inn"): role = "Auberge"
		elif d.has("coach"): role = "Diligence"
		elif d.has("gear"): role = "Équipement"
		elif d.has("boat"): role = "Traversées"
		elif d.has("stable"): role = "Écurie"
		if role != "":
			role_lbl = Label3D.new(); role_lbl.text = "‹ %s ›" % role
			role_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; role_lbl.position = Vector3(0, top - 0.16, 0)
			role_lbl.font_size = 30; role_lbl.pixel_size = 0.0034; role_lbl.outline_size = 10
			role_lbl.modulate = Color(0.75, 0.9, 1.0); role_lbl.visible = false
			add_child(role_lbl)
		mark = Label3D.new(); mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; mark.position = Vector3(0, top + 0.42, 0)
		mark.font_size = 120; mark.pixel_size = 0.005; mark.outline_size = 22; mark.no_depth_test = true
		mark.outline_modulate = Color(0.15, 0.08, 0.02); mark.visible = false
		add_child(mark)
		# on ne traverse plus les habitants
		body = AnimatableBody3D.new(); body.sync_to_physics = false
		var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.34; cap.height = 1.7
		cs.shape = cap; cs.position = Vector3(0, 0.85, 0); body.add_child(cs)
		add_child(body)

	func lines() -> Array:
		return Folk.role_lines(d)

	func set_marker(m: String):
		if m == "":
			mark.visible = false; return
		mark.visible = true
		mark.text = "!" if m.begins_with("!") else "?"
		mark.modulate = Color(1.0, 0.8, 0.25) if m.ends_with("main") else Color(0.85, 0.9, 1.0)

	func talk_to(p: Vector3):
		talk_target = p
		goal = Vector3.INF
		actor.ap.play(["m/agree", "m/shake", "m/agree"][randi() % 3], 0.4)

	func end_talk():
		talk_target = Vector3.INF
		actor.ap.play("m/idle", 0.6)
		pause = rng.randf_range(2.0, 5.0)

	func _process(delta: float) -> void:
		t += delta
		var target := base_angle
		var moving := false
		if talk_target != Vector3.INF:
			target = atan2(talk_target.x - global_position.x, talk_target.z - global_position.z)
		elif wander > 0.0:
			if goal == Vector3.INF:
				pause -= delta
				if pause <= 0.0:
					var a := rng.randf() * TAU; var r := rng.randf_range(0.5, wander)
					var gx := home.x + cos(a) * r; var gz := home.z + sin(a) * r
					goal = Vector3(gx, WD.h(gx, gz), gz)
			else:
				var dv := goal - global_position; dv.y = 0.0
				if dv.length() < 0.15:
					goal = Vector3.INF; pause = rng.randf_range(2.0, 7.0)
					actor.ap.play("m/idle", 0.5)
				else:
					moving = true
					target = atan2(dv.x, dv.z)
					var step := dv.normalized() * minf(1.15 * delta, dv.length())
					var np := global_position + step
					np.y = WD.h(np.x, np.z)
					global_position = np
					if actor.ap.current_animation != "m/walk": actor.ap.play("m/walk", 0.4)
		var diff := wrapf(target - facing, -PI, PI)
		facing += clampf(diff, -3.5 * delta, 3.5 * delta)
		actor.rotation.y = facing
		if mark.visible: mark.position.y = top + 0.42 + sin(t * 2.6) * 0.06
		if talk_target != Vector3.INF and not actor.ap.is_playing(): actor.ap.play("m/idle", 0.5)
		if not moving and goal == Vector3.INF and talk_target == Vector3.INF and actor.ap.current_animation == "m/walk":
			actor.ap.play("m/idle", 0.5)

	func update_view(cam: Vector3, names: int):
		var dd := global_position.distance_to(cam)
		var show := names == 2 or (names == 1 and dd < 16.0)
		name_lbl.visible = show
		if role_lbl: role_lbl.visible = show and dd < 22.0
		if actor.secondary: actor.secondary.process_mode = Node.PROCESS_MODE_INHERIT if dd < 25.0 else Node.PROCESS_MODE_DISABLED
