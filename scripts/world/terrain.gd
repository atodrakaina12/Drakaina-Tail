class_name Terrain extends Node3D
## Sol de tout le royaume : une même petite grille (32 × 32 cases) posée en carrés de plus en plus
## grands avec la distance (2 m par case près de la caméra, 1 km au loin). Le shader la déforme sur
## la carte des hauteurs et choisit les textures du sol (herbe, terre, roche, sable, neige…).
## Le sol physique (65 × 65 points tous les 2 m) suit le joueur ; il est calculé à part (fil de calcul).

const N := 32
const LEAF := 64.0
const ROOT := 32768.0
const X0 := -16384.0
const PH := 65
const PSTEP := 2.0
var split_k := 2.2
var mat: ShaderMaterial
var grid: ArrayMesh
var live := {}          # clé -> MeshInstance3D
var pool := []
var last := Vector2(1e9, 1e9)
var body: StaticBody3D
var shape: HeightMapShape3D
var phys_center := Vector2(1e9, 1e9)
var _task := -1
var _pending := PackedFloat32Array()
var _pending_c := Vector2.ZERO

func setup(quality: int) -> void:
	split_k = [1.6, 2.0, 2.4, 2.8][clampi(quality, 0, 3)]
	var img := Image.create_from_data(WD.N, WD.N, false, Image.FORMAT_R16, WD.relief)
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/sol.gdshader")
	mat.set_shader_parameter("hmap", ImageTexture.create_from_image(img))
	var rimg := Image.create_from_data(WD.RUG_N, WD.RUG_N, false, Image.FORMAT_R8, WD.rug)
	mat.set_shader_parameter("rug", ImageTexture.create_from_image(rimg))
	mat.set_shader_parameter("hmin", WD.hmin)
	mat.set_shader_parameter("hrange", WD.hscale * 65535.0)
	mat.set_shader_parameter("ctl1", load("res://assets/monde/ctl1.png"))
	mat.set_shader_parameter("ctl2", load("res://assets/monde/ctl2.png"))
	mat.set_shader_parameter("ctl3", load("res://assets/monde/ctl3.png"))
	mat.set_shader_parameter("macro", load("res://assets/monde/macro.png"))
	mat.set_shader_parameter("bruit", load("res://assets/terrain/bruit.png"))
	mat.set_shader_parameter("ctl4", load("res://assets/monde/ctl4.png"))
	mat.set_shader_parameter("routes", load("res://assets/monde/routes.png"))
	mat.set_shader_parameter("couches_alb", load("res://assets/terrain/couches_alb_ht.png"))
	mat.set_shader_parameter("couches_nrm", load("res://assets/terrain/couches_nrm_rgh.png"))
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/couches.json"))
	var tailles := PackedFloat32Array()
	for c in info.couches: tailles.append(float(c.taille_m))
	while tailles.size() < 16: tailles.append(2.0)
	mat.set_shader_parameter("taille", tailles)
	grid = _make_grid()
	body = StaticBody3D.new(); body.name = "SolPhysique"; add_child(body)
	var cs := CollisionShape3D.new()
	shape = HeightMapShape3D.new(); shape.map_width = PH; shape.map_depth = PH
	cs.shape = shape; cs.scale = Vector3(PSTEP, 1.0, PSTEP)
	body.add_child(cs)

var _hd_actif := false
## les sols en 4096 points (motifs de 5 à 14 m, presque sans répétition) et la carte du lointain, ou ceux d'avant
func matieres(hd: bool) -> void:
	hd = hd and Hd.presente()
	if hd == _hd_actif: return
	_hd_actif = hd
	var f := "res://assets/hd/%s.png" if hd else "res://assets/terrain/%s.png"
	mat.set_shader_parameter("couches_alb", load(f % ("sols_alb_ht" if hd else "couches_alb_ht")))
	mat.set_shader_parameter("couches_nrm", load(f % ("sols_nrm_rgh" if hd else "couches_nrm_rgh")))
	mat.set_shader_parameter("macro", load("res://assets/hd/macro.png" if hd else "res://assets/monde/macro.png"))
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/hd/couches_hd.json" if hd else "res://assets/terrain/couches.json"))
	var t := PackedFloat32Array()
	for c in info.couches: t.append(float(c.taille_m))
	mat.set_shader_parameter("taille", t)

func set_quality(q: int) -> void:
	split_k = [1.6, 2.0, 2.4, 2.8][clampi(q, 0, 3)]
	last = Vector2(1e9, 1e9)

