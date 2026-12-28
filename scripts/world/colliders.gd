class_name Colliders extends Node3D
## Obstacles du monde : maisons, murs, troncs, rochers, mobilier (comme dans la 1.5.0),
## créés seulement dans les cases de 32 m autour du joueur ; tabliers des ponts et des quais ;
## bords du monde (on ne tombe plus dans le vide).

const CELL := 32.0
const RADIUS := 2               # cases chargées de chaque côté
var grid := {}                  # Vector2i -> Array de formes [type, Transform3D, Shape3D]
var live := {}                  # Vector2i -> RID du corps
var shapes := {}                # cache des formes partagées
var keep := []                  # formes à garder en vie
var space: RID
var center := Vector2i(999999, 999999)
var dirty := {}

func setup_group() -> void:
	add_to_group("obstacles")

func setup(world_node: Node3D) -> void:
	space = world_node.get_world_3d().space
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/collisions.json"))
	for q in c.circles: add_circle(q[0], q[1], q[2])
	for b in c.boxes:
		var x0: float = b[0]; var z0: float = b[1]; var x1: float = b[2]; var z1: float = b[3]
		var cx := (x0 + x1) * 0.5; var cz := (z0 + z1) * 0.5
		var g := WD.h0(cx, cz)
		add_box(Transform3D(Basis.IDENTITY, Vector3(cx, g + 2.0, cz)), Vector3((x1 - x0) * 0.5, 6.0, (z1 - z0) * 0.5))
	# tabliers des ponts et des quais : on marche dessus
	var body := StaticBody3D.new(); body.name = "Tabliers"; add_child(body)
	for w in WD.d.walks:
		var a := Vector2(w[0], w[1]); var b := Vector2(w[2], w[3])
		var L := a.distance_to(b)
		var dir := (b - a) / maxf(L, 0.01)
		var mid := (a + b) * 0.5
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new()
		bs.size = Vector3(float(w[4]) * 2.0, 0.6, L + float(w[4]) * 2.0)
		cs.shape = bs
		cs.transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(mid.x, float(w[5]) - 0.3, mid.y))
		body.add_child(cs)
	# bords du monde
	var r: Rect2 = WD.PLAY
	var edges := [[Vector3(r.position.x - 5, 0, r.get_center().y), Vector3(10, 400, r.size.y + 20)],
		[Vector3(r.end.x + 5, 0, r.get_center().y), Vector3(10, 400, r.size.y + 20)],
		[Vector3(r.get_center().x, 0, r.position.y - 5), Vector3(r.size.x + 20, 400, 10)],
		[Vector3(r.get_center().x, 0, r.end.y + 5), Vector3(r.size.x + 20, 400, 10)]]
	var wall := StaticBody3D.new(); wall.name = "BordsDuMonde"; add_child(wall)
	for e in edges:
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = e[1]
		cs.shape = bs; cs.position = e[0]; wall.add_child(cs)

func _cell(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL), floori(z / CELL))

func _push(key: Vector2i, item: Array) -> void:
	if not grid.has(key): grid[key] = []
	grid[key].append(item)
	if live.has(key): dirty[key] = true

func _cyl_shape(r: float, h: float) -> Shape3D:
	var k := "c%d_%d" % [int(r * 20.0), int(h)]
	if not shapes.has(k):
		var s := CylinderShape3D.new(); s.radius = maxf(0.1, round(r * 20.0) / 20.0); s.height = h
		shapes[k] = s
	return shapes[k]

func add_circle(x: float, z: float, r: float, h := 7.0) -> void:
	_push(_cell(x, z), [_cyl_shape(r, h), Transform3D(Basis.IDENTITY, Vector3(x, WD.h0(x, z) + h * 0.5 - 1.0, z))])

func add_cylinder(p: Vector3, r: float, h: float) -> void:
	_push(_cell(p.x, p.z), [_cyl_shape(r, h), Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.5 - 1.0, 0))])

func add_box(t: Transform3D, he: Vector3) -> void:
	var s := BoxShape3D.new(); s.size = he * 2.0
	keep.append(s)
	# rangée dans la case de son centre (les cases voisines chargées couvrent ses bords)
	_push(_cell(t.origin.x, t.origin.z), [s, t])

func _build(key: Vector2i) -> RID:
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_space(body, space)
	for it in grid.get(key, []):
		PhysicsServer3D.body_add_shape(body, (it[0] as Shape3D).get_rid(), it[1])
	return body

func update(p: Vector3) -> void:
	var c := _cell(p.x, p.z)
	if c == center and dirty.is_empty(): return
	center = c
	for k in live.keys():
		if absi(k.x - c.x) > RADIUS or absi(k.y - c.y) > RADIUS:
			PhysicsServer3D.free_rid(live[k]); live.erase(k)
	for i in range(-RADIUS, RADIUS + 1):
		for j in range(-RADIUS, RADIUS + 1):
			var k := c + Vector2i(i, j)
			if not live.has(k) and grid.has(k): live[k] = _build(k)
	for k in dirty:
		if live.has(k):
			PhysicsServer3D.free_rid(live[k])
			live[k] = _build(k)
	dirty.clear()

## aucun obstacle (tronc, mur, maison…) dans ce rayon ?
func is_free(x: float, z: float, r: float) -> bool:
	var c := _cell(x, z)
	for i in range(-1, 2):
		for j in range(-1, 2):
			for it in grid.get(c + Vector2i(i, j), []):
				var sh: Shape3D = it[0]; var t: Transform3D = it[1]
				if sh is CylinderShape3D:
					if Vector2(x - t.origin.x, z - t.origin.z).length() < r + (sh as CylinderShape3D).radius: return false
				elif sh is BoxShape3D:
					var lp := t.affine_inverse() * Vector3(x, t.origin.y, z)
					var he := (sh as BoxShape3D).size * 0.5
					if absf(lp.x) < he.x + r and absf(lp.z) < he.z + r: return false
	return true

func _exit_tree() -> void:
	for k in live: PhysicsServer3D.free_rid(live[k])
	live.clear()
