class_name Quetes extends Node
## Les quêtes (étape 15), reprises de la version 1.5 (assets/quetes/quetes.json, fait par tools/quetes/exporter.mjs) :
## l'histoire de Drakaina Tail (19 quêtes principales en 10 chapitres) et 46 quêtes secondaires. Étapes : battre des
## monstres dans une région, vaincre un gardien (dehors ou au fond d'un donjon), parler à quelqu'un, aller quelque part,
## trouver des éclats de lacrima. Ceux qui proposent une quête portent un « ! » doré, ceux qu'on doit revoir un « ? ».
## J ouvre le journal ; la quête suivie s'affiche en haut à droite, avec une colonne de lumière là où aller.

signal change

const DESTINATIONS := {"galuna": "galuna", "tenro": "camptenro", "akane": "akane", "hargeon": "hargeon", "edolas": "edovillage", "main": "magnolia"}
const FEMININ := ["ière", "euse", "ienne", "Réceptionniste", "Gardienne", "Marchande", "Archéologue", "Fleuriste", "Lisa", "Célia", "Sora",
	"Mina", "Iris", "Nadia", "Lila", "Elsa", "Rose", "Margot", "Dame", "Prêtresse", "Cheffe", "Directrice", "Gérante", "Postière"]

var jeu
var Q := {}
var pnj := {}                # id -> {n, pos, hab, extra, ville}
var gardiens := {}
var zones := {}
var eclats: Array = []       # Vector3 (y = sol)
var etat := {}               # quête -> {"e": étape, "n": compteur}
var faites := {}
var suivie := ""
var eclats_pris := {}
var compagnons: Array = []
var boss := {}               # quête -> Monstre
var donjon_de := {}          # gardien de la 1.5 -> id du donjon où il attend
var portails := {}           # id -> Node3D
var colonne: MeshInstance3D
var _t := 0.0
var _fin_cb: Callable
var _choix := 0
var _eclats_n := {}
var _portail_t := 0.0

func setup(j) -> void:
	jeu = j
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/quetes/quetes.json"))
	if not (d is Dictionary): return
	Q = d.quetes; gardiens = d.gardiens; zones = d.zones
	for e in d.eclats:
		if e is Dictionary:
			var p := _sol_libre(float(e.x), float(e.z), 60.0)
			eclats.append(p)
	var utiles := {}
	for id in Q:
		utiles[String(Q[id].g)] = true
		for s in Q[id].steps:
			if String(s.k) == "talk": utiles[String(s.npc)] = true
	for p in d.pnj:
		if utiles.has(String(p.id)) or (p.extra as Dictionary).has("portal"): _placer_pnj(p)
	for b in gardiens:
		var g: Dictionary = gardiens[b]
		var best := ""; var bd := 460.0
		for e in jeu.sites.entrees:
			var s: Vector3 = e.sortie
			var dd := Vector2(s.x - float(g.get("x", 0.0)), s.z - float(g.get("z", 0.0))).length()
			if dd < bd: bd = dd; best = String((e.def as Dictionary).get("id", ""))
		if best != "": donjon_de[b] = best
	jeu.dialogue.choisi.connect(func(c: int): _choix = c)
	jeu.dialogue.fini.connect(_dialogue_fini)
	colonne = _faire_colonne()

