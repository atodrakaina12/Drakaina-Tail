class_name Nature
## Arbres (chênes, tilleuls, sapins, bouleaux), buissons et rochers générés,
## puis semés en forêts, bosquets, berges et jardins.

var g: Gen
var leaf_mat: ShaderMaterial
var bark_mat: ShaderMaterial
var birch_mat: ShaderMaterial
var rock_mat: StandardMaterial3D
var species := {}     # nom -> [ [hi, lo], ... ] variantes
var rng := RandomNumberGenerator.new()
const HI_RANGE := 150.0

func _tex(n: String) -> Texture2D:
	return load("res://assets/tex/%s.png" % n)

func make_mats():
	leaf_mat = ShaderMaterial.new(); leaf_mat.shader = load("res://shaders/foliage.gdshader")
	leaf_mat.set_shader_parameter("leaf_tex", _tex("leaves"))
	bark_mat = ShaderMaterial.new(); bark_mat.shader = load("res://shaders/bark.gdshader")
	bark_mat.set_shader_parameter("bark_tex", _tex("bark_alb")); bark_mat.set_shader_parameter("bark_nrm", _tex("bark_nrm"))
	birch_mat = ShaderMaterial.new(); birch_mat.shader = load("res://shaders/bark.gdshader")
	birch_mat.set_shader_parameter("bark_tex", _tex("birch_alb")); birch_mat.set_shader_parameter("bark_nrm", _tex("birch_nrm"))
	rock_mat = StandardMaterial3D.new()
	rock_mat.albedo_texture = _tex("rock_alb"); rock_mat.normal_enabled = true; rock_mat.normal_texture = _tex("rock_nrm")
	rock_mat.uv1_triplanar = true; rock_mat.uv1_scale = Vector3(0.35, 0.35, 0.35); rock_mat.roughness = 0.9
	rock_mat.vertex_color_use_as_albedo = true

## ---------- géométrie ----------
func _tube(st: SurfaceTool, pts: Array, radii: Array, f0: float, f1: float, sides: int, col: Color):
	var n := pts.size()
	var frames := []
	var up := Vector3.UP
	var acc := 0.0
	var rings := []
	for i in n:
		var p: Vector3 = pts[i]
		var dir: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := dir.cross(up)
		if side.length() < 0.01: side = dir.cross(Vector3.RIGHT)
		side = side.normalized()
		var fw := side.cross(dir).normalized()
		up = fw
		if i > 0: acc += p.distance_to(pts[i - 1])
		var ring := []
		for s in sides + 1:
			var a := TAU * s / sides
			var nn := side * cos(a) + fw * sin(a)
			ring.append([p + nn * float(radii[i]), nn, Vector2(float(s) / sides * 1.0, -acc / 2.2)])
		rings.append(ring)
	for i in n - 1:
		var fa := lerpf(f0, f1, float(i) / (n - 1)); var fb := lerpf(f0, f1, float(i + 1) / (n - 1))
		for s in sides:
			var q := [[rings[i][s], fa], [rings[i + 1][s + 1], fb], [rings[i][s + 1], fa], [rings[i][s], fa], [rings[i + 1][s], fb], [rings[i + 1][s + 1], fb]]
			for v in q:
				var r: Array = v[0]
				st.set_color(Color(col.r, col.g, col.b, v[1])); st.set_normal(r[1]); st.set_uv(r[2]); st.add_vertex(r[0])

func _cluster(st: SurfaceTool, c: Vector3, size: float, cell: Vector2i, center: Vector3, flex: float, col: Color, r: RandomNumberGenerator, planes := 3):
	var uv0 := Vector2(cell.x * 0.5, cell.y * 0.5)
	var out := (c - center).normalized()
	for k in planes:
		var b := Basis.from_euler(Vector3(r.randf_range(-1.2, 1.2), r.randf() * TAU, r.randf_range(-1.2, 1.2)))
		var X := b.x * size * 0.5; var Y := b.y * size * 0.5
		var nrm := (b.z * 0.25 + out).normalized()
		var tint := col * r.randf_range(0.85, 1.12)
		var cA := c - X - Y; var cB := c + X - Y; var cC := c + X + Y; var cD := c - X + Y
		var u := [uv0 + Vector2(0.0, 0.5), uv0 + Vector2(0.5, 0.5), uv0 + Vector2(0.5, 0.0), uv0]
		for v in [[cA, u[0]], [cC, u[2]], [cB, u[1]], [cA, u[0]], [cD, u[3]], [cC, u[2]]]:
			st.set_color(Color(tint.r, tint.g, tint.b, flex)); st.set_normal(nrm); st.set_uv(v[1]); st.add_vertex(v[0])

