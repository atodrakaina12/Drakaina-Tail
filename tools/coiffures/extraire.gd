extends SceneTree
## Extrait une coiffure d'un modèle VRoid et l'enregistre, ses textures en PNG à côté (importées par Godot) :
## godot --headless --path . --script res://tools/coiffures/extraire.gd -- <modèle.vrm> <nom> <préfixe> <sortie.res> [surfaces à laisser…]
## La Refonte s'en sert pour le carré court de Vita (modèle VRoid « ヴィータ », VRoid Project :
## utilisation, modification et redistribution autorisées, crédit non obligatoire). Le modèle source reste hors du jeu.

func _init():
	var a := OS.get_cmdline_user_args()
	if a.size() < 4:
		print("usage : <modèle.vrm> <nom> <préfixe> <sortie.res> [surfaces à laisser…]"); quit(1); return
	var inst: Node = (load(a[0]) as PackedScene).instantiate()
	var c := Coiffure.extraire(inst, a[1], a[2], PackedStringArray(a.slice(4)))
	var dossier := String(a[3]).get_basename()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dossier))
	var faites := {}
	for m in c.maillages.size():
		var am := c.maillages[m]
		for i in am.get_surface_count():
			var mat: Material = am.surface_get_material(i)
			if not (mat is ShaderMaterial): continue
			var d := (mat as ShaderMaterial).duplicate() as ShaderMaterial
			for u in d.shader.get_shader_uniform_list():
				var v = d.get_shader_parameter(u.name)
				if not (v is Texture2D): continue
				if not faites.has(v):
					var img: Image = (v as Texture2D).get_image()
					if img == null: continue
					img = img.duplicate()
					if img.is_compressed(): img.decompress()
					var chemin := "%s/t%d.png" % [dossier, faites.size()]
					img.save_png(ProjectSettings.globalize_path(chemin))
					faites[v] = chemin
				c.textures["%d/%d/%s" % [m, i, u.name]] = faites[v]
				d.set_shader_parameter(u.name, null)
			am.surface_set_material(i, d)
	var err := ResourceSaver.save(c, a[3], ResourceSaver.FLAG_COMPRESS)
	print("coiffure « %s » : %d maillages, %d os, %d ressorts, %d textures -> %s (%s)" % [c.nom, c.maillages.size(), c.os_noms.size(), c.ressorts.size(), faites.size(), a[3], error_string(err)])
	inst.free()
	quit()
