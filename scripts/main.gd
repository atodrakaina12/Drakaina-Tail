extends Node3D
## Drakaina Tail : chargement, menu principal, création du mage, puis tout le royaume de la 1.5.0 :
## habitants, quêtes, cheval, bateaux, diligences, auberges, boutiques, carte, inventaire.

enum St { LOADING, TITLE, CREATOR, PLAY }
var st := St.LOADING
var world: World
var ui: GameUI
var rig: CameraRig
var player: Player
var P: Partie
var quests: Quests
var sound: Sound
var folk: Folk
var pickups := {}         # clé -> Pickup
var boats := []           # barques des quais
var cine: Camera3D
var cine_t := 0.0
var preview: Actor
var preview_model := ""
var preview_rot := 0.0
var dragging := false
var queue := []           # [qui, texte, choix]
var talking: Folk.Habitant
var talking_id := ""
var after_dialogue: Callable
var hide_tracker := false
var timer := 0.0
var save_t := 0.0
var regen_t := 0.0
var place_t := 0.0
var beam: MeshInstance3D
var target_cache: Variant = null
var test := ""
var fade: ColorRect
const MODELS := [["fille", "Lyra"], ["violette", "Violette"], ["homme", "Kael"], ["ato", "Ato"]]
const SPAWN := Vector2(-1287.0, 8.0)          # place du marché de Magnélia, face à la guilde
const STUDIO := Vector2(-1280.0, 38.0)        # aperçu dans la création du personnage
const SHOP_ITEMS := ["potion", "hipot", "ether", "hiether", "plume"]
const SHOP_FOOD := ["pain", "pomme", "brochette", "poisson", "onigiri", "ragout", "gateau", "eau", "jus", "lait", "the", "limonade", "soupe"]
const COACH_COST := 60
const INN_COST := 40

## ---------- démarrage ----------
func _setup_inputs():
	var keys := {
		"avancer": [KEY_W, KEY_UP], "reculer": [KEY_S, KEY_DOWN], "gauche": [KEY_A], "droite": [KEY_D],
		"sprint": [KEY_SHIFT], "marcher": [KEY_CTRL], "marche_bascule": [KEY_V], "sauter": [KEY_SPACE],
		"cam_gauche": [KEY_LEFT], "cam_droite": [KEY_RIGHT], "cam_haut": [KEY_PAGEUP], "cam_bas": [KEY_PAGEDOWN],
		"menu": [KEY_ESCAPE], "plein_ecran": [KEY_F11], "fps": [KEY_F3], "interagir": [KEY_E, KEY_ENTER], "journal": [KEY_J], "suivi": [KEY_TAB],
		"monture": [KEY_X], "carte": [KEY_M], "inventaire": [KEY_I],
	}
	for a in keys:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.2)
		for k in keys[a]:
			var e := InputEventKey.new()
			if k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_V, KEY_E, KEY_J, KEY_X, KEY_M, KEY_I]: e.physical_keycode = k
			else: e.keycode = k
			InputMap.action_add_event(a, e)
	var pads := {"gauche": [JOY_AXIS_LEFT_X, -1.0], "droite": [JOY_AXIS_LEFT_X, 1.0], "avancer": [JOY_AXIS_LEFT_Y, -1.0], "reculer": [JOY_AXIS_LEFT_Y, 1.0],
		"cam_gauche": [JOY_AXIS_RIGHT_X, -1.0], "cam_droite": [JOY_AXIS_RIGHT_X, 1.0], "cam_haut": [JOY_AXIS_RIGHT_Y, -1.0], "cam_bas": [JOY_AXIS_RIGHT_Y, 1.0]}
	for a in pads:
		var e := InputEventJoypadMotion.new(); e.axis = pads[a][0]; e.axis_value = pads[a][1]
		InputMap.action_add_event(a, e)
	for pair in [["sauter", JOY_BUTTON_A], ["sprint", JOY_BUTTON_LEFT_SHOULDER], ["menu", JOY_BUTTON_START], ["interagir", JOY_BUTTON_X], ["journal", JOY_BUTTON_BACK], ["monture", JOY_BUTTON_Y], ["carte", JOY_BUTTON_RIGHT_SHOULDER]]:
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
	quests = Quests.new(); quests.name = "Quetes"; add_child(quests)
	ui = GameUI.new(); add_child(ui)
	fade = ColorRect.new(); fade.color = Color(0, 0, 0, 0); fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fl := CanvasLayer.new(); fl.layer = 20; add_child(fl); fl.add_child(fade)
	sound.menu_music = bool(ui.cfg.musique_menu); sound.game_music = bool(ui.cfg.musique_jeu)
	sound.play_music("titre", -7.0)
	world = World.new(); world.name = "Monde"
	world.quality = 0 if bool(ui.cfg.pc_faible) else int(ui.cfg.qualite)
	world.progress.connect(ui.set_progress)
	add_child(world)
	await world.build_async()
	Partie.init_items()
	ui.sky = world.sky
	quests.hour_func = func(): return world.sky.hour
	ui.set_progress("Les habitants sortent dans les rues…", 0.94)
	await get_tree().process_frame
	folk = Folk.new(); folk.name = "Habitants"; add_child(folk)
	folk.setup()
	folk.marker_func = func(id): return quests.marker_for(id) if P else ""
	_make_boats()
	rig = CameraRig.new(); rig.name = "CameraRig"; add_child(rig)
	cine = Camera3D.new(); cine.fov = 52; cine.far = 6000; add_child(cine); cine.current = true
	beam = _make_beam(); add_child(beam)
	_apply_cfg()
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
	ui.use_item.connect(_on_use_item)
	ui.mount_request.connect(func(k): P.mount = k; _toggle_mount(true))
	ui.buy.connect(_on_buy)
	ui.travel.connect(_on_travel)
	ui.buy_gear.connect(_on_buy_gear)
	ui.buy_mount.connect(_on_buy_mount)
	ui.save_delete.connect(_on_save_delete)
	ui.save_import.connect(_on_save_import)
	ui.panel_closed.connect(_on_panel_closed)
	quests.toast.connect(_on_toast)
	quests.changed.connect(_on_quests_changed)
	if test != "":
		_run_test(); return
	_to_title()

