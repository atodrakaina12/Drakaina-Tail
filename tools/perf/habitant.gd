extends SceneTree
func _init(): _go()
func _t(nom: String, c: Callable) -> void:
	var t := Time.get_ticks_usec(); c.call()
	print("  %-34s %.1f ms" % [nom, (Time.get_ticks_usec() - t) / 1000.0])
func _go():
	await process_frame
	for m in ["fille", "homme"]:
		var chauffe := Actor.new(); root.add_child(chauffe); chauffe.setup(m); chauffe.apply_look({"model": m})
		print("== ", m)
		var boite := []
		_t("instantiate", func(): boite.append(load(Actor.MODELS[m]).instantiate()))
		var n := Node3D.new(); root.add_child(n)
		_t("add_child (entre dans l'arbre)", func(): n.add_child(boite[0]))
		var sk: Skeleton3D = boite[0].find_children("*", "Skeleton3D", true, false)[0]
		_t("boite_crane", func(): Coiffure.boite_crane(boite[0], sk))
		for co in ["", "vita", "fille_mi"]:
			var a := Actor.new(); root.add_child(a)
			_t("setup coiffure « %s »" % co, func(): a.setup(m, co))
			_t("  re-_ready ressorts", func(): if a.secondary: a.secondary._ready())
			var lk := {"model": m, "haut": "#335588", "cheveux": "#aa5522", "peau": "#ddaa88"}
			_t("  apply_look couleurs", func(): a.apply_look(lk))
			var lk2 := lk.duplicate(); lk2["nez"] = 0.3
			_t("  apply_look visage", func(): a.apply_look(lk2))
			var b := Actor.new(); root.add_child(b)
			_t("  setup 2e", func(): b.setup(m, co))
			_t("    _build_tree 2", func(): b._build_tree())
	quit()
