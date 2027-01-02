extends SceneTree
## Photos des grottes secrètes, sans le reste du monde.  … --script res://tools/secrets/studio.gd -- 0,5,11
func _init() -> void: _go()
func _go() -> void:
	await process_frame
	WD.load_all(); Reglages.valeurs.hd = true
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.3; e.ssao_enabled = true; e.ssao_radius = 0.8; e.glow_enabled = true; e.glow_intensity = 0.6; we.environment = e; root.add_child(we)
	var c := Camera3D.new(); root.add_child(c); c.fov = 75; c.current = true; root.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	var l: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/secrets/lieux.json")).lieux
	for k in OS.get_cmdline_user_args()[0].split(","):
		print('debut meubles ', Time.get_ticks_msec())
		var s: Dictionary = l[int(k)]; var i := LieuSecret.new(); root.add_child(i)
		i.construire({"id": s.id, "nom": s.nom, "genre": "secret", "theme": "interieur", "theme_secret": s.theme, "secret_lieu": s}, Vector3.ZERO)
		e.ambient_light_color = i.ambiance; e.ambient_light_energy = 1.0
		c.look_at_from_position(i.depart + Vector3(0.6, 2.2, -0.3), Vector3(0, 1.3, -6))
		var t0 := Time.get_ticks_msec()
		for f in 3:
			await process_frame
			print(f, ' ', Time.get_ticks_msec() - t0, ' ms meubles')
		root.get_texture().get_image().save_png("/tmp/int_s%s.png" % k); print(s.theme, " meubles ", i.nb_meubles)
		i.queue_free(); await process_frame
	quit()
