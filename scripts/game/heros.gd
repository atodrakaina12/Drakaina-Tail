class_name Heros extends RefCounted
## Le mage du joueur (étape 14) : niveau, expérience, PV, PM, joyaux, objets, monstres vaincus.
## Formules de la version 2.2.1 (PV, PM, expérience demandée) ; enregistré avec la partie.

signal change
signal niveau_gagne(n: int)
signal ko

var element := "feu"
var niveau := 1
var xp := 0
var pv := 60.0
var pm := 24.0
var joyaux := 150
var objets := {"potion": 5, "ether": 2, "plume": 1, "pain": 3, "eau": 3}
var vaincus := {}            # monstre -> nombre (pour les quêtes)
var equipe := {"arme": "", "tenue": "", "bijou": ""}   # l'équipement porté (étape 16)
var sac := {}                # l'équipement possédé : id -> nombre
var t_calme := 99.0          # temps depuis le dernier coup reçu ou donné

static func xp_requise(n: int) -> int:
	return 60 + n * n * 30

func pv_max() -> float: return 60.0 + float(niveau - 1) * 18.0 + (10.0 if element == "glace" else 0.0) + bonus("pv")
func pm_max() -> float: return 24.0 + float(niveau - 1) * 6.0 + (8.0 if element in ["celeste", "tenebres"] else 0.0) + bonus("pm")
func attaque() -> float: return 8.0 + float(niveau - 1) * 2.4 + (2.0 if element == "feu" else 0.0) + bonus("a")
func magie() -> float: return 10.0 + float(niveau - 1) * 2.8 + (2.0 if element in ["celeste", "tenebres"] else 0.0) + bonus("a")
func defense() -> float: return 3.0 + float(niveau - 1) * 1.3 + (1.5 if element == "glace" else 0.0) + bonus("d")
## la foudre est vive : ses sorts reviennent plus vite (l'anneau de vivacité aussi)
func recharge_k() -> float: return (0.88 if element == "foudre" else 1.0) * (1.0 - bonus("rech"))

## ce que l'équipement porté ajoute
func bonus(k: String) -> float:
	var t := 0.0
	for slot in equipe:
		var id := String(equipe[slot])
		if id != "" and Objets.EQUIPEMENTS.has(id): t += float(Objets.EQUIPEMENTS[id].get(k, 0.0))
	return t

func equiper(id: String) -> bool:
	if not Objets.EQUIPEMENTS.has(id) or int(sac.get(id, 0)) <= 0: return false
	equipe[String(Objets.EQUIPEMENTS[id].type)] = id
	pv = minf(pv, pv_max()); pm = minf(pm, pm_max())
	change.emit()
	return true

func oter(slot: String) -> void:
	equipe[slot] = ""
	pv = minf(pv, pv_max()); pm = minf(pm, pm_max())
	change.emit()

func nouveau(el: String) -> void:
	element = el if el in Sorts.ELEMENTS else "feu"
	niveau = 1; xp = 0; joyaux = 150
	objets = {"potion": 5, "ether": 2, "plume": 1, "pain": 3, "eau": 3}
	vaincus = {}
	equipe = {"arme": "", "tenue": "", "bijou": ""}; sac = {}
	pv = pv_max(); pm = pm_max()

func gagner_xp(n: int) -> void:
	xp += n
	while xp >= xp_requise(niveau):
		xp -= xp_requise(niveau)
		niveau += 1
		pv = pv_max(); pm = pm_max()
		niveau_gagne.emit(niveau)
	change.emit()

func blesser(v: float) -> float:
	if pv <= 0.0: return 0.0
	var d := maxf(1.0, v)
	pv = maxf(0.0, pv - d)
	t_calme = 0.0
	change.emit()
	if pv <= 0.0: ko.emit()
	return d

func soigner(v: float) -> void:
	pv = minf(pv_max(), pv + v); change.emit()

func rendre_pm(v: float) -> void:
	pm = minf(pm_max(), pm + v); change.emit()

func depenser_pm(v: float) -> bool:
	if pm < v: return false
	pm -= v; change.emit()
	return true

## hors combat, on récupère peu à peu (plus vite après quelques secondes de calme)
func recuperer(dt: float) -> void:
	t_calme += dt
	if pv <= 0.0: return
	var k := 0.0 if t_calme < 6.0 else 1.0
	var avant := Vector2(pv, pm)
	pv = minf(pv_max(), pv + pv_max() * (0.004 + 0.03 * k) * dt)
	pm = minf(pm_max(), pm + pm_max() * (0.012 + 0.04 * k) * dt)
	if Vector2(pv, pm) != avant: change.emit()

func vers_dict() -> Dictionary:
	return {"element": element, "niveau": niveau, "xp": xp, "pv": pv, "pm": pm, "joyaux": joyaux, "objets": objets.duplicate(), "vaincus": vaincus.duplicate(),
		"equipe": equipe.duplicate(), "sac": sac.duplicate()}

func depuis_dict(d: Dictionary, el: String) -> void:
	nouveau(el)
	if d.is_empty(): return
	niveau = maxi(1, int(d.get("niveau", 1))); xp = maxi(0, int(d.get("xp", 0)))
	joyaux = maxi(0, int(d.get("joyaux", 150)))
	var o = d.get("objets", null)
	if o is Dictionary:
		for k in o: objets[String(k)] = int(o[k])
	var v = d.get("vaincus", null)
	if v is Dictionary:
		for k in v: vaincus[String(k)] = int(v[k])
	var s = d.get("sac", null)
	if s is Dictionary:
		for k in s:
			if Objets.EQUIPEMENTS.has(String(k)): sac[String(k)] = int(s[k])
	var q = d.get("equipe", null)
	if q is Dictionary:
		for slot in ["arme", "tenue", "bijou"]:
			var id := String(q.get(slot, ""))
			if id != "" and int(sac.get(id, 0)) > 0: equipe[slot] = id
	pv = clampf(float(d.get("pv", pv_max())), 1.0, pv_max()); pm = clampf(float(d.get("pm", pm_max())), 0.0, pm_max())
