extends SceneTree
## mesure du temps de script par image : course en ville, puis à cheval dans la campagne
## godot --headless --path . --script res://tools/perf/profil.gd
var main: Node
var parts := {}
func _init():
	Sauvegarde.fichier = "user://essai_profil.json"; Sauvegarde.effacer()
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	Compte.interdit = true
	_go()
func _mes(nom: String, c: Callable) -> void:
	var t := Time.get_ticks_usec(); c.call()
	var d := Time.get_ticks_usec() - t
	if not parts.has(nom): parts[nom] = []
	parts[nom].append(d)
func _course(titre: String, depart: Vector2, dir: Vector2, v: float, n: int) -> void:
	main.teleport(depart.x, depart.y)
	for i in 90: await process_frame
	main.set_process(false)           # on appelle nous-mêmes chaque partie, chronométrée
	parts = {}
	var tot := []
	var p2 := depart
	for i in n:
		await process_frame
		p2 += dir * v / 60.0
		main.player.global_position = Vector3(p2.x, WD.h(p2.x, p2.y) + 0.1, p2.y)
		var pl: Vector3 = main.player.global_position
		var cp: Vector3 = pl + Vector3(0, 2, -4)
		var t := Time.get_ticks_usec()
		_mes("sons", func(): main.sons.maj(1/60.0))
		_mes("deplacements", func(): main.deplacements.tick(1/60.0))
		_mes("terrain vue", func(): main.terrain.update_view(cp))
		_mes("terrain sol", func(): main.terrain.update_physics(pl))
		_mes("details", func(): main.details.maj(1/60.0, cp))
		_mes("secrets", func(): main.secrets.maj(1/60.0, cp))
		_mes("habitants", func(): main.habitants.update(pl, 1/60.0))
		_mes("eaux", func(): main.eaux.follow(cp))
		_mes("couvert", func(): main.couvert.update_view(cp))
		_mes("foret vue", func(): main.foret.update_view(cp))
		_mes("foret sol", func(): main.foret.update_physics(pl))
		tot.append(Time.get_ticks_usec() - t)
		_ajoute("image: process", int(Performance.get_monitor(Performance.TIME_PROCESS) * 1e6))
		_ajoute("image: physique", int(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1e6))
	parts["TOTAL main"] = tot
	print("== ", titre, " (ms : moyenne / 99e centile / max)")
	for k in parts:
		var a: Array = parts[k]; a.sort()
		var s := 0.0
		for x in a: s += x
		print("  %-16s %7.2f %7.2f %7.2f" % [k, s / a.size() / 1000.0, a[int(a.size() * 0.99)] / 1000.0, a[-1] / 1000.0])
	main.set_process(true)
func _ajoute(k: String, v: int) -> void:
	if not parts.has(k): parts[k] = []
	parts[k].append(v)
func _go():
	while not main._pret: await process_frame
	main._nouvelle_partie()
	for i in 4: await process_frame
	main.creation.termine.emit(main.creation.perso())
	for i in 120: await physics_frame
	await _course("ville, à pied", Vector2(-4510, -93), Vector2(1, 0.15).normalized(), 7.0, int(OS.get_environment("NIM")) if OS.has_environment("NIM") else 900)
	await _course("campagne, au galop", Vector2(-3400, 600), Vector2(1, 0.4).normalized(), 15.0, int(OS.get_environment("NIM")) if OS.has_environment("NIM") else 1500)
	Sauvegarde.effacer(); quit()
