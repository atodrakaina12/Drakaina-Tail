class_name AutresJoueurs extends Node3D
## Les autres joueurs de la Refonte (étape 17) : tes amis et ton groupe, à leur place dans le monde, avec leur
## apparence, leur nom au-dessus de la tête et la bulle de leur dernier message. Au plus 10, ceux qui sont près de toi.

const MAX := 10
const PORTEE := 220.0
var jeu
var corps := {}        # id -> {acteur, nom, bulle, cle_look}

func setup(j) -> void:
	jeu = j

func _process(dt: float) -> void:
	if jeu == null or jeu.social == null or jeu.etat != "jeu":
		if not corps.is_empty(): vider()
		return
	var S: Social = jeu.social
	var jp: Vector3 = jeu.player.global_position
	var salle: String = String(jeu.donjon.def.get("id", "")) if jeu.donjon else ""
	var voulus := []
	for id in S.ghosts:
		var g: Dictionary = S.ghosts[id]
		if String(g.get("monde", "")) != "refonte" or S.now() - float(g.get("t", 0.0)) > 15.0: continue
		if String(g.get("room", "")) != salle: continue
		var d := Vector2(float(g.x) - jp.x, float(g.z) - jp.z).length()
		if d < PORTEE: voulus.append([d, String(id)])
	voulus.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var garder := {}
	for v in voulus.slice(0, MAX): garder[v[1]] = true
	for id in corps.keys():
		if not garder.has(id): _retirer(id)
	for id in garder:
		var g: Dictionary = S.ghosts[id]
		if not corps.has(id): _creer(id, g)
		var c: Dictionary = corps[id]
		var a: Actor = c.acteur
		var cible := Vector3(float(g.x), float(g.y), float(g.z))
		var avant := a.global_position
		a.global_position = avant.lerp(cible, 1.0 - exp(-dt * 6.0)) if avant.distance_to(cible) < 12.0 else cible
		a.rotation.y = lerp_angle(a.rotation.y, float(g.get("r", 0.0)), 1.0 - exp(-dt * 8.0))
		var v := Vector2(a.global_position.x - avant.x, a.global_position.z - avant.z).length() / maxf(dt, 0.001)
		a.drive(dt, minf(v, 7.0), 0.0, 0.0, false)
		var bulle: Label3D = c.bulle
		var bub := String(g.get("bub", ""))
		bulle.visible = bub != "" and S.now() - float(g.get("bub_t", 0.0)) < 8.0
		if bulle.visible: bulle.text = bub.substr(0, 80)
		var lk = g.get("look", {})
		if lk is Dictionary and str(lk) != String(c.cle_look):
			c.cle_look = str(lk)
			a.apply_look(Actor.look_complet(lk))

func _creer(id: String, g: Dictionary) -> void:
	var lk: Dictionary = g.get("look", {}) if g.get("look", {}) is Dictionary else {}
	var look := Actor.look_complet(lk)
	var a := Actor.new(); a.name = "J_" + id
	add_child(a)
	a.setup(String(look.get("model", "fille")), String(look.get("coiffure", "")), String(look.get("tenue", "")))
	a.apply_look(look)
	a.global_position = Vector3(float(g.x), float(g.y), float(g.z))
	var S: Social = jeu.social
	var nom := Label3D.new(); nom.text = Social.name_of(S.prof.get(id, {}))
	nom.billboard = BaseMaterial3D.BILLBOARD_ENABLED; nom.font_size = 46; nom.pixel_size = 0.004; nom.outline_size = 10
	nom.modulate = Color(1.0, 0.85, 0.4) if (S.party.members as Array).has(id) else Color(0.7, 0.9, 1.0)
	nom.position = Vector3(0, 2.0, 0)
	a.add_child(nom)
	var bulle := Label3D.new(); bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED; bulle.font_size = 40; bulle.pixel_size = 0.004
	bulle.outline_size = 10; bulle.position = Vector3(0, 2.35, 0); bulle.width = 600; bulle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bulle.visible = false
	a.add_child(bulle)
	corps[id] = {"acteur": a, "nom": nom, "bulle": bulle, "cle_look": str(lk)}

func _retirer(id: String) -> void:
	var c: Dictionary = corps[id]
	(c.acteur as Node).queue_free()
	corps.erase(id)

func vider() -> void:
	for id in corps.keys(): _retirer(id)
