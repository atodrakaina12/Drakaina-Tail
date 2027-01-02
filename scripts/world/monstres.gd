class_name Monstres extends Node3D
## Les monstres autour du joueur (étape 14). Dehors, ils apparaissent par petits groupes à 40-75 m, jamais dans
## les villes, les villages ni l'eau, selon le milieu (prairie, forêt, plage, neige, sable, marais, montagne, route),
## l'heure (certains ne sortent que la nuit) et le niveau de la région ; ils sont rangés quand on s'éloigne.
## Dans un donjon, chaque salle a les siens (selon le thème) et le gardien attend dans la dernière.

var combat
var liste: Array = []
var t := 0.0
var max_dehors := 5
var rng := RandomNumberGenerator.new()
var en_donjon := false
var gardien: Monstre = null
var _t_rangement := 0.0
const GROUPES := ["loup", "loup_ombre", "gelee", "frelon", "gobelin", "champignon", "renard", "squelette", "chauve"]

func setup(c) -> void:
	combat = c
	rng.randomize()

func vivants() -> Array:
	var out := []
	for m in liste:
		if is_instance_valid(m) and (m as Monstre).vivant: out.append(m)
	return out

func maj(dt: float, jp: Vector3, nuit: bool) -> void:
	liste = liste.filter(func(m): return is_instance_valid(m))
	if en_donjon: return
	_t_rangement -= dt
	if _t_rangement <= 0.0:
		_t_rangement = 1.0
		var loin := []
		for m in liste:
			var mm: Monstre = m
			if mm.vivant and mm.etat in ["repos", "erre", "retour"] and Vector2(mm.global_position.x - jp.x, mm.global_position.z - jp.z).length() > 140.0: loin.append(mm)
			elif mm.vivant and Vector2(mm.global_position.x - jp.x, mm.global_position.z - jp.z).length() > 400.0: loin.append(mm)
		for mm in loin:
			liste.erase(mm); (mm as Node).queue_free()
	t -= dt
	if t > 0.0: return
	t = 2.8
	var n := 0
	for m in liste:
		if (m as Monstre).vivant and Vector2((m as Monstre).global_position.x - jp.x, (m as Monstre).global_position.z - jp.z).length() < 110.0: n += 1
	if n >= max_dehors: return
	_essayer_groupe(jp, nuit)

## le milieu en (x, z) : « » si aucun monstre ne doit y apparaître
func milieu(x: float, z: float) -> String:
	var h := WD.h0(x, z)
	if combat.mouille(x, z): return ""
	if combat.en_ville_xz(x, z, 70.0): return ""
	var sol := SonsMonde.sol_carte(x, z)
	if h < WD.SEA + 4.0 and sol in ["sable", "gravier"]: return "plage"
	if sol == "neige" or SonsMonde.lat_temp(z) < 0.1: return "neige"
	if sol == "sable": return "sable"
	if sol == "boue": return "marais"
	if h > 650.0 or (sol in ["pierre", "gravier"] and h > 260.0): return "montagne"
	if sol == "feuilles": return "foret"
	var r := WD.route_at(x, z)
	if r.z > 0.5 and Vector2(r.x, r.y).length() < r.z + 10.0: return "route"
	return "herbe"

func _essayer_groupe(jp: Vector3, nuit: bool) -> void:
	for essai in 6:
		var a := rng.randf() * TAU; var r := rng.randf_range(45.0, 80.0)
		var x := jp.x + cos(a) * r; var z := jp.z + sin(a) * r
		var lieu := milieu(x, z)
		if lieu == "": continue
		var lv := String(WD.region_at(x, z).get("lv", "1-3")).split("-")
		var n0 := int(lv[0]); var n1 := int(lv[lv.size() - 1])
		var niv := rng.randi_range(n0, maxi(n0, n1))
		var cands := Bestiaire.candidats(lieu, niv)
		if lieu == "route": cands += Bestiaire.candidats("herbe", niv)
		if nuit: cands += Bestiaire.candidats("nuit", niv)
		if cands.is_empty(): cands = Bestiaire.candidats("herbe", niv)
		# une quête demande ces monstres ici : ils viennent plus souvent
		var voulus: Array = combat.jeu.quetes.monstres_voulus(x, z) if combat.jeu.get("quetes") else []
		if not voulus.is_empty() and rng.randf() < 0.65: cands = voulus
		if cands.is_empty(): continue
		var id: String = cands[rng.randi() % cands.size()]
		var nb := 1 + rng.randi() % (3 if id in GROUPES else 2)
		if niv <= 2: nb = mini(nb, 2)
		for k in nb:
			var px := x + rng.randf_range(-4.0, 4.0); var pz := z + rng.randf_range(-4.0, 4.0)
			if combat.mouille(px, pz) or not Foret.libre(px, pz, 0.6): continue
			apparaitre(id, niv, Vector3(px, WD.h(px, pz), pz), false)
		return

func apparaitre(id: String, niv: int, pos: Vector3, donjon: bool) -> Monstre:
	var m := Monstre.new(); m.name = "M_%s" % id
	add_child(m)
	m.setup(id, niv, pos, donjon, combat)
	m.mort.connect(combat._monstre_mort)
	liste.append(m)
	return m

func vider() -> void:
	for m in liste:
		if is_instance_valid(m): (m as Node).queue_free()
	liste.clear()
	gardien = null
	en_donjon = false

## un donjon : des monstres dans chaque salle (sauf la première) et le gardien au fond
func peupler_donjon(dj: Donjon, niv: int) -> void:
	vider()
	en_donjon = true
	if dj is Interieur: return          # dans une maison, pas de monstres
	var theme := String(dj.def.get("theme", "crypte"))
	var ids := Bestiaire.du_donjon(theme)
	for k in range(1, dj.salles.size()):
		var s: Dictionary = dj.salles[k]
		var c := dj.origine + Vector3((s.c as Vector2).x, float(s.y), (s.c as Vector2).y)
		if Vector2(c.x - dj.gardien.x, c.z - dj.gardien.z).length() < 2.0: continue
		var nb := rng.randi_range(1, 3)
		for i in nb:
			var p := c + Vector3(rng.randf_range(-1.0, 1.0) * float(s.a) * 0.45, 0.4, rng.randf_range(-1.0, 1.0) * float(s.b) * 0.45)
			apparaitre(String(ids[rng.randi() % ids.size()]), niv + rng.randi_range(0, 2), p, true)
	var gid := String(Bestiaire.GARDIENS.get(theme, "seigneur_os"))
	gardien = apparaitre(gid, niv + 3, dj.gardien + Vector3(0, 0.4, 0), true)
