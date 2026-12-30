class_name Bestiaire
## Les monstres de Fiora (étape 14). Modèles animés libres (CC0) de Quaternius, via le paquet
## @netforge/asset-library-files (tools/monstres/decompresser.mjs les rend lisibles par Godot) ; les
## caractéristiques reprennent celles de la version 1.5 (PV, attaque, défense, vitesse, XP, joyaux, faiblesse).
## h : taille voulue (m, du sol au sommet) ; HAUTEUR : sommet de chaque modèle au repos (unités du modèle, mesuré en
## déformant ses sommets par le squelette : tools/essais/taille_monstres.gd)
## vol : il vole (hauteur au-dessus du sol) ; passif : il n'attaque que si on l'attaque ; tir : il attaque à distance
## lieux : herbe, foret, neige, sable, plage, marais, montagne, nuit (seulement la nuit), donjon:<thèmes>
## niv : niveaux possibles ; boss : gardien d'un donjon

const M := {
	"loup": {"n": "Loup des plaines", "modele": "loup", "h": 1.0, "pv": 30, "atk": 8, "def": 2, "vit": 9, "xp": 7, "jw": 20, "faible": "glace",
		"lieux": ["herbe", "foret"], "niv": [1, 8], "son": "loup", "portee": 1.7},
	"loup_ombre": {"n": "Loup des ombres", "modele": "loup", "teinte": Color(0.32, 0.28, 0.42), "h": 1.05, "pv": 34, "atk": 9, "def": 2, "vit": 10, "xp": 8, "jw": 22, "faible": "celeste",
		"lieux": ["foret", "nuit"], "niv": [3, 12], "son": "loup", "portee": 1.7},
	"renard": {"n": "Renard roux", "modele": "renard", "h": 0.62, "pv": 22, "atk": 6, "def": 1, "vit": 10, "xp": 5, "jw": 14, "faible": "feu",
		"lieux": ["foret", "herbe"], "niv": [1, 4], "son": "renard", "portee": 1.2},
	"cerf": {"n": "Cerf furieux", "modele": "cerf", "h": 2.0, "pv": 40, "atk": 9, "def": 3, "vit": 9, "xp": 9, "jw": 24, "faible": "feu",
		"lieux": ["foret", "herbe"], "niv": [2, 9], "passif": true, "son": "cerf", "portee": 2.0},
	"crabe": {"n": "Crabe géant", "modele": "crabe", "h": 0.8, "pv": 38, "atk": 9, "def": 4, "vit": 5, "xp": 9, "jw": 28, "faible": "foudre",
		"lieux": ["plage"], "niv": [2, 10], "son": "crabe", "portee": 1.5},
	"yeti": {"n": "Yéti des glaces", "modele": "yeti", "h": 2.6, "pv": 48, "atk": 10, "def": 4, "vit": 6, "xp": 10, "jw": 32, "faible": "feu",
		"lieux": ["neige"], "niv": [8, 18], "son": "yeti", "portee": 2.2},
	"chauve": {"n": "Chauve-souris géante", "modele": "chauve", "h": 1.0, "pv": 34, "atk": 10, "def": 2, "vit": 11, "xp": 10, "jw": 30, "faible": "foudre",
		"lieux": ["nuit", "donjon:grotte,cristal,tour,corbeau"], "niv": [3, 14], "vol": 2.4, "son": "chauve", "portee": 1.6},
	"spectre": {"n": "Spectre errant", "modele": "spectre", "h": 2.0, "pv": 40, "atk": 10, "def": 3, "vit": 8, "xp": 10, "jw": 34, "faible": "celeste",
		"lieux": ["nuit", "donjon:crypte,manoir,lune"], "niv": [5, 16], "vol": 0.6, "tir": true, "son": "spectre", "portee": 14.0},
	"spectre_lunaire": {"n": "Spectre lunaire", "modele": "spectre_crane", "h": 2.1, "pv": 44, "atk": 11, "def": 3, "vit": 9, "xp": 11, "jw": 36, "faible": "feu",
		"lieux": ["donjon:lune,nirvanis,corbeau"], "niv": [10, 22], "vol": 0.8, "tir": true, "son": "spectre", "portee": 14.0},
	"squelette": {"n": "Squelette", "modele": "squelette", "h": 1.9, "pv": 40, "atk": 10, "def": 4, "vit": 7, "xp": 10, "jw": 30, "faible": "celeste",
		"lieux": ["donjon:crypte,tour,corbeau,manoir"], "niv": [4, 18], "son": "squelette", "portee": 1.8},
	"squelette_guerrier": {"n": "Squelette guerrier", "modele": "squelette_guerrier", "h": 1.95, "pv": 50, "atk": 11, "def": 6, "vit": 8, "xp": 12, "jw": 44, "faible": "foudre",
		"lieux": ["donjon:crypte,tour,corbeau,nirvanis"], "niv": [8, 24], "son": "squelette", "portee": 1.9},
	"goule": {"n": "Goule", "modele": "goule", "h": 1.8, "pv": 46, "atk": 11, "def": 4, "vit": 6, "xp": 11, "jw": 36, "faible": "feu",
		"lieux": ["nuit", "donjon:crypte,manoir"], "niv": [6, 16], "son": "goule", "portee": 1.6},
	"gobelin": {"n": "Gobelin pillard", "modele": "gobelin", "h": 1.3, "pv": 32, "atk": 9, "def": 3, "vit": 9, "xp": 8, "jw": 34, "faible": "glace",
		"lieux": ["herbe", "montagne"], "niv": [2, 10], "son": "gobelin", "portee": 1.5},
	"brute": {"n": "Brute des collines", "modele": "brute", "h": 2.4, "pv": 56, "atk": 12, "def": 6, "vit": 7, "xp": 13, "jw": 46, "faible": "foudre",
		"lieux": ["montagne"], "niv": [8, 20], "son": "brute", "portee": 2.1},
	"champignon": {"n": "Champignon sauteur", "modele": "champignon", "h": 0.8, "pv": 26, "atk": 8, "def": 1, "vit": 6, "xp": 6, "jw": 16, "faible": "feu",
		"lieux": ["foret", "marais"], "niv": [1, 6], "son": "gelee", "portee": 1.2},
	"gelee": {"n": "Gelée des marais", "modele": "gelee", "h": 0.7, "pv": 24, "atk": 7, "def": 1, "vit": 5, "xp": 5, "jw": 14, "faible": "foudre",
		"lieux": ["marais", "herbe"], "niv": [1, 5], "son": "gelee", "portee": 1.1},
	"crapaud": {"n": "Crapaud géant", "modele": "crapaud", "h": 0.8, "pv": 30, "atk": 8, "def": 2, "vit": 6, "xp": 7, "jw": 18, "faible": "glace",
		"lieux": ["marais"], "niv": [2, 8], "son": "crapaud", "portee": 1.5},
	"frelon": {"n": "Frelon géant", "modele": "frelon", "h": 0.7, "pv": 20, "atk": 7, "def": 1, "vit": 11, "xp": 5, "jw": 12, "faible": "feu",
		"lieux": ["herbe"], "niv": [1, 5], "vol": 1.6, "son": "frelon", "portee": 1.3},
	"raptor": {"n": "Raptor des sables", "modele": "raptor", "h": 1.9, "pv": 46, "atk": 12, "def": 4, "vit": 11, "xp": 12, "jw": 40, "faible": "glace",
		"lieux": ["sable"], "niv": [8, 20], "son": "raptor", "portee": 1.9},
	"dragonnet": {"n": "Dragonnet", "modele": "dragonnet", "h": 1.8, "pv": 50, "atk": 12, "def": 5, "vit": 10, "xp": 14, "jw": 50, "faible": "glace",
		"lieux": ["montagne", "volcan"], "niv": [12, 24], "vol": 2.0, "tir": true, "son": "dragon", "portee": 12.0},
	"wyverne": {"n": "Wyverne", "modele": "wyverne", "h": 3.0, "pv": 62, "atk": 14, "def": 6, "vit": 12, "xp": 18, "jw": 64, "faible": "foudre",
		"lieux": ["montagne", "neige"], "niv": [16, 30], "vol": 3.5, "son": "dragon", "portee": 2.6},
	"demon": {"n": "Démon mineur", "modele": "demon", "h": 2.5, "pv": 46, "atk": 12, "def": 4, "vit": 9, "xp": 12, "jw": 42, "faible": "celeste",
		"lieux": ["volcan", "donjon:cube"], "niv": [14, 28], "son": "demon", "portee": 2.0},
	"diablotin": {"n": "Diablotin", "modele": "diablotin", "h": 1.1, "pv": 30, "atk": 10, "def": 2, "vit": 11, "xp": 9, "jw": 30, "faible": "glace",
		"lieux": ["volcan", "donjon:cube"], "niv": [10, 22], "vol": 1.4, "tir": true, "son": "diablotin", "portee": 12.0},
	"brigand": {"n": "Mage bandit", "modele": "brigand", "h": 1.85, "pv": 36, "atk": 10, "def": 3, "vit": 8, "xp": 9, "jw": 40, "faible": "foudre",
		"lieux": ["route", "nuit"], "niv": [3, 14], "tir": true, "son": "brigand", "portee": 11.0},
	"pirate": {"n": "Pirate de la côte", "modele": "pirate", "h": 1.85, "pv": 44, "atk": 11, "def": 4, "vit": 8, "xp": 11, "jw": 46, "faible": "foudre",
		"lieux": ["plage"], "niv": [6, 16], "son": "brigand", "portee": 1.8},
	# monstres des quêtes (étape 15) : ils apparaissent surtout là où une quête les demande
	"sanglier": {"n": "Sanglier des bois", "modele": "chien", "teinte": Color(0.5, 0.36, 0.25), "h": 0.85, "pv": 38, "atk": 9, "def": 3, "vit": 8, "xp": 9, "jw": 26, "faible": "feu",
		"lieux": ["foret"], "niv": [3, 99], "son": "loup", "portee": 1.4},
	"vulcain": {"n": "Vulcain", "modele": "yeti", "teinte": Color(0.92, 0.86, 0.78), "h": 2.3, "pv": 44, "atk": 10, "def": 4, "vit": 7, "xp": 10, "jw": 30, "faible": "feu",
		"lieux": ["montagne"], "niv": [10, 99], "son": "yeti", "portee": 2.0},
	"golem_pierre": {"n": "Golem de pierre", "modele": "brute", "teinte": Color(0.66, 0.64, 0.62), "h": 2.5, "pv": 52, "atk": 11, "def": 6, "vit": 5, "xp": 12, "jw": 40, "faible": "glace",
		"lieux": ["montagne", "sable"], "niv": [14, 99], "son": "brute", "portee": 2.1},
	"chevalier": {"n": "Chevalier runique", "modele": "soldat", "teinte": Color(0.82, 0.86, 1.0), "h": 1.9, "pv": 50, "atk": 11, "def": 6, "vit": 8, "xp": 12, "jw": 44, "faible": "foudre",
		"lieux": ["route"], "niv": [20, 99], "son": "brigand", "portee": 1.9},
	"demon_lunaire": {"n": "Démon mineur", "modele": "demon_bleu", "h": 2.3, "pv": 46, "atk": 12, "def": 4, "vit": 9, "xp": 12, "jw": 42, "faible": "celeste",
		"lieux": [], "niv": [24, 99], "son": "demon", "portee": 2.0},
	"loup_sacre": {"n": "Loup sacré", "modele": "loup", "teinte": Color(1.0, 0.96, 0.82), "h": 1.15, "pv": 42, "atk": 11, "def": 4, "vit": 10, "xp": 11, "jw": 36, "faible": "celeste",
		"lieux": [], "niv": [30, 99], "son": "loup", "portee": 1.8},
	"esprit_tenrya": {"n": "Esprit de Tenrya", "modele": "spectre", "teinte": Color(0.6, 1.0, 0.72), "h": 2.0, "pv": 44, "atk": 11, "def": 3, "vit": 8, "xp": 11, "jw": 36, "faible": "feu",
		"lieux": [], "niv": [30, 99], "vol": 0.7, "tir": true, "son": "spectre", "portee": 13.0},
	"sentinelle_tenrya": {"n": "Sentinelle de Tenrya", "modele": "brute", "teinte": Color(0.52, 0.72, 0.46), "h": 2.6, "pv": 56, "atk": 12, "def": 7, "vit": 6, "xp": 13, "jw": 46, "faible": "foudre",
		"lieux": [], "niv": [30, 99], "son": "brute", "portee": 2.2},
	"soldat": {"n": "Soldat royal d'Edoria", "modele": "soldat", "h": 1.85, "pv": 54, "atk": 12, "def": 6, "vit": 8, "xp": 13, "jw": 46, "faible": "glace",
		"lieux": [], "niv": [33, 99], "son": "brigand", "portee": 1.9},
	"poisson_ciel": {"n": "Poisson volant", "modele": "poisson", "h": 0.55, "pv": 46, "atk": 11, "def": 4, "vit": 10, "xp": 12, "jw": 40, "faible": "foudre",
		"lieux": [], "niv": [33, 99], "vol": 2.2, "son": "frelon", "portee": 1.6},
	"champi_geant": {"n": "Champignon géant d'Edoria", "modele": "roi_champignon", "teinte": Color(0.9, 0.72, 1.0), "h": 2.0, "pv": 60, "atk": 12, "def": 5, "vit": 5, "xp": 13, "jw": 44, "faible": "feu",
		"lieux": [], "niv": [33, 99], "son": "gelee", "portee": 2.0},
	# gardiens des quêtes
	"golem_mousse": {"n": "Golem de mousse", "modele": "brute", "teinte": Color(0.5, 0.74, 0.42), "h": 3.4, "pv": 230, "atk": 11, "def": 5, "vit": 5, "xp": 110, "jw": 300, "faible": "feu",
		"boss": true, "niv": [1, 99], "son": "brute", "portee": 3.0},
	"barbe_sel": {"n": "Capitaine Barbe-Sel", "modele": "pirate", "teinte": Color(1.0, 0.92, 0.86), "h": 2.6, "pv": 240, "atk": 12, "def": 5, "vit": 8, "xp": 120, "jw": 320, "faible": "foudre",
		"boss": true, "niv": [1, 99], "son": "brigand", "portee": 2.6},
	"wyverne_ombre": {"n": "Wyverne d'ombre", "modele": "wyverne", "teinte": Color(0.46, 0.36, 0.62), "h": 4.2, "pv": 300, "atk": 14, "def": 6, "vit": 11, "xp": 150, "jw": 400, "faible": "foudre",
		"boss": true, "niv": [1, 99], "vol": 3.0, "son": "dragon", "portee": 3.2},
	"vesper": {"n": "Vesper, lieutenant de l'Ombre", "modele": "encapuche", "teinte": Color(0.45, 0.38, 0.6), "h": 2.2, "pv": 320, "atk": 14, "def": 6, "vit": 10, "xp": 160, "jw": 420, "faible": "celeste",
		"boss": true, "niv": [1, 99], "tir": true, "son": "brigand", "portee": 13.0},
	"colosse_fer": {"n": "Colosse de fer", "modele": "colosse", "teinte": Color(0.78, 0.78, 0.84), "h": 4.5, "pv": 380, "atk": 15, "def": 9, "vit": 6, "xp": 180, "jw": 480, "faible": "foudre",
		"boss": true, "niv": [1, 99], "son": "brute", "portee": 3.6},
	"gardien_lune": {"n": "Gardien de la lune", "modele": "spectre_crane", "teinte": Color(0.78, 0.62, 1.0), "h": 4.0, "pv": 360, "atk": 15, "def": 6, "vit": 8, "xp": 180, "jw": 460, "faible": "feu",
		"boss": true, "niv": [1, 99], "vol": 1.0, "tir": true, "son": "spectre", "portee": 15.0},
	"demon_abysses": {"n": "Démon des abysses", "modele": "demon", "teinte": Color(0.82, 0.28, 0.32), "h": 5.0, "pv": 420, "atk": 16, "def": 8, "vit": 8, "xp": 200, "jw": 520, "faible": "celeste",
		"boss": true, "niv": [1, 99], "son": "demon", "portee": 3.8},
	"nox": {"n": "Nox, maître de l'Ombre de Minuit", "modele": "encapuche", "teinte": Color(0.28, 0.18, 0.4), "h": 2.6, "pv": 480, "atk": 18, "def": 9, "vit": 10, "xp": 260, "jw": 700, "faible": "",
		"boss": true, "niv": [1, 99], "tir": true, "son": "demon", "portee": 14.0},
	"roi_vulcain": {"n": "Roi des Vulcains", "modele": "yeti", "teinte": Color(0.95, 0.85, 0.65), "h": 3.8, "pv": 300, "atk": 14, "def": 7, "vit": 7, "xp": 150, "jw": 400, "faible": "feu",
		"boss": true, "niv": [1, 99], "son": "yeti", "portee": 3.2},
	"dame_blanche": {"n": "Dame blanche de Worthen", "modele": "spectre", "teinte": Color(1.0, 1.0, 1.0), "h": 3.0, "pv": 280, "atk": 13, "def": 5, "vit": 8, "xp": 140, "jw": 380, "faible": "celeste",
		"boss": true, "niv": [1, 99], "vol": 0.8, "tir": true, "son": "spectre", "portee": 14.0},
	"gardien_arbre": {"n": "Gardien corrompu de Tenrya", "modele": "brute", "teinte": Color(0.48, 0.4, 0.26), "h": 5.0, "pv": 500, "atk": 18, "def": 10, "vit": 6, "xp": 260, "jw": 700, "faible": "feu",
		"boss": true, "niv": [1, 99], "son": "brute", "portee": 4.0},
	"colosse_royal": {"n": "Colosse royal d'Edoria", "modele": "robot", "teinte": Color(1.0, 0.86, 0.52), "h": 5.5, "pv": 560, "atk": 19, "def": 11, "vit": 6, "xp": 280, "jw": 800, "faible": "foudre",
		"boss": true, "niv": [1, 99], "son": "brute", "portee": 4.2},
	"roi_poisson": {"n": "Roi des poissons-ciel", "modele": "poisson", "teinte": Color(1.0, 0.76, 0.42), "h": 2.2, "pv": 500, "atk": 18, "def": 9, "vit": 9, "xp": 260, "jw": 700, "faible": "glace",
		"boss": true, "niv": [1, 99], "vol": 3.0, "tir": true, "son": "frelon", "portee": 14.0},
	"chevalier_noir": {"n": "Chevalier noir errant", "modele": "soldat", "teinte": Color(0.26, 0.26, 0.32), "h": 2.6, "pv": 360, "atk": 16, "def": 9, "vit": 8, "xp": 180, "jw": 460, "faible": "foudre",
		"boss": true, "niv": [1, 99], "son": "brigand", "portee": 2.8},
	"champion": {"n": "Champion des Grands Jeux", "modele": "soldat", "teinte": Color(1.0, 0.86, 0.42), "h": 2.4, "pv": 400, "atk": 17, "def": 8, "vit": 10, "xp": 200, "jw": 520, "faible": "glace",
		"boss": true, "niv": [1, 99], "son": "brigand", "portee": 2.6},
	# gardiens des donjons
	"roi_champignon": {"n": "Roi champignon", "modele": "roi_champignon", "teinte": Color(0.75, 0.95, 0.7), "h": 3.6, "pv": 260, "atk": 12, "def": 5, "vit": 5, "xp": 120, "jw": 300, "faible": "feu",
		"boss": true, "niv": [6, 6], "son": "brute", "portee": 3.0},
	"dragon": {"n": "Dragon des cendres", "modele": "dragon", "h": 7.0, "pv": 420, "atk": 16, "def": 7, "vit": 9, "xp": 200, "jw": 600, "faible": "glace",
		"boss": true, "niv": [24, 24], "vol": 3.0, "tir": true, "son": "dragon", "portee": 16.0},
	"seigneur_os": {"n": "Seigneur des os", "modele": "squelette_guerrier", "teinte": Color(1.0, 0.85, 0.6), "h": 3.4, "pv": 300, "atk": 13, "def": 6, "vit": 7, "xp": 140, "jw": 360, "faible": "celeste",
		"boss": true, "niv": [14, 14], "son": "squelette", "portee": 3.0},
	"grand_demon": {"n": "Seigneur du Cube", "modele": "demon", "teinte": Color(1.0, 0.45, 0.4), "h": 4.4, "pv": 380, "atk": 15, "def": 7, "vit": 8, "xp": 180, "jw": 480, "faible": "celeste",
		"boss": true, "niv": [22, 22], "son": "demon", "portee": 3.4},
	"reine_spectre": {"n": "Dame des brumes", "modele": "spectre_crane", "teinte": Color(0.8, 0.85, 1.0), "h": 3.8, "pv": 280, "atk": 13, "def": 5, "vit": 8, "xp": 130, "jw": 340, "faible": "feu",
		"boss": true, "niv": [12, 12], "vol": 1.0, "tir": true, "son": "spectre", "portee": 15.0},
}

