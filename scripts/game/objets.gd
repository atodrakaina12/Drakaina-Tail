class_name Objets
## L'équipement (étape 16) : un bâton (attaque et magie), une tenue (défense et PV) et un bijou. Les six rangs de la
## version 1.5, vendus chez les armuriers selon la ville ; les bijoux se trouvent dans les coffres et sur les gardiens.
## a : attaque et magie ; d : défense ; pv, pm : en plus ; rech : recharge des sorts plus courte (part) ; prix en joyaux.

const EQUIPEMENTS := {
	"baton_1": {"n": "Bâton de chêne", "type": "arme", "a": 6, "prix": 150, "rang": 1},
	"baton_2": {"n": "Bâton de corail", "type": "arme", "a": 14, "prix": 600, "rang": 2},
	"baton_3": {"n": "Bâton runique", "type": "arme", "a": 26, "prix": 1750, "rang": 3},
	"baton_4": {"n": "Bâton royal", "type": "arme", "a": 42, "prix": 4000, "rang": 4},
	"baton_5": {"n": "Bâton du Conseil", "type": "arme", "a": 62, "prix": 8000, "rang": 5},
	"baton_6": {"n": "Lance d'Edoria", "type": "arme", "a": 86, "prix": 15000, "rang": 6},
	"tenue_1": {"n": "Cape de voyage", "type": "tenue", "d": 5, "pv": 20, "prix": 150, "rang": 1},
	"tenue_2": {"n": "Manteau marin", "type": "tenue", "d": 12, "pv": 50, "prix": 600, "rang": 2},
	"tenue_3": {"n": "Armure de cuir runique", "type": "tenue", "d": 22, "pv": 90, "prix": 1750, "rang": 3},
	"tenue_4": {"n": "Tenue de la garde royale", "type": "tenue", "d": 36, "pv": 140, "prix": 4000, "rang": 4},
	"tenue_5": {"n": "Robe du Conseil", "type": "tenue", "d": 52, "pv": 200, "prix": 8000, "rang": 5},
	"tenue_6": {"n": "Armure d'Edoria", "type": "tenue", "d": 72, "pv": 280, "prix": 15000, "rang": 6},
	"anneau_force": {"n": "Anneau de force", "type": "bijou", "a": 5, "prix": 900, "rang": 2},
	"amulette_lune": {"n": "Amulette de lune", "type": "bijou", "pm": 25, "prix": 900, "rang": 2},
	"charme_vie": {"n": "Charme de vie", "type": "bijou", "pv": 60, "prix": 900, "rang": 2},
	"talisman_pierre": {"n": "Talisman de pierre", "type": "bijou", "d": 8, "prix": 1200, "rang": 3},
	"anneau_vif": {"n": "Anneau de vivacité", "type": "bijou", "rech": 0.12, "prix": 2500, "rang": 4},
	"couronne_etoiles": {"n": "Couronne d'étoiles", "type": "bijou", "a": 14, "pm": 30, "pv": 60, "prix": 9000, "rang": 6},
	# les trésors des lieux secrets (3.3) : on ne les achète nulle part
	"coeur_jardin": {"n": "Cœur du jardin", "type": "bijou", "pv": 180, "d": 10, "prix": 30000, "rang": 9, "legende": true},
	"ecaille_mer": {"n": "Écaille de la mer", "type": "bijou", "d": 28, "pv": 80, "prix": 30000, "rang": 9, "legende": true},
	"anneau_prisme": {"n": "Anneau du prisme", "type": "bijou", "a": 18, "pm": 40, "prix": 30000, "rang": 9, "legende": true},
	"robe_archives": {"n": "Robe de l'archiviste", "type": "tenue", "d": 58, "pv": 220, "pm": 60, "prix": 30000, "rang": 9, "legende": true},
	"sceau_roi": {"n": "Sceau du roi sans nom", "type": "bijou", "a": 20, "d": 14, "prix": 30000, "rang": 9, "legende": true},
	"sceptre_braise": {"n": "Sceptre de braise", "type": "arme", "a": 92, "prix": 30000, "rang": 9, "legende": true},
	"larme_lune": {"n": "Larme de lune", "type": "bijou", "pm": 100, "a": 10, "prix": 30000, "rang": 9, "legende": true},
	"manteau_dragon": {"n": "Manteau du dragon", "type": "tenue", "d": 84, "pv": 340, "prix": 30000, "rang": 9, "legende": true},
	"oeil_savoir": {"n": "Œil du savoir", "type": "bijou", "rech": 0.2, "pm": 50, "prix": 30000, "rang": 9, "legende": true},
	"charme_fees": {"n": "Charme des fées", "type": "bijou", "rech": 0.15, "pv": 100, "prix": 30000, "rang": 9, "legende": true},
	"baton_cristal": {"n": "Bâton des orgues", "type": "arme", "a": 88, "pm": 50, "prix": 30000, "rang": 9, "legende": true},
	"cape_givre": {"n": "Cape de givre", "type": "tenue", "d": 78, "pv": 300, "pm": 40, "prix": 30000, "rang": 9, "legende": true},
	"couronne_givre": {"n": "Couronne de givre", "type": "bijou", "a": 22, "d": 16, "pv": 80, "prix": 30000, "rang": 9, "legende": true},
	"miroir_neige": {"n": "Miroir des neiges", "type": "bijou", "d": 34, "pm": 60, "prix": 30000, "rang": 9, "legende": true},
	"griffe_dragon": {"n": "Griffe du dragon", "type": "arme", "a": 116, "prix": 30000, "rang": 9, "legende": true},
	"trident_corail": {"n": "Trident de corail", "type": "arme", "a": 98, "pv": 100, "prix": 30000, "rang": 9, "legende": true},
	"sceptre_lune": {"n": "Sceptre de la lune", "type": "arme", "a": 106, "pm": 80, "prix": 30000, "rang": 9, "legende": true},
	"armure_prisme": {"n": "Armure de prisme", "type": "tenue", "d": 96, "pv": 380, "prix": 30000, "rang": 9, "legende": true},
	"couronne_secrets": {"n": "Couronne des dix-huit secrets", "type": "bijou", "a": 40, "d": 30, "pv": 200, "pm": 100, "rech": 0.2, "prix": 30000, "rang": 9, "legende": true},
}
const TYPES := {"arme": "Bâton", "tenue": "Tenue", "bijou": "Bijou"}

