extends SceneTree
## taille réelle (au repos) : sommets déformés par le squelette, dans le repère de la scène
func _init():
	var out := {}
	for f in DirAccess.get_files_at("res://assets/monstres"):
		if not f.ends_with(".glb"): continue
		var sc: Node3D = load("res://assets/monstres/" + f).instantiate()
		var mn := Vector3(1e9, 1e9, 1e9); var mx := -mn
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			var sk: Skeleton3D = m.get_node_or_null(m.skeleton) as Skeleton3D
			var skin := m.skin
			for s in m.mesh.get_surface_count():
				var arr := m.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var bo = arr[Mesh.ARRAY_BONES]; var we = arr[Mesh.ARRAY_WEIGHTS]
				var nb := 4
				if bo != null and (bo as PackedInt32Array).size() >= v.size() * 8: nb = 8
				for i in range(0, v.size(), 3):
					var p := Vector3.ZERO
					if sk and skin and bo != null:
						for k in nb:
							var w: float = we[i * nb + k]
							if w <= 0.0: continue
							var bi: int = bo[i * nb + k]
							var bone := skin.get_bind_bone(bi)
							if bone < 0: bone = sk.find_bone(skin.get_bind_name(bi))
							p += w * (sk.get_bone_global_rest(bone) * skin.get_bind_pose(bi) * v[i])
						p = Retarget.node_to_root(sk) * p
					else: p = Retarget.node_to_root(m) * v[i]
					mn = mn.min(p); mx = mx.max(p)
		out[f.get_basename()] = [snappedf(mn.y, 0.01), snappedf(mx.y, 0.01), snappedf(mx.x - mn.x, 0.01), snappedf(mn.z, 0.01), snappedf(mx.z, 0.01)]
		print("%-22s y %.2f..%.2f  larg %.2f  z %.2f..%.2f" % [f, mn.y, mx.y, mx.x - mn.x, mn.z, mx.z])
		sc.free()
	quit()