func _apply_cfg():
	var c: Dictionary = ui.cfg
	AudioServer.set_bus_mute(0, not bool(c.son))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(c.volume), 0.001)))
	Sound.set_bus_volume("Musique", float(c.musique))
	Sound.set_bus_volume("Effets", float(c.effets))
	sound.menu_music = bool(c.musique_menu); sound.game_music = bool(c.musique_jeu)
	if st == St.PLAY: sound.play_music("jeu", -13.0)
	elif st == St.TITLE: sound.play_music("titre", -7.0)
	var low := bool(c.pc_faible)
	get_viewport().scaling_3d_scale = 0.6 if low else float(c.echelle)
	Engine.max_fps = int(c.fps_max)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(c.vsync) else DisplayServer.VSYNC_DISABLED)
	if world and world.sky:
		var env := world.sky.env
		env.ssao_enabled = bool(c.ao) and not low and int(c.qualite) >= 1
		env.glow_enabled = bool(c.lueur)
		env.fog_density = 0.00042 / maxf(float(c.brouillard), 0.2) * (1.0 + 0.4 * (1.0 - float(c.distance)))
		env.adjustment_brightness = float(c.luminosite)
		env.adjustment_contrast = 1.04 * float(c.contraste)
		env.adjustment_saturation = 1.08 * float(c.saturation)
		var sun := world.sky.sun
		sun.shadow_enabled = bool(c.ombres) and not low
		sun.directional_shadow_max_distance = [90.0, 170.0, 280.0][clampi(int(c.ombres_q), 0, 2)]
		if world.flora:
			world.flora.density = (0.35 if low else [0.45, 0.7, 1.0, 1.25][int(c.qualite)]) * float(c.vegetation)
			world.flora.lo_r = [450.0, 650.0, 900.0, 1200.0][int(c.qualite)] * float(c.distance) * (0.6 if low else 1.0)
			world.flora.radius = world.flora.lo_r + Flora.TILE * 0.5
		if world.terrain:
			world.terrain.split_k = [1.5, 1.8, 2.2, 2.6][0 if low else int(c.qualite)] * clampf(float(c.distance), 0.6, 1.4)
			world.terrain.mat.set_shader_parameter("split_k", world.terrain.split_k)
			world.terrain.last = Vector2(1e9, 1e9)
	if rig:
		rig.sens = 0.0026 * float(c.sens)
		rig.invert_y = bool(c.inverser_y)
		rig.smooth = float(c.reactivite)
		rig.base_dist = float(c.distance_cam)
		if player == null or (player.mount == null and player.boat == null): rig.want_dist = rig.base_dist
		rig.key_rotate = bool(c.rotation_clavier)
		rig.cam.fov = float(c.fov)
		rig.cam.far = 6000.0 * clampf(float(c.distance), 0.5, 1.6)
	if folk: folk.show_names = int(c.noms)
	for b in boats: (b as Barque).roll_amount = float(c.roulis)
	if ui.hud.visible: ui.apply_cfg_ui()

func _make_boats():
	for dk in WD.d.docks:
		var b := Barque.new(); b.name = "Barque_" + String(dk.n).replace(" ", "_")
		add_child(b)
		b.setup()
		b.heading = float(dk.get("ry", 0.0))
		b.global_position = Vector3(dk.bx, WD.SEA, dk.bz)
		b.rotation.y = b.heading
		b.set_meta("dock", dk.n)
		boats.append(b)