# ---------------------------------------------------------------- placement des personnages
func _placer_pnj(p: Dictionary) -> void:
	var H: Habitants = jeu.habitants
	var id := String(p.id)
	var ex: Dictionary = p.get("extra", {})
	if ex.has("portal"):
		pnj[id] = {"n": String(p.n), "pos": _sol_libre(float(p.get("x", 0.0)), float(p.get("z", 0.0)), 40.0), "hab": "", "extra": ex, "ville": ""}
		return
	var def := {}
	var ville = p.get("ville", null)
	if id in ["recept", "doyen"]:
		var g: Array = jeu._depart_guilde()
		var n: Vector3 = g[1]
		var cote := Vector3(n.z, 0, -n.x)
		var pos: Vector3 = (g[0] as Vector3) + n * 9.0 + cote * (2.4 if id == "recept" else -2.4)
		def = _nouveau(p, pos, atan2(-n.x, -n.z), "magnolia")
	elif ville is String and _ville(String(ville)).size() > 0:
		var v := _ville(String(ville))
		var k := float(v.r) / 32.0
		var but := Vector2(float(v.cx) + float(p.dx) * k, float(v.cz) + float(p.dz) * k)
		var best := ""; var bd := 1e18
		for hid in H.defs:
			var h: Dictionary = H.defs[hid]
			if String(h.get("ville", "")) != String(ville) or h.has("chemin") or h.has("pnj"): continue
			if not (String(h.get("r", "")) in ["notable", "guilde", "marchand", "garde", "pretre", "mage"]): continue
			var dd := Vector2(float(h.x) - but.x, float(h.z) - but.y).length_squared()
			if dd < bd: bd = dd; best = hid
		if best != "":
			def = H.defs[best]
			def["pnj"] = id; def["n"] = String(p.n)
			def["look"] = _look(p, def.get("look", {}))
			if ex.has("say"): def["lignes"] = ex.say
		else:
			def = _nouveau(p, _sol_libre(but.x, but.y, 30.0), randf() * TAU, String(ville))
	else:
		def = _nouveau(p, _sol_libre(float(p.get("x", 0.0)), float(p.get("z", 0.0)), 60.0), randf() * TAU, String(p.get("pres", "")))
	pnj[id] = {"n": String(p.n), "pos": Vector3(float(def.x), WD.h(float(def.x), float(def.z)), float(def.z)), "hab": String(def.id), "extra": ex, "ville": String(def.get("ville", ""))}

func _ville(id: String) -> Dictionary:
	for v in jeu.villes.resume:
		if String(v.id) == id: return v
	return {}

func _nouveau(p: Dictionary, pos: Vector3, a: float, ville: String) -> Dictionary:
	var ex: Dictionary = p.get("extra", {})
	var lignes: Array = ex.get("say", ["Bonjour, mage de Drakaina Tail !", "Belle journée, n'est-ce pas ?"])
	var def := {"id": "q_" + String(p.id), "n": String(p.n), "r": "notable", "x": pos.x, "z": pos.z, "a": a, "ville": ville,
		"look": _look(p, {}), "lignes": lignes, "pnj": String(p.id)}
	jeu.habitants.ajouter(def)
	return def

## l'apparence : les couleurs de la 1.5 (robe, doublure, cheveux) sur un habitant de la Refonte
func _look(p: Dictionary, base: Dictionary) -> Dictionary:
	var l := base.duplicate()
	var n := String(p.n)
	if not l.has("model"):
		var f := false
		for m in FEMININ: if n.contains(m): f = true
		l["model"] = "fille" if f else "homme"
		var h := hash(String(p.id))
		l["peau"] = ["#fbe0cc", "#f3d1b3", "#e6bd9a", "#d6a684", "#c08a68", "#8d5a3c", "#563424"][absi(h) % 7]
		l["yeux"] = ["#5c3a1e", "#3a66d8", "#2f8f4a", "#8c8c94", "#141417"][absi(h / 7) % 5]
		l["taille"] = 0.82 if (p.get("extra", {}) as Dictionary).has("small") else 1.0
	var c = p.get("look", null)
	if c is Dictionary:
		if c.has("robe"): l["haut"] = String(c.robe)
		if c.has("robe2"): l["details"] = String(c.robe2); l["bas"] = String(c.robe2)
		if c.has("hair"): l["cheveux"] = String(c.hair)
	return l

## un endroit sec et libre près de (x, z), hors des troncs
func _sol_libre(x: float, z: float, rmax: float) -> Vector3:
	for r in range(0, int(rmax) + 1, 3):
		for k in (1 if r == 0 else 12):
			var a := float(k) * TAU / 12.0
			var px := x + cos(a) * r; var pz := z + sin(a) * r
			if not jeu._wet(px, pz) and Foret.libre(px, pz, 0.8): return Vector3(px, WD.h(px, pz), pz)
	return Vector3(x, WD.h(x, z), z)

