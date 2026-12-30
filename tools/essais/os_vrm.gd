extends SceneTree
## essai : noms des os, formes (blend shapes) et matériaux des modèles VRM, tels que Godot les importe
func _init() -> void:
	for f in ["res://assets/chars/fille.vrm", "res://assets/chars/homme.vrm", "res://assets/chars/v243.vrm", "res://assets/chars/v242.vrm"]:
		var m: Node = load(f).instantiate()
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var noms := []
		for i in sk.get_bone_count(): noms.append(sk.get_bone_name(i))
		print(f, " : ", sk.get_bone_count(), " os")
		print("  ", ", ".join(noms.slice(0, 60)))
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var me: MeshInstance3D = mi
			var bs := []
			for k in me.mesh.get_blend_shape_count(): bs.append(me.mesh.get_blend_shape_name(k))
			var mats := []
			for k in me.mesh.get_surface_count():
				var ma := me.mesh.surface_get_material(k)
				mats.append((ma.resource_name if ma else "-") + "[" + (ma.get_class() if ma else "") + "]")
			print("  maillage ", me.name, " : formes ", bs.size(), " ", ", ".join(bs.slice(0, 8)), " · matériaux ", ", ".join(mats))
		var rest := sk.get_bone_global_rest(sk.find_bone("Head"))
		print("  tête (repos) : ", rest.origin, " · base : ", rest.basis.get_euler())
		m.free()
	quit()
