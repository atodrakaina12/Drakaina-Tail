class_name CameraRig extends Node3D
## Caméra à la troisième personne : souris pour tourner, molette pour le zoom,
## suit le personnage avec souplesse et évite de traverser les murs.
## Elle ne prend la souris qu'en jeu (jamais dans les menus ni la création du personnage).

var target: Node3D
var yaw := 0.0
var pitch := -0.18
var dist := 4.6
var want_dist := 4.6
var base_dist := 4.6
var cam: Camera3D
var focus := Vector3.ZERO
var menu_open := false
var enabled := false        # vrai seulement pendant le jeu
var alt_free := false
var sens := 0.0026
var invert_y := false
var invert_x := false
var sens_manette := 1.0
var dist_max := 99.0        # dans une petite maison, la caméra reste près
var smooth := 14.0
var key_rotate := true
var extra_height := 0.0     # à cheval ou en bateau

func _ready():
	cam = Camera3D.new(); cam.name = "Camera"; cam.fov = 64.0; cam.far = 6000.0; cam.near = 0.08
	add_child(cam)

func mouse_captured_or_menu_free() -> bool:
	return enabled and not menu_open

func _unhandled_input(e: InputEvent) -> void:
	if not enabled or menu_open: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * sens * (-1.0 if invert_x else 1.0)
		pitch = clampf(pitch - e.relative.y * sens * (-1.0 if invert_y else 1.0), -1.25, 0.75)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: want_dist = clampf(want_dist * 0.88, 1.6, 18.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: want_dist = clampf(want_dist * 1.12, 1.6, 18.0)
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not alt_free:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
	if enabled and not menu_open:
		# Alt maintenu : la souris réapparaît pour cliquer dans l'interface
		var alt := Input.is_key_pressed(KEY_ALT)
		if alt and not alt_free:
			alt_free = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not alt and alt_free:
			alt_free = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if key_rotate:
			var look := Input.get_vector("cam_gauche", "cam_droite", "cam_haut", "cam_bas")
			yaw -= look.x * delta * 2.4 * sens_manette * (-1.0 if invert_x else 1.0)
			pitch = clampf(pitch - look.y * delta * 1.6 * sens_manette * (-1.0 if invert_y else 1.0), -1.25, 0.75)
	elif alt_free:
		alt_free = false
	if target == null: return
	var tp := target.global_position + Vector3(0, 1.48 + extra_height, 0)
	focus = focus.lerp(tp, 1.0 - exp(-delta * smooth)) if focus != Vector3.ZERO else tp
	dist = lerpf(dist, minf(want_dist, dist_max), 1.0 - exp(-delta * 8.0))
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	var back := b * Vector3(0, 0, 1)
	var d := dist
	# évite les murs et le sol
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(focus, focus + back * (dist + 0.3))
	if target is CollisionObject3D: q.exclude = [(target as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(q)
	if hit: d = minf(d, focus.distance_to(hit.position) - 0.3)
	# à l'intérieur : une petite boule plutôt qu'un rayon, pour ne pas passer un coin de mur
	if target.get("sous_terre") == true:
		var ps := PhysicsShapeQueryParameters3D.new(); var sp := SphereShape3D.new(); sp.radius = 0.2
		ps.shape = sp; ps.transform = Transform3D(Basis.IDENTITY, focus); ps.motion = back * dist; ps.exclude = q.exclude
		var fr := space.cast_motion(ps)
		if fr.size() > 0: d = minf(d, dist * fr[0])
	var p := focus + back * maxf(d, 0.6)
	# jamais sous le sol du monde ; mais un donjon ou une maison sont bâtis bien plus bas (jusqu'à la 3.1.1, la caméra
	# y restait à la surface)
	if not (target.get("sous_terre") == true): p.y = maxf(p.y, maxf(WD.h0(p.x, p.z), WD.SEA) + 0.35)
	global_position = p
	cam.global_transform = Transform3D(Basis.IDENTITY, p).looking_at(focus + Vector3(0, -0.05, 0), Vector3.UP)