## ---------- menu principal ----------
func _to_title():
	st = St.TITLE
	_clear_preview()
	if rig: rig.enabled = false
	cine.current = true
	world.sky.frozen = true; world.sky.hour = 17.6; world.sky.update_sky()
	ui.show_title(Partie.has_save())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sound.play_music("titre", -7.0)

func _on_new_game():
	if Partie.has_save():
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
	rig.enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	world.sky.hour = 10.5; world.sky.update_sky()
	var lk := {"model": "fille", "taille": 1.0}
	ui.show_creator(MODELS, lk)

func _studio() -> Vector3:
	return Vector3(STUDIO.x, WD.h(STUDIO.x, STUDIO.y), STUDIO.y)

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
	P.fix_bars()
	_clear_preview()
	_start_play()

func _on_continue():
	P = Partie.load_save()
	if P == null:
		ui.toast("Sauvegarde illisible : commence une nouvelle aventure.", ""); return
	_start_play()

## ---------- jeu ----------
func _spawn_pos() -> Vector3:
	return Vector3(SPAWN.x, WD.h(SPAWN.x, SPAWN.y) + 0.3, SPAWN.y)

func _start_play():
	st = St.PLAY
	Partie.cur = P
	quests.P = P
	P.fix_bars()
	if player: player.queue_free()
	player = Player.new(); player.name = "Joueur"
	add_child(player)
	var start: Vector3 = _spawn_pos() if P.fresh or P.pos == Vector3.ZERO else P.pos + Vector3(0, 0.4, 0)
	if not WD.PLAY.has_point(Vector2(start.x, start.z)): start = _spawn_pos()
	start.y = maxf(start.y, WD.h(start.x, start.z) + 0.3)
	player.global_position = start
	player.setup(String(P.look.get("model", "fille")), rig)
	player.actor.apply_look(P.look)
	player.facing = P.facing if not P.fresh else PI
	player.dismounted.connect(func(r): if r != "": ui.toast(r, ""))
	rig.yaw = player.facing + PI
	rig.enabled = true
	rig.cam.current = true
	world.sky.frozen = false
	world.sky.hour = P.hour
	# le monde se prépare autour du joueur avant de lui rendre la main
	for k in 30:
		world.focus(rig.cam.global_position if rig.cam.global_position != Vector3.ZERO else start, start)
		folk.update(start, 0.6)
		await get_tree().process_frame
		if world.ready_near(start) and k > 4: break
	ui.start_game(P)
	ui.set_stats(P)
	folk.refresh_markers()
	_on_quests_changed()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sound.play_music("jeu", -13.0)
	if P.riding: _toggle_mount(true)
	if P.fresh:
		P.fresh = false
		P.pos = start
		P.save()
		_say_lines("Magnélia", ["Bienvenue à Magnélia, %s ! Te voici sur la place du marché, devant la guilde la plus bruyante de Fiora." % P.name,
			"Souris pour la caméra, ZQSD pour courir, Maj pour sprinter, E pour parler. Ton cheval t'attend : appuie sur X pour monter en selle.",
			"M ouvre la carte du royaume, I ton inventaire. Va parler à la réceptionniste devant la guilde : le « ! » doré au-dessus de sa tête."], null)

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
	folk.refresh_markers()
	ui.set_tracker(quests, hide_tracker)
	ui.set_stats(P)
	_refresh_pickups()

## ---------- objets à ramasser pour les quêtes ----------
func _free_spot(x: float, z: float, r := 1.2) -> Vector2:
	for k in 40:
		var a := k * 2.4; var rr := k * 0.6
		var px := x + cos(a) * rr; var pz := z + sin(a) * rr
		if WD.h(px, pz) > WD.SEA + 0.6 and world.colliders.is_free(px, pz, r) and WD.normal(px, pz).y > 0.85:
			return Vector2(px, pz)
	return Vector2(x, z)

