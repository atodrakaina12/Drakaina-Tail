extends Node3D
## Point d'entrée : chargement du monde, habitants, choix du personnage, jeu.

var world: World
var ui: GameUI
var rig: CameraRig
var player: Player
var npcs := []
var test := ""
var intro_t := 0.0
var orbit_cam: Camera3D
const MODELS := [["fille", "Lyra"], ["violette", "Violette"], ["homme", "Kael"], ["ato", "Ato"]]

func _setup_inputs():
	var keys := {
		"avancer": [KEY_W, KEY_UP], "reculer": [KEY_S, KEY_DOWN], "gauche": [KEY_A], "droite": [KEY_D],
		"sprint": [KEY_SHIFT], "marcher": [KEY_CTRL], "marche_bascule": [KEY_V], "sauter": [KEY_SPACE],
		"cam_gauche": [KEY_LEFT], "cam_droite": [KEY_RIGHT], "cam_haut": [KEY_PAGEUP], "cam_bas": [KEY_PAGEDOWN],
		"menu": [KEY_ESCAPE], "plein_ecran": [KEY_F11], "fps": [KEY_F3],
	}
	for a in keys:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.2)
		for k in keys[a]:
			var e := InputEventKey.new()
			# touches physiques : ZQSD sur clavier français = WASD
			if k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_V]: e.physical_keycode = k
			else: e.keycode = k
			InputMap.action_add_event(a, e)
	var pads := {"gauche": [JOY_AXIS_LEFT_X, -1.0], "droite": [JOY_AXIS_LEFT_X, 1.0], "avancer": [JOY_AXIS_LEFT_Y, -1.0], "reculer": [JOY_AXIS_LEFT_Y, 1.0],
		"cam_gauche": [JOY_AXIS_RIGHT_X, -1.0], "cam_droite": [JOY_AXIS_RIGHT_X, 1.0], "cam_haut": [JOY_AXIS_RIGHT_Y, -1.0], "cam_bas": [JOY_AXIS_RIGHT_Y, 1.0]}
	for a in pads:
		var e := InputEventJoypadMotion.new(); e.axis = pads[a][0]; e.axis_value = pads[a][1]
		InputMap.action_add_event(a, e)
	for pair in [["sauter", JOY_BUTTON_A], ["sprint", JOY_BUTTON_LEFT_SHOULDER], ["menu", JOY_BUTTON_START]]:
		var e := InputEventJoypadButton.new(); e.button_index = pair[1]
		InputMap.action_add_event(pair[0], e)

func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test="): test = a.substr(7)
	if test == "":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	_setup_inputs()
	ui = GameUI.new(); add_child(ui)
	world = World.new(); world.name = "Monde"
	world.quality = _saved_quality()
	ui.cur_quality = world.quality
	world.progress.connect(ui.set_progress)
	add_child(world)
	await world.build_async()
	ui.sky = world.sky
	ui.quality_changed.connect(func(q): world.set_quality(q); _save_quality(q))
	ui.quit_requested.connect(func(): get_tree().quit())
	ui.set_progress("Les habitants sortent dans les rues…", 0.92)
	await get_tree().process_frame
	_spawn_npcs()
	rig = CameraRig.new(); rig.name = "CameraRig"; add_child(rig)
	if test != "":
		_run_test()
		return
	# vue d'ensemble pendant le choix du personnage
	orbit_cam = Camera3D.new(); orbit_cam.fov = 55; orbit_cam.far = 3000; add_child(orbit_cam); orbit_cam.current = true
	ui.show_select(MODELS)
	ui.chosen.connect(_start)

func _spawn_npcs():
	var r := RandomNumberGenerator.new(); r.seed = 31
	var models := ["fille", "homme", "violette", "ato"]
	for i in 22:
		var n := Npc.new(); n.name = "Habitant%d" % i
		add_child(n)
		n.setup(world.gen, models[i % models.size()], i * 7 + 3)
		npcs.append(n)
	# petits groupes qui discutent sur la place et devant la guilde
	var pc: Vector2 = world.gen.plaza.get_center()
	var groups := [pc + Vector2(-8, -14), pc + Vector2(14, 12), pc + Vector2(24, -16), Vector2(world.gen.guild.pos) + Vector2(-16, 6)]
	var k := 0
	for gc in groups:
		var cnt := 2 + (k % 2)
		for j in cnt:
			var a := TAU * j / cnt + k
			var p2: Vector2 = gc + Vector2(cos(a), sin(a)) * 0.95
			var n := Npc.new(); n.name = "Groupe%d_%d" % [k, j]
			add_child(n)
			n.setup_standing(world.gen, models[(k + j) % models.size()], 100 + k * 5 + j, Vector3(p2.x, world.gen.h(p2.x, p2.y), p2.y), Vector3(gc.x, 0, gc.y))
			npcs.append(n)
		k += 1

