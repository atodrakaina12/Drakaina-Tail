class_name Player extends CharacterBody3D
## Déplacements façon MMO : la caméra décide de la direction, le personnage tourne en douceur,
## accélère et ralentit progressivement, court par défaut, marche (Ctrl) ou sprinte (Maj).
## À cheval (X) on va bien plus vite ; dans l'eau profonde on nage ; en bateau on navigue.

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

## ---------- monture ----------
func mount_up(kind: String) -> bool:
	if mount or boat or swimming: return false
	mount_kind = kind
	mount = Monture.new(); mount.name = "Monture"; add_child(mount)
	mount.setup(kind)
	rider_pose = Monture.RiderPose.new(); rider_pose.name = "PoseCavalier"
	actor.skel.add_child(rider_pose)
	actor.tree.active = false
	actor.ap.play("m/idle")
	cap.radius = 0.6; cap.height = 2.2; col.position = Vector3(0, 1.1, 0)
	cam.extra_height = 1.1
	cam.want_dist = maxf(cam.want_dist, 6.0)
	return true

func dismount(reason := ""):
	if mount == null: return
	mount.queue_free(); mount = null
	if rider_pose: rider_pose.queue_free(); rider_pose = null
	actor.position = Vector3.ZERO
	actor.tree.active = true
	cap.radius = 0.32; cap.height = 1.65; col.position = Vector3(0, 0.83, 0)
	cam.extra_height = 0.0
	cam.want_dist = cam.base_dist
	dismounted.emit(reason)

## ---------- bateau ----------
func board(b: Barque):
	dismount()
	boat = b
	spd = 0.0
	col.disabled = true
	cam.extra_height = 0.6
	cam.want_dist = maxf(cam.want_dist, 9.0)
	actor.tree.active = false
	actor.ap.play("m/idle")

func leave_boat(at: Vector3):
	if boat == null: return
	boat.speed = 0.0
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
	var a := (ACC * (0.6 if mount else 1.0)) if target_speed > spd else DEC
	prev_spd = spd
	spd = move_toward(spd, target_speed, a * delta)
	var dir := Vector3(sin(facing), 0, cos(facing))
	var turn_rate := 0.0
	if delta > 0.0:
		turn_rate = wrapf(facing - actor.rotation.y, -PI, PI) / delta
	actor.rotation.y = facing
	velocity.x = dir.x * spd; velocity.z = dir.z * spd
	if is_on_floor():
		if control and Input.is_action_just_pressed("sauter") and not swimming:
			velocity.y = JUMP * (1.1 if mount else 1.0)
		else:
			velocity.y = -0.5
	else:
		velocity.y -= GRAV * delta
	# nage : l'eau monte au-dessus de la taille
	var ground := WD.h0(global_position.x, global_position.z)
	var depth := WD.SEA - ground
	swimming = depth > 1.25 and global_position.y < WD.SEA - 0.9
	if mount and depth > 0.95:
		dismount("Ta monture refuse d'aller plus loin dans l'eau.")
	if swimming:
		velocity.y = maxf(velocity.y, 0.0) * 0.5
	move_and_slide()
	if global_position.y < WD.SEA - 1.25: global_position.y = WD.SEA - 1.25
	# sécurité : jamais sous le sol
	var gh := WD.h(global_position.x, global_position.z)
	if global_position.y < gh - 1.2: global_position.y = gh + 0.2
	var accel := (spd - prev_spd) / maxf(delta, 0.001)
	var real := Vector2(get_real_velocity().x, get_real_velocity().z).length() if is_on_floor() else spd
	if mount:
		mount.rotation.y = facing
		mount.drive(real, delta)
		actor.position = Basis(Vector3.UP, facing) * Monture.SADDLE + Vector3(0, sin(Time.get_ticks_msec() * 0.012) * 0.04 * clampf(real / 6.0, 0.0, 1.0), 0)
	else:
		actor.position = Vector3(0, -0.85 if swimming else 0.0, 0)
		actor.drive(delta, real if not swimming else minf(real, actor.walk_speed), turn_rate, accel, not is_on_floor() and not swimming)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("marche_bascule"): walk_mode = not walk_mode
