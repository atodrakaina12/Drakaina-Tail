extends SceneTree
## Ce que chaque partie du jeu donne à dessiner autour du joueur (sans carte graphique : on compte les objets, leurs
## surfaces, les passes de contour, les triangles et ceux qui portent une ombre).  godot --headless --path . --script …
var main: Node
func _init() -> void:
	Sauvegarde.fichier = "user://essai_profil.json"; Sauvegarde.effacer(); _go()
func _tri(m: Mesh, i: int) -> int:
	if not (m is ArrayMesh): return 2
	var n := (m as ArrayMesh).surface_get_array_index_len(i); return (n if n > 0 else (m as ArrayMesh).surface_get_array_len(i)) / 3
func _compte(titre: String, q: int) -> void:
	main.regler_qualite(q); Reglages.preregler(q); Reglages.graphismes(main)
	for i in 120: await process_frame
	var o: Vector3 = main.player.global_position + Vector3(0, 2, 0); var t := {}
	for n: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree(): continue
		var g := String(main.get_path_to(n)).get_slice("/", 0); var d := n.global_position.distance_to(o)
		if n.visibility_range_end > 0.0 and d > n.visibility_range_end: continue
		if not t.has(g): t[g] = [0, 0, 0, 0, 0]
		var s := 0; var tr := 0; var nb := 1
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				s += 1; var m := mi.get_active_material(i)
				while m and m.next_pass: s += 1; m = m.next_pass
				tr += _tri(mi.mesh, i)
			if mi.skin: t[g][4] += 1
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
			var mm := (n as MultiMeshInstance3D).multimesh; nb = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			if nb == 0: continue
			for i in mm.mesh.get_surface_count(): s += 1; tr += _tri(mm.mesh, i) * nb
		else: s = 1
		t[g][0] += 1; t[g][1] += s; t[g][2] += tr
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: t[g][3] += s
	print("== %s, qualité %d     objets  dessins  triangles  ombres  animés" % [titre, q]); var T := [0, 0, 0, 0, 0]
	for g in t: for i in 5: T[i] += t[g][i]
	t["TOTAL"] = T
	for g in t: print("  %-16s %8d %8d %10d %7d %7d" % [g, t[g][0], t[g][1], t[g][2], t[g][3], t[g][4]])
	# temps réel d'une image, sans dessin
	var a := Time.get_ticks_usec()
	for i in 200: await process_frame
	print("  image sans dessin : %.2f ms ; nœuds %d, corps physiques actifs %d" % [(Time.get_ticks_usec() - a) / 200000.0, get_node_count(), Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])
func _go() -> void:
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); Compte.interdit = true; Reglages.essai = true
	while not main._pret: await process_frame
	main._nouvelle_partie()
	for i in 4: await process_frame
	main.creation.termine.emit(main.creation.perso())
	for i in 300: await process_frame
	Engine.max_fps = 0
	await _compte("devant la guilde", 0); await _compte("devant la guilde", 2)
	main.teleport(-4320.0, -120.0)
	for i in 200: await process_frame
	await _compte("au pont", 0)
	quit()
