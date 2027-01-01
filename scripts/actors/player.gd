class_name Player extends CharacterBody3D
## Déplacements façon MMO : la caméra décide de la direction, le personnage tourne en douceur,
## accélère et ralentit progressivement, court par défaut, marche (Ctrl) ou sprinte (Maj).
## À cheval (X) on va bien plus vite ; dans l'eau profonde on nage ; en bateau on navigue.

var sous_terre := false        # dans un donjon (sous le monde) : ni eau ni sol du monde
var actor: Actor
var cam: CameraRig
var facing := 0.0           # angle du corps
var spd := 0.0
var prev_spd := 0.0
var walk_mode := false
var auto_input := Vector2.ZERO   # pour les tests
var auto_sprint := false
var frozen := false
var mount: Monture
var mount_kind := ""
var rider_pose: Monture.RiderPose
var boat: Barque
var swimming := false
var col: CollisionShape3D
var cap: CapsuleShape3D
const RUN := 4.7
const SPRINT := 6.7
const ACC := 9.0
const DEC := 13.0
const GRAV := 22.0
const JUMP := 6.8
const MOUNT_SP := {"cheval": 1.75, "loup": 1.9, "chameau": 1.6, "lezard": 2.0, "licorne": 2.2, "griffon": 2.4, "destrier": 2.1}
signal dismounted(reason: String)
signal parked(h: Monture)          # monture laissée là où l'on descend
var hip_h := 0.87
var ride_t := 0.0                  # > 0 : on monte ou on descend
var ride_dur := 0.8
var ride_kind := ""
var ride_from := Vector3.ZERO
var ride_to := Vector3.ZERO
var whistle_pose: Monture.WhistlePose
var whistle_t := -1.0
# combat (étape 14) : vitesse bridée pendant un coup ou un sort, corps tourné vers la cible, élan d'une esquive
var bride := 1.0
var viser := false
var viser_angle := 0.0
var elan := Vector3.ZERO

func setup(model: String, cam_rig: CameraRig):
	col = CollisionShape3D.new()
	cap = CapsuleShape3D.new(); cap.radius = 0.32; cap.height = 1.65
	col.shape = cap; col.position = Vector3(0, 0.83, 0)
	add_child(col)
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50)
	actor = Actor.new(); actor.name = "Corps"; add_child(actor)
	actor.setup(model)
	cam = cam_rig
	cam.target = self

## changer de modèle (création du personnage, chargement d'une partie)
func changer_modele(m: String, coiffure := "", tenue := "") -> void:
	if mount: dismount()
	var a := actor
	actor = Actor.new(); actor.name = "Corps"; add_child(actor)
	actor.setup(m, coiffure, tenue)
	_hh = -1.0
	if a:
		actor.rotation = a.rotation
		a.queue_free()

## ---------- monture ----------
var _corps_y := 0.0
var _hh := -1.0
var _hh_taille := 1.0
## hauteur des hanches au repos (modèle et taille du personnage), gardée en mémoire
func _hips_repos() -> float:
	if _hh < 0.0 or actor.pivot.scale.x != _hh_taille:
		_hh = _hips(); _hh_taille = actor.pivot.scale.x
	return _hh

func _hips() -> float:
	var hb := actor.skel.find_bone("Hips")
	if hb < 0: return 0.87
	return (actor.skel.global_transform * actor.skel.get_bone_global_rest(hb)).origin.y - actor.global_position.y

## la place du cavalier : sur la selle, qui monte et descend avec le dos du cheval
func _seat() -> Vector3:
	var y := 1.54
	var z := 0.0
	if mount:
		var q := mount.siege()
		y = mount.back_y0 + (q.y - mount.back_y0) * 0.85
		z = q.z
	return Basis(Vector3.UP, facing) * Vector3(0.0, y + 0.03 - hip_h, z)

func _ride_on(kind: String) -> void:
	mount_kind = kind
	rider_pose = Monture.RiderPose.new(); rider_pose.name = "PoseCavalier"
	actor.skel.add_child(rider_pose)
	actor.tree.active = false
	actor.ap.play("m/idle")
	cap.radius = 0.6; cap.height = 2.2; col.position = Vector3(0, 1.1, 0)
	cam.extra_height = 1.1
	cam.want_dist = maxf(cam.want_dist, 6.0)

## en selle tout de suite (chargement d'une partie, tests)
func mount_up(kind: String) -> bool:
	if mount or boat or swimming: return false
	actor.position = Vector3.ZERO
	actor.rotation.y = facing
	hip_h = _hips()
	mount = Monture.new(); mount.name = "Monture"; add_child(mount)
	mount.setup(kind)
	mount.rotation.y = facing
	_ride_on(kind)
	return true