func _branch_pts(start: Vector3, dir: Vector3, L: float, n: int, curve: float, r: RandomNumberGenerator) -> Array:
	var pts := [start]
	var p := start; var d := dir
	for i in n:
		d = (d + Vector3(r.randf_range(-0.15, 0.15), curve, r.randf_range(-0.15, 0.15))).normalized()
		p += d * L / n
		pts.append(p)
	return pts

func broadleaf(seed: int, lod: int, kind := "chene") -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var bark := SurfaceTool.new(); bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var birch := kind == "bouleau"
	var tilleul := kind == "tilleul"
	var Ht := r.randf_range(9.0, 13.0)
	if birch: Ht = r.randf_range(10.0, 14.0)
	if tilleul: Ht = r.randf_range(7.0, 9.0)
	var R0 := (0.16 if birch else 0.32) * Ht / 10.0
	var sides := 7 if lod == 0 else 4
	var trunk := [Vector3(0, -0.4, 0)]
	var lean := Vector3(r.randf_range(-0.08, 0.08), 1.0, r.randf_range(-0.08, 0.08)).normalized()
	for i in 6:
		var t := (i + 1) / 6.0
		trunk.append(Vector3(lean.x * Ht * t + r.randf_range(-0.15, 0.15), Ht * t * (0.85 if not birch else 0.95), lean.z * Ht * t + r.randf_range(-0.15, 0.15)))
	var rad := []
	for i in trunk.size():
		var t := float(i) / (trunk.size() - 1)
		rad.append(R0 * (1.0 - t * 0.78) * (1.0 + 0.6 * maxf(0.0, 0.15 - t) / 0.15))
	_tube(bark, trunk, rad, 0.0, 0.25, sides, Color.WHITE)
	var crown_c := Vector3(0, Ht * (0.72 if not birch else 0.7), 0)
	var crown_r := Ht * (0.34 if not birch else 0.22)
	if tilleul: crown_r = Ht * 0.42
	var nb := r.randi_range(5, 7) if not birch else r.randi_range(6, 9)
	var tips := []
	for b in nb:
		var t0 := r.randf_range(0.42, 0.82) if not birch else r.randf_range(0.35, 0.9)
		var idx := int(t0 * (trunk.size() - 1))
		var st0: Vector3 = (trunk[idx] as Vector3).lerp(trunk[mini(idx + 1, trunk.size() - 1)], fmod(t0 * (trunk.size() - 1), 1.0))
		var az := TAU * b / nb + r.randf_range(-0.4, 0.4)
		var el := r.randf_range(0.45, 0.95) if not birch else r.randf_range(0.2, 0.6)
		var dir := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
		var L := Ht * r.randf_range(0.3, 0.45) * (1.0 - t0 * 0.4)
		var bp := _branch_pts(st0, dir, L, 4, 0.08 if not birch else -0.05, r)
		var br0 := R0 * 0.42 * (1.0 - t0 * 0.5)
		var brad := []
		for i in bp.size(): brad.append(br0 * (1.0 - float(i) / bp.size() * 0.8))
		_tube(bark, bp, brad, 0.3, 0.7, maxi(3, sides - 3), Color.WHITE)
		tips.append(bp[bp.size() - 1])
		# rameaux secondaires
		if lod == 0:
			for s in 3:
				var k := r.randi_range(1, bp.size() - 2)
				var sd := (dir + Vector3(r.randf_range(-0.8, 0.8), r.randf_range(0.0, 0.6), r.randf_range(-0.8, 0.8))).normalized()
				var sp := _branch_pts(bp[k], sd, L * 0.45, 3, 0.05, r)
				var srad := []
				for i in sp.size(): srad.append(br0 * 0.45 * (1.0 - float(i) / sp.size() * 0.8))
				_tube(bark, sp, srad, 0.55, 0.85, 3, Color.WHITE)
				tips.append(sp[sp.size() - 1])
				tips.append((sp[1] as Vector3).lerp(sp[2], 0.5))
	# feuillage : grappes autour des bouts de branches et remplissage de la couronne
	var cell := Vector2i(0, 0) if kind == "chene" else Vector2i(1, 0)
	var col := Color(1, 1, 1)
	if tilleul: col = Color(0.9, 1.0, 0.85)
	var ncl := (110 if not birch else 90) if lod == 0 else 34
	var size := (2.0 if not birch else 1.4) * (1.0 if lod == 0 else 1.7)
	for i in ncl:
		var c: Vector3
		if i < tips.size() and r.randf() < 0.7:
			c = (tips[i] as Vector3) + Vector3(r.randf_range(-0.8, 0.8), r.randf_range(-0.5, 0.7), r.randf_range(-0.8, 0.8))
		else:
			var dd := Vector3(r.randfn(), r.randfn() * 0.7, r.randfn()).normalized() * pow(r.randf(), 0.4)
			c = crown_c + Vector3(dd.x * crown_r, dd.y * crown_r * (1.25 if birch else 0.85), dd.z * crown_r)
		if birch: c.y -= r.randf() * 0.6
		_cluster(leaves, c, size * r.randf_range(0.8, 1.2), cell, crown_c - Vector3(0, crown_r * 0.3, 0), 0.85, col, r, 3 if lod == 0 else 2)
	var mesh := ArrayMesh.new()
	bark.index(); bark.generate_tangents(); bark.commit(mesh)
	mesh.surface_set_material(0, birch_mat if birch else bark_mat)
	leaves.commit(mesh)
	mesh.surface_set_material(1, leaf_mat)
	return mesh

