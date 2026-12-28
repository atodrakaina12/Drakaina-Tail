extends Node3D
## Drakaina Tail : chargement, menu principal, création du mage, exploration, quêtes, dialogues.

enum St { LOADING, TITLE, CREATOR, PLAY }
var st := St.LOADING
var world: World
var ui: GameUI
var rig: CameraRig
var player: Player
var P: Partie
var quests: Quests
var voices: Voices
var sound: Sound
var folk := {}            # id -> Townsfolk
var walkers := []
var pickups := {}         # clé -> Pickup
var cine: Camera3D
var cine_t := 0.0
var preview: Actor
var preview_model := ""
var preview_rot := 0.0
var dragging := false
var queue := []           # [qui, texte, genre, hauteur, choix]
var talking: Townsfolk
var after_dialogue: Callable
var hide_tracker := false
var timer := 0.0
var save_t := 0.0
var step_acc := 0.0
var beam: MeshInstance3D
var target_cache: Variant = null
var test := ""
const MODELS := [["fille", "Lyra"], ["violette", "Violette"], ["homme", "Kael"], ["ato", "Ato"]]

## ---------- démarrage ----------
func _setup_inputs():
	var keys := {
		"avancer": [KEY_W, KEY_UP], "reculer": [KEY_S, KEY_DOWN], "gauche": [KEY_A], "droite": [KEY_D],
		"sprint": [KEY_SHIFT], "marcher": [KEY_CTRL], "marche_bascule": [KEY_V], "sauter": [KEY_SPACE],
		"cam_gauche": [KEY_LEFT], "cam_droite": [KEY_RIGHT], "cam_haut": [KEY_PAGEUP], "cam_bas": [KEY_PAGEDOWN],
		"menu": [KEY_ESCAPE], "plein_ecran": [KEY_F11], "fps": [KEY_F3], "interagir": [KEY_E, KEY_ENTER], "journal": [KEY_J], "suivi": [KEY_TAB],
	}
	for a in keys:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.2)
		for k in keys[a]:
			var e := InputEventKey.new()
			if k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_V, KEY_E, KEY_J]: e.physical_keycode = k
			else: e.keycode = k
			InputMap.action_add_event(a, e)
	var pads := {"gauche": [JOY_AXIS_LEFT_X, -1.0], "droite": [JOY_AXIS_LEFT_X, 1.0], "avancer": [JOY_AXIS_LEFT_Y, -1.0], "reculer": [JOY_AXIS_LEFT_Y, 1.0],
		"cam_gauche": [JOY_AXIS_RIGHT_X, -1.0], "cam_droite": [JOY_AXIS_RIGHT_X, 1.0], "cam_haut": [JOY_AXIS_RIGHT_Y, -1.0], "cam_bas": [JOY_AXIS_RIGHT_Y, 1.0]}
	for a in pads:
		var e := InputEventJoypadMotion.new(); e.axis = pads[a][0]; e.axis_value = pads[a][1]
		InputMap.action_add_event(a, e)
	for pair in [["sauter", JOY_BUTTON_A], ["sprint", JOY_BUTTON_LEFT_SHOULDER], ["menu", JOY_BUTTON_START], ["interagir", JOY_BUTTON_X], ["journal", JOY_BUTTON_BACK]]:
		var e := InputEventJoypadButton.new(); e.button_index = pair[1]
		InputMap.action_add_event(pair[0], e)