## monter sur la monture qui attend à côté : on prend appui et on saute en selle
func mount_from(h: Monture) -> bool:
	if mount or boat or swimming or h == null or ride_t > 0.0: return false
	actor.position = Vector3.ZERO
	hip_h = _hips()
	var start := global_position
	var hp := h.global_position
	var fy := h.rotation.y
	h.set_solid(false); h.state = ""
	h.get_parent().remove_child(h); add_child(h)
	global_position = hp + Vector3(0, 0.05, 0)
	h.global_position = hp; h.rotation = Vector3(0, fy, 0)
	mount = h
	facing = fy; spd = 0.0; velocity = Vector3.ZERO
	_ride_on(h.kind)
	rider_pose.influence = 0.0
	ride_from = start - global_position
	ride_kind = "monte"; ride_t = 0.0001; ride_dur = 0.85
	return true

## descendre (avec le geste) : la monture reste là et attend
func dismount_anim() -> bool:
	if mount == null or ride_t > 0.0: return false
	var left := Vector3(cos(facing), 0.0, -sin(facing))
	var spot := global_position + left * 1.2
	var cl: Colliders = get_tree().get_first_node_in_group("obstacles") as Colliders
	if cl and not cl.is_free(spot.x, spot.z, 0.35): spot = global_position - left * 1.2
	ride_to = spot - global_position
	ride_to.y = WD.h(spot.x, spot.z) - global_position.y
	ride_kind = "descend"; ride_t = 0.0001; ride_dur = 0.75
	spd = 0.0
	return true

## descendre tout de suite (eau trop profonde, bateau…)
func dismount(reason := ""):
	if mount == null: return
	var h := mount
	mount = null
	if h.get_parent() == self:
		var gt := h.global_transform
		remove_child(h); get_parent().add_child(h); h.global_transform = gt
	h.state = "attend"; h.face = facing; h.set_solid(true); h.drive(0.0, 0.016)
	parked.emit(h)
	if rider_pose: rider_pose.queue_free(); rider_pose = null
	actor.position = Vector3.ZERO
	actor.tree.active = true
	cap.radius = 0.32; cap.height = 1.65; col.position = Vector3(0, 0.83, 0)
	cam.extra_height = 0.0
	cam.want_dist = cam.base_dist
	ride_t = 0.0
	dismounted.emit(reason)

func _ride_step(delta: float) -> void:
	ride_t += delta
	var t := clampf(ride_t / ride_dur, 0.0, 1.0)
	var e := t * t * (3.0 - 2.0 * t)
	var seat := _seat()
	var a := ride_from if ride_kind == "monte" else seat
	var b := seat if ride_kind == "monte" else ride_to
	actor.position = a.lerp(b, e) + Vector3(0, sin(PI * t) * 0.42, 0)
	actor.rotation.y = lerp_angle(actor.rotation.y, facing, 1.0 - exp(-delta * 12.0))
	if rider_pose:
		rider_pose.influence = clampf((t - 0.2) / 0.6, 0.0, 1.0) if ride_kind == "monte" else clampf(1.0 - t / 0.55, 0.0, 1.0)
	if mount: mount.drive(0.0, delta); mount.rotation.y = facing
	velocity = Vector3.ZERO
	if t >= 1.0:
		ride_t = 0.0
		if ride_kind == "monte":
			if rider_pose: rider_pose.influence = 1.0
		else:
			var dest := global_position + ride_to
			dismount("")
			global_position = dest + Vector3(0, 0.05, 0)

## siffler sa monture : main à la bouche un instant
func whistle() -> void:
	if whistle_pose == null:
		whistle_pose = Monture.WhistlePose.new(); whistle_pose.name = "Sifflet"
		actor.skel.add_child(whistle_pose)
	whistle_t = 0.0
	whistle_pose.influence = 0.0

func _whistle_step(delta: float) -> void:
	if whistle_t < 0.0 or whistle_pose == null: return
	whistle_t += delta
	var k := smoothstep(0.0, 0.25, whistle_t) * (1.0 - smoothstep(1.05, 1.4, whistle_t))
	whistle_pose.influence = k
	if whistle_t > 1.45:
		whistle_t = -1.0
		whistle_pose.queue_free(); whistle_pose = null

## ---------- bateau ----------
func board(b: Barque):
	dismount()
	boat = b
	b.pilote = true
	spd = 0.0
	col.disabled = true
	cam.extra_height = 0.6
	cam.want_dist = maxf(cam.want_dist, 9.0)
	actor.tree.active = false
	actor.ap.play("m/idle")

func leave_boat(at: Vector3):
	if boat == null: return
	boat.speed = 0.0
	boat.pilote = false
	boat = null
	col.disabled = false
	global_position = at
	actor.position = Vector3.ZERO
	actor.tree.active = true
	cam.extra_height = 0.0
	cam.want_dist = cam.base_dist

