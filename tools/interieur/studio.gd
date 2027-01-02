extends SceneTree
## Photos des intérieurs, sans le reste du monde.
##   godot --path . --resolution 1280x720 --script res://tools/interieur/studio.gd -- --genres=maison,taverne --sortie=/tmp/int [--secret] [--haut] [--nuit=1]
func _init() -> void: _go()
func _arg(n: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + n): return a.get_slice("=", 1) if "=" in a else "1"
	return d
func _go() -> void:
	await process_frame
	WD.load_all()
	var nuit := float(_arg("nuit", "0"))
	var we := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.ssao_enabled = true; e.ssao_radius = 0.7; e.ssao_intensity = 2.5; e.glow_enabled = true; e.glow_intensity = 0.5
	we.environment = e; root.add_child(we)
	var c := Camera3D.new(); root.add_child(c); c.fov = float(_arg("fov", "78")); c.current = true
	root.msaa_3d = Viewport.MSAA_4X
	var g := int(_arg("graine", "7"))
	for genre in _arg("genres", "maison").split(","):
		var b := {"c": [float(g), 3.0], "l": float(_arg("l", "11")), "p": float(_arg("p", "9")), "etages": int(_arg("etages", "2")), "graine": g, "type": genre, "grande": 1}
		var t := Time.get_ticks_msec()
		var i := Interieur.new(); root.add_child(i)
		i.construire({"id": "essai_%s_%d" % [genre, g], "genre": genre, "bat": b, "nuit": nuit, "force_secret": _arg("secret") != ""}, Vector3.ZERO)
		e.ambient_light_color = i.ambiance; e.ambient_light_energy = 1.0
		print(genre, " : ", Time.get_ticks_msec() - t, " ms, ", i.nb_meubles, " meubles, ", i.nb_lumieres, " lumières, secret ", not i.secret.is_empty(), " ", i.def.get("secret_nom", ""))
		var d := i.depart
		var vues := [[d + Vector3(0, 1.75, 1.0), d + Vector3(0, 1.0, -5)]]
		if _arg("tour") != "": vues.append([Vector3(d.x - 2, 2.2, -2.5), d + Vector3(0.5, 0.8, 0)])
		if _arg("plan") != "": vues = [[Vector3(0.01, float(_arg("plan")), 0.3), Vector3.ZERO]]
		if _arg("cam") != "":
			var q := _arg("cam").split_floats(","); vues = [[Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5])]]
		if _arg("ouvre") != "" and not i.secret.is_empty():
			var pr: Vector3 = Vector3.ZERO
			for x in i.inter: if x.get("secret", false): pr = x.p
			i.ouvrir_secret(); i.secret.noeud.position = i.secret.vers
			var co: Vector3 = i.coffres[0] if i.coffres.size() > 0 else Vector3.ZERO
			if _arg("ouvre") == "salle": vues = [[co + (Vector3(pr.x, co.y, pr.z) - co).normalized() * 4.2 + Vector3(0, 1.8, 0), co + Vector3(0, 0.6, 0)]]
			else: vues = [[pr + (pr - Vector3(co.x, pr.y, co.z)).normalized() * 2.6 + Vector3(0, 1.9, 0), pr + Vector3(0, 0.7, 0)]]
		for k in vues.size():
			c.look_at_from_position(vues[k][0], vues[k][1])
			for f in 8: await process_frame
			root.get_texture().get_image().save_png("%s_%s%s.png" % [_arg("sortie", "/tmp/int"), genre + _arg("nom"), "" if k == 0 else "_%d" % k])
		i.queue_free(); await process_frame
	quit()