func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test="): test = a.substr(7)
	if test == "": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	get_tree().auto_accept_quit = false
	_setup_inputs()
	Sound.make_buses()
	sound = Sound.new(); sound.name = "Son"; sound.add_to_group("son"); add_child(sound)
	voices = Voices.new(); voices.name = "Voix"; add_child(voices)
	quests = Quests.new(); quests.name = "Quetes"; add_child(quests)
	ui = GameUI.new(); add_child(ui)
	_apply_cfg()
	sound.play_music("titre", -7.0)
	world = World.new(); world.name = "Monde"
	world.quality = int(ui.cfg.qualite)
	world.progress.connect(ui.set_progress)
	add_child(world)
	await world.build_async()
	ui.sky = world.sky
	quests.hour_func = func(): return world.sky.hour
	ui.set_progress("Les habitants sortent dans les rues…", 0.94)
	await get_tree().process_frame
	_spawn_people()
	sound.start_world(world)
	rig = CameraRig.new(); rig.name = "CameraRig"; add_child(rig)
	rig.sens = 0.0026 * float(ui.cfg.sens)
	cine = Camera3D.new(); cine.fov = 52; cine.far = 3000; add_child(cine); cine.current = true
	beam = _make_beam(); add_child(beam)
	ui.new_game.connect(_on_new_game)
	ui.continue_game.connect(_on_continue)
	ui.creator_changed.connect(_on_creator_look)
	ui.creator_done.connect(_on_creator_done)
	ui.creator_back.connect(func(): _to_title())
	ui.quality_changed.connect(func(q): world.set_quality(q))
	ui.settings_changed.connect(_apply_cfg)
	ui.quit_requested.connect(_quit)
	ui.dialogue_advance.connect(_advance_dialogue)
	ui.choice_made.connect(_on_choice)
	ui.resume.connect(func(): _set_menu(false))
	quests.toast.connect(_on_toast)
	quests.changed.connect(_on_quests_changed)
	if test != "":
		_run_test(); return
	_to_title()

func _apply_cfg():
	var c: Dictionary = ui.cfg
	Sound.set_bus_volume("Musique", float(c.musique))
	Sound.set_bus_volume("Ambiance", float(c.ambiance))
	Sound.set_bus_volume("Effets", float(c.effets))
	Sound.set_bus_volume("Voix", float(c.voix_vol) / 100.0)
	voices.enabled = bool(c.voix); voices.volume = int(c.voix_vol)
	if rig: rig.sens = 0.0026 * float(c.sens)

func _spawn_people():
	for id in Quests.NPCS:
		var f := Townsfolk.new(); f.name = "PNJ_" + id
		add_child(f)
		f.setup(id, Quests.NPCS[id], world.gen)
		folk[id] = f
	var models := ["fille", "homme", "violette", "ato"]
	for i in 14:
		var n := Npc.new(); n.name = "Passant%d" % i
		add_child(n)
		n.setup(world.gen, models[i % models.size()], i * 7 + 3)
		walkers.append(n)
	var pc: Vector2 = world.gen.plaza.get_center()
	var k := 0
	for gc in [pc + Vector2(-8, -14), pc + Vector2(24, -16)]:
		for j in 3:
			var a := TAU * j / 3.0 + k
			var p2: Vector2 = gc + Vector2(cos(a), sin(a)) * 0.95
			var n := Npc.new(); n.name = "Groupe%d_%d" % [k, j]
			add_child(n)
			n.setup_standing(world.gen, models[(k + j) % models.size()], 100 + k * 5 + j, Vector3(p2.x, world.gen.h(p2.x, p2.y), p2.y), Vector3(gc.x, 0, gc.y))
			walkers.append(n)
		k += 1

## ---------- menu principal ----------
func _to_title():
	st = St.TITLE
	_clear_preview()
	cine.current = true
	world.sky.frozen = true; world.sky.hour = 17.6; world.sky.update_sky()
	ui.show_title(Partie.has_save())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sound.play_music("titre", -7.0)

func _on_new_game():
	if Partie.has_save():
		# une partie existe déjà : on prévient avant de l'écraser
		var d := ConfirmationDialog.new()
		d.dialog_text = "Une aventure est déjà en cours. La remplacer par une nouvelle ?"
		d.ok_button_text = "Nouvelle aventure"; d.cancel_button_text = "Annuler"
		add_child(d); d.popup_centered()
		d.confirmed.connect(func(): d.queue_free(); _open_creator())
		d.canceled.connect(func(): d.queue_free())
		return
	_open_creator()

func _open_creator():
	st = St.CREATOR
	world.sky.hour = 10.5; world.sky.update_sky()
	var lk := {"model": "fille", "taille": 1.0}
	ui.show_creator(MODELS, lk)

func _studio() -> Vector3:
	var gp: Vector2 = world.gen.guild.pos
	var p := Vector2(gp.x - 17.0, gp.y + 2.0)
	return Vector3(p.x, world.gen.h(p.x, p.y), p.y)

