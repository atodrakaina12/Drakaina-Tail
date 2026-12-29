class_name Couvert extends Node3D
## Ce qui pousse sur le sol, autour de la caméra : herbe (près et loin), touffes sèches, blé,
## fleurs, buissons et haies, fougères. Chaque sorte a sa touffe (un petit maillage) répétée en
## carreaux qui suivent la caméra ; le shader pose chaque touffe sur le sol, choisit si elle pousse
## ici (climat, pente, champs, eau) et la fait bouger. Rien n'est calculé ici pour chaque brin.

const QUAL := [[0.55, 0.55], [0.75, 0.8], [1.0, 1.0], [1.35, 1.0]]   # [distance, densité] selon la qualité
var kinds := []
var quality := 2
var last_c := Vector2(1e9, 1e9)
var rng := RandomNumberGenerator.new()

func setup(terrain_mat: ShaderMaterial, q: int) -> void:
	quality = q
	rng.seed = 20261229
	var common := {}
	for k in ["hmap", "rug", "hmin", "hrange", "ctl1", "ctl2", "ctl3", "macro", "bruit", "routes"]:
		common[k] = terrain_mat.get_shader_parameter(k)
	common["ctl4"] = load("res://assets/monde/ctl4.png")
	var herbe_sh: Shader = load("res://shaders/herbe.gdshader")
	var fleur_sh: Shader = load("res://shaders/fleur.gdshader")
	var feuil_sh: Shader = load("res://shaders/feuillage.gdshader")
	_add("herbe", _clump(11, 0.15, Vector2(0.16, 0.44), Vector2(0.011, 0.02), Vector2(0.09, 0.24), 3), herbe_sh, common, {"mode": 0}, 12.0, 1300, Vector2(0.0, 30.0), false)
	_add("herbe_loin", _clump(6, 0.2, Vector2(0.26, 0.46), Vector2(0.05, 0.075), Vector2(0.05, 0.16), 2), herbe_sh, common, {"mode": 1, "taille": 1.15}, 32.0, 3000, Vector2(26.0, 100.0), false)
	_add("touffes", _clump(14, 0.12, Vector2(0.4, 0.75), Vector2(0.012, 0.02), Vector2(0.1, 0.25), 3), herbe_sh, common, {"mode": 2}, 24.0, 700, Vector2(0.0, 85.0), false)
	_add("ble", _wheat(9), herbe_sh, common, {"mode": 3}, 12.0, 1000, Vector2(0.0, 70.0), false)
	_add("fleurs", _flowers(4), fleur_sh, common, {}, 24.0, 900, Vector2(0.0, 55.0), false)
	var bush := common.duplicate(); bush["feuilles"] = load("res://assets/vegetation/branche_oak.png")
	_add("buissons", _bush(26), feuil_sh, bush, {"mode": 0}, 48.0, 220, Vector2(0.0, 260.0), true)
	var fern := common.duplicate(); fern["feuilles"] = load("res://assets/vegetation/fougere.png")
	_add("fougeres", _fern(8), feuil_sh, fern, {"mode": 1}, 24.0, 500, Vector2(0.0, 70.0), true)
	_add("roseaux", _clump(12, 0.3, Vector2(1.3, 2.2), Vector2(0.014, 0.022), Vector2(0.04, 0.22), 4), herbe_sh, common, {"mode": 4}, 16.0, 420, Vector2(0.0, 90.0), false)
	_apply_quality()

func set_quality(q: int) -> void:
	quality = clampi(q, 0, 3)
	_apply_quality()
	last_c = Vector2(1e9, 1e9)

func _apply_quality() -> void:
	var f: Array = QUAL[quality]
	for k in kinds:
		var r: Vector2 = k.ring0 * float(f[0])
		k.radius = r.y
		k.mat.set_shader_parameter("ring", r)
		k.mat.set_shader_parameter("densite", float(f[1]))
		for mi in k.live.values(): (mi as MultiMeshInstance3D).cast_shadow = _shadow(k)

func _shadow(k: Dictionary) -> int:
	return GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k.shadow and quality >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _add(name_: String, mesh: ArrayMesh, sh: Shader, common: Dictionary, params: Dictionary, tile: float, count: int, ring: Vector2, shadow: bool) -> void:
	var mat := ShaderMaterial.new(); mat.shader = sh
	for p in common: mat.set_shader_parameter(p, common[p])
	for p in params: mat.set_shader_parameter(p, params[p])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	# positions bien réparties (une par case d'une grille, au hasard dans la case), ordre mélangé
	var g := int(ceil(sqrt(float(count))))
	var cells := []
	for j in g:
		for i in g: cells.append(Vector2i(i, j))
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i); var t = cells[i]; cells[i] = cells[j]; cells[j] = t
	for n in count:
		var c: Vector2i = cells[n]
		var p := Vector3((c.x + rng.randf()) / g * tile, 0.0, (c.y + rng.randf()) / g * tile)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.15))
		mm.set_instance_transform(n, Transform3D(b, p))
	kinds.append({"name": name_, "mm": mm, "mat": mat, "tile": tile, "ring0": ring, "radius": ring.y, "live": {}, "pool": [], "shadow": shadow})

