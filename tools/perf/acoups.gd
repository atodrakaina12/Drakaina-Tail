extends SceneTree
## durée des opérations ponctuelles qui peuvent figer une image
var main: Node
func _init():
	Sauvegarde.fichier = "user://essai_profil.json"; Sauvegarde.effacer()
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); Compte.interdit = true
	_go()
func _t(nom: String, c: Callable) -> void:
	var t := Time.get_ticks_usec(); c.call()
	print("  %-34s %.1f ms" % [nom, (Time.get_ticks_usec() - t) / 1000.0])
func _go():
	for i in 4: await process_frame
	main._nouvelle_partie()
	for i in 4: await process_frame
	main.creation.termine.emit(main.creation.perso())
	for i in 200: await physics_frame
	_t("sauvegarde", func(): main._sauver())
	_t("moi_reseau", func(): main._moi_reseau())
	var k := 0
	for id in main.habitants.vivants.keys():
		var d: Dictionary = main.habitants.vivants[id].def
		var h := Habitants.Habitant.new(); main.add_child(h)
		_t("habitant %s/%s" % [d.look.get("model"), d.look.get("coiffure","")], func(): h.setup(d, Vector3.ZERO))
		h.queue_free(); k += 1
		if k > 6: break
	for id in ["loup","gobelin","brute","dragon"]:
		for e in 2:
			_t("monstre %s %d" % [id, e], func(): main.get_node("Monstres").apparaitre(id, 1, main.player.global_position + Vector3(20,0,0), false))
	for f in DirAccess.get_files_at("res://assets/musique"):
		if f.ends_with(".import"): _t("musique " + f.get_basename(), func(): load("res://assets/musique/" + f.get_basename()))
	# images lentes pendant une vraie course
	Engine.max_fps = 0
	for essai in [["ville", Vector2(-4510,-93), 8.0], ["galop", Vector2(-3400,600), 15.0]]:
		main.teleport(essai[1].x, essai[1].y)
		for i in 200: await process_frame
		var p: Vector2 = essai[1]; var l := []
		for i in 1500:
			var t0 := Time.get_ticks_usec()
			p += Vector2(0.96, 0.28) * float(essai[2]) * 0.011
			main.player.global_position = Vector3(p.x, WD.h(p.x, p.y) + 0.1, p.y)
			await process_frame
			l.append((Time.get_ticks_usec() - t0) / 1000.0 - 6.9)
		l.sort()
		var s := 0.0
		for x in l: s += x
		print("  course %s : moyenne %.1f  99%% %.1f  99,7%% %.1f  max %s ; images > 16 ms : %d" % [essai[0], s / l.size(), l[1485], l[1495], str(l.slice(-5)), l.filter(func(x): return x > 16.0).size()])
	Sauvegarde.effacer(); quit()