var _spots := {}
func _pickup_spots() -> Dictionary:
	if not _spots.is_empty(): return _spots
	var shards := [Vector2(-1150, -40), Vector2(-1126, -62), Vector2(-1162, -72), Vector2(-1118, -34)]
	for i in shards.size():
		_spots["eclat_%d" % i] = ["eclat_noir", _free_spot(shards[i].x, shards[i].y)]
	var lk: Array = WD.d.lakes[0]
	var k := 0
	for i in 24:
		if k >= 7: break
		var a := TAU * i / 24.0 + 0.3
		for rr in [6.0, 9.0, 12.0]:
			var x: float = lk[0] + cos(a) * (float(lk[2]) + rr); var z: float = lk[1] + sin(a) * (float(lk[2]) + rr)
			if WD.h(x, z) > WD.SEA + 0.4 and WD.h(x, z) < 4.0 and world.colliders.is_free(x, z, 1.0):
				_spots["herbe_%d" % k] = ["herbe", Vector2(x, z)]; k += 1
				break
	_spots["moka"] = ["moka", _free_spot(-1236.0, -34.0, 0.8)]
	return _spots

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
			p.setup(kind, key, Vector3(v.x, WD.h(v.x, v.y), v.y))
			pickups[key] = p
		elif not want and pickups.has(key):
			(pickups[key] as Node).queue_free(); pickups.erase(key)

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
func _say_lines(who: String, lines: Array, npc: Folk.Habitant, choices := [], after := Callable()):
	for i in lines.size():
		queue.append([who, lines[i], choices if i == lines.size() - 1 else []])
	if lines.is_empty() and not choices.is_empty(): queue.append([who, "…", choices])
	talking = npc
	after_dialogue = after
	_next_line()
	_update_mouse()

func _next_line():
	if queue.is_empty():
		_end_dialogue(); return
	var l: Array = queue.pop_front()
	ui.show_line(l[0], l[1], l[2])
	sound.sfx_play("ouvrir", -16.0)

func _advance_dialogue():
	if not ui.dlg.visible: return
	if not ui.line_complete():
		ui.finish_line(); return
	if ui.dlg_choices.get_child_count() > 0: return
	_next_line()

func _on_choice(id: String):
	queue.clear()
	var npc_d: Dictionary = talking.d if talking else {}
	_end_dialogue()
	if id.begins_with("svc:"):
		_service(id.substr(4), npc_d)
	elif id != "":
		quests.accept(id)

func _end_dialogue():
	ui.hide_dialogue()
	if talking: talking.end_talk(); talking = null
	if player: player.frozen = false
	_update_mouse()
	if after_dialogue.is_valid():
		var c := after_dialogue; after_dialogue = Callable(); c.call()

func _services(d: Dictionary) -> Array:
	var out := []
	if d.has("shop"): out.append(["Acheter", "svc:shop"])
	if d.has("inn"): out.append(["Se reposer (%d J)" % INN_COST, "svc:inn"])
	if d.has("coach"): out.append(["Voyager en diligence", "svc:coach"])
	if d.has("gear"): out.append(["Armes et tenues", "svc:gear"])
	if d.has("stable"): out.append(["Écurie", "svc:stable"])
	if d.has("boat"): out.append(["Prendre une barque", "svc:boat"])
	return out

func _interact():
	if player.boat:
		var lp := player.boat.landing_point()
		if lp == Vector3.INF:
			ui.toast("Approche-toi d'un rivage ou d'un quai pour accoster.", ""); return
		player.leave_boat(lp)
		return
	var near := _nearest()
	if near.is_empty(): return
	match near[0]:
		"npc":
			var f: Folk.Habitant = near[1]
			f.talk_to(player.global_position)
			var d: Dictionary = quests.talk(f.id, f.lines())
			var dir := (f.global_position - player.global_position)
			player.facing = atan2(dir.x, dir.z)
			if player.mount == null:
				rig.yaw = atan2(-dir.x, -dir.z) + 0.35
				rig.pitch = -0.12; rig.want_dist = 3.4
			var ch: Array = d.choices
			var svc := _services(f.d)
			if not svc.is_empty():
				if ch.is_empty(): ch = svc + [["Au revoir", ""]]
				else: ch = (ch as Array).slice(0, 1) + svc + [["Plus tard", ""]]
			_say_lines(f.d.n, d.lines, f, ch)
		"obj":
			var p: Pickup = near[1]
			P.visited["pk:" + p.key] = true
			pickups.erase(p.key)
			p.queue_free()
			if p.item == "moka":
				var lines := quests.on_found("moka")
				_say_lines(P.name, ["Te voilà, Moka ! Allez, on rentre voir Lisa."] + lines, null)
			else:
				quests.on_pickup(p.item)
		"boat":
			player.board(near[1])
			ui.toast("À bord ! ZQSD pour naviguer, E près d'un rivage pour accoster.", "")

func _nearest() -> Array:
	if player == null: return []
	var pp := player.global_position
	var best := []; var bd := 3.0
	var h := folk.nearest(pp, 3.0)
	if h: bd = h.global_position.distance_to(pp); best = ["npc", h]
	for key in pickups:
		var p: Pickup = pickups[key]
		var d := p.global_position.distance_to(pp)
		if d < minf(bd, 2.4): bd = d; best = ["obj", p]
	if best.is_empty():
		for b in boats:
			var d := (b as Node3D).global_position.distance_to(pp)
			if d < 6.5 and d < bd + 4.0: best = ["boat", b]; bd = d
	return best

