extends Node3D
## la création du personnage seule (sans le monde), malmenée : pour mesurer la mémoire avec un vrai rendu
var creation: Creation
var n := 80
var ui: CanvasLayer

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.substr(4))
	var env := WorldEnvironment.new(); env.environment = Environment.new(); add_child(env)
	ui = CanvasLayer.new(); add_child(ui)
	creation = Creation.new(); ui.add_child(creation)
	creation.ouvrir(self, Vector3(0, -5000, 0), {})
	_boucle()

func _boucle() -> void:
	for i in 10: await get_tree().process_frame
	var rng := RandomNumberGenerator.new(); rng.seed = 42
	var t0 := Time.get_ticks_msec()
	for it in n:
		var op := rng.randi_range(0, 6)
		match op:
			0: creation._hasard()
			1:
				creation._changer_modele(["fille", "homme"][rng.randi_range(0, 1)]); creation._categorie("base")
			2:
				creation._categorie("cheveux")
				var c: String = Creation.COIFFURES[rng.randi_range(0, Creation.COIFFURES.size() - 1)]
				creation.look.coiffure = "" if c == String(creation.look.model) else c
				creation._changer_modele(String(creation.look.model)); creation._categorie("cheveux")
			3:
				creation._categorie("visage")
				for k in 4:
					creation.look[Visage.TRAITS[rng.randi_range(0, Visage.TRAITS.size() - 1)]] = rng.randf_range(-1.0, 1.0)
					creation._maj()
					await get_tree().process_frame
			4:
				creation._categorie("couleurs")
				for k in 6:
					creation.look[["peau", "cheveux", "yeux", "haut", "bas"][rng.randi_range(0, 4)]] = Color(rng.randf(), rng.randf(), rng.randf())
					creation._maj()
					await get_tree().process_frame
			5:
				creation._categorie("corps")
				for k in 10:
					creation.look[["taille", "corpulence", "carrure", "tete"][rng.randi_range(0, 3)]] = rng.randf_range(0.9, 1.1)
					creation._maj()
					await get_tree().process_frame
			6:
				creation._categorie("marque")
				creation.look.marque = Creation.PLACES[rng.randi_range(0, Creation.PLACES.size() - 1)][0]
				creation._maj()
		await get_tree().process_frame
		await get_tree().process_frame
		if it % 10 == 9:
			print("ESSAI %d changements · %d s · objets %d · ressources %d · noeuds %d · video %d Mo · tex %d Mo · tampons %d Mo" % [it + 1, (Time.get_ticks_msec() - t0) / 1000,
				Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576,
				Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576])
	print("ESSAI FINI")
	get_tree().quit()
