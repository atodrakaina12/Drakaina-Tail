extends SceneTree
func _init():
	for p in ["fille", "homme", "v242", "v243"]:
		var sc: Node = load("res://assets/chars/%s.vrm" % p).instantiate()
		print("== ", p)
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = mi.mesh
			for i in m.get_surface_count():
				var mat = mi.get_active_material(i)
				var nm: String = mat.resource_name if mat else "nil"
				var extra := ""
				if mat is ShaderMaterial:
					var c = mat.get_shader_parameter("_Color")
					extra = " _Color=" + str(c) + " shade=" + str(mat.get_shader_parameter("_ShadeColor"))
				print("  ", mi.name, "#", i, " ", nm, " ", mat.get_class() if mat else "", extra)
		sc.free()
	quit()
