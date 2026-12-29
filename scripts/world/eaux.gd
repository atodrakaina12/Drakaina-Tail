class_name Eaux extends Node3D
## La mer (une grande nappe qui suit la caméra), les lacs (à leur niveau) et les rivières
## (des rubans posés sur leur lit), d'après eaux.bin préparé par tools/gen/cuire.py.

var sea: MeshInstance3D
var sea_mat: ShaderMaterial
var lake_mat: ShaderMaterial
var ice_mat: StandardMaterial3D
var river_mat: ShaderMaterial
var lakes := []      # [{niveau, centre}]
var lake_cells := {} # Vector2i (cases de 16 m) -> niveau du lac

func setup() -> void:
	var nrm: Texture2D = load("res://assets/tex/water_nrm.png")
	sea_mat = ShaderMaterial.new(); sea_mat.shader = load("res://shaders/ocean.gdshader")
	sea_mat.set_shader_parameter("nrm_tex", nrm)
	sea_mat.set_shader_parameter("foam_tex", load("res://assets/tex/foam.png"))
	var pm := PlaneMesh.new(); pm.size = Vector2(90000, 90000); pm.subdivide_width = 8; pm.subdivide_depth = 8
	sea = MeshInstance3D.new(); sea.name = "Mer"; sea.mesh = pm; sea.material_override = sea_mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	lake_mat = ShaderMaterial.new(); lake_mat.shader = load("res://shaders/ocean.gdshader")
	lake_mat.set_shader_parameter("nrm_tex", nrm)
	lake_mat.set_shader_parameter("foam_tex", load("res://assets/tex/foam.png"))
	lake_mat.set_shader_parameter("shallow", Color(0.16, 0.34, 0.33))
	lake_mat.set_shader_parameter("deep", Color(0.03, 0.09, 0.12))
	ice_mat = StandardMaterial3D.new()
	ice_mat.albedo_color = Color(0.80, 0.88, 0.93)
	ice_mat.roughness = 0.18
	ice_mat.normal_enabled = true; ice_mat.normal_texture = nrm; ice_mat.normal_scale = 0.25
	ice_mat.uv1_triplanar = true; ice_mat.uv1_world_triplanar = true; ice_mat.uv1_scale = Vector3(0.08, 0.08, 0.08)
	river_mat = ShaderMaterial.new(); river_mat.shader = load("res://shaders/riviere.gdshader")
	river_mat.set_shader_parameter("nrm_tex", nrm)
	_load()

func _load() -> void:
	var f := FileAccess.open("res://assets/monde/eaux.bin", FileAccess.READ)
	if f == null: return
	var magic := f.get_buffer(4).get_string_from_ascii()
	if magic != "EAU1": return
	var nl := f.get_32(); var nr := f.get_32()
	for k in nl:
		var lvl := f.get_float(); var cnt := f.get_32()
		var xs := f.get_buffer(cnt * 2); var ys := f.get_buffer(cnt * 2)
		_lake_mesh(lvl, xs, ys, cnt)
	for k in nr:
		var n := f.get_32()
		var pts := f.get_buffer(n * 16).to_float32_array()
		_river_mesh(pts, n)

## lac : un carré de 16 m par case sous l'eau (le rivage est là où le sol sort de l'eau)
func _lake_mesh(lvl: float, xs: PackedByteArray, ys: PackedByteArray, cnt: int) -> void:
	var v := PackedVector3Array(); var idx := PackedInt32Array()
	var c := Vector2.ZERO
	for i in cnt:
		var gx := xs.decode_u16(i * 2); var gy := ys.decode_u16(i * 2)
		var x0 := gx * 16.0 - WD.HALF; var z0 := gy * 16.0 - WD.HALF
		lake_cells[Vector2i(gx, gy)] = lvl
		var b := v.size()
		v.append_array([Vector3(x0, lvl, z0), Vector3(x0 + 16.0, lvl, z0), Vector3(x0, lvl, z0 + 16.0), Vector3(x0 + 16.0, lvl, z0 + 16.0)])
		idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
		c += Vector2(x0, z0)
	c /= maxf(1.0, cnt)
	var n := PackedVector3Array(); n.resize(v.size()); n.fill(Vector3.UP)
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.name = "Lac"
	# le lac Gelé (grand nord) est pris par la glace
	var frozen := c.y < -9000.0 and lvl > 60.0
	mi.material_override = ice_mat if frozen else lake_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if frozen:
		var body := StaticBody3D.new(); var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		var faces := PackedVector3Array()
		for i in idx: faces.append(v[i])
		sh.set_faces(faces); cs.shape = sh; body.add_child(cs); add_child(body)
	lakes.append({"niveau": lvl, "centre": c, "gele": frozen})

## rivière : ruban de part et d'autre du tracé, un peu plus large que le lit
func _river_mesh(p: PackedFloat32Array, n: int) -> void:
	if n < 2: return
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var col := PackedColorArray(); var idx := PackedInt32Array()
	var along := 0.0
	for k in n:
		var x := p[k * 4]; var z := p[k * 4 + 1]; var y := p[k * 4 + 2]; var w := p[k * 4 + 3]
		var ka := maxi(k - 2, 0); var kb := mini(k + 2, n - 1)
		var d := Vector2(p[kb * 4] - p[ka * 4], p[kb * 4 + 1] - p[ka * 4 + 1]).normalized()
		var side := Vector2(-d.y, d.x)
		if k > 0: along += Vector2(x - p[(k - 1) * 4], z - p[(k - 1) * 4 + 1]).length()
		var slope := 0.0
		if kb > ka: slope = (p[ka * 4 + 2] - p[kb * 4 + 2]) / maxf(1.0, Vector2(p[kb * 4] - p[ka * 4], p[kb * 4 + 1] - p[ka * 4 + 1]).length())
		var spd := clampf(0.35 + slope * 60.0, 0.3, 3.5)
		var half := w * 0.5 + 3.0
		v.append(Vector3(x + side.x * half, y + 0.04, z + side.y * half))
		v.append(Vector3(x - side.x * half, y + 0.04, z - side.y * half))
		uv.append(Vector2(0.0, along)); uv.append(Vector2(1.0, along))
		var c := Color((w + 6.0) / 100.0, spd / 4.0, 0.0)
		col.append(c); col.append(c)
		# cascade (chute de plus de 1,5 m en quelques mètres) : on coupe le ruban plutôt que de dresser un mur d'eau
		if k > 0 and absf(y - p[(k - 1) * 4 + 2]) < 1.5:
			var b := k * 2
			idx.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
	var nn := PackedVector3Array(); nn.resize(v.size()); nn.fill(Vector3.UP)
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_COLOR] = col; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.name = "Riviere"; mi.material_override = river_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func follow(cam: Vector3) -> void:
	if sea:
		sea.position = Vector3(snappedf(cam.x, 64.0), WD.SEA, snappedf(cam.z, 64.0))

## niveau de l'eau sous un point (mer ou lac), -1000 s'il n'y en a pas
func water_level(x: float, z: float) -> float:
	var g := WD.h0(x, z)
	if g < WD.SEA: return WD.SEA
	var k := Vector2i(floori((x + WD.HALF) / 16.0), floori((z + WD.HALF) / 16.0))
	if lake_cells.has(k) and g < float(lake_cells[k]) - 0.2: return float(lake_cells[k])
	return -1000.0