func _on_creator_look(look: Dictionary):
	var m: String = look.get("model", "fille")
	if preview == null or preview_model != m:
		_clear_preview()
		preview = Actor.new(); add_child(preview)
		preview.setup(m)
		preview_model = m
		preview.global_position = _studio()
	preview.apply_look(look)

func _clear_preview():
	if preview: preview.queue_free(); preview = null; preview_model = ""

func _on_creator_done(d: Dictionary):
	P = Partie.new()
	P.name = d.name; P.element = d.element; P.look = d.look
	P.fresh = true
	_clear_preview()
	_start_play()

func _on_continue():
	P = Partie.load_save()
	if P == null:
		ui.toast("Sauvegarde illisible : commence une nouvelle aventure.", ""); return
	_start_play()

## ---------- jeu ----------
func _spawn_pos() -> Vector3:
	var pc: Vector2 = world.gen.plaza.get_center() + Vector2(14, 4)
	return Vector3(pc.x, world.gen.h(pc.x, pc.y) + 0.3, pc.y)

func _start_play():
	st = St.PLAY
	Partie.cur = P
	quests.P = P
	if player: player.queue_free()
	player = Player.new(); player.name = "Joueur"
	add_child(player)
	var start: Vector3 = _spawn_pos() if P.fresh or P.pos == Vector3.ZERO else P.pos + Vector3(0, 0.3, 0)
	player.global_position = start
	player.setup(String(P.look.get("model", "fille")), rig)
	player.actor.apply_look(P.look)
	player.facing = P.facing if not P.fresh else PI * 0.5
	rig.yaw = player.facing + PI
	rig.cam.current = true
	world.sky.frozen = false
	world.sky.hour = P.hour
	ui.start_game()
	ui.set_stats(P)
	_on_quests_changed()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sound.play_music("jeu", -13.0)
	if P.fresh:
		P.fresh = false
		P.pos = start
		P.save()
		_say_lines("Magnélia", ["Bienvenue à Magnélia, %s ! Tu arrives devant la guilde la plus bruyante de Fiora." % P.name,
			"Bouge la souris pour tourner la caméra, ZQSD pour courir, Maj pour sprinter, E pour parler.",
			"Va parler à la réceptionniste devant la guilde : le « ! » doré au-dessus de sa tête. La flèche en haut de l'écran te montre le chemin."], "f", 1.0, null)

func _on_toast(text: String, kind: String):
	ui.toast(text, kind)
	match kind:
		"quete": sound.sfx_play("quete", -4.0)
		"finie": sound.sfx_play("quete_finie", -3.0)
		"niveau": sound.sfx_play("niveau", -3.0)
		"objet": sound.sfx_play("ramasser", -6.0)
	if P: ui.set_stats(P)

func _on_quests_changed():
	if P == null: return
	for id in folk: (folk[id] as Townsfolk).set_marker(quests.marker_for(id))
	ui.set_tracker(quests, hide_tracker)
	ui.set_stats(P)
	_refresh_pickups()

## objets à ramasser pour les quêtes en cours
func _pickup_spots() -> Dictionary:
	var g := world.gen
	var out := {}
	var shards := [Vector2(298, -38), Vector2(318, 22), Vector2(344, -12), Vector2(290, 46)]
	for i in shards.size(): out["eclat_%d" % i] = ["eclat_noir", shards[i]]
	var k := 0
	var z := 232.0
	while k < 7 and z < 360.0:
		var side := 1.0 if k % 2 == 0 else -1.0
		var x := Gen.river_x(z) + side * (g.river_w(z) + 9.0)
		if g.h(x, z) > 0.8:
			out["herbe_%d" % k] = ["herbe", Vector2(x, z)]; k += 1
		z += 17.0
	out["moka"] = ["moka", Vector2(-49.0, -65.0)]
	return out