# ---------------------------------------------------------------- état des quêtes
func actives() -> Array:
	var a := etat.keys()
	a.sort_custom(func(x, y): return int(Q[x].get("main", 0)) > int(Q[y].get("main", 0)))
	return a

func etape(qid: String) -> Dictionary:
	if not etat.has(qid): return {}
	var st: Array = Q[qid].steps
	var e := int(etat[qid].e)
	return st[e] if e < st.size() else {}

func disponible(qid: String) -> bool:
	if faites.has(qid) or etat.has(qid): return false
	for r in Q[qid].get("req", []):
		if not faites.has(String(r)): return false
	return true

## la prochaine quête principale à prendre (et qui la donne)
func prochaine_principale() -> String:
	var best := ""; var bc := 999
	for qid in Q:
		if int(Q[qid].get("main", 0)) == 1 and disponible(qid) and int(Q[qid].ch) < bc:
			bc = int(Q[qid].ch); best = qid
	return best

func objectif(qid: String) -> String:
	var s := etape(qid)
	if s.is_empty(): return ""
	var t := String(s.get("o", ""))
	match String(s.k):
		"kill": t += "  (%d / %d)" % [int(etat[qid].n), int(s.n)]
		"collect": t += "  (%d / %d)" % [mini(eclats_pris.size(), int(s.n)), int(s.n)]
	return t

func recompense(qid: String) -> String:
	var q: Dictionary = Q[qid]
	var t := "%d XP, %d joyaux" % [int(q.xp), int(q.jw)]
	var it: Dictionary = q.get("items", {})
	for k in it: t += ", " + Sorts.quantite(String(k), int(it[k]))
	return t

func accepter(qid: String) -> void:
	if not disponible(qid): return
	etat[qid] = {"e": 0, "n": 0}
	if suivie == "" or int(Q[qid].get("main", 0)) == 1 or not etat.has(suivie): suivie = qid
	jeu._toast("Nouvelle quête : %s" % String(Q[qid].t))
	SonsMonde.ui("valider")
	change.emit()

func avancer(qid: String) -> void:
	if not etat.has(qid): return
	var s := etape(qid)
	etat[qid].e = int(etat[qid].e) + 1; etat[qid].n = 0
	if boss.has(qid): boss.erase(qid)
	# un passeur nous emmène, une faille nous happe
	var ex: Dictionary = pnj.get(String(s.get("npc", "")), {}).get("extra", {})
	if String(s.get("k", "")) == "talk" and (ex.has("boat") or ex.has("portal")):
		_voyager(String(ex.get("boat", ex.get("portal", ""))))
	if int(etat[qid].e) >= (Q[qid].steps as Array).size(): _terminer(qid)
	else:
		jeu._toast("%s — %s" % [String(Q[qid].t), objectif(qid)])
		SonsMonde.ui("suite")
	change.emit()

func _terminer(qid: String) -> void:
	var q: Dictionary = Q[qid]
	etat.erase(qid); faites[qid] = true
	var H: Heros = jeu.combat.heros
	H.joyaux += int(q.jw)
	var it: Dictionary = q.get("items", {})
	for k in it: H.objets[String(k)] = int(H.objets.get(String(k), 0)) + int(it[k])
	H.gagner_xp(int(q.xp))
	var sous := "+%s" % recompense(qid)
	if q.has("join") and not (String(q.join) in compagnons):
		compagnons.append(String(q.join))
		sous += "  ·  %s rejoint ton équipe !" % String(q.join).capitalize()
	if suivie == qid:
		suivie = ""
		for a in actives(): suivie = a; break
	jeu.combat.hud.banniere("Quête terminée : %s" % String(q.t), sous)
	if q.has("ending"): jeu._toast("Fiora est sauvé ! L'histoire principale continue avec l'appel de Tenrya.")
	if q.has("ending2"): jeu._toast("Anima se referme. Tu as terminé toute l'histoire de Drakaina Tail. Bravo !")
	jeu.combat.son("niveau", jeu.player.global_position, -2.0)
	jeu.combat.hud.maj_tout()

