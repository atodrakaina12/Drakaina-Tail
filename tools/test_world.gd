extends Node3D
## Test (hors jeu) : construit le monde et prend des vues de quelques lieux.

var world: World
var cam: Camera3D

func _ready():
	world = World.new(); world.name = "Monde"; add_child(world)
	var t0 := Time.get_ticks_msec()
	await world.build_async()
	print("monde construit en ", Time.get_ticks_msec() - t0, " ms")
	cam = Camera3D.new(); cam.far = 6000.0; cam.fov = 60; add_child(cam); cam.current = true
	var views := []
	var arg := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--views="): arg = a.substr(8)
	var all := {
		"magno_haut": [Vector3(-1180, 70, 90), Vector3(-1280, 0, 0), 10.5],
		"magno_rue": [Vector3(-1262, 3.2, 30), Vector3(-1280, 2.5, 0), 10.5],
		"magno_place": [Vector3(-1300, 4.0, 18), Vector3(-1280, 3, -10), 15.0],
		"guilde": [Vector3(-1282, 3.0, 8), Vector3(-1280, 8, -21), 11.0],
		"hargeon": [Vector3(-1745, 30, 90), Vector3(-1800, 2, 30), 9.0],
		"crocus": [Vector3(-680, 40, 60), Vector3(-749, 5, -6), 12.0],
		"campagne": [Vector3(-1100, 30, 200), Vector3(-1000, 5, 350), 16.0],
		"loin": [Vector3(-1400, 260, 600), Vector3(-1000, 0, -600), 13.0],
		"nuit": [Vector3(-1262, 3.2, 30), Vector3(-1280, 2.5, 0), 22.5],
		"neige": [Vector3(-2250, 60, -4900), Vector3(-2300, 10, -5015), 11.0],
		"desert": [Vector3(-3100, 40, 5650), Vector3(-3150, 5, 5746), 12.0],
		"edolas": [Vector3(3250, 40, 60), Vector3(3320, 5, -60), 12.0],
		"rue2": [Vector3(-1262, 3.0, 44), Vector3(-1240, 4.0, 60), 11.0],
		"givrelune": [Vector3(-2330, 22, -4960), Vector3(-2300, 12, -5015), 11.0],
		"sablor": [Vector3(-3120, 18, 5700), Vector3(-3150, 8, 5746), 13.0],
		"quai": [Vector3(-1800, 6, 60), Vector3(-1830, 2, 25), 9.5],
	}
	if arg == "": views = all.keys()
	else: views = arg.split(",")
	for v in views:
		var d: Array = all[v]
		var p: Vector3 = d[0]; var tgt: Vector3 = d[1]
		p.y = maxf(p.y, WD.h(p.x, p.z) + 1.7)
		world.sky.frozen = true; world.sky.hour = d[2]; world.sky.update_sky()
		cam.global_position = p
		cam.look_at(tgt)
		var tf := Time.get_ticks_msec()
		for k in 12:
			world.focus(cam.global_position)
			await get_tree().process_frame
		for k in 3: await RenderingServer.frame_post_draw
		print("  images : ", (Time.get_ticks_msec() - tf) / 15, " ms chacune")
		get_viewport().get_texture().get_image().save_png("/tmp/w_%s.png" % v)
		print("vue ", v)
	get_tree().quit()
