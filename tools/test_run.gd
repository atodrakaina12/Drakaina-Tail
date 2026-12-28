extends Node3D
## Test (hors jeu) : planche de la course et de la marche (vue de côté), et du cavalier à cheval.

func _ready():
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.65, 0.8)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7, 0.7, 0.75); e.ambient_light_energy = 0.8
	env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.9, 0.6, 0); add_child(sun)
	var gp := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); gp.mesh = pm; add_child(gp)
	var mode := "run"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="): mode = a.substr(7)
	var model := "fille"
	var act := Actor.new(); add_child(act)
	act.setup(model)
	act.rotation.y = PI * 0.5
	var cam := Camera3D.new(); add_child(cam); cam.current = true
	cam.fov = 40
	var horse: Monture
	if mode == "cheval" or mode == "cheval_face":
		horse = Monture.new(); add_child(horse); horse.setup("cheval"); horse.rotation.y = PI * 0.5
		act.tree.active = false; act.ap.play("m/idle")
		var pose := Monture.RiderPose.new(); act.skel.add_child(pose)
		act.position = Basis(Vector3.UP, PI * 0.5) * Vector3(0, 0.7, Monture.SEAT_Z)
		cam.position = Vector3(0, 1.8, 7.5); cam.look_at(Vector3(0, 1.4, 0))
		if mode == "cheval_face":
			cam.position = Vector3(5.5, 2.2, 3.0); cam.look_at(Vector3(0, 1.5, 0))
	elif mode == "siffle":
		act.tree.active = false; act.ap.play("m/idle")
		var wp := Monture.WhistlePose.new(); act.skel.add_child(wp)
		act.rotation.y = 0.6
		cam.position = Vector3(0, 1.4, 3.0); cam.look_at(Vector3(0, 1.2, 0))
	else:
		cam.position = Vector3(0, 1.0, 4.2); cam.look_at(Vector3(0, 0.95, 0))
	var spd := 4.7 if mode == "run" else (1.4 if mode == "walk" else 6.7)
	var imgs := []
	for k in 60:
		if mode.begins_with("cheval"):
			horse.drive(9.0 if mode == "cheval" else 0.0, 1.0 / 60.0)
			var hb := act.skel.find_bone("Hips")
			var hip: float = (act.skel.global_transform * act.skel.get_bone_global_rest(hb)).origin.y - act.global_position.y if k == 0 else act.get_meta("hip", 0.87)
			if k == 0: act.set_meta("hip", hip)
			var y := horse.back_y0 + (horse.back_height() - horse.back_y0) * 0.85 + 0.03 - float(act.get_meta("hip", 0.87))
			act.position = Basis(Vector3.UP, PI * 0.5) * Vector3(0, y, Monture.SEAT_Z)
		elif mode == "siffle": pass
		else: act.drive(1.0 / 60.0, spd, 0.0, 0.0, false)
		await get_tree().process_frame
		if k >= 30 and k % 5 == 0:
			await RenderingServer.frame_post_draw
			imgs.append(get_viewport().get_texture().get_image())
	var w: int = imgs[0].get_width(); var h: int = imgs[0].get_height()
	var sheet := Image.create(w * 3, h * 2, false, imgs[0].get_format())
	for i in mini(6, imgs.size()):
		sheet.blit_rect(imgs[i], Rect2i(0, 0, w, h), Vector2i((i % 3) * w, (i / 3) * h))
	sheet.save_png("/tmp/anim_%s.png" % mode)
	print("planche ", mode)
	get_tree().quit()