func _voyager(vers: String) -> void:
	var lid := String(DESTINATIONS.get(vers, vers))
	var l := WD.lieu(lid)
	if l.is_empty(): return
	jeu._fondu()
	jeu.teleport(float(l.x) + 8.0, float(l.z) + 8.0)
	jeu._toast("Te voici à %s." % String(l.n))

# ---------------------------------------------------------------- dialogues
## renvoie vrai si la quête a pris la parole
func parler(h) -> bool:
	var id := String(h.def.get("pnj", ""))
	if id == "": return false
	for qid in actives():
		var s := etape(qid)
		if String(s.get("k", "")) == "talk" and String(s.npc) == id:
			_dire(h, s.get("say", ["…"]), [], func(_c: int): avancer(qid))
			return true
	for qid in Q:
		if String(Q[qid].g) == id and disponible(qid):
			var lignes: Array = (Q[qid].offer as Array).duplicate()
			lignes.append("« %s » — niveau conseillé %d. Récompense : %s." % [String(Q[qid].t), int(Q[qid].rl), recompense(qid)])
			_dire(h, lignes, ["Accepter", "Plus tard"], func(c: int): if c == 0: accepter(qid))
			return true
	for qid in actives():
		if String(Q[qid].g) == id:
			_dire(h, ["Alors, où en es-tu ? " + String(etape(qid).get("o", ""))], [], func(_c: int): pass)
			return true
	var ex: Dictionary = pnj.get(id, {}).get("extra", {})
	if ex.has("boat"):
		var l := WD.lieu(String(DESTINATIONS.get(String(ex.boat), String(ex.boat))))
		if not l.is_empty():
			_dire(h, ["Je peux t'emmener à %s, si tu veux. La traversée est offerte aux mages de Drakaina Tail !" % String(l.n)], ["Embarquer", "Pas maintenant"],
				func(c: int): if c == 0: _voyager(String(ex.boat)))
			return true
	return false

func _dire(h, lignes: Array, choix: Array, fin: Callable) -> void:
	jeu._parle_a = h; h.parle = true; jeu.player.frozen = true
	_choix = 0 if choix.is_empty() else -1
	_fin_cb = fin
	jeu.dialogue.ouvrir(h.nom(), lignes, String(jeu.perso_actuel.get("nom", "mage")), choix)
	SonsMonde.ui("ouvrir")

func _dialogue_fini() -> void:
	if not _fin_cb.is_valid(): return
	var cb := _fin_cb
	_fin_cb = Callable()
	cb.call(_choix)

# ---------------------------------------------------------------- monstres, gardiens, lieux
func _dans_zone(s: Dictionary, p: Vector3) -> bool:
	var z: Dictionary = zones.get(String(s.get("zone", "")), {})
	if z.is_empty(): return true
	if z.get("region") != null: return String(WD.region_at(p.x, p.z).get("n", "")) == String(z.region)
	var l := WD.lieu(String(s.zone))
	return l.is_empty() or Vector2(float(l.x) - p.x, float(l.z) - p.z).length() < 2500.0

func monstre_vaincu(m: Monstre) -> void:
	for qid in actives():
		var s := etape(qid)
		match String(s.get("k", "")):
			"kill":
				var ids := []
				for k in s.kinds: ids.append(Bestiaire.DE_15.get(String(k), String(k)))
				if m.id in ids and _dans_zone(s, m.global_position):
					etat[qid].n = int(etat[qid].n) + 1
					if int(etat[qid].n) >= int(s.n): avancer(qid)
					else:
						jeu.combat.info("%s : %d / %d" % [String(Q[qid].t), int(etat[qid].n), int(s.n)])
						change.emit()
			"boss":
				if m.quete == qid: avancer(qid)

## les monstres qu'une quête veut voir apparaître en (x, z) (les apparitions les préfèrent)
func monstres_voulus(x: float, z: float) -> Array:
	var out := []
	for qid in actives():
		var s := etape(qid)
		if String(s.get("k", "")) == "kill" and _dans_zone(s, Vector3(x, 0, z)):
			for k in s.kinds: out.append(Bestiaire.DE_15.get(String(k), String(k)))
	return out