## ---------- services des habitants ----------
func _service(kind: String, d: Dictionary):
	match kind:
		"shop":
			ui.show_shop(String(d.n), SHOP_FOOD if d.get("shop", "") == "food" else SHOP_ITEMS)
		"inn":
			if P.jw < INN_COST:
				ui.toast("Il te faut %d joyaux pour une chambre." % INN_COST, ""); return
			P.jw -= INN_COST
			await _fade_to(1.0)
			P.hp = P.max_hp(); P.mp = P.max_mp()
			P.faim = maxf(P.faim, 85.0); P.soif = maxf(P.soif, 85.0)
			world.sky.hour = 8.0
			P.last_inn = player.global_position
			_store_pos(); P.save()
			ui.set_stats(P)
			await _fade_to(0.0)
			ui.toast("Bien reposé ! PV et PM au maximum.", "objet")
		"coach":
			ui.show_travel(String(d.get("town", "")), COACH_COST)
		"gear":
			ui.show_gear(int(d.get("gear", 1)) + 1)
		"stable":
			ui.show_stable()
		"boat":
			var best: Barque = null; var bd := 1e9
			for b in boats:
				var dd := (b as Node3D).global_position.distance_to(player.global_position)
				if dd < bd: bd = dd; best = b
			if best and bd < 120.0:
				player.global_position = best.global_position
				player.board(best)
				ui.toast("À bord ! ZQSD pour naviguer, E près d'un rivage pour accoster.", "")
			else:
				ui.toast("Aucune barque à quai ici.", "")
	_update_mouse()

func _on_buy(id: String, n: int):
	var it: Dictionary = Partie.ITEMS[id]
	var cost := int(it.p) * n
	if P.jw < cost: return
	P.jw -= cost
	P.add_item(id, n)
	ui.toast("+%d %s" % [n, it.n], "objet")
	sound.sfx_play("ramasser", -8.0)
	ui.set_stats(P)
	if ui.shop_args.size() == 2: ui.show_shop(ui.shop_args[0], ui.shop_args[1])
	P.save()

func _on_buy_gear(t: int):
	for g in WD.d.gear:
		if int(g.t) == t:
			if P.jw < int(g.p): return
			P.jw -= int(g.p); P.gear = t
			P.hp = P.max_hp()
			ui.toast("Nouvel équipement : %s et %s" % [g.arme, g.tenue], "objet")
			ui.set_stats(P); P.save()
			ui.show_gear(t)
			return

func _on_buy_mount(k: String):
	var price: int = Monture.PRICES.get(k, 0)
	if P.jw < price or P.mounts.has(k): return
	P.jw -= price; P.mounts.append(k); P.mount = k
	ui.toast("Nouvelle monture : " + String(WD.d.mounts[k].n), "objet")
	ui.set_stats(P); P.save()
	ui.show_stable()

func _on_travel(town: String):
	if P.jw < COACH_COST: return
	ui._close_panel()
	P.jw -= COACH_COST
	await _fade_to(1.0)
	player.dismount()
	var dest := Vector3.ZERO
	for n in WD.d.npcs:
		if n.has("coach") and n.town == town:
			dest = Vector3(n.x + 2.5, 0, n.z + 2.5); break
	if dest == Vector3.ZERO:
		var t: Dictionary = WD.town_by_id[town]
		dest = Vector3(t.x, 0, t.z)
	var sp := _free_spot(dest.x, dest.z, 0.8)
	dest = Vector3(sp.x, WD.h(sp.x, sp.y) + 0.4, sp.y)
	player.global_position = dest
	player.velocity = Vector3.ZERO
	world.sky.hour = fmod(world.sky.hour + 2.0, 24.0)
	for k in 20:
		world.focus(dest + Vector3(0, 3, 4), dest)
		folk.update(dest, 0.6)
		await get_tree().process_frame
		if world.ready_near(dest) and k > 3: break
	_store_pos(); P.save()
	ui.set_stats(P)
	await _fade_to(0.0)
	ui.toast("Bienvenue à " + String(WD.town_by_id[town].n), "")

func _on_use_item(id: String):
	var msg := P.use_item(id)
	if msg == "": ui.toast("Inutile pour l'instant.", "")
	else: ui.toast(msg, "objet")
	ui.set_stats(P)

func _fade_to(a: float):
	var tw := create_tween(); tw.tween_property(fade, "color:a", a, 0.45)
	await tw.finished

