extends SceneTree
func _init() -> void:
	var m: Node = load("res://assets/chars/fille.vrm").instantiate()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var me: MeshInstance3D = mi
		if me.name != "Hair": continue
		var ma: ShaderMaterial = me.mesh.surface_get_material(0)
		print(ma.shader.resource_path)
		for p in ma.shader.get_shader_uniform_list():
			var v = ma.get_shader_parameter(p.name)
			if v is Texture2D or v is Color: print("  ", p.name, " = ", v)
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	print("animations du modèle : ", ap.get_animation_list())
	m.free()
	quit()