func _physics_process(delta: float) -> void:
	var inp := Vector2.ZERO
	var sprint := false
	var walk := false
	var control := not frozen and cam and cam.mouse_captured_or_menu_free()
	if auto_input != Vector2.ZERO:
		inp = auto_input; sprint = auto_sprint
	elif control:
		inp = Input.get_vector("gauche", "droite", "avancer", "reculer")
		sprint = Input.is_action_pressed("sprint")
		walk = Input.is_action_pressed("marcher") != walk_mode
	if boat:
		var v := boat.sail_step(delta, inp if (control or auto_input != Vector2.ZERO) else Vector2.ZERO)
		global_position = boat.global_transform * Vector3(0, 0.2, -1.2)
		facing = boat.heading
		actor.rotation.y = facing
		actor.position = Vector3.ZERO
		velocity = Vector3.ZERO
		return
	_whistle_step(delta)
	if ride_t > 0.0:
		_ride_step(delta)
		return
	if frozen:
		if mount: mount.drive(0.0, delta)
		return
	# direction relative à la caméra
	var yaw := cam.yaw if cam else 0.0
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw)); var right := Vector3(cos(yaw), 0, -sin(yaw))
	var want := (right * inp.x - fwd * inp.y)
	var amount := clampf(want.length(), 0.0, 1.0)
	var target_speed := 0.0
	var msp: float = MOUNT_SP.get(mount_kind, 1.75) if mount else 1.0
	var run := RUN * msp
	var top := (SPRINT * msp * 1.05) if mount else SPRINT
	if amount > 0.05:
		want = want.normalized()
		target_speed = (top if sprint else ((actor.walk_speed * (1.6 if mount else 1.0)) if walk else run)) * amount
		if swimming: target_speed = 1.9 if not sprint else 2.6
		var target_ang := atan2(want.x, want.z)
		var diff := wrapf(target_ang - facing, -PI, PI)
		var rate := lerpf(14.0, 6.0, clampf(spd / top, 0.0, 1.0)) * (0.55 if mount else 1.0)
		var step := clampf(diff, -rate * delta, rate * delta)
		facing = wrapf(facing + step, -PI, PI)
		if absf(diff) > 1.6: target_speed *= 0.35
	target_speed *= bride
	if viser and not mount:
		facing = wrapf(facing + clampf(wrapf(viser_angle - facing, -PI, PI), -18.0 * delta, 18.0 * delta), -PI, PI)
	var a := (ACC * (0.6 if mount else 1.0)) if target_speed > spd else DEC
	prev_spd = spd
	spd = move_toward(spd, target_speed, a * delta)
	var dir := Vector3(sin(facing), 0, cos(facing))
	var turn_rate := 0.0
	if delta > 0.0:
		turn_rate = wrapf(facing - actor.rotation.y, -PI, PI) / delta
	actor.rotation.y = facing
	velocity.x = dir.x * spd + elan.x; velocity.z = dir.z * spd + elan.z
	elan = elan.move_toward(Vector3.ZERO, 25.0 * delta)
	if is_on_floor():
		if control and Input.is_action_just_pressed("sauter") and not swimming:
			velocity.y = JUMP * (1.1 if mount else 1.0)
		else:
			velocity.y = -0.5
	else:
		velocity.y -= GRAV * delta
	# nage : l'eau monte au-dessus de la taille
	var ground := WD.h0(global_position.x, global_position.z)
	# niveau de l'eau ici : mer, lac ou rivière profonde
	var lvl := WD.SEA
	var ex: Node = get_tree().get_first_node_in_group("eaux")
	if ex:
		var wl: float = ex.water_level(global_position.x, global_position.z)
		lvl = wl if wl > -999.0 else ground - 10.0
	var depth := lvl - ground
	swimming = depth > 1.25 and global_position.y < lvl - 0.9 and not sous_terre
	if mount and depth > 0.95 and not sous_terre:
		dismount("Ta monture refuse d'aller plus loin dans l'eau.")
	if swimming:
		velocity.y = maxf(velocity.y, 0.0) * 0.5
	move_and_slide()
	if not sous_terre:
		if depth > 1.25 and global_position.y < lvl - 1.25: global_position.y = lvl - 1.25
		# sécurité : jamais sous le sol (sauf dans les donjons, bâtis sous le monde)
		var gh := WD.h(global_position.x, global_position.z)
		if global_position.y < gh - 1.2: global_position.y = gh + 0.2
	var accel := (spd - prev_spd) / maxf(delta, 0.001)
	var real := Vector2(get_real_velocity().x, get_real_velocity().z).length() if is_on_floor() else spd
	if mount:
		mount.rotation.y = facing
		mount.drive(real, delta)
		actor.position = _seat()
	else:
		# poses : saut, réception, nage (le corps s'allonge à la surface en crawl, reste droit sur place)
		actor.vy = velocity.y
		actor.nage_cible = 1.0 if swimming else 0.0
		actor.nage_vitesse = clampf(spd / 1.9, 0.0, 1.0) if swimming else 0.0
		var rec: float = actor.poses.reception if actor.poses else 0.0
		var cible_y := -0.1 * sin(rec * PI * 0.5)
		if swimming:
			var nv: float = actor.poses.nage_v if actor.poses else 0.0
			cible_y = (lvl - global_position.y) - _hips_repos() - lerpf(0.42, 0.12, nv)
		_corps_y = lerpf(_corps_y, cible_y, 1.0 - exp(-delta * (6.0 if swimming else 14.0)))
		actor.position = Vector3(0, _corps_y, 0)
		actor.drive(delta, real if not swimming else minf(real, actor.walk_speed), turn_rate, accel, not is_on_floor() and not swimming)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("marche_bascule"): walk_mode = not walk_mode