## ---------- monture ----------
func _toggle_mount(force_on := false):
	if player == null: return
	if player.mount and not force_on:
		player.dismount(); P.riding = false; return
	if player.mount: player.dismount()
	if player.boat: return
	if player.swimming:
		ui.toast("Impossible de monter à cheval dans l'eau.", ""); return
	var k := P.mount if P.mounts.has(P.mount) else "cheval"
	if player.mount_up(k):
		P.riding = true
		ui.toast("En selle : %s" % String(WD.d.mounts[k].n), "")

## ---------- boucle ----------
func _process(delta: float) -> void:
	match st:
		St.TITLE, St.LOADING:
			if cine:
				cine_t += delta
				var pc := Vector3(-1280, 8, 0)
				var a := cine_t * 0.03 + 2.2
				cine.global_position = pc + Vector3(cos(a) * 120.0, 52.0 + sin(cine_t * 0.05) * 6.0, sin(a) * 120.0)
				cine.look_at(pc + Vector3(0, -4, 0))
				world.focus(cine.global_position, cine.global_position)
				if folk: folk.update(pc, delta)
		St.CREATOR:
			if preview:
				var c := _studio()
				if not dragging: preview_rot += delta * 0.25
				preview.rotation.y = preview_rot
				cine.global_position = c + Vector3(-1.5, 1.2, 3.6)
				cine.look_at(c + Vector3(-1.25, 0.92, 0))
				cine.current = true
				world.focus(cine.global_position, c)
		St.PLAY:
			if player:
				_play_update(delta)

func _play_update(delta: float):
	var pp := player.global_position
	world.focus(rig.cam.global_position, pp)
	folk.update(pp, delta)
	P.playtime += delta
	timer -= delta
	if timer <= 0.0:
		timer = 0.4
		var res := quests.on_position(pp)
		for r in res:
			if (r[1] as Array).size() > 0 and not ui.dlg.visible:
				_say_lines(r[0], r[1], null)
		target_cache = quests.tracked_target(folk.pos_of, _pickup_pos)
	place_t -= delta
	if place_t <= 0.0:
		place_t = 0.5
		ui.place.text = WD.place_name(pp.x, pp.z)
	# PV/PM, faim, soif
	regen_t += delta
	if regen_t > 3.0:
		regen_t = 0.0
		if bool(ui.cfg.jauges):
			P.faim = maxf(0.0, P.faim - 3.0 / 90.0)
			P.soif = maxf(0.0, P.soif - 3.0 / 70.0)
		var fed: bool = not bool(ui.cfg.jauges) or (P.faim > 0.0 and P.soif > 0.0)
		if fed:
			P.hp = mini(P.max_hp(), P.hp + maxi(1, P.max_hp() / 60))
			P.mp = mini(P.max_mp(), P.mp + 1)
		ui.set_stats(P)
	# invite à interagir
	if not ui.dlg.visible and not ui.blocking():
		if player.boat:
			ui.prompt.text = "E : accoster" if player.boat.landing_point() != Vector3.INF else ""
		else:
			var near := _nearest()
			if near.is_empty(): ui.prompt.text = ""
			elif near[0] == "npc": ui.prompt.text = "E : parler à " + String((near[1] as Folk.Habitant).d.n)
			elif near[0] == "boat": ui.prompt.text = "E : monter à bord du voilier"
			else:
				var pk: Pickup = near[1]
				ui.prompt.text = "E : prendre Moka dans tes bras" if pk.item == "moka" else "E : ramasser " + String(Partie.ITEMS[pk.item].n).to_lower()
	else:
		ui.prompt.text = ""
	# boussole, mini-carte et colonne de lumière vers l'objectif
	var tgt: Variant = null
	if target_cache != null:
		var tp: Vector3 = target_cache[0]
		tgt = tp
		var dv := tp - pp
		var dist := Vector2(dv.x, dv.z).length()
		var ang := wrapf(atan2(-dv.x, -dv.z) - rig.yaw, -PI, PI)
		var arrows := ["↑", "↖", "←", "↙", "↓", "↘", "→", "↗"]
		var idx := int(round(ang / (PI / 4.0))) % 8
		if idx < 0: idx += 8
		ui.compass.text = "%s  %s · %s" % [arrows[idx], target_cache[1], ("%d m" % int(dist)) if dist < 2000.0 else ("%.1f km" % (dist / 1000.0))]
		beam.visible = dist > 7.0 and dist < 900.0
		beam.global_position = Vector3(tp.x, WD.h(tp.x, tp.z) + 20.0, tp.z)
	else:
		ui.compass.text = ""; beam.visible = false
	if ui.minimap.visible:
		var marks := []
		for id in folk.live:
			var h: Folk.Habitant = folk.live[id]
			if h.mark.visible: marks.append([h.global_position, h.mark.modulate])
		ui.minimap.marks = marks
		ui.minimap.set_state(pp, player.facing, rig.yaw, tgt)
	# sauvegarde régulière
	save_t += delta
	if save_t > 60.0 and bool(ui.cfg.sauvegarde_auto):
		save_t = 0.0; _store_pos(); P.save()

