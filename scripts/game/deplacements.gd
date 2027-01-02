class_name Deplacements extends Node
## La monture et les barques de la Refonte.
## X : siffler sa monture (elle accourt et s'arrête à côté), monter quand elle attend tout près, descendre.
## E : monter à bord d'une barque amarrée à un quai ou un rivage, puis accoster près de la terre ferme.
## Les barques sont posées au démarrage près des ports, des villes au bord de l'eau et des lacs.

var jeu: Node3D                 # la scène principale (main.gd)
var cheval: Monture             # la monture laissée dans le monde : elle attend, ou accourt quand on la siffle
var barques: Array[Barque] = []
var sifflet: AudioStreamPlayer
var invite: Label               # « E : monter à bord »…
var kind := "cheval"
var _t_invite := 0.0
const NOMS := {"cheval": "Ton cheval"}

func setup(j: Node3D) -> void:
	jeu = j
	jeu.player.parked.connect(_garee)
	jeu.player.dismounted.connect(func(r: String): if r != "": jeu._toast(r))
	_faire_invite()
	_faire_barques()

func _faire_invite() -> void:
	invite = Label.new(); invite.name = "Invite"
	invite.anchor_left = 0.5; invite.anchor_right = 0.5; invite.anchor_top = 1.0; invite.anchor_bottom = 1.0
	invite.offset_top = -96; invite.offset_bottom = -64
	invite.grow_horizontal = Control.GROW_DIRECTION_BOTH; invite.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	invite.add_theme_font_override("font", load("res://assets/fonts/AlegreyaSans-Bold.ttf"))
	invite.add_theme_font_size_override("font_size", 22)
	invite.add_theme_color_override("font_color", Color(1.0, 0.93, 0.7))
	invite.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85)); invite.add_theme_constant_override("outline_size", 7)
	invite.visible = false
	jeu.interface.add_child(invite)

# ---------------------------------------------------------------- barques
## profondeur d'eau en (x, z) : 0 sur la terre ferme
func profondeur(x: float, z: float) -> float:
	var lv: float = jeu.eaux.water_level(x, z) if jeu.eaux else WD.SEA
	if lv < -999.0: return 0.0
	return maxf(lv - WD.h0(x, z), 0.0)

## un endroit d'amarrage près de (x, z) : de l'eau profonde à côté d'un rivage, assez de place pour la coque.
## Renvoie [position sur l'eau, cap vers le large] ou [].
func quai_pres(x: float, z: float, rmax: float) -> Array:
	var c := Vector2(x, z)
	for r in range(20, int(rmax), 12):
		var n := maxi(16, int(TAU * r / 14.0))
		var meilleur := []; var bp := 0.0
		for i in n:
			var a := TAU * i / n
			var p := c + Vector2(cos(a), sin(a)) * r
			if profondeur(p.x, p.y) < 1.6: continue
			# un rivage tout près, du côté de la ville (on y accoste et on y monte à bord)
			var vers := (c - p).normalized()
			var rive := false
			for d in [6.0, 10.0, 14.0]:
				var q: Vector2 = p + vers * d
				if profondeur(q.x, q.y) < 0.25: rive = true; break
			if not rive: continue
			# de la place pour la coque (6,4 m) et pour partir
			var libre := true
			for k in 8:
				var b := TAU * k / 8.0
				var q := p + Vector2(cos(b), sin(b)) * 3.6
				if profondeur(q.x, q.y) < 0.9: libre = false; break
			if not libre: continue
			var pr := profondeur(p.x, p.y)
			if pr > bp: bp = pr; meilleur = [p, -vers]
		if not meilleur.is_empty():
			var p: Vector2 = meilleur[0]
			# on rapproche la barque du rivage, tant que la coque a de l'eau tout autour
			var vers_rive: Vector2 = -(meilleur[1] as Vector2)
			for k in 16:
				var q := p + vers_rive
				if profondeur(q.x, q.y) < 1.3: break
				var place := true
				for m in 8:
					var b := TAU * m / 8.0
					var w := q + Vector2(cos(b), sin(b)) * 3.4
					if profondeur(w.x, w.y) < 0.8: place = false; break
				if not place: break
				p = q
			# cap : vers l'eau la plus profonde, à 25 m
			var cap: Vector2 = meilleur[1]; var best := -1.0
			for k in 16:
				var b := TAU * k / 16.0
				var dir := Vector2(cos(b), sin(b))
				if dir.dot(meilleur[1]) < 0.2: continue
				var q := p + dir * 25.0
				var pr := profondeur(q.x, q.y)
				if pr > best: best = pr; cap = dir
			var lv: float = jeu.eaux.water_level(p.x, p.y) if jeu.eaux else WD.SEA
			# le rivage derrière la barque, pour le ponton (au plus 24 m)
			var poupe := p - cap * 3.3
			var rive := Vector2.INF
			for m in 48:
				var q: Vector2 = poupe - cap * (0.5 * m)
				if WD.h(q.x, q.y) > lv + 0.3: rive = q - cap * 0.8; break
			if rive == Vector2.INF: continue
			return [Vector3(p.x, lv, p.y), atan2(cap.x, cap.y), Vector3(rive.x, WD.h(rive.x, rive.y), rive.y), Vector3(poupe.x, lv, poupe.y)]
	return []