const HAUTEUR := {"loup": 2.69, "renard": 2.68, "cerf": 4.21, "crabe": 1.52, "yeti": 2.63, "chauve": 4.53, "spectre": 3.37, "spectre_crane": 3.34,
	"squelette": 5.10, "squelette_guerrier": 3.05, "goule": 1.19, "gobelin": 2.96, "brute": 3.05, "champignon": 3.30, "gelee": 1.88, "crapaud": 1.40,
	"frelon": 2.02, "raptor": 6.02, "dragonnet": 3.21, "wyverne": 3.66, "demon": 2.93, "diablotin": 2.87, "brigand": 2.71, "pirate": 1.60,
	"roi_champignon": 3.44, "dragon": 3.14, "chien": 3.19, "colosse": 3.00, "demon_bleu": 2.64, "encapuche": 1.83, "poisson": 0.22, "robot": 0.89, "soldat": 2.11}

## les monstres et les gardiens de la version 1.5 (quêtes) dans la Refonte
const DE_15 := {"loup": "loup", "loupN": "loup_ombre", "sanglier": "sanglier", "champi": "champignon", "crabe": "crabe", "vulcain": "vulcain",
	"yeti": "yeti", "bandit": "brigand", "spectre": "spectre", "spectreL": "spectre_lunaire", "chauve": "chauve", "golemP": "golem_pierre",
	"chevalier": "chevalier", "demonL": "demon_lunaire", "loupSacre": "loup_sacre", "espritT": "esprit_tenrya", "golemT": "sentinelle_tenrya",
	"soldat": "soldat", "poissonCiel": "poisson_ciel", "champiG": "champi_geant",
	"golem": "golem_mousse", "pirate": "barbe_sel", "wyverne": "wyverne_ombre", "vesper": "vesper", "colosse": "colosse_fer", "gardien": "gardien_lune",
	"demon": "demon_abysses", "nox": "nox", "roiVulcain": "roi_vulcain", "dameBlanche": "dame_blanche", "gardienArbre": "gardien_arbre",
	"colosseRoyal": "colosse_royal", "roiPoisson": "roi_poisson", "chevalierNoir": "chevalier_noir", "champion": "champion"}

