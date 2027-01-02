extends SceneTree
## Le sol seul, avant et après :  --script res://tools/hd/studio_sol.gd
func _init() -> void: _go()
func _go() -> void:
	await process_frame
	WD.load_all()
	var t := Terrain.new(); root.add_child(t); t.setup(1)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.68, 0.85); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.7, 0.85); e.ambient_light_energy = 0.5; e.tonemap_mode = Environment.TONE_MAPPER_AGX; we.environment = e; root.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 40, 0); l.light_energy = 2.2; l.light_color = Color(1, 0.94, 0.84); root.add_child(l)
	var c := Camera3D.new(); root.add_child(c); c.far = 30000.0; c.fov = 64; c.current = true
	var v := [[-4180.0, -1000.0, 2.0, 0.4, -0.12], [-3600.0, -2500.0, 60.0, 0.9, 0.12], [-4920.0, 12500.0, 2.0, 2.0, -0.1]]
	for hd: bool in [false, true]:
		t.matieres(hd)
		for k in v.size():
			var p := Vector3(v[k][0], WD.h0(v[k][0], v[k][1]) + v[k][2], v[k][1]); c.position = p; c.rotation = Vector3(v[k][4], v[k][3], 0)
			RenderingServer.global_shader_parameter_set("lod_center", p); t.update_view(p)
			for f in 4: await process_frame
			root.get_texture().get_image().save_png("/tmp/int_sol%d%s.png" % [k, "b" if hd else "a"])
			print("meubles ", k, hd)
	quit()