## grille unitaire (N × N cases) + jupe sur le pourtour pour masquer les raccords entre niveaux
func _make_grid() -> ArrayMesh:
	var v := PackedVector3Array(); var idx := PackedInt32Array()
	for j in N + 1:
		for i in N + 1:
			v.append(Vector3(float(i) / N, 0.0, float(j) / N))
	for j in N:
		for i in N:
			var a := j * (N + 1) + i; var b := a + 1; var c := a + N + 1; var e := c + 1
			idx.append_array([a, b, c, b, e, c])
	var border := []
	for i in N: border.append([i, 0, i + 1, 0])
	for j in N: border.append([N, j, N, j + 1])
	for i in N: border.append([N - i, N, N - i - 1, N])
	for j in N: border.append([0, N - j, 0, N - j - 1])
	for bd in border:
		var p := (bd[1] as int) * (N + 1) + (bd[0] as int); var q := (bd[3] as int) * (N + 1) + (bd[2] as int)
		var ps := v.size(); v.append(Vector3(v[p].x, -1.0, v[p].z))
		var qs := v.size(); v.append(Vector3(v[q].x, -1.0, v[q].z))
		idx.append_array([p, q, ps, q, qs, ps, p, ps, q, q, ps, qs])
	var n := PackedVector3Array(); n.resize(v.size()); n.fill(Vector3.UP)
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## choisit les carrés à afficher autour de la caméra
func update_view(cam: Vector3) -> void:
	var c2 := Vector2(cam.x, cam.z)
	var hgt := maxf(0.0, cam.y - WD.h0(cam.x, cam.z))
	if c2.distance_to(last) < 4.0 and absf(hgt - _last_h) < 20.0: return
	last = c2; _last_h = hgt
	var want := {}
	_select(X0, X0, ROOT, 0, 0, 0, c2, hgt, want)
	for k in live.keys():
		if not want.has(k):
			var mi: MeshInstance3D = live[k]
			mi.visible = false; pool.append(mi); live.erase(k)
	for k in want:
		if live.has(k): continue
		var r: Array = want[k]
		var mi: MeshInstance3D
		if pool.is_empty():
			mi = MeshInstance3D.new(); mi.mesh = grid; mi.material_override = mat
			mi.custom_aabb = AABB(Vector3(0, -200.0, 0), Vector3(1, 2900.0, 1))
			add_child(mi)
		else:
			mi = pool.pop_back()
		var S: float = r[2]
		mi.transform = Transform3D(Basis.from_scale(Vector3(S, 1.0, S)), Vector3(r[0], 0.0, r[1]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if S <= 2048.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = true
		live[k] = mi

var _last_h := 0.0

func _select(x0: float, z0: float, S: float, lvl: int, i: int, j: int, c: Vector2, hgt: float, out: Dictionary) -> void:
	var dx := maxf(maxf(x0 - c.x, c.x - (x0 + S)), 0.0)
	var dz := maxf(maxf(z0 - c.y, c.y - (z0 + S)), 0.0)
	var dist := sqrt(dx * dx + dz * dz + hgt * hgt * 0.5)
	if S > LEAF and dist < split_k * S:
		var h := S * 0.5
		_select(x0, z0, h, lvl + 1, i * 2, j * 2, c, hgt, out)
		_select(x0 + h, z0, h, lvl + 1, i * 2 + 1, j * 2, c, hgt, out)
		_select(x0, z0 + h, h, lvl + 1, i * 2, j * 2 + 1, c, hgt, out)
		_select(x0 + h, z0 + h, h, lvl + 1, i * 2 + 1, j * 2 + 1, c, hgt, out)
	else:
		out[(lvl << 24) | (i << 12) | j] = [x0, z0, S]

## sol physique autour du joueur ; calculé dans un fil à part sauf après un grand saut
func update_physics(p: Vector3, now := false) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task) and not now: return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_apply(_pending, _pending_c)
	var c := Vector2(roundf(p.x / PSTEP) * PSTEP, roundf(p.z / PSTEP) * PSTEP)
	if c.distance_to(phys_center) < 20.0: return
	if now or c.distance_to(phys_center) > 50.0:
		_apply(_compute(c), c)
		return
	_pending_c = c
	_task = WorkerThreadPool.add_task(_compute_task)

func _compute_task() -> void:
	_pending = _compute(_pending_c)

func _compute(c: Vector2) -> PackedFloat32Array:
	var data := PackedFloat32Array(); data.resize(PH * PH)
	var o := 0
	var half := (PH - 1) / 2
	for j in PH:
		for i in PH:
			data[o] = WD.h0(c.x + (i - half) * PSTEP, c.y + (j - half) * PSTEP); o += 1
	return data

func _apply(data: PackedFloat32Array, c: Vector2) -> void:
	shape.map_data = data
	body.position = Vector3(c.x, 0.0, c.y)
	phys_center = c