func fir(seed: int, lod: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var bark := SurfaceTool.new(); bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var Ht := r.randf_range(13.0, 20.0)
	var R0 := 0.28 * Ht / 15.0
	_tube(bark, [Vector3(0, -0.4, 0), Vector3(0, Ht * 0.5, 0), Vector3(0, Ht, 0)], [R0, R0 * 0.55, 0.03], 0.0, 0.3, 6 if lod == 0 else 4, Color.WHITE)
	var y := 1.8
	var whorl := 0
	var cell := Vector2i(0, 1)
	while y < Ht - 0.6:
		var t := (y - 1.8) / (Ht - 2.4)
		var L := lerpf(Ht * 0.3, 0.5, t) * r.randf_range(0.85, 1.1)
		var nbr := 7 if lod == 0 else 4
		for b in nbr:
			var az := TAU * b / nbr + whorl * 0.7 + r.randf_range(-0.2, 0.2)
			var dir := Vector3(cos(az), -0.15 - t * 0.1 + r.randf_range(-0.05, 0.05), sin(az)).normalized()
			# aiguilles : cartes horizontales le long de la branche
			var steps := maxi(1, int(L / 0.9))
			for s in steps:
				var u := (s + 0.6) / steps
				var c := Vector3(0, y, 0) + dir * L * u + Vector3(0, -u * u * 0.4, 0)
				var sz := lerpf(1.6, 0.8, u) * (1.0 if lod == 0 else 1.5)
				var X := dir * sz * 0.6
				var Z := dir.cross(Vector3.UP).normalized() * sz * 0.5
				var nrm := (dir * 0.6 + Vector3.UP * 0.8).normalized()
				var uv0 := Vector2(cell.x * 0.5, cell.y * 0.5)
				var tint := Color(1, 1, 1) * r.randf_range(0.85, 1.1)
				var A := c - X - Z; var B := c + X - Z; var C := c + X + Z; var D := c - X + Z
				for v in [[A, uv0 + Vector2(0, 0.5)], [C, uv0 + Vector2(0.5, 0)], [B, uv0 + Vector2(0.5, 0.5)], [A, uv0 + Vector2(0, 0.5)], [D, uv0], [C, uv0 + Vector2(0.5, 0)]]:
					leaves.set_color(Color(tint.r, tint.g, tint.b, 0.4 + u * 0.5)); leaves.set_normal(nrm); leaves.set_uv(v[1]); leaves.add_vertex(v[0])
			if lod == 0:
				_tube(bark, [Vector3(0, y, 0), Vector3(0, y, 0) + dir * L * 0.9 + Vector3(0, -0.3, 0)], [R0 * 0.25, 0.02], 0.3, 0.7, 3, Color.WHITE)
		y += lerpf(0.75, 0.5, t)
		whorl += 1
	# pointe
	var top := Vector3(0, Ht, 0)
	_cluster(leaves, top + Vector3(0, -0.4, 0), 1.2, cell, Vector3(0, Ht * 0.5, 0), 0.9, Color.WHITE, r, 2)
	var mesh := ArrayMesh.new()
	bark.index(); bark.generate_tangents(); bark.commit(mesh)
	mesh.surface_set_material(0, bark_mat)
	leaves.commit(mesh)
	mesh.surface_set_material(1, leaf_mat)
	return mesh

func bush(seed: int, lod: int, flowering: bool) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var R := r.randf_range(0.9, 1.6)
	var cell := Vector2i(1, 1) if flowering else Vector2i(0, 0)
	var n := 26 if lod == 0 else 10
	for i in n:
		var d := Vector3(r.randfn(), absf(r.randfn()) * 0.8 + 0.2, r.randfn()).normalized() * pow(r.randf(), 0.35)
		var c := Vector3(d.x * R, d.y * R * 0.9, d.z * R)
		_cluster(leaves, c, R * r.randf_range(0.8, 1.1) * (1.0 if lod == 0 else 1.6), cell, Vector3(0, -R * 0.3, 0), clampf(c.y / R, 0.1, 1.0) * 0.6, Color(0.9, 1.0, 0.9), r, 2)
	var mesh := ArrayMesh.new()
	leaves.commit(mesh)
	mesh.surface_set_material(0, leaf_mat)
	return mesh

func rock(seed: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var sm := SphereMesh.new(); sm.radial_segments = 12; sm.rings = 8; sm.radius = 1.0; sm.height = 2.0
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nz := FastNoiseLite.new(); nz.seed = seed; nz.frequency = 0.9
	var sc := Vector3(r.randf_range(0.8, 1.6), r.randf_range(0.5, 0.9), r.randf_range(0.8, 1.4))
	for i in v.size():
		var p := v[i]
		var k := 1.0 + nz.get_noise_3dv(p * 1.3) * 0.35
		p = p * k * sc
		if p.y < -0.1: p.y *= 0.4
		v[i] = p
	arr[Mesh.ARRAY_VERTEX] = v
	var cols := PackedColorArray(); cols.resize(v.size()); cols.fill(Color(0.95, 0.93, 0.9))
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_NORMAL] = null; arr[Mesh.ARRAY_TANGENT] = null
	var st := SurfaceTool.new()
	var mesh0 := ArrayMesh.new(); mesh0.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.create_from(mesh0, 0)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, rock_mat)
	return mesh

