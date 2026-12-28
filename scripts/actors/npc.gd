class_name Npc extends Node3D
## Habitant de Magnélia : flâne le long des rues, s'arrête, regarde autour de lui.

const NAMES := ["Aldric", "Maëlle", "Corentin", "Ysolde", "Barnabé", "Lise", "Gaspard", "Ombeline", "Thibault", "Alix",
	"Edmond", "Capucine", "Lucien", "Rosalie", "Firmin", "Iseult", "Octave", "Clémence", "Anselme", "Perrine", "Gauvain", "Mahaut", "Ernest", "Solène"]
var actor: Actor
var g: Gen
var road: Dictionary
var seg := 0
var t := 0.0
var dirn := 1
var lane := 0.0
var spd := 1.3
var wait := 0.0
var facing := 0.0
var label: Label3D
var rng := RandomNumberGenerator.new()
var near := true

func setup(gen: Gen, model: String, seed_: int):
	g = gen
	rng.seed = seed_
	actor = Actor.new(); add_child(actor)
	actor.setup(model)
	label = Label3D.new()
	label.text = NAMES[seed_ % NAMES.size()]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 2.05, 0)
	label.font_size = 38; label.pixel_size = 0.004
	label.outline_size = 10; label.modulate = Color(1, 0.96, 0.85)
	label.no_depth_test = false
	label.visible = false
	add_child(label)
	spd = rng.randf_range(1.05, 1.45)
	_pick_road()
	t = rng.randf()

var standing := false
var talk_t := 0.0

func setup_standing(gen: Gen, model: String, seed_: int, pos: Vector3, look_at_p: Vector3):
	g = gen; rng.seed = seed_; standing = true
	actor = Actor.new(); add_child(actor)
	actor.setup(model)
	actor.tree.active = false
	label = Label3D.new(); label.text = NAMES[seed_ % NAMES.size()]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; label.position = Vector3(0, 2.05, 0)
	label.font_size = 38; label.pixel_size = 0.004; label.outline_size = 10; label.modulate = Color(1, 0.96, 0.85); label.visible = false
	add_child(label)
	global_position = pos
	facing = atan2(look_at_p.x - pos.x, look_at_p.z - pos.z)
	actor.rotation.y = facing
	actor.ap.play("m/idle")
	talk_t = rng.randf_range(1.0, 5.0)

func _pick_road():
	var cands := []
	var pc: Vector2 = g.plaza.get_center()
	for r in g.roads:
		if r.kind == "cobble" and r.w >= 5.0:
			cands.append(r)
			var close := false
			for q in r.pts:
				if (q as Vector2).distance_to(pc) < 130.0: close = true
			if close: cands.append(r); cands.append(r)
	road = cands[rng.randi() % cands.size()]
	seg = rng.randi() % ((road.pts as PackedVector2Array).size() - 1)
	dirn = 1 if rng.randf() < 0.5 else -1
	lane = rng.randf_range(-1.0, 1.0) * (road.w * 0.5 - 1.2)
	t = 0.0 if dirn > 0 else 1.0

func _ground(x: float, z: float) -> float:
	var y := g.h(x, z)
	if g.near_river(Vector2(x, z), 1.5):
		# sur un pont : on suit le tablier
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 8, z), Vector3(x, -3, z))
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit: y = hit.position.y
	return y

func _process(delta: float) -> void:
	if standing:
		talk_t -= delta
		if talk_t <= 0.0 and near:
			talk_t = rng.randf_range(4.0, 9.0)
			var c: String = ["m/agree", "m/idle", "m/shake", "m/idle", "m/idle"][rng.randi() % 5]
			actor.ap.play(c, 0.5)
		return
	var pts: PackedVector2Array = road.pts
	var a := pts[seg]; var b := pts[seg + 1]
	var L := maxf(a.distance_to(b), 0.1)
	var cur := spd
	if wait > 0.0:
		wait -= delta; cur = 0.0
	else:
		t += dirn * spd * delta / L
		if rng.randf() < delta * 0.02: wait = rng.randf_range(2.0, 7.0)
	if t > 1.0 or t < 0.0:
		# fin du tronçon : continue ou change de rue
		var nxt := seg + dirn
		if nxt >= 0 and nxt < pts.size() - 1 and rng.randf() < 0.8:
			seg = nxt; t = 0.0 if dirn > 0 else 1.0
		elif rng.randf() < 0.5:
			dirn = -dirn; t = clampf(t, 0.0, 1.0); wait = rng.randf_range(1.0, 4.0)
		else:
			_pick_road()
		a = pts[seg] if seg < pts.size() else pts[0]
		pts = road.pts; a = pts[seg]; b = pts[seg + 1]
	var dir := (b - a).normalized() * dirn
	var nrm := Vector2(-dir.y, dir.x)
	var p := a.lerp(b, clampf(t, 0.0, 1.0)) + nrm * lane * dirn
	var target_ang := atan2(dir.x, dir.y)
	var diff := wrapf(target_ang - facing, -PI, PI)
	var turn := clampf(diff, -4.0 * delta, 4.0 * delta)
	facing += turn
	actor.rotation.y = facing
	global_position = Vector3(p.x, _ground(p.x, p.y), p.y)
	if near: actor.drive(delta, cur, turn / maxf(delta, 0.001), 0.0, false)

func update_lod(cam_pos: Vector3):
	var d := global_position.distance_to(cam_pos)
	var n := d < 70.0
	if n != near:
		near = n
		actor.visible = n
		actor.set_lod(d < 25.0)
		if not standing: actor.tree.active = n
		actor.ap.active = n
	label.visible = d < 14.0
	if actor.secondary: actor.secondary.process_mode = Node.PROCESS_MODE_INHERIT if d < 25.0 else Node.PROCESS_MODE_DISABLED
