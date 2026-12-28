extends SceneTree
func pt(n, d=0):
	var s = "  ".repeat(d) + n.name + " <" + n.get_class() + ">"
	if n.get_script(): s += " [" + str(n.get_script().resource_path.get_file()) + "]"
	if n is MeshInstance3D: s += " surf=" + str(n.mesh.get_surface_count()) + " mat0=" + str(n.mesh.surface_get_material(0).get_class() if n.mesh.surface_get_material(0) else "nil")
	print(s)
	if d < 4:
		for c in n.get_children(): pt(c, d+1)
func _init():
	for p in ["res://assets/chars/fille.vrm", "res://assets/anims/Xbot.glb"]:
		var sc = load(p).instantiate()
		pt(sc)
		var sk = sc.find_children("*", "Skeleton3D", true, false)
		for k in sk:
			var names = []
			for i in k.get_bone_count(): names.append(k.get_bone_name(i))
			print("BONES(", k.get_bone_count(), "): ", ", ".join(names.slice(0, 60)))
			print("hips rest: ", k.get_bone_global_rest(k.find_bone("Hips")))
			var la = k.find_bone("LeftUpperArm"); if la < 0: la = k.find_bone("mixamorig_LeftArm")
			print("leftarm global rest: ", k.get_bone_global_rest(la) if la>=0 else "none")
		var ap = sc.find_children("*", "AnimationPlayer", true, false)
		for a in ap: print("ANIMS: ", a.get_animation_list())
		if ap.size()>0 and ap[0].get_animation_list().size()>0:
			var an = ap[0].get_animation(ap[0].get_animation_list()[min(6,ap[0].get_animation_list().size()-1)])
			print("len ", an.length, " tracks ", an.get_track_count(), " t0 ", an.track_get_path(0), " type ", an.track_get_type(0), " t1 ", an.track_get_path(1), an.track_get_type(1))
	quit()