## en entrant dans un donjon : le gardien d'une quête prend la place du gardien habituel
func gardien_du_donjon(def: Dictionary) -> Array:
	for qid in actives():
		var s := etape(qid)
		if String(s.get("k", "")) == "boss" and String(donjon_de.get(String(s.boss), "")) == String(def.get("id", "")):
			return [qid, String(Bestiaire.DE_15.get(String(s.boss), "seigneur_os")), int(Q[qid].rl) + 1]
	return []

func _point_boss(b: String) -> Vector3:
	var g: Dictionary = gardiens.get(b, {})
	return _sol_libre(float(g.get("x", 0.0)), float(g.get("z", 0.0)), 80.0)

## où aller pour la quête (Vector3.INF : nulle part en particulier)
func cible(qid: String) -> Vector3:
	var s := etape(qid)
	var jp: Vector3 = jeu.player.global_position
	match String(s.get("k", "")):
		"kill":
			if _dans_zone(s, jp): return Vector3.INF
			var z: Dictionary = zones.get(String(s.get("zone", "")), {})
			if z.get("rx") != null: return Vector3(float(z.rx), WD.h(float(z.rx), float(z.rz)), float(z.rz))
			var l := WD.lieu(String(s.get("zone", "")))
			return Vector3(float(l.x), WD.h(float(l.x), float(l.z)), float(l.z)) if not l.is_empty() else Vector3.INF
		"boss":
			var b := String(s.boss)
			if donjon_de.has(b):
				for e in jeu.sites.entrees:
					if String((e.def as Dictionary).get("id", "")) == String(donjon_de[b]): return e.sortie
			return _point_boss(b)
		"talk":
			return pnj.get(String(s.npc), {}).get("pos", Vector3.INF)
		"goto":
			return _sol_libre(float(s.get("rx", 0.0)), float(s.get("rz", 0.0)), 30.0)
		"collect":
			var best := Vector3.INF; var bd := 1e18
			for i in eclats.size():
				if eclats_pris.has(i): continue
				var dd := (eclats[i] as Vector3).distance_squared_to(jp)
				if dd < bd: bd = dd; best = eclats[i]
			return best
	return Vector3.INF

func cible_suivie() -> Vector3:
	if suivie != "" and etat.has(suivie): return cible(suivie)
	var p := prochaine_principale()
	if p != "": return pnj.get(String(Q[p].g), {}).get("pos", Vector3.INF)
	return Vector3.INF

func _process(dt: float) -> void:
	if jeu == null or jeu.etat != "jeu": return
	_t -= dt
	var jp: Vector3 = jeu.player.global_position
	if _t <= 0.0:
		_t = 0.5
		_marques()
		for qid in actives():
			var s := etape(qid)
			match String(s.get("k", "")):
				"boss": _gerer_boss(qid, s, jp)
				"goto":
					var c := Vector2(float(s.get("rx", 0.0)), float(s.get("rz", 0.0)))
					if Vector2(jp.x, jp.z).distance_to(c) < maxf(float(s.get("r", 6.0)) * 3.0, 20.0) and jeu.donjon == null: avancer(qid)
				"collect":
					if eclats_pris.size() >= int(s.n): avancer(qid)
		_maj_eclats(jp)
		_maj_portails(jp)
	_colonne(dt, jp)

func _gerer_boss(qid: String, s: Dictionary, jp: Vector3) -> void:
	var b := String(s.boss)
	if donjon_de.has(b) or jeu.donjon != null: return
	var m = boss.get(qid)
	var bp := _point_boss(b)
	var d := Vector2(bp.x - jp.x, bp.z - jp.z).length()
	if (m == null or not is_instance_valid(m)) and d < 140.0:
		var mm: Monstre = jeu.combat.monstres.apparaitre(String(Bestiaire.DE_15.get(b, "seigneur_os")), int(Q[qid].rl) + 1, bp, false)
		mm.quete = qid; mm.laisse = 45.0
		boss[qid] = mm
		jeu._toast("%s se dresse devant toi !" % mm.nom())
	elif m != null and is_instance_valid(m) and d > 450.0:
		(m as Node).queue_free(); boss.erase(qid)