func _faire_barques() -> void:
	var t0 := Time.get_ticks_msec()
	var poses: Array[Vector3] = []
	for l in WD.lieux:
		var ty := String(l.get("t", ""))
		if not ty in ["port", "ville", "village", "capitale", "guilde"]: continue
		var q := quai_pres(float(l.x), float(l.z), 420.0 if ty == "port" else 280.0)
		if q.is_empty(): continue
		var p: Vector3 = q[0]
		var proche := false
		for v in poses:
			if v.distance_to(p) < 160.0: proche = true; break
		if proche: continue
		poses.append(p)
		var b := Barque.new(); b.name = "Barque_" + String(l.get("id", "lieu"))
		jeu.add_child(b)
		b.eaux = jeu.eaux
		b.setup()
		b.heading = float(q[1]); b.rotation.y = b.heading
		b.global_position = p
		b.niveau_ici = p.y
		b.set_meta("lieu", String(l.get("n", "")))
		barques.append(b)
		_ponton(q[2], q[3] + Vector3(0, 0.45, 0), String(l.get("id", "lieu")))
	print("barques : %d quais, %d ms" % [barques.size(), Time.get_ticks_msec() - t0])

var _bois: StandardMaterial3D
func _mat_bois() -> StandardMaterial3D:
	if _bois == null:
		_bois = StandardMaterial3D.new(); _bois.albedo_texture = load("res://assets/tex/wood_alb.png"); _bois.vertex_color_use_as_albedo = true
		_bois.normal_enabled = true; _bois.normal_texture = load("res://assets/tex/wood_nrm.png"); _bois.roughness = 0.85
	return _bois

## un ponton de bois du rivage jusqu'à l'arrière de la barque : on y marche pour monter à bord, on y accoste
func _ponton(de: Vector3, a: Vector3, nom: String) -> void:
	var n := Node3D.new(); n.name = "Ponton_" + nom
	jeu.add_child(n)
	de.y += 0.12
	var dir3 := (a - de).normalized()
	var bz := dir3; var bx := Vector3.UP.cross(bz).normalized(); var by := bz.cross(bx)
	var bs3 := Basis(bx, by, bz)
	var L := de.distance_to(a)
	var k := Kit.new({"wood": 1.6})
	var planches := maxi(1, int(ceil(L / 0.45)))
	for i in planches:
		var u := (float(i) + 0.5) / planches
		var teinte := 0.86 + 0.14 * absf(sin(i * 2.71 + L))
		k.box("wood", de.lerp(a, u) - by * 0.05, Vector3(0.9, 0.045, L / planches * 0.5 - 0.02), bs3, Color(0.6, 0.45, 0.3) * teinte)
	# longerons dessous et poteaux jusqu'au fond, tous les 2,4 m de chaque côté
	for c: float in [-0.75, 0.75]:
		k.box("wood", (de + a) * 0.5 + bx * c - by * 0.17, Vector3(0.07, 0.08, L * 0.5), bs3, Color(0.4, 0.29, 0.19))
	var npo := maxi(1, int(L / 2.4))
	for i in npo + 1:
		var p := de.lerp(a, float(i) / npo)
		for c: float in [-0.8, 0.8]:
			var q: Vector3 = p + bx * float(c)
			var fond := WD.h0(q.x, q.z) - 0.3
			if q.y - 0.1 - fond < 0.15: continue
			k.cyl("wood", Vector3(q.x, fond, q.z), Vector3(q.x, q.y + (0.55 if i == npo else -0.1), q.z), 0.09, 0.08, 7, Color(0.36, 0.26, 0.17))
	k.commit_to(n, {"wood": _mat_bois()}, "Planches")
	# on marche dessus : une boîte inclinée le long du ponton
	var sb := StaticBody3D.new(); sb.name = "Sol"; n.add_child(sb)
	sb.set_meta("sol", "bois")
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new()
	bs.size = Vector3(1.8, 0.2, L + 0.4)
	cs.shape = bs
	cs.transform = Transform3D(bs3, (de + a) * 0.5 - by * 0.1)
	sb.add_child(cs)

