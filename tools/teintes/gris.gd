extends SceneTree
## Prépare les textures en gris des cheveux, des yeux et des vêtements (Fille, Garçon, coiffures) une fois pour toutes :
## godot --headless --path . --script res://tools/teintes/gris.gd
## Elles sont ensuite importées compressées (4 fois moins de mémoire que celles fabriquées en jouant) ;
## assets/teintes/teintes.json donne, pour chaque texture d'origine, l'image en gris et sa luminance.

func _init():
	var sources := []
	for m in ["fille", "homme"]:
		var inst: Node = (load(Actor.MODELS[m]) as PackedScene).instantiate()
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var mat = (mi as MeshInstance3D).mesh.surface_get_material(i)
				if mat is ShaderMaterial: sources.append(mat)
		inst.free()
	var kit: Coiffure = load("res://assets/coiffures/vita.res")
	if kit:
		kit.charger_textures()
		for am in kit.maillages:
			for i in am.get_surface_count():
				var mat = am.surface_get_material(i)
				if mat is ShaderMaterial: sources.append(mat)
	var out := {}
	var k := 0
	for mat in sources:
		var nm := String((mat as Material).resource_name).to_upper()
		# les rôles teints en gris : cheveux, sourcils, iris, vêtements (pas la peau)
		if not (nm.contains("_HAIR") or nm.contains("FACEBROW") or nm.contains("EYEIRIS") or nm.contains("CLOTH")): continue
		var t = (mat as ShaderMaterial).get_shader_parameter("_MainTex")
		if not (t is Texture2D) or out.has((t as Texture2D).resource_path) or (t as Texture2D).resource_path == "": continue
		var img: Image = (t as Texture2D).get_image()
		if img == null: continue
		var g := Actor.image_grise(img)
		var chemin := "res://assets/teintes/g%02d.png" % k
		(g[0] as Image).save_png(ProjectSettings.globalize_path(chemin))
		out[(t as Texture2D).resource_path] = [chemin, g[1]]
		print("  %s  %s  -> %s (lum %.2f)" % [nm, (g[0] as Image).get_size(), chemin, g[1]])
		k += 1
	var f := FileAccess.open("res://assets/teintes/teintes.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t")); f.close()
	print("textures en gris : %d" % k)
	quit()
