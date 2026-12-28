class_name Ponts extends Node3D
## Petits ponts là où les rues et les chemins traversent l'eau (canaux des villes, rivières) :
## ponts de pierre en dos d'âne avec parapets, ou passerelles de bois sur pilotis.
## Le tablier suit WD.pont_deck() : on y marche (obstacles) et les PNJ aussi (WD.h).

const STONE := Color(0.50, 0.46, 0.40)
const STONE2 := Color(0.60, 0.56, 0.49)
const DECK := Color(0.42, 0.39, 0.35)
const WOOD := Color(0.30, 0.19, 0.11)
const WOOD2 := Color(0.36, 0.24, 0.14)

var body: StaticBody3D

func build(geo: StaticGeo) -> void:
	body = StaticBody3D.new(); body.name = "Tabliers des ponts"; add_child(body)
	var mats := {"stone": geo.mats["stone"], "pave": geo.mats["pave"], "wood": geo.mats["wood"]}
	var n := 0
	for p in WD.ponts:
		var k := Kit.new({"stone": 2.6, "pave": 3.2, "wood": 1.8})
		var o := Vector3((p.A as Vector2).x, 0.0, (p.A as Vector2).y)
		if p.type == "pierre": _stone(k, p, o)
		else: _wood(k, p, o)
		var mi := MeshInstance3D.new(); mi.mesh = k.commit_mesh(mats)
		mi.position = o
		mi.visibility_range_end = 700.0
		add_child(mi)
		n += 1
	print("ponts : ", n)

func _frame(p: Dictionary) -> Array:
	var u := Vector3((p.U as Vector2).x, 0.0, (p.U as Vector2).y)
	var v := Vector3(-u.z, 0.0, u.x)
	return [u, v]

func _at(p: Dictionary, o: Vector3, t: float, lat: float, dy := 0.0) -> Vector3:
	var f := _frame(p); var u: Vector3 = f[0]; var v: Vector3 = f[1]
	var L: float = p.L
	return u * (L * t) + v * lat + Vector3(0.0, WD.pont_deck(p, t) + dy, 0.0)

## boîte de collision le long du tablier entre t0 et t1
func _deck_box(p: Dictionary, o: Vector3, t0: float, t1: float, lat0: float, lat1: float, thick: float, up := 0.0) -> void:
	var a := o + _at(p, o, t0, (lat0 + lat1) * 0.5, up)
	var b := o + _at(p, o, t1, (lat0 + lat1) * 0.5, up)
	var dir := (b - a); var L := dir.length()
	if L < 0.01: return
	var f := _frame(p); var v: Vector3 = f[1]
	var z := dir / L
	var y := z.cross(v).normalized()
	if y.y < 0.0: y = -y
	var x := y.cross(z).normalized()
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new()
	bs.size = Vector3(absf(lat1 - lat0), thick, L + 0.05)
	cs.shape = bs
	cs.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5 - y * thick * 0.5)
	body.add_child(cs)

func _stone(k: Kit, p: Dictionary, o: Vector3) -> void:
	var L: float = p.L; var hw: float = float(p.w) * 0.5
	var N := clampi(int(L / 0.9), 8, 26)
	var eau: float = p.eau
	var wall := 0.32                       # épaisseur des parapets
	var ph := 0.72                          # hauteur des parapets
	# ouverture de l'arche (sur l'eau)
	var t_open0 := clampf(1.6 / L, 0.08, 0.3); var t_open1 := 1.0 - t_open0
	var base_y := minf(float(p.y0), float(p.y1)) - 0.8
	for i in N:
		var t0 := float(i) / N; var t1 := float(i + 1) / N
		# tablier pavé
		k.quad("pave", _at(p, o, t0, -hw + wall, 0.0), _at(p, o, t1, -hw + wall, 0.0), _at(p, o, t1, hw - wall, 0.0), _at(p, o, t0, hw - wall, 0.0), DECK)
		# parapets (côtés intérieur, extérieur, chaperon)
		for sg in [-1.0, 1.0]:
			var li: float = sg * (hw - wall); var le: float = sg * hw
			var c := STONE.lerp(STONE2, 0.25 * float((i * 7 + int(sg + 1.0)) % 3) / 2.0)
			k.quad("stone", _at(p, o, t0, li, 0.0), _at(p, o, t1, li, 0.0), _at(p, o, t1, li, ph), _at(p, o, t0, li, ph), c)
			k.quad("stone", _at(p, o, t1, le, 0.0), _at(p, o, t0, le, 0.0), _at(p, o, t0, le, ph), _at(p, o, t1, le, ph), c)
			k.quad("stone", _at(p, o, t0, li - sg * 0.04, ph), _at(p, o, t1, li - sg * 0.04, ph), _at(p, o, t1, le + sg * 0.04, ph + 0.06), _at(p, o, t0, le + sg * 0.04, ph + 0.06), STONE2)
			# tympan : du tablier jusqu'à l'intrados de l'arche (ou jusqu'au sol aux culées)
			var y_a0 := _intrados(p, t0, t_open0, t_open1, base_y); var y_a1 := _intrados(p, t1, t_open0, t_open1, base_y)
			var f := _frame(p); var u: Vector3 = f[0]; var v: Vector3 = f[1]
			var q0 := u * (L * t0) + v * le; var q1 := u * (L * t1) + v * le
			var top0 := WD.pont_deck(p, t0) - 0.02; var top1 := WD.pont_deck(p, t1) - 0.02
			k.quad("stone", Vector3(q1.x, y_a1, q1.z), Vector3(q0.x, y_a0, q0.z), Vector3(q0.x, top0, q0.z), Vector3(q1.x, top1, q1.z), STONE)
		# voûte sous l'arche
		var f2 := _frame(p); var u2: Vector3 = f2[0]; var v2: Vector3 = f2[1]
		var ya0 := _intrados(p, t0, t_open0, t_open1, base_y); var ya1 := _intrados(p, t1, t_open0, t_open1, base_y)
		var a0 := u2 * (L * t0); var a1 := u2 * (L * t1)
		k.quad("stone", a0 + v2 * hw + Vector3(0, ya0, 0), a1 + v2 * hw + Vector3(0, ya1, 0), a1 - v2 * hw + Vector3(0, ya1, 0), a0 - v2 * hw + Vector3(0, ya0, 0), STONE * 0.8)
		# obstacles : tablier et parapets
		_deck_box(p, o, t0, t1, -hw + wall, hw - wall, 0.5)
		_deck_box(p, o, t0, t1, -hw, -hw + wall, ph + 0.35, ph + 0.35)
		_deck_box(p, o, t0, t1, hw - wall, hw, ph + 0.35, ph + 0.35)
	# têtes de parapet aux quatre coins
	for t in [0.0, 1.0]:
		for sg in [-1.0, 1.0]:
			var c := _at(p, o, t, sg * (hw - wall * 0.5), 0.0)
			k.box("stone", c + Vector3(0, 0.45, 0), Vector3(0.24, 0.5, 0.24), Basis(Vector3.UP, atan2((p.U as Vector2).x, (p.U as Vector2).y)), STONE2)
			k.box("stone", c + Vector3(0, 0.99, 0), Vector3(0.28, 0.05, 0.28), Basis(Vector3.UP, atan2((p.U as Vector2).x, (p.U as Vector2).y)), STONE2 * 1.05)

