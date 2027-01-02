extends SceneTree
## L'entrée d'un lieu secret, vue du dehors (sol seul, sans forêt) :  -- 0
func _init() -> void: _go()
func _go() -> void:
	await process_frame
	WD.load_all()
	var t := Terrain.new(); root.add_child(t); t.setup(1)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.68, 0.85); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.7, 0.85); e.ambient_light_energy = 0.5; e.tonemap_mode = Environment.TONE_MAPPER_AGX; we.environment = e; root.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 40, 0); l.light_energy = 2.0; l.shadow_enabled = true; root.add_child(l)
	var c := Camera3D.new(); root.add_child(c); c.far = 30000.0; c.fov = 64; c.current = true
	var S := LieuxSecrets.new(); root.add_child(S); S.setup(null)
	for k in OS.get_cmdline_user_args()[0].split(","):
		var s: Dictionary = S.liste[int(k)]; var p := S.pos(s); var d := S.devant(s); S._batir(s)
		c.look_at_from_position(p + d * 9.0 + Vector3(-d.z, 0, d.x) * 3.0 + Vector3(0, 2.6, 0), p + Vector3(0, 1.0, 0))
		RenderingServer.global_shader_parameter_set("lod_center", c.position); t.update_view(c.position)
		for f in 5: await process_frame
		root.get_texture().get_image().save_png("/tmp/int_e%s.png" % k); print("meubles ", k)
	quit()