## ---------- semis ----------
func build(world: Node3D, gen: Gen):
	g = gen
	rng.seed = Gen.SEED + 7
	make_mats()
	var root := Node3D.new(); root.name = "Nature"; world.add_child(root)
	var defs := {
		"chene": [3, func(s, l): return broadleaf(s, l, "chene")],
		"tilleul": [2, func(s, l): return broadleaf(s, l, "tilleul")],
		"bouleau": [2, func(s, l): return broadleaf(s, l, "bouleau")],
		"sapin": [3, func(s, l): return fir(s, l)],
		"buisson": [2, func(s, l): return bush(s, l, false)],
		"buisson_fleuri": [2, func(s, l): return bush(s, l, true)],
	}
	for sp in defs:
		var lst := []
		for v in int(defs[sp][0]):
			var seed := hash(sp) + v * 101
			lst.append([defs[sp][1].call(seed, 0), defs[sp][1].call(seed, 1)])
		species[sp] = lst
	# positions
	var items := {}   # espèce -> liste de Transform3D
	for sp in species: items[sp] = []
	var step := 8.5
	var x := -Gen.HALF + 4.0
	while x < Gen.HALF - 4.0:
		var z := -Gen.HALF + 4.0
		while z < Gen.HALF - 4.0:
			var px := x + rng.randf_range(-3.5, 3.5); var pz := z + rng.randf_range(-3.5, 3.5)
			z += step
			var tf := g.town_f(px, pz)
			if tf > 0.25: continue
			var d := absf(px - Gen.river_x(pz)); var w := g.river_w(pz)
			if d < w + 5.0: continue
			var hh := g.h(px, pz)
			if hh < 0.8: continue
			var nrm := g.normal(px, pz)
			if nrm.y < 0.72: continue
			var p2 := Vector2(px, pz)
			var forest := smoothstep(0.02, 0.32, g.n3.get_noise_2d(px, pz))
			var near_water := 1.0 - smoothstep(w + 6.0, w + 22.0, d)
			var prob := forest * 0.85 + 0.035 + near_water * 0.25
			if rng.randf() > prob: continue
			if g.road_dist(p2) < 2.5: continue
			var sp := "chene"
			var alt := hh
			var rr := rng.randf()
			if alt > 30.0 or (forest > 0.6 and rr < 0.35): sp = "sapin"
			elif near_water > 0.3 and rr < 0.45: sp = "bouleau"
			elif rr < 0.18: sp = "bouleau"
			if forest < 0.3 and rng.randf() < 0.45: sp = "buisson" if rng.randf() < 0.7 else "buisson_fleuri"
			var s := rng.randf_range(0.8, 1.2)
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.1), s)), Vector3(px, hh - 0.1, pz))
			items[sp].append(t)
			# sous-bois
			if forest > 0.4 and rng.randf() < 0.35:
				var bx := px + rng.randf_range(-3, 3); var bz := pz + rng.randf_range(-3, 3)
				var bs := rng.randf_range(0.7, 1.1)
				items["buisson"].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(bs, bs, bs)), Vector3(bx, g.h(bx, bz) - 0.1, bz)))
		x += step
	# arbres de la ville
	for tp in g.town_trees:
		var p: Vector3 = tp
		var s := rng.randf_range(0.85, 1.1)
		items["tilleul"].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, g.h(p.x, p.z) - 0.05, p.z)))
	# haies fleuries dans les jardins
	var tries := 0
	var placed := 0
	while tries < 4000 and placed < 260:
		tries += 1
		var p := Gen.TC + Vector2(rng.randf_range(-240, 240), rng.randf_range(-230, 230))
		if g.town_f(p.x, p.y) < 0.7 or g.near_river(p, 8.0) or g.road_dist(p) < 1.5: continue
		var m := g.mask_at(p.x, p.y)
		if m.r > 0.3: continue
		var bad := false
		for o in g.houses:
			if (o.pos as Vector2).distance_to(p) < (o.size as Vector2).length() * 0.5 + 0.8: bad = true; break
		if bad: continue
		var bs := rng.randf_range(0.6, 0.9)
		items["buisson_fleuri" if rng.randf() < 0.5 else "buisson"].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(bs, bs, bs)), Vector3(p.x, g.h(p.x, p.y) - 0.05, p.y)))
		placed += 1
	var total := 0
	for sp in items:
		total += (items[sp] as Array).size()
		_emit(root, sp, items[sp])
	print("arbres et buissons : ", total)
	_rocks(root)
	# collisions des troncs (cylindres) près de la ville et des chemins
	var body := StaticBody3D.new(); body.name = "Troncs"; root.add_child(body)
	for sp in ["chene", "tilleul", "bouleau", "sapin"]:
		for t in items[sp]:
			var tt: Transform3D = t
			var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new()
			cy.radius = 0.35 * tt.basis.get_scale().x; cy.height = 3.0
			cs.shape = cy; cs.position = tt.origin + Vector3(0, 1.5, 0)
			body.add_child(cs)