func _refresh_pickups():
	var need := {}
	for id in quests.actives():
		for s in Quests.Q[id].steps:
			if s.k == "collect": need[s.item] = true
			if s.k == "find": need[s.obj] = true
	var spots := _pickup_spots()
	for key in spots:
		var kind: String = spots[key][0]
		var want: bool = need.has(kind) and not P.visited.has("pk:" + key)
		if want and not pickups.has(key):
			var p := Pickup.new(); add_child(p)
			var v: Vector2 = spots[key][1]
			p.setup(kind, key, Vector3(v.x, world.gen.h(v.x, v.y), v.y))
			pickups[key] = p
		elif not want and pickups.has(key):
			(pickups[key] as Node).queue_free(); pickups.erase(key)

func _npc_pos(id: String) -> Vector3:
	return (folk[id] as Node3D).global_position if folk.has(id) else Vector3.ZERO

func _pickup_pos(kind: String) -> Variant:
	var best: Variant = null; var bd := 1e9
	for key in pickups:
		var p: Pickup = pickups[key]
		if p.item != kind: continue
		var d := p.global_position.distance_to(player.global_position)
		if d < bd: bd = d; best = p.global_position
	return best

func _make_beam() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.18; cm.bottom_radius = 0.18; cm.height = 40.0
	m.mesh = cm
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color = Color(1.0, 0.82, 0.35, 0.22)
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	return m

## ---------- dialogues ----------
func _say_lines(who: String, lines: Array, gender: String, pitch: float, npc: Townsfolk, choices := [], after := Callable()):
	for i in lines.size():
		queue.append([who, lines[i], gender, pitch, choices if i == lines.size() - 1 else []])
	talking = npc
	after_dialogue = after
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	rig.menu_open = true
	_next_line()

func _next_line():
	if queue.is_empty():
		_end_dialogue(); return
	var l: Array = queue.pop_front()
	ui.show_line(l[0], l[1], l[4])
	voices.say(l[1], l[2], l[3])
	sound.sfx_play("ouvrir", -16.0)

func _advance_dialogue():
	if not ui.dlg.visible: return
	if not ui.line_complete():
		ui.finish_line(); return
	if ui.dlg_choices.get_child_count() > 0: return
	_next_line()

func _on_choice(id: String):
	queue.clear()
	if id != "":
		quests.accept(id)
	_end_dialogue()

func _end_dialogue():
	ui.hide_dialogue()
	voices.stop()
	if talking: talking.end_talk(); talking = null
	if player: player.frozen = false
	rig.menu_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if after_dialogue.is_valid():
		var c := after_dialogue; after_dialogue = Callable(); c.call()

func _interact():
	var near := _nearest()
	if near.is_empty(): return
	if near[0] == "npc":
		var f: Townsfolk = near[1]
		f.talk_to(player.global_position)
		var d: Dictionary = quests.talk(f.id)
		var def: Dictionary = Quests.NPCS[f.id]
		# la caméra se place derrière le joueur, face à l'habitant
		var dir := (f.global_position - player.global_position)
		player.facing = atan2(dir.x, dir.z)
		rig.yaw = atan2(-dir.x, -dir.z) + 0.35
		rig.pitch = -0.12; rig.want_dist = 3.4
		_say_lines(def.n, d.lines, def.v, float(def.pitch), f, d.choices)
	else:
		var p: Pickup = near[1]
		P.visited["pk:" + p.key] = true
		pickups.erase(p.key)
		p.queue_free()
		if p.item == "moka":
			var lines := quests.on_found("moka")
			_say_lines(P.name, ["Te voilà, Moka ! Allez, on rentre voir Lisa."] + lines, "f", 1.0, null)
		else:
			quests.on_pickup(p.item)

func _nearest() -> Array:
	if player == null: return []
	var pp := player.global_position
	var best := []; var bd := 2.8
	for id in folk:
		var f: Townsfolk = folk[id]
		var d := f.global_position.distance_to(pp)
		if d < bd: bd = d; best = ["npc", f]
	for key in pickups:
		var p: Pickup = pickups[key]
		var d := p.global_position.distance_to(pp)
		if d < minf(bd, 2.2): bd = d; best = ["obj", p]
	return best