## carreaux à garder autour de la caméra
func update_view(cam: Vector3) -> void:
	var c2 := Vector2(cam.x, cam.z)
	if c2.distance_to(last_c) < 3.0: return
	last_c = c2
	for k in kinds:
		var T: float = k.tile; var R: float = k.radius
		var want := {}
		for j in range(floori((c2.y - R) / T), floori((c2.y + R) / T) + 1):
			for i in range(floori((c2.x - R) / T), floori((c2.x + R) / T) + 1):
				var nx := clampf(c2.x, i * T, (i + 1) * T); var nz := clampf(c2.y, j * T, (j + 1) * T)
				if Vector2(nx, nz).distance_to(c2) <= R: want[Vector2i(i, j)] = true
		var live: Dictionary = k.live
		for key in live.keys():
			if not want.has(key):
				var mi: MultiMeshInstance3D = live[key]
				mi.visible = false; k.pool.append(mi); live.erase(key)
		for key in want:
			if live.has(key): continue
			var mi: MultiMeshInstance3D
			if k.pool.is_empty():
				mi = MultiMeshInstance3D.new(); mi.multimesh = k.mm; mi.material_override = k.mat
				mi.custom_aabb = AABB(Vector3(-2.0, -200.0, -2.0), Vector3(T + 4.0, 2900.0, T + 4.0))
				mi.cast_shadow = _shadow(k)
				add_child(mi)
			else:
				mi = k.pool.pop_back()
			mi.position = Vector3(key.x * T, 0.0, key.y * T)
			mi.visible = true
			live[key] = mi

