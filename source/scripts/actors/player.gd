class_name Player extends CharacterBody3D
## Déplacements façon MMO : la caméra décide de la direction, le personnage tourne en douceur,
## accélère et ralentit progressivement, court par défaut, marche (Ctrl) ou sprinte (Maj).

var actor: Actor
var cam: CameraRig
var facing := 0.0           # angle du corps
var move_dir := Vector3.ZERO
var spd := 0.0
var prev_spd := 0.0
var walk_mode := false
var auto_input := Vector2.ZERO   # pour les tests
var auto_sprint := false
var frozen := false
const RUN := 5.2
const SPRINT := 7.8
const ACC := 9.0
const DEC := 13.0
const GRAV := 22.0
const JUMP := 6.8

func setup(model: String, cam_rig: CameraRig):
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.32; cap.height = 1.65
	col.shape = cap; col.position = Vector3(0, 0.83, 0)
	add_child(col)
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50)
	actor = Actor.new(); actor.name = "Corps"; add_child(actor)
	actor.setup(model)
	cam = cam_rig
	cam.target = self

func _physics_process(delta: float) -> void:
	if frozen: return
	var inp := Vector2.ZERO
	var sprint := false
	var walk := false
	if auto_input != Vector2.ZERO:
		inp = auto_input; sprint = auto_sprint
	elif cam and cam.mouse_captured_or_menu_free():
		inp = Input.get_vector("gauche", "droite", "avancer", "reculer")
		sprint = Input.is_action_pressed("sprint")
		walk = Input.is_action_pressed("marcher") != walk_mode
	# direction relative à la caméra
	var yaw := cam.yaw if cam else 0.0
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw)); var right := Vector3(cos(yaw), 0, -sin(yaw))
	var want := (right * inp.x - fwd * inp.y)
	var amount := clampf(want.length(), 0.0, 1.0)
	var target_speed := 0.0
	if amount > 0.05:
		want = want.normalized()
		target_speed = (SPRINT if sprint else (actor.walk_speed if walk else RUN)) * amount
		# rotation douce : plus lente en sprint, demi-tour plus franc à l'arrêt
		var target_ang := atan2(want.x, want.z)
		var diff := wrapf(target_ang - facing, -PI, PI)
		var rate := lerpf(14.0, 6.5, clampf(spd / SPRINT, 0.0, 1.0))
		var step := clampf(diff, -rate * delta, rate * delta)
		facing = wrapf(facing + step, -PI, PI)
		# on ne court pas en marche arrière : ralentit si on doit tourner beaucoup
		if absf(diff) > 1.6: target_speed *= 0.35
	var a := ACC if target_speed > spd else DEC
	prev_spd = spd
	spd = move_toward(spd, target_speed, a * delta)
	var dir := Vector3(sin(facing), 0, cos(facing))
	var turn_rate := 0.0
	if delta > 0.0:
		turn_rate = wrapf(facing - actor.rotation.y, -PI, PI) / delta
	actor.rotation.y = facing
	velocity.x = dir.x * spd; velocity.z = dir.z * spd
	if is_on_floor():
		if Input.is_action_just_pressed("sauter") and not frozen and cam and cam.mouse_captured_or_menu_free():
			velocity.y = JUMP
		else:
			velocity.y = -0.5
	else:
		velocity.y -= GRAV * delta
	var swim := global_position.y < -1.05
	if swim:
		velocity.y = maxf(velocity.y, 0.0) * 0.5
		velocity.x *= 0.45; velocity.z *= 0.45
	move_and_slide()
	if global_position.y < -1.1: global_position.y = -1.1
	# sécurité : jamais sous le sol
	var w: World = get_tree().get_first_node_in_group("monde") as World
	if w and w.gen:
		var gh := w.gen.h(global_position.x, global_position.z)
		if global_position.y < gh - 1.5 and gh > 0.5: global_position.y = gh + 0.2
	var accel := (spd - prev_spd) / maxf(delta, 0.001)
	actor.drive(delta, Vector2(get_real_velocity().x, get_real_velocity().z).length() if is_on_floor() else spd, turn_rate, accel, not is_on_floor())
	if w: w.focus(global_position)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("marche_bascule"): walk_mode = not walk_mode