func _spawn_pos() -> Vector3:
	var pc: Vector2 = world.gen.plaza.get_center() + Vector2(-14, 8)
	return Vector3(pc.x, world.gen.h(pc.x, pc.y) + 0.3, pc.y)

func _start(model: String):
	player = Player.new(); player.name = "Joueur"
	add_child(player)
	player.global_position = _spawn_pos()
	player.setup(model, rig)
	player.facing = -PI * 0.5
	rig.yaw = PI * 0.5 + 0.35
	if orbit_cam: orbit_cam.queue_free(); orbit_cam = null
	rig.cam.current = true
	ui.start_game()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
	if orbit_cam:
		intro_t += delta
		var pc := _spawn_pos()
		var a := intro_t * 0.06 + 2.2
		orbit_cam.global_position = pc + Vector3(cos(a) * 46.0, 22.0, sin(a) * 46.0)
		orbit_cam.look_at(pc + Vector3(0, 4, 0))
		world.focus(orbit_cam.global_position)
	var cp := rig.cam.global_position if rig and rig.cam and rig.cam.current else (orbit_cam.global_position if orbit_cam else Vector3.ZERO)
	for n in npcs: (n as Npc).update_lod(cp)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("plein_ecran"): ui.toggle_fullscreen()
	elif e.is_action_pressed("fps"): ui.fps.visible = not ui.fps.visible
	elif e.is_action_pressed("menu") and player:
		var open := not ui.menu.visible
		ui.toggle_menu(open)
		rig.menu_open = open

func _saved_quality() -> int:
	var c := ConfigFile.new()
	if c.load("user://reglages.cfg") == OK: return int(c.get_value("video", "qualite", 2))
	return 2

func _save_quality(q: int):
	var c := ConfigFile.new(); c.load("user://reglages.cfg")
	c.set_value("video", "qualite", q); c.save("user://reglages.cfg")

## ---------- tests automatiques (captures) ----------
func _run_test():
	var model := "fille"
	var hour := 9.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="): model = a.substr(8)
		if a.begins_with("--hour="): hour = float(a.substr(7))
	world.sky.hour = hour; world.sky.frozen = true
	_start(model)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.hud.visible = test != "clean"
	var shots := []
	if test == "walk" or test == "clean":
		rig.yaw = PI * 0.5 + 0.9
		for k in 20: await RenderingServer.frame_post_draw
		shots.append(get_viewport().get_texture().get_image())
		player.auto_input = Vector2(0, -1)
		for i in 5:
			for k in 9: await RenderingServer.frame_post_draw
			shots.append(get_viewport().get_texture().get_image())
		player.auto_input = Vector2(0.8, -0.6); player.auto_sprint = true
		for i in 4:
			for k in 9: await RenderingServer.frame_post_draw
			shots.append(get_viewport().get_texture().get_image())
		player.auto_input = Vector2.ZERO
		for k in 14: await RenderingServer.frame_post_draw
		shots.append(get_viewport().get_texture().get_image())
	if test == "beauty":
		ui.hud.visible = false
		var views := [
			[_spawn_pos(), PI * 0.5 + 0.35, -0.12, 4.2, 10.0],
			[_spawn_pos(), -PI * 0.5 - 0.4, -0.1, 5.5, 18.4],
			[Vector3(Gen.river_x(0.0) + 6.0, 3.6, 2.5), PI * 0.5 - 0.5, -0.08, 5.0, 9.0],
			[_spawn_pos(), PI * 0.5 + 0.35, -0.14, 5.0, 22.8],
		]
		for v in views:
			player.global_position = v[0]
			player.velocity = Vector3.ZERO
			rig.yaw = v[1]; rig.pitch = v[2]; rig.want_dist = v[3]; rig.dist = v[3]
			player.facing = rig.yaw + PI + 0.6
			world.sky.hour = v[4]; world.sky.update_sky()
			rig.focus = Vector3.ZERO
			for k in 26: await RenderingServer.frame_post_draw
			shots.append(get_viewport().get_texture().get_image())
	var w: int = shots[0].get_width(); var h: int = shots[0].get_height()
	var cols := 4 if test != "beauty" else 2
	var rows := int(ceil(shots.size() / float(cols)))
	var out := Image.create(w * cols, h * rows, false, shots[0].get_format())
	for i in shots.size():
		out.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	out.save_png("/tmp/test_%s.png" % test)
	print("test fini ", player.global_position, " vitesses ", player.actor.walk_speed, " / ", player.actor.run_speed)
	get_tree().quit()