static func echelle(id: String) -> float:
	var d: Dictionary = M.get(id, M.loup)
	return float(d.h) / float(HAUTEUR.get(String(d.modele), 2.0))

## le gardien de chaque thème de donjon
const GARDIENS := {"grotte": "roi_champignon", "cristal": "roi_champignon", "crypte": "seigneur_os", "lune": "reine_spectre", "nirvanis": "seigneur_os",
	"tour": "seigneur_os", "corbeau": "reine_spectre", "cube": "grand_demon", "manoir": "reine_spectre"}

## les animations, par rôle : noms cherchés à la fin du nom d'animation (dans l'ordre)
const ANIMS := {
	"repos": ["Idle", "Flying_Idle", "Bat_Flying", "Dragon_Flying", "Flying", "Skeleton_Idle", "Frog_Idle", "Velociraptor_Idle", "Attacking_Idle"],
	"marche": ["Walk", "Flying_Idle", "Bat_Flying", "Dragon_Flying", "Flying", "Skeleton_Running", "Frog_Jump", "Velociraptor_Walk"],
	"course": ["Gallop", "Run", "Fast_Flying", "Bat_Flying", "Dragon_Flying", "Flying", "Skeleton_Running", "Velociraptor_Run", "Frog_Jump", "Walk"],
	"attaque": ["Attack", "Bite_Front", "Punch", "Headbutt", "Attack_Headbutt", "Dagger_Attack", "Sword", "Weapon", "Bat_Attack", "Dragon_Attack", "Skeleton_Attack", "Frog_Attack", "Velociraptor_Attack", "Idle_Attack"],
	"attaque2": ["Attack_Kick", "Dagger_Attack2", "Bat_Attack2", "Dragon_Attack2", "Headbutt", "Bite_InPlace"],
	"touche": ["HitReact", "HitRecieve", "Idle_HitReact_Left", "RecieveHit", "Bat_Hit", "Dragon_Hit"],
	"mort": ["Death", "Bat_Death", "Dragon_Death", "Skeleton_Death", "Frog_Death", "Velociraptor_Death"],
}