func _emit(root: Node3D, sp: String, list: Array):
	var variants: Array = species[sp]
	# hi : cases de 64 m ; lo : cases de 256 m
	var hi := {}; var lo := {}
	for i in list.size():
		var t: Transform3D = list[i]
		var v := i % variants.size()
		var kh := Vector3i(floori(t.origin.x / 64.0), floori(t.origin.z / 64.0), v)
		var kl := Vector3i(floori(t.origin.x / 256.0), floori(t.origin.z / 256.0), v)
		if not hi.has(kh): hi[kh] = []
		if not lo.has(kl): lo[kl] = []
		hi[kh].append(t); lo[kl].append(t)
	var small := sp.begins_with("buisson")
	var near := 70.0 if small else HI_RANGE
	for k in hi:
		_mmi(root, variants[k.z][0], hi[k], 0.0, near, true)
	for k in lo:
		_mmi(root, variants[k.z][1], lo[k], near - 10.0, 260.0 if small else 1200.0, false)

func _mmi(root: Node3D, mesh: Mesh, list: Array, rmin: float, rmax: float, shadows: bool):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	var aabb := AABB()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visibility_range_begin = rmin
	mi.visibility_range_end = rmax
	mi.visibility_range_begin_margin = 10.0
	mi.visibility_range_end_margin = 10.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

func _rocks(root: Node3D):
	var meshes := []
	for i in 4: meshes.append(rock(500 + i))
	var lists := [[], [], [], []]
	var n := 0; var tries := 0
	while n < 260 and tries < 6000:
		tries += 1
		var px := rng.randf_range(-Gen.HALF + 10, Gen.HALF - 10); var pz := rng.randf_range(-Gen.HALF + 10, Gen.HALF - 10)
		if g.town_f(px, pz) > 0.2: continue
		var nrm := g.normal(px, pz)
		var d := absf(px - Gen.river_x(pz)); var w := g.river_w(pz)
		var bank := d > w - 2.0 and d < w + 6.0
		if nrm.y > 0.9 and not bank and rng.randf() < 0.9: continue
		if g.road_dist(Vector2(px, pz)) < 2.0: continue
		var s := rng.randf_range(0.4, 1.6) * (0.6 if bank else 1.0)
		lists[n % 4].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(px, g.h(px, pz) - 0.15 * s, pz)))
		n += 1
	for i in 4:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = meshes[i]
		mm.instance_count = lists[i].size()
		for k in lists[i].size(): mm.set_instance_transform(k, lists[i][k])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.visibility_range_end = 700.0
		root.add_child(mi)