## ce que l'on trouve dans un coffre de donjon (selon son niveau)
static func butin_coffre(niv: int, rng: RandomNumberGenerator) -> Dictionary:
	var b := {"joyaux": rng.randi_range(40, 90) * maxi(1, niv), "objets": {}}
	var o: Dictionary = b.objets
	var r := rng.randf()
	if r < 0.45: o["potion"] = rng.randi_range(1, 3)
	elif r < 0.7: o["ether"] = rng.randi_range(1, 2)
	elif r < 0.85: o["hipot"] = 1
	else: o["plume"] = 1
	if rng.randf() < 0.3:
		var bijoux := []
		for id in EQUIPEMENTS:
			var e: Dictionary = EQUIPEMENTS[id]
			if String(e.type) == "bijou" and not e.has("legende") and int(e.rang) <= 2 + niv / 8: bijoux.append(id)
		if not bijoux.is_empty(): b["equipement"] = bijoux[rng.randi() % bijoux.size()]
	return b

static func description(id: String) -> String:
	var e: Dictionary = EQUIPEMENTS.get(id, {})
	var t := []
	if e.has("a"): t.append("+%d attaque et magie" % int(e.a))
	if e.has("d"): t.append("+%d défense" % int(e.d))
	if e.has("pv"): t.append("+%d PV" % int(e.pv))
	if e.has("pm"): t.append("+%d PM" % int(e.pm))
	if e.has("rech"): t.append("sorts %d %% plus rapides" % roundi(float(e.rech) * 100.0))
	return ", ".join(t)
