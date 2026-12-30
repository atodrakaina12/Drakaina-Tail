class_name Sorts
## Les sorts de chaque magie (version 1.5) : appris aux niveaux 1, 4, 10 et 20, touches 1 à 4.
## forme : « tir » (projectile), « zone » (autour de soi), « lance » (trait devant soi), « frappe » (grand coup sur la cible)
## effet : brulure (feu), ralenti (glace), etourdi (foudre), pm (céleste : rend des PM), vol (ténèbres : rend des PV)

const ELEMENTS := ["feu", "glace", "foudre", "celeste", "tenebres"]
const NOMS := {"feu": "Feu", "glace": "Glace", "foudre": "Foudre", "celeste": "Céleste", "tenebres": "Ténèbres"}
const EFFET := {"feu": "brulure", "glace": "ralenti", "foudre": "etourdi", "celeste": "pm", "tenebres": "vol"}
const COULEUR := {"feu": Color(1.0, 0.42, 0.1), "glace": Color(0.5, 0.85, 1.0), "foudre": Color(1.0, 0.92, 0.35),
	"celeste": Color(0.82, 0.72, 1.0), "tenebres": Color(0.55, 0.22, 0.85)}
const COULEUR2 := {"feu": Color(1.0, 0.86, 0.35), "glace": Color(0.92, 0.98, 1.0), "foudre": Color(0.6, 0.82, 1.0),
	"celeste": Color(1.0, 0.95, 0.7), "tenebres": Color(0.12, 0.03, 0.18)}

const NIVEAUX := [1, 4, 10, 20]
const PM := [5, 12, 20, 34]
const RECHARGE := [1.1, 7.0, 10.0, 22.0]
const PUISSANCE := [1.9, 1.3, 3.2, 2.3]
const FORMES := ["tir", "zone", "lance", "frappe"]
## geste, vitesse du geste, moment du lancer (part de la durée)
const GESTES := [["tir", 1.35, 0.5], ["incanter", 1.0, 0.55], ["tir", 1.0, 0.55], ["lever", 1.5, 0.6]]
const S := {
	"feu": ["Flamme", "Tornade de feu", "Rugissement des flammes", "Enfer pourpre"],
	"glace": ["Lance de glace", "Blizzard", "Marteau gelé", "Zéro absolu"],
	"foudre": ["Éclair", "Orage", "Lance de foudre", "Jugement du tonnerre"],
	"celeste": ["Étoile filante", "Pluie d'étoiles", "Urano Metria", "Nébuleuse"],
	"tenebres": ["Sphère des ténèbres", "Pluie d'ombres", "Lame du néant", "Éclipse noire"],
}

static func sort(element: String, i: int) -> Dictionary:
	var noms: Array = S.get(element, S.feu)
	return {"n": noms[i], "niv": NIVEAUX[i], "pm": PM[i], "rech": RECHARGE[i], "puis": PUISSANCE[i], "forme": FORMES[i],
		"geste": GESTES[i][0], "vitesse": GESTES[i][1], "lancer": GESTES[i][2], "rayon": [0.0, 6.5, 1.6, 7.0][i], "portee": [32.0, 0.0, 16.0, 26.0][i]}

const OBJETS := {
	"potion": {"n": "Potion", "np": "potions", "pv": 80}, "hipot": {"n": "Grande potion", "np": "grandes potions", "pv": 300},
	"ether": {"n": "Éther", "np": "éthers", "pm": 30}, "hiether": {"n": "Grand éther", "np": "grands éthers", "pm": 100},
	"plume": {"n": "Plume du phénix", "np": "plumes du phénix"}, "pain": {"n": "Pain", "np": "pains", "pv": 25}, "eau": {"n": "Eau fraîche", "np": "eaux fraîches", "pm": 8},
}

## « 3 potions », « 1 éther »
static func quantite(id: String, n: int) -> String:
	var o: Dictionary = OBJETS.get(id, {"n": id})
	return "%d %s" % [n, String(o.get("np", String(o.n) + "s")) if n > 1 else String(o.n).to_lower()]
