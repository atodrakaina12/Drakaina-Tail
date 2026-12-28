class_name Terrain
## Construit le sol (morceaux de 64 m), sa collision et le fleuve.

const CH := 32  # cases par morceau (64 m)

static func tex(n: String) -> Texture2D:
	return load("res://assets/tex/%s.png" % n)

static func build(parent: Node3D, g: Gen) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("mask_tex", ImageTexture.create_from_image(g.mask))
	mat.set_shader_parameter("macro_tex", tex("clouds"))
	for n in ["grass", "dirt", "sand", "rock"]:
		mat.set_shader_parameter(n + "_alb", tex(n + "_alb"))
		mat.set_shader_parameter(n + "_nrm", tex(n + "_nrm"))
	mat.set_shader_parameter("cob_alb", tex("cobble_alb"))
	mat.set_shader_parameter("cob_nrm", tex("cobble_nrm"))
	mat.set_shader_parameter("cob_orm", tex("cobble_orm"))
	var root := Node3D.new(); root.name = "Sol"; parent.add_child(root)
	var N: int = Gen.N
	var R: float = Gen.RES
	var Hh: PackedFloat32Array = g.H
	# normales lissées
	var nrm := PackedVector3Array(); nrm.resize(N * N)
	for j in N:
		for i in N:
			var l := Hh[j * N + maxi(i - 1, 0)]; var r := Hh[j * N + mini(i + 1, N - 1)]
			var u := Hh[maxi(j - 1, 0) * N + i]; var d := Hh[mini(j + 1, N - 1) * N + i]
			nrm[j * N + i] = Vector3(l - r, 2.0 * R, u - d).normalized()
	var nc := (N - 1) / CH
	for cj in nc:
		for ci in nc:
			var verts := PackedVector3Array(); var norms := PackedVector3Array(); var idx := PackedInt32Array()
			for j in CH + 1:
				for i in CH + 1:
					var gi := ci * CH + i; var gj := cj * CH + j
					verts.append(Vector3(-Gen.HALF + gi * R, Hh[gj * N + gi], -Gen.HALF + gj * R))
					norms.append(nrm[gj * N + gi])
			for j in CH:
				for i in CH:
					var a := j * (CH + 1) + i
					idx.append_array([a, a + 1, a + CH + 1, a + 1, a + CH + 2, a + CH + 1])
			var arr := []; arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = verts; arr[Mesh.ARRAY_NORMAL] = norms; arr[Mesh.ARRAY_INDEX] = idx
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(0, mat)
			var mi := MeshInstance3D.new(); mi.mesh = m; mi.name = "s%d_%d" % [ci, cj]
			root.add_child(mi)
	# collision : une seule carte de hauteurs
	var body := StaticBody3D.new(); body.name = "SolPhysique"
	var cs := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = N; hm.map_depth = N; hm.map_data = Hh
	cs.shape = hm
	cs.scale = Vector3(R, 1.0, R)
	body.add_child(cs)
	parent.add_child(body)

## Fleuve : un ruban qui suit son lit, avec les UV dans le sens du courant.
static func build_water(parent: Node3D, g: Gen) -> MeshInstance3D:
	var verts := PackedVector3Array(); var uvs := PackedVector2Array(); var norms := PackedVector3Array(); var idx := PackedInt32Array()
	var z := -Gen.HALF - 10.0
	var dist := 0.0
	var prev := Vector2(Gen.river_x(z), z)
	var row := 0
	var LAT := 8
	while z <= Gen.HALF + 10.0:
		var cx := Gen.river_x(z)
		var w: float = g.river_w(z) + 11.0
		var dir := Gen.river_dir(z)
		var side := Vector2(dir.y, -dir.x)
		var c := Vector2(cx, z)
		dist += c.distance_to(prev); prev = c
		for k in LAT + 1:
			var t := float(k) / LAT * 2.0 - 1.0
			var p := c + side * t * w
			verts.append(Vector3(p.x, 0.0, p.y)); norms.append(Vector3.UP)
			uvs.append(Vector2(t * w / 12.0, dist))
		if row > 0:
			var b0 := (row - 1) * (LAT + 1); var b1 := row * (LAT + 1)
			for k in LAT:
				idx.append_array([b0 + k, b0 + k + 1, b1 + k, b0 + k + 1, b1 + k + 1, b1 + k])
		row += 1
		z += 3.0
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts; arr[Mesh.ARRAY_NORMAL] = norms; arr[Mesh.ARRAY_TEX_UV] = uvs; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/water.gdshader")
	mat.set_shader_parameter("nrm_tex", tex("water_nrm"))
	mat.set_shader_parameter("foam_tex", tex("foam"))
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.name = "Fleuve"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