func barque_proche(p: Vector3, rmax := 8.0) -> Barque:
	var best: Barque = null; var bd := rmax
	for b in barques:
		if b == jeu.player.boat: continue
		var d := Vector2(b.global_position.x - p.x, b.global_position.z - p.z).length()
		if d < bd: bd = d; best = b
	return best

## E : monter à bord, ou accoster
func interagir() -> void:
	var pl = jeu.player
	if pl.boat:
		var lp: Vector3 = pl.boat.landing_point()
		if lp == Vector3.INF:
			jeu._toast("Approche-toi d'un rivage ou d'un quai pour accoster."); return
		pl.leave_boat(lp)
		jeu._toast("Tu accostes.")
		return
	if pl.ride_t > 0.0 or pl.sous_terre: return
	if not pl.mount and not pl.swimming and cheval_a_cote():
		monter(); return
	var b := barque_proche(pl.global_position)
	if b == null: return
	if pl.mount: pl.dismount()
	pl.board(b)
	jeu._toast("À bord ! ZQSD pour naviguer, E près d'un rivage pour accoster.")

# ---------------------------------------------------------------- monture
func _garee(h: Monture) -> void:
	if cheval and cheval != h: cheval.queue_free()
	cheval = h

## X : descendre si l'on est en selle ; monter si la monture est à côté (arrêtée, ou qui arrive tout près) ; sinon la siffler
func touche_monture() -> void:
	var pl = jeu.player
	if pl.ride_t > 0.0: return
	if pl.mount:
		pl.dismount_anim(); return
	if pl.boat: return
	if pl.sous_terre:
		jeu._toast("Ta monture t'attend dehors : pas de cheval à l'intérieur."); return
	if pl.swimming:
		jeu._toast("Impossible de monter à cheval dans l'eau."); return
	if cheval_a_cote():
		monter(); return
	siffler()

## la monture est assez près pour qu'on y monte : arrêtée à moins de 5 m, ou qui arrive à moins de 6 m
func cheval_a_cote() -> bool:
	if cheval == null or cheval.state == "": return false
	var pl = jeu.player
	var d := Vector2(cheval.global_position.x - pl.global_position.x, cheval.global_position.z - pl.global_position.z).length()
	if absf(cheval.global_position.y - pl.global_position.y) > 2.5: return false
	return d < (5.0 if cheval.state == "attend" else 6.0)

func monter() -> void:
	if cheval == null: return
	var h := cheval
	if h.state == "arrive":
		# elle arrivait : elle s'arrête net à côté de nous
		h.state = "attend"; h.suivre = null; h.drive(0.0, 0.016)
		h.rotation.y = jeu.player.facing
	cheval = null
	if not jeu.player.mount_from(h): cheval = h

func _son_sifflet() -> void:
	if sifflet == null:
		sifflet = AudioStreamPlayer.new(); sifflet.name = "Sifflet"
		sifflet.bus = "Effets" if AudioServer.get_bus_index("Effets") >= 0 else "Master"
		add_child(sifflet)
		sifflet.stream = Sound.whistle_stream()
	sifflet.volume_db = -9.0
	sifflet.play()

## libre pour une monture : pas d'eau, pas d'arbre, pas de mur (une boîte de la taille du cheval)
func _libre(p: Vector3, r := 0.9) -> bool:
	if profondeur(p.x, p.z) > 0.5 or not Foret.libre(p.x, p.z, r): return false
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(r * 1.4, 1.2, r * 1.4)
	q.shape = bs
	q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, WD.h(p.x, p.z) + 1.0, p.z))
	q.exclude = [jeu.player.get_rid()]
	return jeu.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

## chemin dégagé de a à b (rayons à hauteur de poitrail, en suivant le sol)
func _chemin_libre(a: Vector3, b: Vector3) -> bool:
	var n := maxi(1, int(a.distance_to(b) / 3.0))
	var prev := Vector3(a.x, WD.h(a.x, a.z) + 1.1, a.z)
	var esp: PhysicsDirectSpaceState3D = jeu.get_world_3d().direct_space_state
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		if profondeur(p.x, p.z) > 0.5 or not Foret.libre(p.x, p.z, 0.6): return false
		var cur := Vector3(p.x, WD.h(p.x, p.z) + 1.1, p.z)
		var rq := PhysicsRayQueryParameters3D.create(prev, cur)
		rq.exclude = [jeu.player.get_rid()]
		if not esp.intersect_ray(rq).is_empty(): return false
		prev = cur
	return true

