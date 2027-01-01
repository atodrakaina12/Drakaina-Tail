extends SceneTree
## temps réel par image, à l'arrêt en ville, en éteignant une partie du jeu à la fois
var main: Node
func _init():
	Sauvegarde.fichier = "user://essai_profil.json"; Sauvegarde.effacer()
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); Compte.interdit = true
	_go()
func _mes(n := 150) -> float:
	for i in 20: await process_frame
	var t := Time.get_ticks_usec()
	for i in n: await process_frame
	return (Time.get_ticks_usec() - t) / 1000.0 / n
func _go():
	for i in 4: await process_frame
	main._nouvelle_partie()
	for i in 4: await process_frame
	main.creation.termine.emit(main.creation.perso())
	for i in 200: await physics_frame
	Engine.max_fps = 0
	Engine.physics_ticks_per_second = 60
	print("habitants vivants ", main.habitants.vivants.size(), " noeuds ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	print("  tout              %.2f ms" % await _mes())
	for c in main.get_children():
		if c.process_mode == Node.PROCESS_MODE_DISABLED: continue
		var pm: int = c.process_mode
		c.process_mode = Node.PROCESS_MODE_DISABLED
		print("  sans %-16s %.2f ms" % [c.name, await _mes()])
		c.process_mode = pm
	print("  tout              %.2f ms" % await _mes())
	main.process_mode = Node.PROCESS_MODE_DISABLED
	print("  rien              %.2f ms" % await _mes())
	Sauvegarde.effacer(); quit()