func _store_pos():
	if player == null: return
	if player.boat:
		var lp := player.boat.landing_point()
		if lp != Vector3.INF: P.pos = lp
	else:
		P.pos = player.global_position
	P.facing = player.facing; P.hour = world.sky.hour
	P.riding = player.mount != null

## ---------- entrées ----------
func _update_mouse():
	if st != St.PLAY:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; return
	var free := ui.blocking()
	rig.menu_open = free
	if player: player.frozen = free
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED

func _on_panel_closed():
	_update_mouse()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("plein_ecran"): ui.toggle_fullscreen(); return
	if e.is_action_pressed("fps"): ui.cfg.fps = not bool(ui.cfg.fps); ui.save_cfg(); ui.apply_cfg_ui(); return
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
	if ui.bigmap.visible:
		if e.is_action_pressed("carte") or e.is_action_pressed("menu"): ui.close_map()
		return
	if e.is_action_pressed("menu"):
		if ui.panel: ui._close_panel(); return
		if ui.journal: ui.toggle_journal(quests); _update_mouse(); return
		if ui.settings_panel: ui.settings_panel.queue_free(); ui.settings_panel = null; _update_mouse(); return
		_set_menu(not ui.menu.visible)
	elif ui.menu.visible:
		return
	elif e.is_action_pressed("inventaire"):
		if ui.panel: ui._close_panel()
		else: ui.show_inventory(); _update_mouse()
	elif ui.panel or ui.journal:
		if e.is_action_pressed("journal") and ui.journal: ui.toggle_journal(quests); _update_mouse()
		return
	elif e.is_action_pressed("interagir"):
		_interact()
	elif e.is_action_pressed("monture"):
		_toggle_mount()
	elif e.is_action_pressed("carte"):
		ui.open_map(player.global_position, player.facing, target_cache[0] if target_cache != null else null)
		_update_mouse()
	elif e.is_action_pressed("journal"):
		ui.toggle_journal(quests)
		_update_mouse()
	elif e.is_action_pressed("suivi"):
		hide_tracker = not hide_tracker; ui.set_tracker(quests, hide_tracker)

func _set_menu(open: bool):
	ui.toggle_menu(open)
	_update_mouse()
	if not open and ui.open_journal_req:
		ui.open_journal_req = false
		ui.toggle_journal(quests); _update_mouse()
	if not open and ui.open_map_req:
		ui.open_map_req = false
		ui.open_map(player.global_position, player.facing, target_cache[0] if target_cache != null else null); _update_mouse()

func _on_save_delete():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Partie.SAVE))
	ui.toast("Sauvegarde effacée.", "")
	if st == St.PLAY:
		P = null
		_quit_to_title_nosave()

func _on_save_import(text: String):
	var d = JSON.parse_string(text)
	if typeof(d) != TYPE_DICTIONARY or not d.has("name"):
		ui.toast("Le presse-papiers ne contient pas de partie valide.", ""); return
	var f := FileAccess.open(Partie.SAVE, FileAccess.WRITE)
	if f: f.store_string(text)
	ui.toast("Partie importée : %s, niveau %d." % [d.name, int(d.get("lvl", 1))], "")
	if st == St.TITLE: ui.show_title(true)

func _quit_to_title_nosave():
	_set_menu(false)
	if ui.settings_panel: ui.settings_panel.queue_free(); ui.settings_panel = null
	if player: player.queue_free(); player = null
	ui.hud.visible = false
	beam.visible = false
	for k in pickups: (pickups[k] as Node).queue_free()
	pickups.clear()
	_to_title()

func _quit():
	if st == St.PLAY and P:
		_store_pos(); P.save()
		_quit_to_title_nosave()
		return
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if st == St.PLAY and P: _store_pos(); P.save()
		get_tree().quit()

## ---------- tests automatiques (captures) ----------
func _shot(name_: String, frames := 6):
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame; return
	for k in frames: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/t_%s.png" % name_)
	print("capture ", name_)

func _wait(n: int):
	if DisplayServer.get_name() != "headless": n = maxi(2, n / 6)
	for k in n: await get_tree().process_frame