## « ! » au-dessus de ceux qui proposent une quête, « ? » au-dessus de ceux qu'on doit revoir
func _marques() -> void:
	var voir := {}
	for qid in actives():
		var s := etape(qid)
		if String(s.get("k", "")) == "talk": voir[String(s.npc)] = "?"
	for qid in Q:
		var g := String(Q[qid].g)
		if not voir.has(g) and disponible(qid): voir[g] = "!"
	for id in pnj:
		var hid := String(pnj[id].hab)
		if hid == "" or not jeu.habitants.vivants.has(hid): continue
		var hb: Habitants.Habitant = jeu.habitants.vivants[hid]
		if hb.chemin.size() < 2: pnj[id].pos = hb.global_position      # il a pu être écarté d'un escalier ou d'un mur
		hb.marquer(String(voir.get(id, "")))

## pour la carte (M) : la cible suivie et ceux qui ont une quête à donner
func marqueurs_carte() -> Array:
	var out := []
	var c := cible_suivie()
	if c != Vector3.INF: out.append([c, Color(1.0, 0.82, 0.3), "◆"])
	var vus := {}
	for qid in Q:
		var g := String(Q[qid].g)
		if vus.has(g) or not disponible(qid) or not pnj.has(g): continue
		vus[g] = true
		out.append([pnj[g].pos, Color(1.0, 0.9, 0.4) if int(Q[qid].get("main", 0)) == 1 else Color(0.85, 0.85, 0.7), "!"])
	return out

# ---------------------------------------------------------------- éclats de lacrima et failles
func _maj_eclats(jp: Vector3) -> void:
	for i in eclats.size():
		var p: Vector3 = eclats[i]
		var d := Vector2(p.x - jp.x, p.z - jp.z).length()
		if eclats_pris.has(i):
			if _eclats_n.has(i): (_eclats_n[i] as Node).queue_free(); _eclats_n.erase(i)
			continue
		if d < 120.0 and not _eclats_n.has(i) and jeu.donjon == null:
			_eclats_n[i] = _faire_eclat(p)
		elif d > 160.0 and _eclats_n.has(i):
			(_eclats_n[i] as Node).queue_free(); _eclats_n.erase(i)
		if d < 2.6 and absf(p.y - jp.y) < 3.0 and jeu.donjon == null:
			eclats_pris[i] = true
			Effets.eclat(jeu, p + Vector3(0, 1.0, 0), Color(0.5, 0.8, 1.0), Color(1, 1, 1), 30, 0.3, 4.0, 3.0)
			jeu.combat.son("victoire", p, -4.0)
			jeu.combat.info("Éclat de lacrima trouvé ! (%d / %d)" % [eclats_pris.size(), eclats.size()])
			change.emit()

func _faire_eclat(p: Vector3) -> Node3D:
	var n := Node3D.new(); jeu.add_child(n); n.global_position = p + Vector3(0, 0.9, 0)
	var mi := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.35, 0.7, 0.35)
	mi.mesh = pm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.55, 0.85, 1.0, 0.85); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true; m.emission = Color(0.4, 0.75, 1.0); m.emission_energy_multiplier = 2.5
	mi.material_override = m
	n.add_child(mi)
	var mi2 := MeshInstance3D.new(); mi2.mesh = pm; mi2.material_override = m; mi2.rotation.z = PI; mi2.position.y = -0.7
	n.add_child(mi2)
	var l := OmniLight3D.new(); l.light_color = Color(0.5, 0.8, 1.0); l.light_energy = 1.5; l.omni_range = 4.0
	n.add_child(l)
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "rotation:y", TAU, 3.0).from(0.0)
	return n