## ---------- boucle ----------
func _process(delta: float) -> void:
	var cam_pos := Vector3.ZERO
	match st:
		St.TITLE, St.LOADING:
			if cine:
				cine_t += delta
				var pc := _spawn_pos()
				var a := cine_t * 0.035 + 2.6
				cine.global_position = pc + Vector3(cos(a) * 70.0 - 30.0, 26.0 + sin(cine_t * 0.05) * 4.0, sin(a) * 70.0)
				cine.look_at(pc + Vector3(-40, 6, 0))
				cam_pos = cine.global_position
				world.focus(cam_pos)
		St.CREATOR:
			if preview:
				var c := _studio()
				if not dragging: preview_rot += delta * 0.25
				preview.rotation.y = preview_rot
				cine.global_position = c + Vector3(-1.5, 1.2, 3.6)
				cine.look_at(c + Vector3(-1.25, 0.92, 0))
				cine.current = true
				cam_pos = cine.global_position
				world.focus(c)
		St.PLAY:
			if player:
				cam_pos = rig.cam.global_position
				_play_update(delta)
	for id in folk: (folk[id] as Townsfolk).update_lod(cam_pos)
	for n in walkers: (n as Npc).update_lod(cam_pos)
	if sound and world.gen and cam_pos != Vector3.ZERO:
		sound.update(player.global_position if (player and st == St.PLAY) else cam_pos, delta)

func _play_update(delta: float):
	P.playtime += delta
	timer -= delta
	if timer <= 0.0:
		timer = 0.4
		var res := quests.on_position(player.global_position)
		for r in res:
			if (r[1] as Array).size() > 0 and not ui.dlg.visible:
				_say_lines(r[0], r[1], "f", 1.0, null)
		target_cache = quests.tracked_target(_npc_pos, _pickup_pos)
	# invite à interagir
	if not ui.dlg.visible:
		var near := _nearest()
		if near.is_empty(): ui.prompt.text = ""
		elif near[0] == "npc": ui.prompt.text = "E : parler à " + Quests.NPCS[(near[1] as Townsfolk).id].n
		else:
			var pk: Pickup = near[1]
			ui.prompt.text = "E : prendre Moka dans tes bras" if pk.item == "moka" else "E : ramasser " + String(Partie.ITEMS[pk.item].n).to_lower()
	else:
		ui.prompt.text = ""
	# boussole et colonne de lumière vers l'objectif
	if target_cache != null:
		var tp: Vector3 = target_cache[0]
		var dv := tp - player.global_position
		var dist := Vector2(dv.x, dv.z).length()
		var ang := wrapf(atan2(-dv.x, -dv.z) - rig.yaw, -PI, PI)
		var arrows := ["↑", "↖", "←", "↙", "↓", "↘", "→", "↗"]
		var idx := int(round(ang / (PI / 4.0))) % 8
		if idx < 0: idx += 8
		ui.compass.text = "%s  %s · %d m" % [arrows[idx], target_cache[1], int(dist)]
		beam.visible = dist > 7.0
		beam.global_position = Vector3(tp.x, world.gen.h(tp.x, tp.z) + 20.0, tp.z)
	else:
		ui.compass.text = ""; beam.visible = false
	# bruits de pas
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	if player.is_on_floor() and v > 0.4 and not player.frozen:
		var stride := 0.72 if v < 2.4 else (1.05 if v < 6.0 else 1.3)
		step_acc += v * delta / stride
		if step_acc >= 1.0:
			step_acc -= 1.0
			sound.step(_ground_kind(player.global_position), -12.0 if v < 2.4 else -9.0)
	# sauvegarde régulière
	save_t += delta
	if save_t > 60.0:
		save_t = 0.0; _store_pos(); P.save()

func _ground_kind(p: Vector3) -> String:
	var g := world.gen
	if g.near_river(Vector2(p.x, p.z), 1.0) and p.y > 1.5:
		return "bois" if absf(p.z - 80.0) < 4.0 else "pierre"
	return "pierre" if g.mask_at(p.x, p.z).r > 0.45 else "herbe"

func _store_pos():
	if player == null: return
	P.pos = player.global_position; P.facing = player.facing; P.hour = world.sky.hour

