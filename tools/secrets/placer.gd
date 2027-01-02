extends SceneTree
## Choisit la place des lieux secrets : au pied d'une pente (la bouche de grotte sort du relief), loin des routes, des
## villes et de l'eau.   godot --headless --path . --script res://tools/secrets/placer.gd
const L := [["magnolia", "jardin"], ["hargeon", "pirate"], ["onibus", "cristal"], ["oak", "biblio"], ["shirotsume", "roi"], ["hosenka", "feu"], ["era", "lune"], ["crocus", "dragon"], ["acalypha", "biblio"], ["margaret", "jardin"],
	["sabre", "cristal"], ["givrelune", "glace"], ["portbanquise", "glace"], ["neves", "lune"], ["sablor", "roi"], ["kharzem", "dragon"], ["forgerons", "feu"], ["portcorail", "pirate"], ["edocite", "lune"], ["galuna", "cristal"]]
const NOMS := ["Le jardin qui ne dort jamais", "La crique de Barbe-d'Algue", "La grotte aux mille éclats", "Les archives noyées", "Le roi sans nom", "La forge de Hosenkaï", "Le puits de lune", "L'or de Crocéa", "La bibliothèque sous le lac", "Le verger des fées",
	"Les orgues de cristal", "Le palais de givre", "Le trône de glace", "Le miroir des neiges", "Le tombeau des dunes", "Le dragon du désert", "Le cœur du volcan", "La cale du Corail", "La lune d'Edoria", "Les larmes de Galunéa"]
const TRESORS := ["coeur_jardin", "ecaille_mer", "anneau_prisme", "robe_archives", "sceau_roi", "sceptre_braise", "larme_lune", "manteau_dragon", "oeil_savoir", "charme_fees", "baton_cristal", "cape_givre", "couronne_givre", "miroir_neige", "masque_dunes", "griffe_dragon", "armure_lave", "trident_corail", "sceptre_lune", "armure_prisme"]
func _init() -> void:
	WD.load_all()
	var villes := Villes.new(); var out := []; var rng := RandomNumberGenerator.new()
	for i in L.size():
		var v := WD.lieu(L[i][0]); rng.seed = 700 + i; var best := []; var bs := -1e9
		for k in 9000:
			var a := rng.randf() * TAU; var d := rng.randf_range(420.0, 1500.0)
			var x := float(v.x) + cos(a) * d; var z := float(v.z) + sin(a) * d; var y := WD.h0(x, z)
			if y < 3.0: continue
			var n := WD.normal(x, z); if n.y > 0.93 or n.y < 0.72: continue
			var f := Vector3(n.x, 0, n.z).normalized()                       # vers le bas de la pente : l'ouverture
			var av := Vector3(x, 0, z) + f * 3.0; var h1 := WD.h0(av.x, av.z); var av2 := Vector3(x, 0, z) + f * 7.0; var h2 := WD.h0(av2.x, av2.z)
			if y - h1 > 1.1 or absf(h1 - h2) > 1.6: continue                 # un replat devant
			var m := WD.h0(x - f.x * 5.0, z - f.z * 5.0) - y; if m < 1.3: continue
			var lib := true
			for q in 16: if WD.route_at(x + cos(q * TAU / 16) * 30.0, z + sin(q * TAU / 16) * 30.0).w > 0.5 or WD.h0(x + cos(q * TAU / 16) * 30.0, z + sin(q * TAU / 16) * 30.0) < 1.0: lib = false; break
			if not lib: continue
			for w in WD.lieux: if Vector2(float(w.x) - x, float(w.z) - z).length() < 380.0: lib = false
			for o in out: if Vector2(float(o.x) - x, float(o.z) - z).length() < 900.0: lib = false
			if not lib: continue
			var s := minf(m, 4.0) - (y - h1) * 1.5 - absf(h1 - h2) * 0.6 - d * 0.0006
			if s > bs: bs = s; best = [x, z, (y + h1) * 0.5, atan2(f.x, f.z)]
		if best.is_empty(): print("RIEN près de ", L[i][0]); continue
		var r := WD.region_at(best[0], best[1]); var lv := String(r.get("lv", "1")).split("-")
		out.append({"id": "sec_%s" % L[i][0], "nom": NOMS[i], "theme": L[i][1], "x": snappedf(best[0], 0.01), "y": snappedf(best[2], 0.01), "z": snappedf(best[1], 0.01), "a": snappedf(best[3], 0.001), "niv": int(lv[lv.size() - 1]), "tresor": TRESORS[i], "pres": String(v.n)})
		print(out[-1], " ", snappedf(bs, 0.01))
	var fi := FileAccess.open("res://assets/secrets/lieux.json", FileAccess.WRITE); fi.store_string(JSON.stringify({"lieux": out}, " ")); fi.close()
	villes.free(); quit()
