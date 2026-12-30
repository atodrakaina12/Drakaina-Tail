class_name Commerces extends Node
## Les commerces des villes (étape 16), placés comme dans la version 1.5 : épiciers (potions, éthers, plumes, vivres),
## armuriers (bâtons, tenues et bijoux du rang de la ville), aubergistes (une nuit : PV et PM au plus haut, la partie
## s'enregistre), cochers (voyage d'une ville à l'autre). Ils prennent la place d'un marchand ou d'un notable de la ville.

const VIVRES := {"potion": 50, "ether": 120, "hipot": 300, "hiether": 600, "plume": 300, "pain": 15, "eau": 10}
var jeu
var lieux := {}              # id -> {type, rang, n, hab, ville, pos}

func setup(j) -> void:
	jeu = j
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/quetes/quetes.json"))
	if not (d is Dictionary): return
	var H: Habitants = jeu.habitants
	for p in d.pnj:
		var ex: Dictionary = p.get("extra", {})
		var type := ""
		if ex.has("shop"): type = "objets"
		elif ex.has("gear"): type = "equipement"
		elif ex.has("inn"): type = "auberge"
		elif ex.has("coach"): type = "voyage"
		if type == "": continue
		var ville := String(p.get("ville", "")) if p.get("ville", null) is String else String(p.get("pres", ""))
		var v: Dictionary = jeu.quetes._ville(ville)
		if v.is_empty(): continue
		var k := float(v.r) / 32.0
		var but := Vector2(float(v.cx) + float(p.get("dx", 0.0)) * k, float(v.cz) + float(p.get("dz", 0.0)) * k)
		var best := ""; var bd := 1e18
		for hid in H.defs:
			var h: Dictionary = H.defs[hid]
			if String(h.get("ville", "")) != ville or h.has("chemin") or h.has("pnj") or h.has("commerce"): continue
			if not (String(h.get("r", "")) in ["marchand", "notable", "garde", "pretre"]): continue
			var dd := Vector2(float(h.x) - but.x, float(h.z) - but.y).length_squared()
			if dd < bd: bd = dd; best = hid
		var def: Dictionary
		if best != "":
			def = H.defs[best]
			def["n"] = String(p.n)
			def["look"] = jeu.quetes._look(p, def.get("look", {}))
		else:
			var pos: Vector3 = jeu.quetes._sol_libre(but.x, but.y, 30.0)
			def = {"id": "c_" + String(p.id), "n": String(p.n), "r": "marchand", "x": pos.x, "z": pos.z, "a": randf() * TAU, "ville": ville,
				"look": jeu.quetes._look(p, {}), "lignes": ["Bienvenue !"]}
			H.ajouter(def)
		var c := {"type": type, "rang": int(ex.get("gear", 1)), "n": String(p.n), "hab": String(def.id), "ville": ville,
			"pos": Vector3(float(def.x), WD.h(float(def.x), float(def.z)), float(def.z))}
		def["commerce"] = c
		lieux[String(p.id)] = c

## les villes où l'on peut aller en coche
func gares() -> Array:
	var out := []
	for id in lieux:
		var c: Dictionary = lieux[id]
		if String(c.type) == "voyage": out.append(c)
	return out

func prix_voyage(depuis: Vector3, c: Dictionary) -> int:
	return 20 + roundi(Vector2(depuis.x - (c.pos as Vector3).x, depuis.z - (c.pos as Vector3).z).length() / 1000.0 * 12.0)

func prix_auberge() -> int:
	return 20 + jeu.combat.heros.niveau * 2

## renvoie vrai si c'est un commerce (la boutique, l'auberge ou le coche s'ouvre)
func parler(h) -> bool:
	var c = h.def.get("commerce", null)
	if not (c is Dictionary): return false
	match String(c.type):
		"auberge":
			var prix := prix_auberge()
			jeu.quetes._dire(h, ["Bienvenue à l'auberge ! Une chambre pour la nuit, c'est %d joyaux. Tu te réveilleras en pleine forme." % prix],
				["Dormir", "Non merci"], func(choix: int): if choix == 0: _dormir(prix))
		_:
			jeu._parle_a = h; h.parle = true
			jeu.ouvrir_boutique(String(c.type), c)
	return true

func _dormir(prix: int) -> void:
	var H: Heros = jeu.combat.heros
	if H.joyaux < prix:
		jeu._toast("Tu n'as pas assez de joyaux (%d)." % prix); return
	H.joyaux -= prix
	H.pv = H.pv_max(); H.pm = H.pm_max()
	H.change.emit()
	jeu._fondu()
	if jeu.sky.hour > 18.0 or jeu.sky.hour < 6.0: jeu.sky.hour = 7.5
	jeu._sauver()
	jeu._toast("Tu as bien dormi : PV et PM au plus haut. La partie est enregistrée.")
	SonsMonde.ui("valider")
