class_name TerrainLOD extends Node3D
## Relief de tout le monde : une même petite grille posée en carrés de plus en plus grands
## avec la distance (4 m par cellule près du joueur, 1 km au loin), déformée sur la carte des hauteurs.

const N := 32
const LEAF := 128.0
const ROOT := 32768.0
var split_k := 2.0
var mat: ShaderMaterial
var grid: ArrayMesh
var live := {}          # clé -> MeshInstance3D
var pool := []
var last := Vector2(1e9, 1e9)
var body: StaticBody3D
var shape: HeightMapShape3D
var phys_center := Vector2i(-99999, -99999)

func _tex(n: String) -> Texture2D:
	return load("res://assets/tex/%s.png" % n)

func setup(quality: int) -> void:
	split_k = [1.5, 1.8, 2.2, 2.6][clampi(quality, 0, 3)]
	var img := Image.create_from_data(WD.W, WD.H, false, Image.FORMAT_R16, WD.relief)
	var hmap := ImageTexture.create_from_image(img)
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/sol.gdshader")
	mat.set_shader_parameter("hmap", hmap)
	mat.set_shader_parameter("col_map", load("res://assets/world/sol_couleur.png"))
	mat.set_shader_parameter("type_map", load("res://assets/world/sol_type.png"))
	mat.set_shader_parameter("macro_tex", _tex("clouds"))
	for k in [["grass", "grass"], ["dirt", "dirt"], ["sand", "sand"], ["rock", "rock"], ["cob", "cobble"]]:
		mat.set_shader_parameter(k[0] + "_alb", _tex(k[1] + "_alb"))
		mat.set_shader_parameter(k[0] + "_nrm", _tex(k[1] + "_nrm"))
	mat.set_shader_parameter("split_k", split_k)
	mat.set_shader_parameter("grid_n", float(N))
	mat.set_shader_parameter("sea", WD.SEA)
	grid = _make_grid()
	# sol physique autour du joueur
	body = StaticBody3D.new(); body.name = "SolPhysique"; add_child(body)
	var cs := CollisionShape3D.new()
	shape = HeightMapShape3D.new(); shape.map_width = 65; shape.map_depth = 65
	cs.shape = shape; cs.scale = Vector3(WD.STEP, 1.0, WD.STEP)
	body.add_child(cs)

func set_quality(q: int) -> void:
	split_k = [1.5, 1.8, 2.2, 2.6][clampi(q, 0, 3)]
	mat.set_shader_parameter("split_k", split_k)
	last = Vector2(1e9, 1e9)

## grille unitaire (N × N cellules) + jupe sur le pourtour pour masquer les raccords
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
	if c2.distance_to(last) < 6.0: return
	last = c2
	var want := {}
	_select(WD.X0, WD.Z0, ROOT, 0, 0, 0, c2, want)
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
			mi.custom_aabb = AABB(Vector3(0, -90.0, 0), Vector3(1, 400.0, 1))
			add_child(mi)
		else:
			mi = pool.pop_back()
		var S: float = r[2]
		mi.transform = Transform3D(Basis.from_scale(Vector3(S, 1.0, S)), Vector3(r[0], 0.0, r[1]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if S <= 1024.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = true
		live[k] = mi

func _select(x0: float, z0: float, S: float, lvl: int, i: int, j: int, c: Vector2, out: Dictionary) -> void:
	if x0 > WD.X0 + WD.W * WD.STEP or z0 > WD.Z0 + WD.H * WD.STEP: return
	var dx := maxf(maxf(x0 - c.x, c.x - (x0 + S)), 0.0)
	var dz := maxf(maxf(z0 - c.y, c.y - (z0 + S)), 0.0)
	var dist := sqrt(dx * dx + dz * dz)
	if S > LEAF and dist < split_k * S:
		var h := S * 0.5
		_select(x0, z0, h, lvl + 1, i * 2, j * 2, c, out)
		_select(x0 + h, z0, h, lvl + 1, i * 2 + 1, j * 2, c, out)
		_select(x0, z0 + h, h, lvl + 1, i * 2, j * 2 + 1, c, out)
		_select(x0 + h, z0 + h, h, lvl + 1, i * 2 + 1, j * 2 + 1, c, out)
	else:
		out[(lvl << 24) | (i << 12) | j] = [x0, z0, S]

## sol physique (65 × 65 points tous les 4 m) recentré quand le joueur s'éloigne
func update_physics(p: Vector3) -> void:
	var ci := int(round((p.x - WD.X0) / WD.STEP)); var cj := int(round((p.z - WD.Z0) / WD.STEP))
	if absi(ci - phys_center.x) < 12 and absi(cj - phys_center.y) < 12: return
	phys_center = Vector2i(ci, cj)
	var data := PackedFloat32Array(); data.resize(65 * 65)
	var o := 0
	for j in 65:
		for i in 65:
			data[o] = WD.hs(ci - 32 + i, cj - 32 + j); o += 1
	shape.map_data = data
	body.position = Vector3(WD.X0 + ci * WD.STEP, 0.0, WD.Z0 + cj * WD.STEP)