func _run_test():
	var parts := test.split(",")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Partie.SAVE))
	_to_title()
	if "titre" in parts: await _shot("titre", 10)
	_open_creator()
	ui.creator_changed.emit({"model": "homme", "cheveux": Actor.HAIRS[3], "tenue": Actor.CLOTHES[2], "accents": Actor.CLOTHES[6], "peau": Actor.SKINS[1], "yeux": Actor.EYES[1], "taille": 1.0})
	if "creation" in parts:
		print("souris en création : ", Input.mouse_mode, " (0 = visible)")
		await _shot("creation", 8)
		if "stop" in parts: get_tree().quit(); return
	ui.creator.queue_free(); ui.creator = null
	_on_creator_done({"name": "Ato", "element": "glace", "look": {"model": "fille", "tenue": Actor.CLOTHES[1], "cheveux": Actor.HAIRS[9], "taille": 1.0}})
	await _wait(40)
	world.sky.frozen = true; world.sky.hour = 10.0
	if "accueil" in parts: await _shot("accueil", 6)
	queue.clear(); _end_dialogue()
	print("mémoire %d Mo, objets %d, nœuds %d" % [OS.get_static_memory_usage() / 1000000, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	print("PV ", P.hp, "/", P.max_hp(), " PM ", P.mp, "/", P.max_mp(), " lieu : ", WD.place_name(player.global_position.x, player.global_position.z))
	# première quête : la réceptionniste
	var r := folk.pos_of("recept")
	player.global_position = r + Vector3(-1.6, 0.4, 1.4)
	await _wait(30)
	_interact()
	if "dialogue" in parts: await _shot("dialogue", 4)
	_on_choice("m1")
	print("m1 actif : ", quests.active("m1"), " étape ", quests.step_text("m1"))
	player.global_position = folk.pos_of("doyen") + Vector3(-1.4, 0.4, 1.4)
	await _wait(12)
	_interact(); queue.clear(); _end_dialogue()
	print("m1 fini : ", quests.done("m1"), " niveau ", P.lvl, " xp ", P.xp, " joyaux ", P.jw, " marqueur doyen ", quests.marker_for("doyen"))
	player.global_position = folk.pos_of("doyen") + Vector3(-1.4, 0.4, 1.4)
	await _wait(6)
	_interact(); _on_choice("m2")
	print("m2 : ", quests.step_text("m2"))
	player.global_position = folk.pos_of("bucheron") + Vector3(-1.4, 0.4, 1.0)
	await _wait(12)
	_interact(); queue.clear(); _end_dialogue()
	print("m2 étape : ", quests.step_text("m2"), " éclats posés : ", pickups.size())
	for key in pickups.keys():
		var p: Pickup = pickups[key]
		if p.item == "eclat_noir":
			player.global_position = p.global_position + Vector3(0.6, 0.4, 0)
			await _wait(3)
			_interact()
	print("m2 après éclats : ", quests.step_text("m2"), " sac ", P.items)
	if "carte" in parts:
		ui.open_map(player.global_position, player.facing, target_cache[0] if target_cache != null else null)
		await _shot("carte", 4)
		ui.close_map()
	if "inventaire" in parts:
		ui.show_inventory()
		await _shot("inventaire", 4)
		ui._close_panel()
	if "reglages" in parts:
		ui.show_settings()
		await _shot("reglages", 4)
		ui.settings_panel.queue_free(); ui.settings_panel = null
	# à cheval sur la route de Hargane
	player.global_position = Vector3(-1380, WD.h(-1380, 4) + 0.5, 4)
	_toggle_mount(true)
	print("à cheval : ", player.mount != null)
	player.auto_input = Vector2(0, -1); player.auto_sprint = true
	rig.yaw = PI * 0.5
	await _wait(60)
	print("vitesse à cheval : %.1f m/s" % player.spd)
	if "cheval" in parts: await _shot("cheval", 4)
	player.auto_input = Vector2.ZERO
	_toggle_mount()
	# bateau au port de Hargane
	var b: Barque = boats[0]
	player.global_position = b.global_position + Vector3(2, 1, 0)
	player.board(b)
	player.auto_input = Vector2(0, -1)
	await _wait(80)
	print("bateau : vitesse %.1f, position %s" % [b.speed, str(b.global_position)])
	if "bateau" in parts: await _shot("bateau", 4)
	player.auto_input = Vector2.ZERO
	var lp := b.landing_point()
	if lp != Vector3.INF: player.leave_boat(lp)
	print("à terre : ", player.boat == null, "  mémoire %d Mo, objets %d, nœuds %d" % [OS.get_static_memory_usage() / 1000000, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	# diligence vers Crocéa
	P.jw += 200
	await _on_travel("crocus")
	print("voyage : ", WD.place_name(player.global_position.x, player.global_position.z), "  mémoire %d Mo, objets %d, nœuds %d" % [OS.get_static_memory_usage() / 1000000, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	if "crocea" in parts: await _shot("crocea", 6)
	_store_pos(); P.save()
	print("sauvegarde : ", Partie.has_save(), " -> ", Partie.load_save().pos)
	get_tree().quit()