## on siffle : la monture accourt depuis les environs et s'arrête à notre droite
func siffler() -> void:
	var pl = jeu.player
	if pl.boat or pl.mount: return
	pl.whistle()
	_son_sifflet()
	var pp: Vector3 = pl.global_position
	var f: float = pl.facing
	var droite := Vector3(-cos(f), 0.0, sin(f))
	var arret := pp + droite * 1.9
	for cand in [pp + droite * 1.9, pp - droite * 1.9, pp - Vector3(sin(f), 0, cos(f)) * 2.4, pp + droite * 3.0, pp - droite * 3.0]:
		if _libre(cand): arret = cand; break
	arret.y = WD.h(arret.x, arret.z)
	if cheval == null or cheval.kind != kind or cheval.global_position.distance_to(pp) > 140.0:
		if cheval: cheval.queue_free()
		cheval = Monture.new(); cheval.name = "MontureLibre"; jeu.add_child(cheval)
		cheval.setup(kind)
		var depuis := _depart_cheval(pp, f, arret)
		cheval.global_position = depuis
		var d := arret - depuis
		cheval.rotation.y = atan2(d.x, d.z)
	cheval.come_to(arret, f, pl)
	var nom: String = NOMS.get(kind, "Ta monture")
	if cheval.global_position.distance_to(pp) > 6.0: jeu._toast("Tu siffles : %s arrive au galop !" % nom.to_lower())
	else: jeu._toast("%s est déjà là." % nom)

## point de départ de la monture : à 9-32 m, plutôt derrière nous, avec un chemin dégagé jusqu'à l'arrêt
func _depart_cheval(pp: Vector3, f: float, arret: Vector3) -> Vector3:
	for dist in [22.0, 16.0, 11.0, 7.0]:
		for da in [PI, PI * 0.8, PI * 1.2, PI * 0.6, PI * 1.4, PI * 0.4, PI * 1.6, 0.0]:
			var a: float = f + da
			var p: Vector3 = pp + Vector3(sin(a), 0.0, cos(a)) * dist
			if not _libre(p) or not _chemin_libre(p, arret): continue
			return Vector3(p.x, WD.h(p.x, p.z), p.z)
	var b := pp - Vector3(sin(f), 0.0, cos(f)) * 3.0
	return Vector3(b.x, WD.h(b.x, b.z), b.z)

# ---------------------------------------------------------------- chaque image
func tick(delta: float) -> void:
	var pl = jeu.player
	if cheval:
		cheval.tick(delta)
		if cheval.global_position.distance_to(pl.global_position) > 170.0:
			cheval.queue_free(); cheval = null
	_t_invite -= delta
	if _t_invite <= 0.0:
		_t_invite = 0.15
		var t := ""
		var h = jeu.habitants.proche(pl.global_position) if jeu.habitants and not pl.boat else null
		if jeu.dialogue and jeu.dialogue.ouvert(): t = ""
		elif jeu.donjon is Interieur and jeu.etat == "jeu": t = jeu.invite_interieur()
		elif h and jeu.etat == "jeu" and not jeu.flying and jeu.donjon == null: t = "%s : parler à %s" % [Touches.nom("interagir"), h.nom()]
		elif jeu.etat == "jeu" and not jeu.flying and jeu.donjon == null:
			if pl.boat:
				t = Touches.nom("interagir") + " : accoster" if pl.boat.landing_point() != Vector3.INF else "Touches de déplacement : naviguer · approche-toi d'un rivage pour accoster"
			elif pl.ride_t <= 0.0 and jeu.secrets and not jeu.secrets.proche(pl.global_position).is_empty():
				t = Touches.nom("interagir") + " : se glisser dans l'ouverture"
			elif pl.ride_t <= 0.0 and not jeu.villes.porte_proche(pl.global_position).is_empty():
				t = Touches.nom("interagir") + " : entrer  ·  " + String(Interieur.NOMS.get(Interieur.genre_de(jeu.villes.porte_proche(pl.global_position).b), "Maison"))
			elif pl.ride_t <= 0.0:
				if pl.mount: t = Touches.nom("monture") + " : descendre de cheval"
				elif barque_proche(pl.global_position) != null: t = Touches.nom("interagir") + " : monter à bord de la barque"
				elif cheval_a_cote(): t = "%s ou %s : monter à cheval" % [Touches.nom("monture"), Touches.nom("interagir")]
		invite.text = t; invite.visible = t != ""

## téléportation, entrée dans un donjon : on laisse la barque et l'on descend de cheval
func quitter_tout(vers: Vector3) -> void:
	var pl = jeu.player
	if pl.boat: pl.leave_boat(vers)
	if pl.mount: pl.dismount()