func _intrados(p: Dictionary, t: float, t0: float, t1: float, base_y: float) -> float:
	var eau: float = p.eau
	var deck := WD.pont_deck(p, t)
	if t <= t0 or t >= t1: return base_y
	var x := (t - 0.5) / ((t1 - t0) * 0.5)
	var crown := WD.pont_deck(p, 0.5) - 0.42
	var spring := eau - 0.25
	var y := spring + (crown - spring) * sqrt(maxf(0.0, 1.0 - x * x))
	return minf(y, deck - 0.3)

func _wood(k: Kit, p: Dictionary, o: Vector3) -> void:
	var L: float = p.L; var hw: float = float(p.w) * 0.5
	var N := clampi(int(L / 0.6), 8, 90)
	var f := _frame(p); var u: Vector3 = f[0]; var v: Vector3 = f[1]
	var yaw := atan2(u.x, u.z)
	var bas := Basis(Vector3.UP, yaw)
	for i in N:
		var t0 := float(i) / N; var t1 := float(i + 1) / N
		var c := WOOD2 * (0.85 + 0.3 * float((i * 37) % 7) / 6.0)
		# planche
		var a := _at(p, o, (t0 + t1) * 0.5, 0.0, -0.05)
		var tilt := (WD.pont_deck(p, t1) - WD.pont_deck(p, t0)) / (L / N)
		var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan(tilt))
		k.box("wood", a, Vector3(hw, 0.05, L / N * 0.47), bs, c)
		_deck_box(p, o, t0, t1, -hw, hw, 0.4)
	# poutres, pieux, garde-corps
	var posts := maxi(2, int(L / 2.6) + 1)
	for i in posts:
		var t := float(i) / (posts - 1)
		for sg in [-1.0, 1.0]:
			var top := _at(p, o, t, sg * (hw - 0.08), 0.0)
			k.box("wood", top + Vector3(0, 0.5, 0), Vector3(0.07, 0.5, 0.07), bas, WOOD)
			var g := minf(float(p.eau), WD.h0(o.x + top.x, o.z + top.z)) - 0.6
			if top.y - g > 0.4:
				k.box("wood", Vector3(top.x, (top.y + g) * 0.5 - 0.1, top.z), Vector3(0.12, (top.y - g) * 0.5, 0.12), bas, WOOD * 0.8)
	for sg in [-1.0, 1.0]:
		for i in N:
			var t0 := float(i) / N; var t1 := float(i + 1) / N
			var a := _at(p, o, t0, sg * (hw - 0.08), 0.95); var b := _at(p, o, t1, sg * (hw - 0.08), 0.95)
			var m := (a + b) * 0.5; var d := b - a
			var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(d.y, Vector2(d.x, d.z).length()))
			k.box("wood", m, Vector3(0.05, 0.05, d.length() * 0.5 + 0.02), bs, WOOD2)
			_deck_box(p, o, t0, t1, sg * hw - 0.15, sg * hw + 0.15, 1.05, 1.05)