# ---------------------------------------------------------------- touffes (maillages)
func _mk(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = idx
	if uv2.size() == v.size(): arr[Mesh.ARRAY_TEX_UV2] = uv2
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## brins effilés et courbés ; segs segments, pointe d'un seul sommet
func _blade(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array, base: Vector3, h: float, w: float, lean: Vector3, face: float, segs: int, prof := 0) -> void:
	var side := Vector3(cos(face), 0.0, sin(face))
	var fwd := Vector3(-side.z, 0.0, side.x)
	var b0 := v.size()
	for s in segs:
		var t := float(s) / segs
		var c := base + Vector3.UP * h * (t - 0.12 * t * t * t) + lean * pow(t, 1.6)
		var ww := w * (1.0 - pow(t, 1.4)) if prof == 0 else (w * 0.45 if t < 0.78 else w * (1.0 - (t - 0.78) * 1.5))
		v.append(c - side * ww * 0.5); v.append(c + side * ww * 0.5)
		n.append((fwd + side * 0.35).normalized()); n.append((fwd - side * 0.35).normalized())
		uv.append(Vector2(0.0, t)); uv.append(Vector2(1.0, t))
	v.append(base + Vector3.UP * h * 0.88 + lean); n.append(fwd); uv.append(Vector2(0.5, 1.0))
	for s in segs - 1:
		var a := b0 + s * 2
		idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var l := b0 + (segs - 1) * 2
	idx.append_array([l, l + 1, b0 + segs * 2])

func _clump(blades: int, r: float, hr: Vector2, wr: Vector2, lr: Vector2, segs: int) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	for b in blades:
		var a := rng.randf() * TAU; var d := sqrt(rng.randf()) * r
		var base := Vector3(cos(a) * d, 0.0, sin(a) * d)
		var la := a + rng.randf_range(-0.6, 0.6)
		var lean := Vector3(cos(la), 0.0, sin(la)) * rng.randf_range(lr.x, lr.y)
		_blade(v, n, uv, idx, base, rng.randf_range(hr.x, hr.y), rng.randf_range(wr.x, wr.y), lean, rng.randf() * TAU, segs)
	return _mk(v, n, uv, PackedVector2Array(), idx)

func _wheat(stalks: int) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	for b in stalks:
		var base := Vector3(rng.randf_range(-0.1, 0.1), 0.0, rng.randf_range(-0.1, 0.1))
		var la := rng.randf() * TAU
		_blade(v, n, uv, idx, base, rng.randf_range(0.85, 1.08), 0.022, Vector3(cos(la), -0.15, sin(la)) * rng.randf_range(0.03, 0.09), rng.randf() * TAU, 6, 1)
	return _mk(v, n, uv, PackedVector2Array(), idx)

## fleurs : tige + corolle (UV2 = place dans la corolle ; -1 pour la tige)
func _flowers(count: int) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var idx := PackedInt32Array()
	for f in count:
		var base := Vector3(rng.randf_range(-0.22, 0.22), 0.0, rng.randf_range(-0.22, 0.22))
		var h := rng.randf_range(0.18, 0.42)
		var la := rng.randf() * TAU
		var lean := Vector3(cos(la), 0.0, sin(la)) * rng.randf_range(0.0, 0.05)
		var b0 := v.size()
		_blade(v, n, uv, idx, base, h, 0.007, lean, rng.randf() * TAU, 2)
		for i in v.size() - b0: uv2.append(Vector2(-1.0, -1.0))
		var top := base + Vector3.UP * h + lean
		var s := rng.randf_range(0.045, 0.075)
		var tilt := rng.randf_range(0.0, 0.7); var ta := rng.randf() * TAU
		var nrm := Vector3(sin(tilt) * cos(ta), cos(tilt), sin(tilt) * sin(ta)).normalized()
		var t1 := nrm.cross(Vector3.FORWARD if absf(nrm.z) < 0.9 else Vector3.RIGHT).normalized()
		var t2 := nrm.cross(t1)
		var q := v.size()
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			v.append(top + (t1 * c.x + t2 * c.y) * s); n.append(nrm); uv.append(Vector2(0.5, 1.0)); uv2.append(c * 0.5 + Vector2(0.5, 0.5))
		idx.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	return _mk(v, n, uv, uv2, idx)

## buisson : des cartes de branches feuillues réparties sur une boule un peu aplatie
func _bush(cards: int) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var idx := PackedInt32Array()
	var golden := PI * (3.0 - sqrt(5.0))
	for k in cards + 5:
		var inner := k >= cards
		var y := 1.0 - (float(k % cards) + 0.5) / cards * 1.6
		var rr := sqrt(maxf(0.0, 1.0 - y * y))
		var th := golden * k
		var dir := Vector3(cos(th) * rr, y, sin(th) * rr).normalized()
		var c := Vector3(dir.x * 0.5, 0.55 + dir.y * 0.38, dir.z * 0.5) * (0.35 if inner else 1.0)
		c.y = maxf(c.y, 0.18)
		var s := rng.randf_range(0.32, 0.45) * (0.8 if inner else 1.0)
		# la carte regarde vers l'extérieur, tournée au hasard autour de cette direction
		var nrm := (dir + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.2, 0.4), rng.randf_range(-0.4, 0.4))).normalized()
		var t1 := nrm.cross(Vector3.UP if absf(nrm.y) < 0.95 else Vector3.RIGHT).normalized().rotated(nrm, rng.randf() * TAU)
		var t2 := nrm.cross(t1)
		var q := v.size()
		for cc in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			v.append(c + (t1 * cc.x + t2 * cc.y) * s); n.append(nrm)
			uv.append(Vector2(cc.x * 0.5 + 0.5, 0.5 - cc.y * 0.5)); uv2.append(Vector2(0.3 if inner else 1.0, 0.0))
		idx.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	return _mk(v, n, uv, uv2, idx)

## fougère : frondes arquées qui partent du centre et retombent
func _fern(fronds: int) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var idx := PackedInt32Array()
	for f in fronds:
		var a := TAU * f / fronds + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a), 0.0, sin(a)); var side := Vector3(-dir.z, 0.0, dir.x)
		var L := rng.randf_range(0.55, 0.85); var w := rng.randf_range(0.17, 0.24)
		var e0 := deg_to_rad(rng.randf_range(55.0, 72.0))
		var p := dir * 0.03
		var b0 := v.size()
		var segs := 5
		for s in segs + 1:
			var t := float(s) / segs
			var el := lerpf(e0, deg_to_rad(-25.0), t)
			if s > 0: p += (dir * cos(el) + Vector3.UP * sin(el)) * (L / segs)
			var up := (Vector3.UP * cos(el) - dir * sin(el)).normalized()
			v.append(p - side * w * 0.5); v.append(p + side * w * 0.5)
			n.append(up); n.append(up)
			uv.append(Vector2(0.0, 1.0 - t)); uv.append(Vector2(1.0, 1.0 - t))
			uv2.append(Vector2(1.0, 0.0)); uv2.append(Vector2(1.0, 0.0))
		for s in segs:
			var q := b0 + s * 2
			idx.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	return _mk(v, n, uv, uv2, idx)
