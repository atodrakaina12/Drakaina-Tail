class_name CameraRig extends Node3D
## Caméra à la troisième personne : souris pour tourner, molette pour le zoom,
## suit le personnage avec souplesse et évite de traverser les murs.

var target: Node3D
var yaw := 0.0
var pitch := -0.18
var dist := 4.6
var want_dist := 4.6
var cam: Camera3D
var focus := Vector3.ZERO
var menu_open := false
var alt_free := false
var sens := 0.0026

func _ready():
	cam = Camera3D.new(); cam.name = "Camera"; cam.fov = 64.0; cam.far = 3000.0; cam.near = 0.08
	add_child(cam)
	cam.current = true

func mouse_captured_or_menu_free() -> bool:
	return not menu_open

func _unhandled_input(e: InputEvent) -> void:
	if menu_open: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * sens
		pitch = clampf(pitch - e.relative.y * sens, -1.25, 0.75)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: want_dist = clampf(want_dist * 0.88, 1.6, 14.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: want_dist = clampf(want_dist * 1.12, 1.6, 14.0)
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not alt_free:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
	# Alt maintenu : la souris réapparaît (comme dans le jeu actuel)
	if not menu_open:
		var alt := Input.is_key_pressed(KEY_ALT)
		if alt and not alt_free:
			alt_free = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not alt and alt_free:
			alt_free = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# manette / clavier : flèches pour tourner la caméra
	var look := Input.get_vector("cam_gauche", "cam_droite", "cam_haut", "cam_bas")
	yaw -= look.x * delta * 2.4
	pitch = clampf(pitch - look.y * delta * 1.6, -1.25, 0.75)
	if target == null: return
	var tp := target.global_position + Vector3(0, 1.48, 0)
	focus = focus.lerp(tp, 1.0 - exp(-delta * 14.0)) if focus != Vector3.ZERO else tp
	dist = lerpf(dist, want_dist, 1.0 - exp(-delta * 8.0))
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	var back := b * Vector3(0, 0, 1)
	var d := dist
	# évite les murs et le sol
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(focus, focus + back * (dist + 0.3))
	if target is CollisionObject3D: q.exclude = [(target as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(q)
	if hit: d = minf(d, focus.distance_to(hit.position) - 0.3)
	var p := focus + back * maxf(d, 0.6) + b * Vector3(0.0, 0.0, 0.0)
	var w: World = get_tree().get_first_node_in_group("monde") as World
	if w and w.gen:
		p.y = maxf(p.y, w.gen.h(p.x, p.z) + 0.35)
	global_position = p
	cam.global_transform = Transform3D(Basis.IDENTITY, p).looking_at(focus + Vector3(0, -0.05, 0), Vector3.UP)
