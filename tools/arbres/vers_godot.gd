extends SceneTree
## Convertit les maillages d'arbres (.bin de gen_arbres.py) en ressources Godot (.res).
## usage : godot --headless --path . --script res://tools/arbres/vers_godot.gd -- <dossier .bin>

func _init() -> void:
	var src := "/tmp/arbres_out"
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: src = a[0]
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "/arbres.json"))
	DirAccess.make_dir_recursive_absolute("res://assets/arbres")
	for v in meta.variantes:
		for l in 2:
			var path := "%s/%s_l%d.bin" % [src, v.nom, l]
			var m := _read(path)
			var dst := "res://assets/arbres/%s_l%d.res" % [v.nom, l]
			var err := ResourceSaver.save(m, dst, ResourceSaver.FLAG_COMPRESS)
			print("%s -> %s (%d)" % [path, dst, err])
	var f := FileAccess.open("res://assets/arbres/arbres.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, " "))
	f.close()
	quit()

func _read(path: String) -> ArrayMesh:
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f.get_buffer(4).get_string_from_ascii() == "ARB1")
	var ns := f.get_32()
	var mesh := ArrayMesh.new()
	for s in ns:
		var nv := f.get_32(); var ni := f.get_32()
		var pf := f.get_buffer(nv * 12).to_float32_array()
		var nf := f.get_buffer(nv * 12).to_float32_array()
		var uf := f.get_buffer(nv * 8).to_float32_array()
		var cb := f.get_buffer(nv * 4)
		var u2 := f.get_buffer(nv * 8).to_float32_array()
		var ib := f.get_buffer(ni * 4).to_int32_array()
		var P := PackedVector3Array(); P.resize(nv)
		var N := PackedVector3Array(); N.resize(nv)
		var U := PackedVector2Array(); U.resize(nv)
		var U2 := PackedVector2Array(); U2.resize(nv)
		var C := PackedColorArray(); C.resize(nv)
		for i in nv:
			P[i] = Vector3(pf[i * 3], pf[i * 3 + 1], pf[i * 3 + 2])
			N[i] = Vector3(nf[i * 3], nf[i * 3 + 1], nf[i * 3 + 2])
			U[i] = Vector2(uf[i * 2], uf[i * 2 + 1])
			U2[i] = Vector2(u2[i * 2], u2[i * 2 + 1])
			C[i] = Color(cb[i * 4] / 255.0, cb[i * 4 + 1] / 255.0, cb[i * 4 + 2] / 255.0, cb[i * 4 + 3] / 255.0)
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = P; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_TEX_UV] = U
		arr[Mesh.ARRAY_TEX_UV2] = U2; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_INDEX] = ib
		if s == 0:
			# écorce : tangentes pour la carte de relief
			var st := SurfaceTool.new()
			st.create_from_arrays(arr)
			st.generate_tangents()
			arr = st.commit_to_arrays()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
