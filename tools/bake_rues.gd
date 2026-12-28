extends SceneTree
## Outil (hors jeu) : convertit rues.bin (tools/mkrues.py) en maillages Godot (rues.scn).
## godot --headless --path . --script tools/bake_rues.gd

func _init():
	var raw := FileAccess.get_file_as_bytes("res://assets/world/rues.bin")
	var n := raw.decode_u32(0); var off := 4
	var root := Node3D.new(); root.name = "Rues"
	var tris := 0
	for c in n:
		var layer := raw.decode_u32(off); var cx := raw.decode_float(off + 4); var cz := raw.decode_float(off + 8)
		var nv := raw.decode_u32(off + 12); var ni := raw.decode_u32(off + 16); off += 20
		var pos := raw.slice(off, off + nv * 12).to_float32_array(); off += nv * 12
		var sdw := raw.slice(off, off + nv * 8).to_float32_array(); off += nv * 8
		var gr := raw.slice(off, off + nv * 8).to_float32_array(); off += nv * 8
		var col := raw.slice(off, off + nv * 4); off += nv * 4
		var idx16 := raw.slice(off, off + ni * 2); off += ni * 2 + (2 if ni % 2 == 1 else 0)
		var v := PackedVector3Array(); v.resize(nv)
		var uv := PackedVector2Array(); uv.resize(nv)
		var uv2 := PackedVector2Array(); uv2.resize(nv)
		var cols := PackedColorArray(); cols.resize(nv)
		var nr := PackedVector3Array(); nr.resize(nv)
		for i in nv:
			v[i] = Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2])
			uv[i] = Vector2(sdw[i * 2], sdw[i * 2 + 1])
			uv2[i] = Vector2(gr[i * 2], gr[i * 2 + 1])
			cols[i] = Color8(col[i * 4], col[i * 4 + 1], col[i * 4 + 2], col[i * 4 + 3])
			nr[i] = Vector3.UP
		var idx := PackedInt32Array(); idx.resize(ni)
		for i in ni: idx[i] = idx16.decode_u16(i * 2)
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nr; arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_COLOR] = cols; arr[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new(); mi.name = "r%d" % c; mi.mesh = mesh
		mi.position = Vector3(cx, 0.0, cz)
		mi.set_meta("layer", layer)
		root.add_child(mi); mi.owner = root
		tris += ni / 3
	var ps := PackedScene.new(); ps.pack(root)
	var err := ResourceSaver.save(ps, "res://assets/world/rues.scn", ResourceSaver.FLAG_COMPRESS)
	print("rues : ", n, " morceaux, ", tris, " triangles -> ", err)
	quit()
