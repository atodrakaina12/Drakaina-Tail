extends Node3D
## planche de contrôle : gestes de combat reciblés sur le personnage (devant) et monstres à leur taille (derrière)
const GESTES := [["coup1", 0.36], ["coup2", 0.42], ["coup3", 0.42], ["coup4", 0.5], ["tir", 0.62], ["incanter", 0.5], ["esquive", 0.45], ["boire", 0.5], ["mort", 1.0]]
var monstres: Array = []
var effet := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--monstres="): monstres = Array(a.substr(11).split(","))
		if a.begins_with("--effet="): effet = a.substr(8)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.55, 0.62, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.75, 0.75, 0.8); env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sol := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); sol.mesh = pm
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.42, 0.5, 0.36); sol.material_override = sm; add_child(sol)
	var soleil := DirectionalLight3D.new(); soleil.rotation = Vector3(-0.9, 0.5, 0); soleil.shadow_enabled = true; add_child(soleil)
	var cam := Camera3D.new(); add_child(cam)
	var large := float(GESTES.size()) * 1.6
	cam.position = Vector3(0, 2.6, 12.5); cam.look_at(Vector3(0, 1.2, -1.5)); cam.fov = 58.0; cam.current = true
	if monstres.is_empty(): cam.position = Vector3(0, 1.3, 8.2); cam.look_at(Vector3(0, 0.85, 0)); cam.fov = 60.0
	for i in GESTES.size():
		var a := Actor.new(); add_child(a)
		a.setup("fille" if i % 2 == 0 else "homme")
		a.position = Vector3(-large * 0.5 + 0.8 + i * 1.6, 0, 0)
		a.tree.active = false
		a.ap.play("m/" + String(GESTES[i][0]))
		a.ap.seek(a.ap.current_animation_length * float(GESTES[i][1]), true)
		a.ap.pause()
		var l := Label3D.new(); l.text = String(GESTES[i][0]); l.position = a.position + Vector3(0, -0.05, 0.8); l.font_size = 48; l.pixel_size = 0.004
		l.rotation.x = -0.6; add_child(l)
	for i in monstres.size():
		var id := String(monstres[i])
		var d: Dictionary = Bestiaire.M[id]
		var sc: Node3D = load("res://assets/monstres/%s.glb" % String(d.modele)).instantiate()
		add_child(sc)
		var k := Bestiaire.echelle(id)
		sc.scale = Vector3.ONE * k
		sc.position = Vector3(-9.0 + i * (18.0 / maxf(monstres.size() - 1, 1)), float(d.get("vol", 0.0)), -5.0)
		var ap: AnimationPlayer = sc.find_children("*", "AnimationPlayer", true, false)[0]
		var an := Bestiaire.anim(ap.get_animation_list(), "attaque")
		if an != "":
			ap.play(an); ap.seek(ap.current_animation_length * 0.4, true); ap.pause()
		var l := Label3D.new(); l.text = id; l.position = sc.position + Vector3(0, -0.05 - float(d.get("vol", 0.0)), 1.2); l.font_size = 64; l.pixel_size = 0.005
		l.rotation.x = -0.6; add_child(l)
	if effet != "":
		for c in get_children(): if c is Actor and c.position.x > -4.0: c.visible = false
		var el := effet.get_slice(":", 1) if effet.contains(":") else "feu"
		var quoi := effet.get_slice(":", 0)
		var c1: Color = Sorts.COULEUR[el]; var c2: Color = Sorts.COULEUR2[el]
		match quoi:
			"tourbillon": Effets.tourbillon(self, Vector3(2, 0, 0), 2.9, c1, c2, 1.0)
			"eclat": Effets.eclat(self, Vector3(2, 1, 0), c1, c2, 40, 0.35, 6.0, 3.0)
			"colonne": Effets.colonne(self, Vector3(2, 0, 0), 3.0, c1, c2, 0.8)
			"boule":
				var b := Effets.boule(self, c1, c2, 0.45); b.position = Vector3(2, 1.3, 0)
		for f in 14: await get_tree().physics_frame
	for f in 8: await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/gestes.png")
	print("capture /tmp/gestes.png")
	get_tree().quit()
