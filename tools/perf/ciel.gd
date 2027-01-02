extends SceneTree
## le ciel seul, avec le lissage du jeu : pour juger du grain des nuages (--sortie=, --fps)
func _init(): _go()
func _go():
	var out := "/tmp/ciel.png"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--sortie="): out = a.substr(9)
	await process_frame
	WD.load_all()
	var n := Node3D.new(); root.add_child(n)
	var c := Camera3D.new(); n.add_child(c); c.fov = 65; c.far = 20000; c.position = Vector3(0, 60, 0); c.rotation_degrees = Vector3(16, 30, 0); c.current = true
	var s := SkyCycle.new(); n.add_child(s); s.setup(n, 2); s.apply_quality(2); s.hour = 10.5
	for i in 16: await process_frame
	root.get_texture().get_image().save_png(out)
	quit()