func _maj_portails(jp: Vector3) -> void:
	_portail_t -= 0.5
	for id in pnj:
		var ex: Dictionary = pnj[id].extra
		if not ex.has("portal"): continue
		var ok := String(ex.get("cond", "")) == "" or faites.has(String(ex.cond)) or _attendu(id)
		var p: Vector3 = pnj[id].pos
		var d := Vector2(p.x - jp.x, p.z - jp.z).length()
		if ok and d < 200.0 and not portails.has(id): portails[id] = _faire_portail(p)
		elif (not ok or d > 260.0) and portails.has(id): (portails[id] as Node).queue_free(); portails.erase(id)
		if ok and d < 3.5 and _portail_t <= 0.0:
			_portail_t = 3.0
			for qid in actives():
				var s := etape(qid)
				if String(s.get("k", "")) == "talk" and String(s.npc) == id:
					jeu._toast(String((s.get("say", ["…"]) as Array)[0]))
					avancer(qid)
					return
			_voyager(String(ex.portal))

func _attendu(id: String) -> bool:
	for qid in actives():
		var s := etape(qid)
		if String(s.get("k", "")) == "talk" and String(s.npc) == id: return true
	return false

func _faire_portail(p: Vector3) -> Node3D:
	var n := Node3D.new(); jeu.add_child(n); n.global_position = p + Vector3(0, 2.2, 0)
	var mi := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 1.7; tm.outer_radius = 2.1; tm.rings = 40; tm.ring_segments = 8
	mi.mesh = tm; mi.rotation.x = PI * 0.5
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.75, 0.5, 1.0)
	mi.material_override = m
	n.add_child(mi)
	var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 1.75; cm.bottom_radius = 1.75; cm.height = 0.05
	c.mesh = cm; c.rotation.x = PI * 0.5
	var m2 := StandardMaterial3D.new(); m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m2.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m2.albedo_color = Color(0.5, 0.3, 0.9, 0.6); m2.cull_mode = BaseMaterial3D.CULL_DISABLED
	c.material_override = m2
	n.add_child(c)
	var l := OmniLight3D.new(); l.light_color = Color(0.7, 0.45, 1.0); l.light_energy = 3.0; l.omni_range = 9.0
	n.add_child(l)
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "rotation:y", TAU, 6.0).from(0.0)
	return n

# ---------------------------------------------------------------- la colonne de lumière
func _faire_colonne() -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.35; cm.bottom_radius = 0.6; cm.height = 90.0; cm.radial_segments = 12; cm.rings = 1
	mi.mesh = cm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.8, 0.35, 0.35); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_receive_shadows = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	jeu.add_child(mi)
	return mi

var _t_cible := 0.0
var _cible := Vector3.INF
func _colonne(dt: float, jp: Vector3) -> void:
	_t_cible -= dt
	if _t_cible <= 0.0:
		_t_cible = 0.7
		_cible = cible_suivie()
	var ok: bool = _cible != Vector3.INF and jeu.donjon == null and not jeu.flying
	var d := Vector2(_cible.x - jp.x, _cible.z - jp.z).length() if ok else 0.0
	colonne.visible = ok and d > 30.0
	if colonne.visible:
		colonne.global_position = _cible + Vector3(0, 44.0, 0)
		(colonne.material_override as StandardMaterial3D).albedo_color.a = clampf((d - 30.0) / 60.0, 0.0, 1.0) * 0.35

# ---------------------------------------------------------------- enregistrement
func vers_dict() -> Dictionary:
	return {"etat": etat.duplicate(true), "faites": faites.keys(), "suivie": suivie, "eclats": eclats_pris.keys(), "compagnons": compagnons.duplicate()}

func depuis_dict(d: Dictionary) -> void:
	etat = {}; faites = {}; suivie = ""; eclats_pris = {}; compagnons = []
	for k in boss: if is_instance_valid(boss[k]): (boss[k] as Node).queue_free()
	boss = {}
	if d.is_empty(): change.emit(); return
	var e = d.get("etat", {})
	if e is Dictionary:
		for k in e:
			if Q.has(String(k)): etat[String(k)] = {"e": int(e[k].get("e", 0)), "n": int(e[k].get("n", 0))}
	for k in d.get("faites", []): if Q.has(String(k)): faites[String(k)] = true
	suivie = String(d.get("suivie", ""))
	for k in d.get("eclats", []): eclats_pris[int(k)] = true
	for k in d.get("compagnons", []): compagnons.append(String(k))
	change.emit()
