extends Node3D
## essai rapide de la marque de guilde : godot --path . res://tools/essais/marque_test.tscn -- --place=ventre --couleur=#e6b340 --modele=fille
var args := {}
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var kv := a.substr(2).split("=", true, 1); args[kv[0]] = kv[1]
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.3, 0.3, 0.35)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.5)
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 20, 0); add_child(sun)
	if args.get("omni", "0") == "1":
		sun.visible = false
		var o := OmniLight3D.new(); o.position = Vector3(0.6, 1.4, 1.6); o.omni_range = 6; o.light_energy = 3.0; add_child(o)
	var a := Actor.new(); add_child(a)
	a.setup(args.get("modele", "fille"), args.get("coiffure", ""))
	if args.get("ressorts", "1") == "0" and a.secondary: a.secondary.process_mode = Node.PROCESS_MODE_DISABLED
	# --mat_essai=textures|params : modifie les matériaux des cheveux greffés (recherche d'un blocage du rendu)
	if args.has("mat_essai"):
		for mi in a.model.find_children("Coiffure_*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			for i in m.mesh.get_surface_count():
				var mt := m.get_active_material(i) as ShaderMaterial
				if mt == null: continue
				mt = mt.duplicate(); m.set_surface_override_material(i, mt)
				if args.mat_essai == "textures":
					for u in ["_BumpMap", "_SphereAdd", "_EmissionMap", "_RimTexture", "_OutlineWidthTexture", "_ReceiveShadowTexture", "_ShadingGradeTexture", "_UvAnimMaskTexture"]:
						mt.set_shader_parameter(u, null)
				elif args.mat_essai == "params":
					mt.set_shader_parameter("_ShadeToony", 0.35); mt.set_shader_parameter("_RimFresnelPower", 8.0); mt.set_shader_parameter("_RimLightingMix", 1.0)
					mt.set_shader_parameter("_EmissionColor", Color(0, 0, 0, 1)); mt.set_shader_parameter("_OutlineWidthMode", 1.0); mt.set_shader_parameter("_OutlineScaledMaxDistance", 99.0)
				elif args.mat_essai == "principale":
					var tex = mt.get_shader_parameter("_MainTex")
					for u in mt.shader.get_shader_uniform_list():
						if mt.get_shader_parameter(u.name) is Texture2D and u.name != "_MainTex" and u.name != "_ShadeTexture": mt.set_shader_parameter(u.name, null)
		print("essai matériaux : ", args.mat_essai)
	if args.has("cacher"):
		for mi in a.model.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			for i in m.mesh.get_surface_count():
				var mt := m.mesh.surface_get_material(i)
				if mt and mt.resource_name.contains(String(args.cacher)): m.visible = false; print("caché : ", m.name)
	var look := {"model": args.get("modele", "fille"), "marque": args.get("place", "ventre"), "marque_couleur": args.get("couleur", "#e6b340")}
	for k in ["peau", "haut", "details", "bas", "chaussures", "cheveux", "yeux"]:
		if args.has(k): look[k] = args[k]
	for k in Visage.TRAITS + ["yeux_taille", "regard", "sourcils", "bouche", "sourire"]:
		if args.has(k): look[k] = float(args[k])
	a.apply_look(look)
	# --teintes=CLOTH_02:#ff0000,CLOTH_03:#00ff00 : colore des matériaux précis (repérer qui est quoi)
	if args.has("teintes"):
		for paire in String(args.teintes).split(","):
			var kv := paire.split(":")
			for mi in a.model.find_children("*", "MeshInstance3D", true, false):
				var m: MeshInstance3D = mi
				for i in m.mesh.get_surface_count():
					var mat = m.get_active_material(i)
					if mat and mat.resource_name.contains(kv[0]):
						var d: ShaderMaterial = mat.duplicate()
						d.set_shader_parameter("_Color", Color(kv[1])); d.set_shader_parameter("_ShadeColor", Color(kv[1]) * 0.7)
						m.set_surface_override_material(i, d)
	# --pose=saut|chute|reception|nage|crawl : une pose du corps, vue de côté
	var pose := String(args.get("pose", ""))
	if pose != "":
		a.poses.saut = 1.0 if pose in ["saut", "chute"] else 0.0
		a.poses.vy = 4.0 if pose == "saut" else -8.0
		a.poses.reception = 1.0 if pose == "reception" else 0.0
		a.poses.nage = 1.0 if pose in ["nage", "crawl"] else 0.0
		a.poses.nage_v = 1.0 if pose == "crawl" else 0.0
		a.poses.t = float(args.get("t", "0.35"))
		a.air = a.poses.saut
		a.tree.set("parameters/ts/scale", 0.25 if a.air > 0.0 else 1.0)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 35
	for i in 8: await get_tree().process_frame
	var p := a.position_marque()
	var place: Array = Actor.PLACES_MARQUE.get(String(look.marque), [[], Vector3.ZERO, "devant"])
	var dir := Vector3(0, 0, 1)
	match String(place[2]):
		"derriere": dir = Vector3(0, 0, -1)
		"gauche": dir = Vector3(1, 0, 0)
		"haut": dir = Vector3(0, 1, 0.35).normalized()
	if args.get("visage", "0") == "1" or args.has("tete"):
		var hb := a.skel.find_bone("Head")
		p = a.skel.global_transform * a.skel.get_bone_global_pose(hb).origin + Vector3(0, 0.07, 0)
		dir = Vector3(0, 0, 1)
		if args.has("tete"):
			var ang := float(args.tete)
			dir = Vector3(sin(ang), 0.05, cos(ang)).normalized(); p.y -= 0.06
	if args.get("entier", "0") == "1":
		p = a.global_position + Vector3(0, 0.85, 0); dir = Vector3(0, 0.1, 1).normalized()
		if args.has("cote"): dir = Vector3(float(args.cote), 0.1, 1.0 - absf(float(args.cote))).normalized()
	cam.position = p + dir * float(args.get("dist", "0.7"))
	cam.look_at(p, Vector3.UP if absf(dir.y) < 0.9 else Vector3.FORWARD)
	for i in 6: await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(args.get("sortie", "/tmp/marque_test.png"))
	print("marque ", look.marque, " à ", p, " · ", a._mats_marque.size(), " matériaux")
	print("coiffure ", a.coiffure_id, " · maillages : ", a.model.find_children("Coiffure_*", "MeshInstance3D", true, false).size())
	for mi in a.model.find_children("*", "MeshInstance3D", true, false):
		var bb := (mi as MeshInstance3D).get_aabb()
		print("  ", mi.name, " visible ", (mi as MeshInstance3D).visible, " aabb y ", snappedf(bb.position.y, 0.01), " .. ", snappedf(bb.end.y, 0.01), " mesh-aabb y ", snappedf((mi as MeshInstance3D).mesh.get_aabb().position.y, 0.01))
	get_tree().quit()
