extends Node3D
func _ready():
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.5, 0.55, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.7, 0.7, 0.75)
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 30, 0); add_child(l)
	var xs := [-1.6, -0.55, 0.55, 1.6]
	var models := ["fille", "homme", "ato", "violette"]
	for i in 4:
		var a := Actor.new(); add_child(a)
		a.setup(models[i])
		a.position = Vector3(xs[i], 0, 0)
		a.apply_look({"model": models[i], "cheveux": Actor.HAIRS[3 + i], "tenue": Actor.CLOTHES[1 + i], "accents": Actor.CLOTHES[6], "peau": Actor.SKINS[i], "yeux": Actor.EYES[1], "taille": 1.0})
		print(models[i], " visible ", a.visible, " pos ", a.global_position)
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1.0, 4.2); cam.look_at(Vector3(0, 0.85, 0)); cam.current = true
	for k in 10: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/looktest.png")
	get_tree().quit()