static func anim(liste: PackedStringArray, role: String) -> String:
	for cle in ANIMS.get(role, []):
		var c := String(cle).to_lower()
		for a in liste:
			var court := String(a).get_slice("|", String(a).get_slice_count("|") - 1).to_lower()
			if court == c: return a
	for cle in ANIMS.get(role, []):
		var c := String(cle).to_lower()
		for a in liste:
			if String(a).to_lower().contains(c): return a
	return ""

## caractéristiques à ce niveau (comme la version 1.5 : +30 % de PV et d'attaque par niveau) ; les gardiens aussi
static func stats(id: String, niv: int) -> Dictionary:
	var d: Dictionary = M.get(id, M.loup)
	var k := 1.0 + 0.3 * float(niv - 1)
	return {"pv": roundi(float(d.pv) * k), "atk": float(d.atk) * k, "def": float(d.def) + 1.3 * float(niv - 1),
		"xp": roundi(float(d.xp) * (1.0 + 0.35 * float(niv - 1)) * 2.0), "jw": roundi(float(d.jw) * (1.0 + 0.25 * float(niv - 1)))}

## les monstres possibles dans un milieu, au niveau donné (niveau minimal atteint)
static func candidats(lieu: String, niv: int) -> Array:
	var out := []
	for id in M:
		var d: Dictionary = M[id]
		if bool(d.get("boss", false)): continue
		if not (lieu in (d.get("lieux", []) as Array)): continue
		if niv < int((d.niv as Array)[0]): continue
		out.append(id)
	return out

## les monstres d'un donjon selon son thème
static func du_donjon(theme: String) -> Array:
	var out := []
	for id in M:
		var d: Dictionary = M[id]
		for l in d.get("lieux", []):
			if String(l).begins_with("donjon:") and theme in String(l).substr(7).split(","): out.append(id)
	return out if not out.is_empty() else ["squelette", "chauve"]
