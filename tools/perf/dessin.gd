extends SceneTree
## ce que la carte graphique dessine en ville, par qualité, en cachant une partie à la fois
var main: Node
func _init():
	Sauvegarde.fichier = "user://essai_profil.json"; Sauvegarde.effacer()
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); Compte.interdit = true
	_go()
func _m(nom: String) -> void:
	for i in 3: await process_frame
	print("  %-26s appels %6d  objets %6d  triangles %8.2f M" % [nom, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
func _go():
	RenderingServer.render_loop_enabled = false
	for i in 4: await process_frame
	main.habitants.MAX = 2
	main._nouvelle_partie()
	for i in 4: await process_frame
	main.creation.termine.emit(main.creation.perso())
	for i in 60: await process_frame
	RenderingServer.render_loop_enabled = true
	for q in [2]:
		main.regler_qualite(q)
		for i in 6: await process_frame
		print("== qualité ", q); await _m("tout")
		for n in ["Sol","Eaux","Ponts","Vegetation","Arbres","Villes","Sites","Habitants","Joueur"]:
			var x: Node3D = main.get_node_or_null(n)
			if x == null: continue
			x.visible = false; await _m("sans " + n); x.visible = true
		main.sky.sun.shadow_enabled = false; await _m("sans ombres"); main.sky.sun.shadow_enabled = true
	Sauvegarde.effacer(); quit()