## ---------- entrées ----------
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("plein_ecran"): ui.toggle_fullscreen(); return
	if e.is_action_pressed("fps"): ui.fps.visible = not ui.fps.visible; return
	if st == St.CREATOR:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			dragging = e.pressed and e.position.x > get_viewport().get_visible_rect().size.x * 0.4
		elif e is InputEventMouseMotion and dragging:
			preview_rot += e.relative.x * 0.01
		return
	if st != St.PLAY or player == null: return
	if ui.dlg.visible:
		if e.is_action_pressed("interagir") or e.is_action_pressed("sauter"):
			_advance_dialogue(); get_viewport().set_input_as_handled()
		elif e.is_action_pressed("menu"):
			if ui.dlg_choices.get_child_count() > 0: _on_choice("")
			else:
				queue.clear(); _end_dialogue()
		return
	if e.is_action_pressed("menu"):
		if ui.journal:
			ui.toggle_journal(quests); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; return
		_set_menu(not ui.menu.visible)
	elif ui.menu.visible:
		return
	elif e.is_action_pressed("interagir"):
		_interact()
	elif e.is_action_pressed("journal"):
		ui.toggle_journal(quests)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ui.journal else Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed("suivi"):
		hide_tracker = not hide_tracker; ui.set_tracker(quests, hide_tracker)

func _set_menu(open: bool):
	ui.toggle_menu(open)
	rig.menu_open = open
	if player: player.frozen = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if not open and ui.open_journal_req:
		ui.open_journal_req = false
		ui.toggle_journal(quests); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _quit():
	if st == St.PLAY and P:
		_store_pos(); P.save()
		_set_menu(false)
		if player: player.queue_free(); player = null
		ui.hud.visible = false
		beam.visible = false
		_to_title()
		return
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if st == St.PLAY and P: _store_pos(); P.save()
		get_tree().quit()

## ---------- tests automatiques (captures) ----------
func _shot(name_: String):
	for k in 12: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/t_%s.png" % name_)
	print("capture ", name_)

func _run_test():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Partie.SAVE))
	_to_title()
	await _shot("titre")
	_open_creator()
	ui.creator_changed.emit({"model": "homme", "cheveux": Actor.HAIRS[3], "tenue": Actor.CLOTHES[2], "accents": Actor.CLOTHES[6], "peau": Actor.SKINS[1], "yeux": Actor.EYES[1], "taille": 1.0})
	await _shot("creation")
	ui.creator.queue_free(); ui.creator = null
	_on_creator_done({"name": "Ato", "element": "glace", "look": {"model": "fille", "tenue": Actor.CLOTHES[1], "cheveux": Actor.HAIRS[9], "taille": 1.0}})
	world.sky.frozen = true; world.sky.hour = 10.0
	await _shot("accueil")
	queue.clear(); _end_dialogue()
	# première quête : la réceptionniste
	var r: Townsfolk = folk["recept"]
	player.global_position = r.global_position + Vector3(-2.0, 0.3, 0.6)
	for k in 4: await get_tree().physics_frame
	_interact()
	await _shot("dialogue")
	_on_choice("m1")
	print("m1 actif : ", quests.active("m1"), " étape ", quests.step_text("m1"))
	for k in 30: await get_tree().physics_frame
	await _shot("suivi")
	# parler au doyen termine m1 et propose m2
	player.global_position = (folk["doyen"] as Node3D).global_position + Vector3(-2.0, 0.3, 0)
	for k in 4: await get_tree().physics_frame
	_interact(); queue.clear(); _end_dialogue()
	print("m1 fini : ", quests.done("m1"), " niveau ", P.lvl, " xp ", P.xp, " joyaux ", P.jw, " marqueur doyen ", quests.marker_for("doyen"))
	_interact(); _on_choice("m2")
	print("m2 : ", quests.step_text("m2"))
	# ramassage des éclats
	player.global_position = Vector3(300, world.gen.h(300, -36) + 0.4, -36)
	for k in 6: await get_tree().physics_frame
	await _shot("eclat")
	for key in pickups.keys():
		var p: Pickup = pickups[key]
		if p.item == "eclat_noir":
			player.global_position = p.global_position + Vector3(0.5, 0.3, 0)
			for k in 2: await get_tree().physics_frame
			_interact()
	print("m2 après éclats : ", quests.step_text("m2"), " sac ", P.items)
	P.save()
	print("sauvegarde : ", Partie.has_save(), " -> ", Partie.load_save().q)
	get_tree().quit()
