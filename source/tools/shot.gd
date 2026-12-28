extends Node3D
## Captures de test : --cam=x,y,z --at=x,y,z --hour=h --out=fichier --q=qualité
var world: World
func _ready():
	var cam_p := Vector3(60, 30, 60); var at := Vector3(20, 3, 0); var hour := 9.5; var out := "/tmp/shot.png"; var q := 2
	var extra := []
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		match kv[0]:
			"cam": var v := kv[1].split(","); cam_p = Vector3(float(v[0]), float(v[1]), float(v[2]))
			"at": var v := kv[1].split(","); at = Vector3(float(v[0]), float(v[1]), float(v[2]))
			"hour": hour = float(kv[1])
			"out": out = kv[1]
			"q": q = int(kv[1])
			"views": extra = Array(kv[1].split(";"))
	world = World.new(); world.quality = q; add_child(world)
	world.build_all()
	world.sky.hour = hour; world.sky.frozen = true; world.sky.update_sky()
	var cam := Camera3D.new(); cam.fov = 62; cam.far = 3000; add_child(cam)
	var views := [[cam_p, at, out]]
	for e in extra:
		var p: PackedStringArray = (e as String).split("|")
		if p.size() == 3:
			var a := p[0].split(","); var b := p[1].split(",")
			views.append([Vector3(float(a[0]), float(a[1]), float(a[2])), Vector3(float(b[0]), float(b[1]), float(b[2])), p[2]])
	for v in views:
		var cp: Vector3 = v[0]
		cp.y = maxf(cp.y, world.gen.h(cp.x, cp.z) + 1.4)
		cam.position = cp; cam.look_at(v[1])
		if world.has_method("focus"): world.focus(v[0])
		for k in 14: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(v[2])
		print("capture ", v[2])
	get_tree().quit()
