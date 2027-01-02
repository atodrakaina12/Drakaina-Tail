extends Node3D
## Drakaina Tail 3 — le nouveau royaume de Fiora (la Refonte, reconstruite étape par étape, devenue le jeu en 3.0.0).
## On s'y promène à pied, on peut voler (F) et se téléporter en cliquant sur la carte (M).
## Arguments de test : --vue=<nom> [--out=fichier.png] [--frames=N] [--heure=H] [--q=0..3]

var terrain: Terrain
var couvert: Couvert
var foret: Foret
var nuages_test := -1.0
var heures_test: Array[float] = []
var heure_vue := -1.0
var eaux: Eaux
var ponts: Ponts
var villes: Villes
var sites: Sites
const VERSION_JEU := "Version 3.3.3"
var etat := "jeu"                   # « titre », « creation » ou « jeu »
var titre: EcranTitre
var creation: Creation
var perso_actuel := {}              # nom, magie, apparence
var interface: CanvasLayer
var _titre_t := 0.0
var _t_sauve := 0.0
var donjon: Donjon = null          # le donjon où l'on est (null : dehors)
var deplacements: Deplacements     # monture (X) et barques (E)
var habitants: Habitants           # les habitants des villes
var dialogue: Dialogue             # la boîte de dialogue
var sons: SonsMonde                # pas, ambiances, bruits du monde et musique
var combat: Combat                 # le combat, la magie, les monstres (étape 14)
var quetes: Quetes                 # les quêtes (étape 15)
var journal: Journal               # J : le journal des quêtes
var commerces: Commerces           # épiciers, armuriers, auberges, coches (étape 16)
var secrets: LieuxSecrets         # les lieux cachés du royaume (3.3)
var details: Details              # les petits détails autour du joueur (3.3)
var coffres: Coffres               # les coffres des donjons
var boutique: Boutique             # la boutique ouverte
var menu_mage: MenuMage            # I : sac, équipement, personnage
var compte: Compte                 # le compte Drakaina Tail et la sauvegarde en ligne (étape 17)
var social: Social                 # amis, discussion, groupe, guildes
var discussion: BoiteDiscussion    # T : discuter
var joueurs: AutresJoueurs         # les autres joueurs de la Refonte dans le monde
var menu_social: MenuSocial        # O : amis et guildes
var pause_menu: MenuPause          # Échap en jeu
var crash_precedent := ""          # le jeu s'est fermé tout seul la dernière fois : pendant quoi
var _parle_a: Habitants.Habitant = null
var _dehors := Vector3.ZERO        # où l'on ressort
var _dehors_regard := Vector3.FORWARD
var sky: SkyCycle
var rig: CameraRig
var player: Player
var flying := false
var fly_cam: Camera3D
var fly_speed := 80.0
var fly_yaw := 0.0
var fly_pitch := -0.2
var quality := 2
var hud: Label
var help: Label
var map_ui: Control                # la carte du royaume (M) : une CarteRoyaume
var carte: CarteRoyaume
var vue := ""
var test := ""
var out_path := ""
var frames := 30
var hud_t := 0.0

const VUES := {
	# nom : [u, v, hauteur au-dessus du sol, u visé, v visé, hauteur visée, heure]
	"plaines": [0.3815, 0.5225, 2.0, 0.402, 0.404, 250.0, 16.5],
	"magnelia": [0.366, 0.498, 14.0, 0.40, 0.47, 60.0, 17.2],
	"montagne": [0.386, 0.432, 30.0, 0.402, 0.404, 500.0, 15.0],
	"neige": [0.300, 0.205, 3.0, 0.42, 0.10, 1400.0, 15.5],
	"desert": [0.352, 0.888, 2.0, 0.30, 0.92, 0.0, 17.5],
	"canyon": [0.692, 0.872, 25.0, 0.672, 0.886, -80.0, 16.0],
	"plage": [0.2935, 0.616, 2.0, 0.262, 0.626, 0.0, 18.0],
	"foret": [0.441, 0.478, 1.8, 0.452, 0.470, 1.0, 15.5],
	"savane": [0.40, 0.786, 1.8, 0.40, 0.83, 0.0, 16.5],
	"toundra": [0.33, 0.236, 1.8, 0.34, 0.19, 30.0, 14.0],
	"joueur": [0.3815, 0.5225, 3.2, 0.3835, 0.5195, 1.0, 17.4],
	"contre_jour": [0.3815, 0.5225, 1.5, 0.37, 0.525, 1.0, 17.72],
	"haut_champs": [0.366, 0.498, 60.0, 0.38, 0.51, 0.0, 17.0],
	"lac": [0.5239, 0.4554, 1.8, 0.56491, 0.47032, 0.0, 17.4],
	"aerien": [0.355, 0.575, 700.0, 0.47, 0.45, 0.0, 16.8],
	"sol": [0.3815, 0.5225, 1.7, 0.3816, 0.5222, 0.0, 14.0],
	"cote_haut": [0.305, 0.50, 300.0, 0.27, 0.50, 0.0, 15.0],
	"cote": [0.3005, 0.488, 30.0, 0.235, 0.505, 0.0, 17.6],
	"pre": [0.3815, 0.5225, 1.6, 0.395, 0.505, 2.0, 17.3],
	"pre_bas": [0.3815, 0.5225, 0.6, 0.383, 0.5205, 0.0, 17.6],
	"champs": [0.366, 0.498, 3.0, 0.375, 0.505, 0.0, 16.8],
	"lisiere": [0.432, 0.482, 1.8, 0.442, 0.474, 1.0, 16.0],
	"sous_bois": [0.44174, 0.48166, 1.7, 0.4432, 0.4812, 3.0, 15.0],
	"lisiere2": [0.42471, 0.48679, 1.7, 0.42169, 0.48816, 5.0, 16.0],
	"foret_haut": [0.425, 0.495, 70.0, 0.445, 0.475, 0.0, 16.3],
	"sapins": [0.28171, 0.18777, 1.8, 0.27869, 0.1864, 6.0, 14.5],
	"jungle": [0.51096, 0.72903, 1.8, 0.51425, 0.72903, 8.0, 15.5],
	"palmiers": [0.2490, 0.6290, 1.8, 0.2465, 0.6315, 4.0, 17.0],
	"riviere": [0.37137, 0.49266, 1.7, 0.3695, 0.495, 0.0, 16.0],
	"torrent": [0.32333, 0.50047, 2.0, 0.32587, 0.50124, 2.0, 16.0],
	"roseaux": [0.39594, 0.53296, 1.7, 0.39198, 0.53204, 0.3, 17.0],
	"cascade": [0.80232, 0.1026, 25.0, 0.80328, 0.10406, 0.0, 14.5],
	# le ciel à différentes heures (dernier nombre : couverture nuageuse)
	"ciel_aube": [0.5239, 0.4554, 1.8, 0.56491, 0.47032, 0.0, 6.3, 0.45],
	"ciel_midi": [0.3815, 0.5225, 3.2, 0.3835, 0.5195, 1.0, 12.5, 0.4],
	"ciel_couvert": [0.3815, 0.5225, 2.0, 0.402, 0.404, 250.0, 13.0, 0.85],
	"ciel_apresmidi": [0.425, 0.495, 70.0, 0.445, 0.475, 0.0, 16.6, 0.35],
	"ciel_couchant": [0.2490, 0.6290, 1.8, 0.2043, 0.6388, 60.0, 17.75, 0.5],
	"ciel_nuit": [0.5239, 0.4554, 1.8, 0.56491, 0.47032, 0.0, 23.0, 0.3],
	# Magnélia
	"ville_place": [0.37059, 0.49118, 1.8, 0.36993, 0.48955, 7.0, 12.5, 0.3, 1],
	"ville_cathedrale": [0.37567, 0.48943, 1.7, 0.37509, 0.48896, 17.0, 10.0, 0.3, 1],
	"ville_guilde": [0.36493, 0.49789, 2.0, 0.36187, 0.49639, 9.0, 15.5, 0.3, 1],
	"ville_vue": [0.37097, 0.50234, 70.0, 0.37071, 0.48975, 0.0, 16.2, 0.3, 1],
	"ville_quais": [0.3673, 0.49432, 1.8, 0.37223, 0.49284, 3.0, 17.0, 0.3, 1],
	"ville_parc": [0.37399, 0.4973, 1.8, 0.3737, 0.49597, 14.0, 14.0, 0.3, 1],
	"ville_ruelle": [0.37025, 0.48739, 1.7, 0.3705, 0.48661, 2.2, 13.0, 0.3, 1],
	"ville_rue": [0.36324, 0.50024, 1.7, 0.36248, 0.50028, 3.0, 11.0, 0.3, 1],
	"ville_nuit": [0.37097, 0.50234, 70.0, 0.37071, 0.48975, 0.0, 22.5, 0.3, 1],
	"oak_place2": [0.3385, 0.54521, 1.8, 0.33735, 0.54413, 7.0, 15.0, 0.3, 1],
	"ville_place2": [0.37093, 0.49104, 1.8, 0.36993, 0.48955, 7.0, 12.5, 0.3, 1],
	"hosenka_rue": [0.46205, 0.35656, 1.7, 0.4625, 0.35716, 3.0, 15.0, 0.3, 1],
	"hosenka_ruelle": [0.46664, 0.36005, 1.7, 0.46706, 0.36064, 2.2, 15.0, 0.3, 1],
	"site_oakruines": [0.331, 0.5573, 4, 0.32983, 0.55786, 3, 15.5, 0.3, 1],
	"site_refuge": [0.39795, 0.414, 3, 0.39722, 0.41431, 4, 14, 0.3, 1],
	"site_manoir": [0.46442, 0.39612, 4, 0.46387, 0.39795, 8, 15.0, 0.3, 1],
	"site_ruines": [0.46881, 0.58447, 3, 0.46997, 0.58496, 3, 16, 0.3, 1],
	"site_nirvanis": [0.3905, 0.6936, 31.5, 0.39478, 0.69482, 22, 15, 0.3, 1],
	"site_dragons": [0.51924, 0.6781, 8, 0.51978, 0.67993, 1, 15, 0.3, 1],
	"site_tour": [0.27267, 0.42638, 118.4, 0.26733, 0.427, 95, 15, 0.3, 1],
	"site_tombe": [0.21451, 0.48642, 7.7, 0.21436, 0.48682, 1.2, 15.5, 0.3, 1],
	"site_corbeau": [0.35529, 0.26061, 5, 0.35522, 0.26196, 28, 15.5, 0.3, 1],
	"site_tartare": [0.44559, 0.22464, 40, 0.44482, 0.22998, 110, 15, 0.3, 1],
	"site_aurores": [0.19912, 0.06197, 41.2, 0.19946, 0.06274, 2, 13, 0.3, 1],
	"site_lune": [0.2585, 0.62555, 11.8, 0.25747, 0.62442, 7, 16, 0.3, 1],
	"site_tenrya": [0.23268, 0.50017, 24.8, 0.23224, 0.49971, 4, 15, 0.3, 1],
	"crocus_vue": [0.48412, 0.50174, 114.4, 0.50024, 0.49243, 0.0, 14.0, 0.3, 1],
	"crocus_palais": [0.49903, 0.49341, 1.8, 0.49737, 0.49475, 12.0, 15.0, 0.3, 1],
	"crocus_cathedrale": [0.50083, 0.49378, 1.7, 0.50155, 0.49396, 17.0, 15.0, 0.3, 1],
	"crocus_place": [0.49958, 0.49252, 1.8, 0.50141, 0.49227, 7.0, 15.0, 0.3, 1],
	"crocus_ruelle": [0.49574, 0.48842, 1.7, 0.49498, 0.48838, 2.2, 15.0, 0.3, 1],
	"sablor_vue": [0.34449, 0.85057, 57.5, 0.34985, 0.85986, 0.0, 14.0, 0.3, 1],
	"sablor_rue": [0.35742, 0.86137, 1.7, 0.35666, 0.86154, 3.0, 15.0, 0.3, 1],
	"sablor_ruelle": [0.35135, 0.86212, 1.7, 0.35157, 0.86291, 2.2, 15.0, 0.3, 1],
	"sablor_eglise": [0.3501, 0.86019, 1.7, 0.35071, 0.86027, 8.0, 11.0, 0.3, 1],
	"givrelune_vue": [0.29932, 0.17905, 54.8, 0.29932, 0.1687, 0.0, 14.0, 0.3, 1],
	"givrelune_place": [0.29989, 0.16878, 1.8, 0.29837, 0.16856, 7.0, 15.0, 0.3, 1],
	"givrelune_rue": [0.30623, 0.16714, 1.7, 0.30556, 0.16749, 3.0, 15.0, 0.3, 1],
	"givrelune_eglise": [0.3001, 0.16839, 1.7, 0.30048, 0.16791, 8.0, 11.0, 0.3, 1],
	"edocite_vue": [0.9248, 0.46286, 73.3, 0.9248, 0.44995, 0.0, 14.0, 0.3, 1],
	"edocite_rue": [0.93312, 0.45298, 1.7, 0.93322, 0.45224, 3.0, 15.0, 0.3, 1],
	"edocite_place": [0.92529, 0.45027, 1.8, 0.92396, 0.4494, 7.0, 15.0, 0.3, 1],
	"edocite_eglise": [0.92561, 0.4502, 1.7, 0.9262, 0.45006, 8.0, 11.0, 0.3, 1],
	"v15_vue": [0.33341, 0.72192, 45.0, 0.33984, 0.72192, 0.0, 14.0, 0.3, 1],
	"v15_rue": [0.34312, 0.72127, 1.7, 0.3424, 0.72112, 3.0, 15.0, 0.3, 1],
	"v15_eglise": [0.33965, 0.72186, 1.7, 0.33937, 0.7224, 6.0, 11.0, 0.3, 1],
	"hosenka_vue": [0.47441, 0.37508, 72.3, 0.46802, 0.36401, 0.0, 14.0, 0.3, 1],
	"hosenka_place": [0.46748, 0.36423, 1.8, 0.46891, 0.36366, 7.0, 15.0, 0.3, 1],
	"sabre_vue": [0.53491, 0.53955, 45.0, 0.53979, 0.53955, 0.0, 14.0, 0.3, 1],
	"sabre_guilde": [0.53949, 0.53923, 1.8, 0.53978, 0.54051, 8.0, 15.0, 0.3, 1],
	"pegase_guilde": [0.43218, 0.3715, 1.8, 0.43093, 0.37189, 8.0, 15.0, 0.3, 1],
	"pegase_vue": [0.42944, 0.3676, 45.0, 0.43188, 0.37183, 0.0, 14.0, 0.3, 1],
	"kharzem_vue": [0.68064, 0.87666, 50.9, 0.68555, 0.86816, 0.0, 14.0, 0.3, 1],
	"portbanquise_vue": [0.04517, 0.13458, 59.0, 0.04517, 0.14551, 0.0, 14.0, 0.3, 1],
	"v8_vue": [0.63683, 0.41462, 45.0, 0.63989, 0.41992, 0.0, 14.0, 0.3, 1],
	"v8_eglise": [0.63987, 0.41972, 1.7, 0.63926, 0.41969, 6.0, 11.0, 0.3, 1],
	"oak_place": [0.33822, 0.5454, 1.8, 0.33735, 0.54413, 7.0, 15.0, 0.3, 1],
	"oak_eglise": [0.33706, 0.54476, 1.7, 0.33649, 0.54497, 8.0, 11.0, 0.3, 1],
	"onibus_vue": [0.33077, 0.43848, 66.7, 0.34277, 0.43848, 0.0, 14.0, 0.3, 1],
	"freesia_vue": [0.33449, 0.65386, 67.5, 0.34497, 0.65991, 0.0, 14.0, 0.3, 1],
	"freesia_rue": [0.35167, 0.66595, 1.7, 0.35095, 0.66567, 3.0, 15.0, 0.3, 1],
	# routes, chemins et ponts
	"route_royale": [0.48517, 0.4476, 1.7, 0.48599, 0.44719, 0.6, 10.5, 0.35],
	"route_terre": [0.6648, 0.39831, 1.6, 0.66548, 0.39797, 0.5, 11.5, 0.35],
	"sentier": [0.43558, 0.56834, 1.7, 0.43484, 0.56792, 1.2, 14.5, 0.35],
	"pont_pierre": [0.34724, 0.49915, 2.32, 0.34795, 0.50021, 3.11, 15.5, 0.35],
	"pont_bois": [0.42365, 0.75073, 4.14785, 0.42452, 0.75066, 3.66515, 9.5, 0.35, 1],
	"aerien_routes": [0.49231, 0.5083, 180.0, 0.50146, 0.49426, 0.0, 16.4, 0.35],
}

func _setup_inputs():
	var keys := {
		"avancer": [KEY_W, KEY_UP], "reculer": [KEY_S, KEY_DOWN], "gauche": [KEY_A], "droite": [KEY_D],
		"sprint": [KEY_SHIFT], "marcher": [KEY_CTRL], "marche_bascule": [KEY_V], "sauter": [KEY_SPACE],
		"cam_gauche": [KEY_LEFT], "cam_droite": [KEY_RIGHT], "cam_haut": [KEY_PAGEUP], "cam_bas": [KEY_PAGEDOWN],
		"voler": [KEY_F], "carte": [KEY_M], "plein_ecran": [KEY_F11], "qualite": [KEY_F2],
		"heure_moins": [KEY_BRACKETLEFT, KEY_KP_SUBTRACT], "heure_plus": [KEY_BRACKETRIGHT, KEY_KP_ADD], "heure_pause": [KEY_P],
		"menu": [KEY_ESCAPE], "interagir": [KEY_E], "monture": [KEY_X],
	}
	for a in keys:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.2)
		for k in keys[a]:
			var e := InputEventKey.new()
			if k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_V, KEY_F, KEY_M, KEY_P, KEY_E, KEY_X]: e.physical_keycode = k
			else: e.keycode = k
			InputMap.action_add_event(a, e)
	var pads := {"gauche": [JOY_AXIS_LEFT_X, -1.0], "droite": [JOY_AXIS_LEFT_X, 1.0], "avancer": [JOY_AXIS_LEFT_Y, -1.0], "reculer": [JOY_AXIS_LEFT_Y, 1.0],
		"cam_gauche": [JOY_AXIS_RIGHT_X, -1.0], "cam_droite": [JOY_AXIS_RIGHT_X, 1.0], "cam_haut": [JOY_AXIS_RIGHT_Y, -1.0], "cam_bas": [JOY_AXIS_RIGHT_Y, 1.0]}
	for a in pads:
		var e := InputEventJoypadMotion.new(); e.axis = pads[a][0]; e.axis_value = pads[a][1]
		InputMap.action_add_event(a, e)
	for pair in [["sauter", JOY_BUTTON_A], ["sprint", JOY_BUTTON_LEFT_SHOULDER], ["carte", JOY_BUTTON_BACK], ["voler", JOY_BUTTON_Y], ["interagir", JOY_BUTTON_X], ["monture", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new(); e.button_index = pair[1]
		InputMap.action_add_event(pair[0], e)
	Touches.installer()

func _ready():
	# le nom du projet (« Drakaina Tail - Refonte ») reste tel quel : c'est lui qui range les parties sur l'ordinateur
	get_window().title = "Drakaina Tail"
	var heure := -1.0
	var q_donnee := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vue="): vue = a.substr(6)
		elif a.begins_with("--out="): out_path = a.substr(6)
		elif a.begins_with("--frames="): frames = int(a.substr(9))
		elif a.begins_with("--heure="): heure = float(a.substr(8))
		elif a.begins_with("--q="): quality = int(a.substr(4)); q_donnee = true
		elif a.begins_with("--test="): test = a.substr(7)
		elif a.begins_with("--arbres="): Foret.mode_test = int(a.substr(9))
		elif a == "--sans_taa": get_viewport().use_taa = false
		elif a.begins_with("--nuages="): nuages_test = float(a.substr(9))
		elif a.begins_with("--heures="):
			for h in a.substr(9).split(","): heures_test.append(float(h))
	if vue == "" and test == "": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	# les réglages du joueur (qualité, plein écran, souris…) ; le journal de session (fermeture brutale ?)
	Reglages.charger()
	if not q_donnee and vue == "" and test == "": quality = clampi(int(Reglages.valeurs.qualite), 0, 3)
	var normal := vue == "" and test == ""
	if normal:
		_debut_session()
		Hd.arriere = true
		etat = "chargement"; get_tree().paused = true        # rien ne bouge tant que le royaume n'est pas prêt
		get_viewport().disable_3d = true                     # inutile de dessiner un monde à moitié construit
		_ecran_ch = Chargement.new(); add_child(_ecran_ch)
		ResourceLoader.load_threaded_request(String(Actor.MODELS.fille))      # le personnage, le plus long à lire
		await _souffle(0.02, "Le royaume s'éveille…", true)
	_setup_inputs()
	WD.load_all()
	await _souffle(0.08, "Le ciel et les montagnes…")
	sky = SkyCycle.new(); sky.name = "Ciel"; add_child(sky)
	sky.setup(self, quality)
	_big_world_air()
	terrain = Terrain.new(); terrain.name = "Sol"; add_child(terrain)
	terrain.setup(quality)
	await _souffle(0.14, "Les mers et les rivières…")
	eaux = Eaux.new(); eaux.name = "Eaux"; add_child(eaux)
	eaux.setup()
	await _souffle(0.18, "")
	ponts = Ponts.new(); ponts.name = "Ponts"; add_child(ponts)
	ponts.setup()
	await _souffle(0.2, "Les prairies et les forêts…")
	couvert = Couvert.new(); couvert.name = "Vegetation"; add_child(couvert)
	couvert.setup(terrain.mat, quality)
	await _souffle(0.24, "")
	foret = Foret.new(); foret.name = "Arbres"; add_child(foret)
	foret.setup(terrain.mat, quality)
	await _souffle(0.3, "Les villes et les villages…")
	villes = Villes.new(); villes.name = "Villes"; add_child(villes)
	await villes.setup(foret, func(k: float): await _souffle(0.3 + 0.4 * k, ""))
	await _souffle(0.7, "Les ruines et les donjons…")
	sites = Sites.new(); sites.name = "Sites"; add_child(sites)
	sites.construire(foret)
	sites.entree.connect(_entrer_donjon)
	await _souffle(0.74, "Les habitants…")
	habitants = Habitants.new(); habitants.name = "Habitants"; add_child(habitants)
	habitants.setup()
	habitants.jeu = self
	var obst := Colliders.new(); obst.name = "Obstacles"; add_child(obst); obst.setup_group()
	await _souffle(0.78, "Ton mage…")
	rig = CameraRig.new(); rig.name = "CameraRig"; add_child(rig)
	rig.cam.far = 40000.0
	fly_cam = Camera3D.new(); fly_cam.name = "CameraVol"; fly_cam.fov = 64.0; fly_cam.near = 0.1; fly_cam.far = 40000.0
	add_child(fly_cam)
	if normal:
		while ResourceLoader.load_threaded_get_status(String(Actor.MODELS.fille)) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await _souffle(0.8, "", true)
		var mf := ResourceLoader.load_threaded_get(String(Actor.MODELS.fille)) as PackedScene
		if mf: Actor._scenes["fille"] = mf
	player = Player.new(); player.name = "Joueur"
	add_child(player)
	player.setup("fille", rig)
	var start: Dictionary = WD.lieu("magnolia")
	teleport(float(start.get("x", -4000.0)), float(start.get("z", 0.0)))
	rig.cam.current = true
	await _souffle(0.86, "")
	_build_ui()
	await _souffle(0.9, "Les derniers préparatifs…")
	deplacements = Deplacements.new(); deplacements.name = "Deplacements"; add_child(deplacements)
	deplacements.setup(self)
	dialogue = Dialogue.new(); dialogue.name = "Dialogue"; interface.add_child(dialogue)
	dialogue.fini.connect(_fin_dialogue)
	await _souffle(0.95, "")
	sons = SonsMonde.new(); sons.name = "Sons"; add_child(sons)
	sons.process_mode = Node.PROCESS_MODE_ALWAYS     # la musique continue pendant la pause
	sons.setup(self)
	combat = Combat.new(); combat.name = "Combat"; add_child(combat)
	combat.setup(self)
	quetes = Quetes.new(); quetes.name = "Quetes"; add_child(quetes)
	quetes.setup(self)
	commerces = Commerces.new(); commerces.name = "Commerces"; add_child(commerces)
	commerces.setup(self)
	coffres = Coffres.new(); coffres.name = "Coffres"; add_child(coffres)
	coffres.setup(self)
	secrets = LieuxSecrets.new(); secrets.name = "LieuxSecrets"; add_child(secrets); secrets.setup(self)
	details = Details.new(); details.name = "Details"; add_child(details); details.setup(self)
	Compte.interdit = test != "" or vue != ""
	compte = Compte.new(); compte.name = "Compte"; add_child(compte)
	social = Social.new(); social.name = "Social"; add_child(social)
	social.C = compte
	social.me_info = _moi_reseau
	social.note.connect(func(t: String, _k: String): if etat == "jeu": _toast(t))
	discussion = BoiteDiscussion.new(); discussion.name = "Discussion"; interface.add_child(discussion)
	discussion.setup(social, compte)
	discussion.ferme.connect(func():
		rig.menu_open = menu_social != null
		if etat == "jeu" and menu_social == null: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	joueurs = AutresJoueurs.new(); joueurs.name = "AutresJoueurs"; add_child(joueurs)
	joueurs.setup(self)
	compte.session_changed.connect(_session_compte)
	if not Compte.interdit: compte.boot()
	Reglages.deja(quality); Reglages.essai = test != ""
	if vue == "" and test == "": Reglages.appliquer(self)
	if heure >= 0.0: sky.hour = heure
	if nuages_test >= 0.0: sky.couverture = nuages_test
	if test != "":
		_run_test()
	elif vue != "":
		_run_vue()
	else:
		get_tree().paused = false
		await _prechauffer()
		_ouvrir_titre()
		for k in 3: await _souffle(1.0, "Bienvenue à Fiora !", true)
		_ecran_ch.finir(); _ecran_ch = null
		_pret = true

## La carte graphique prépare chaque matière la première fois qu'elle la dessine : plusieurs secondes, parfois plus d'une
## minute après une mise à jour. Jusqu'à la 3.3.2, tout se faisait dans une seule image et l'écran restait figé à 95 %.
## Maintenant le royaume se dévoile morceau par morceau derrière l'écran de chargement, et la barre avance.
func _prechauffer() -> void:
	etat = "prechauffe"; _etape(ETAPE_IMAGE)
	var d := _depart_guilde(); var n: Vector3 = d[1]
	var p := Vector3((d[0] as Vector3).x, 0.0, (d[0] as Vector3).z) + n * 6.0
	p.y = WD.h(p.x, p.z)
	player.global_position = p; player.facing = atan2(n.x, n.z); player.frozen = true
	rig.enabled = false; flying = true; fly_cam.current = true
	sky.hour = 17.4
	var o := p + n * 5.0 + Vector3(0, 2.2, 0)
	fly_cam.global_position = o; fly_cam.look_at(p + Vector3(0, 1.4, 0), Vector3.UP)
	terrain.update_view(o); eaux.follow(o); couvert.update_view(o); foret.update_view(o)
	var groupes := [["le ciel", []], ["la terre", [terrain]], ["les villes", [villes, sites, ponts]], ["les prairies", [couvert]], ["les forêts", [foret]],
		["les mers et les rivières", [eaux]], ["les mages", [player]], ["les derniers détails", [details, secrets, habitants, deplacements]]]
	var avant := {}
	for g in groupes:
		for nd in g[1]: if nd is Node3D: avant[nd] = nd.visible; nd.visible = false
	var i := 0
	for g in groupes:
		i += 1
		await _souffle(0.7 + 0.28 * float(i) / (groupes.size() + 1), "Préparation des graphismes (%d/%d) : %s…" % [i, groupes.size(), g[0]], true)
		for nd in g[1]: if nd is Node3D: nd.visible = avant[nd]
		get_viewport().disable_3d = false
		# la caméra regarde la ville, puis le mage : les matières de près et de loin
		await get_tree().process_frame
		await get_tree().process_frame
	fly_cam.look_at(o - Vector3(n.z, 0.05, -n.x) * 10.0, Vector3.UP)
	await _souffle(0.98, "", true)
	fly_cam.look_at(o + n * 10.0, Vector3.UP)
	await _souffle(0.99, "", true)

const ETAPE_IMAGE := "préparation des graphismes"

## un monde de 32 km : la brume et la perspective aérienne sont réglées par le ciel (SkyCycle)
func regler_interface() -> void:
	var v: Dictionary = Reglages.valeurs
	if help:
		var T := func(a: String) -> String: return Touches.nom(a)
		help.text = "%s %s %s %s : marcher · %s : courir · %s : sauter · %s : frapper · %s-%s : sorts · %s : potion · %s : éther · %s : esquiver · %s : cible · %s : parler, entrer · %s : quêtes · %s : sac · %s : amis · %s : discuter · %s : monture · %s : carte · Échap : menu" % [
			T.call("avancer"), T.call("gauche"), T.call("reculer"), T.call("droite"), T.call("sprint"), T.call("sauter"), T.call("frapper").to_lower(), T.call("sort_1"), T.call("sort_4"), T.call("potion"), T.call("ether"),
			T.call("esquiver").to_lower(), T.call("cible"), T.call("interagir"), T.call("journal"), T.call("sac"), T.call("social"), T.call("discuter"), T.call("monture"), T.call("carte")]
		help.modulate.a = 1.0 if bool(v.aide) else 0.0
	if hud: hud.modulate.a = 1.0 if bool(v.infos) else 0.0
	if _ips == null and interface:
		_ips = Label.new(); _ips.anchor_left = 1.0; _ips.anchor_right = 1.0; _ips.offset_left = -130; _ips.offset_right = -16; _ips.offset_top = 10
		_ips.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; _ips.add_theme_font_size_override("font_size", 16)
		_ips.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); _ips.add_theme_constant_override("outline_size", 5)
		_ips.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ips.process_mode = Node.PROCESS_MODE_ALWAYS; interface.add_child(_ips)
	if _ips: _ips.visible = bool(v.ips)

var _ips: Label

## fenêtre en arrière-plan : moins d'images par seconde, son coupé si on l'a demandé
func _arriere_plan(n: int) -> void:
	if vue != "" or test != "": return
	if n == NOTIFICATION_APPLICATION_FOCUS_OUT: _t_fond = 0.0
	elif n == NOTIFICATION_APPLICATION_FOCUS_IN: _en_fond(false)

## On regarde la fenêtre elle-même deux fois par seconde : avec les seuls avis de Windows, un avis de retour manqué
## (lancement depuis le lanceur, passage en plein écran) laissait le jeu bloqué à 30 images par seconde.
var _t_fond := 0.0
var _fond := false
var _t_poll := 0.0
func _suivre_fenetre(delta: float) -> void:
	_t_poll -= delta
	if _t_poll > 0.0 or DisplayServer.get_name() == "headless": return
	_t_poll = 0.5
	if DisplayServer.window_is_focused() or Input.is_anything_pressed() or Input.get_last_mouse_velocity().length() > 1.0: _t_fond = 0.0; _en_fond(false)
	else:
		_t_fond += 0.5
		if _t_fond >= 2.0: _en_fond(true)

func _en_fond(oui: bool) -> void:
	_fond = oui
	var voulu := 30 if oui and bool(Reglages.valeurs.images_fond) else int(Reglages.valeurs.images_max)
	if Engine.max_fps != voulu: Engine.max_fps = voulu
	var muet := oui and bool(Reglages.valeurs.son_fond)
	if SonsMonde.muet != muet: SonsMonde.muet = muet; SonsMonde.appliquer_volumes()

func _big_world_air() -> void:
	pass

func teleport(x: float, z: float) -> void:
	if donjon: _sortir_donjon(false)
	if deplacements: deplacements.quitter_tout(Vector3(x, WD.h0(x, z) + 0.2, z))
	# si l'on vise la mer ou un lac, on cherche la terre ferme la plus proche
	if _wet(x, z):
		var best := Vector2(x, z); var found := false
		for r in range(16, 2400, 16):
			for k in 24:
				var a := k * TAU / 24.0
				var px := x + cos(a) * r; var pz := z + sin(a) * r
				if not _wet(px, pz):
					best = Vector2(px, pz); found = true; break
			if found: break
		x = best.x; z = best.y
	# pas dans un tronc
	if not Foret.libre(x, z, 0.7):
		for k in 16:
			var a := k * TAU / 16.0
			if Foret.libre(x + cos(a) * 2.5, z + sin(a) * 2.5, 0.7):
				x += cos(a) * 2.5; z += sin(a) * 2.5; break
	var y := WD.h0(x, z)
	player.global_position = Vector3(x, y + 0.2, z)
	player.velocity = Vector3.ZERO
	terrain.update_physics(player.global_position, true)
	if foret: foret.update_physics(player.global_position)
	rig.focus = Vector3.ZERO
	terrain.update_view(player.global_position + Vector3(0, 3, 0))

# ---------------------------------------------------------------- écran titre, création du personnage, sauvegarde
func _ouvrir_titre() -> void:
	etat = "titre"
	sky.hour = 17.4; sky.frozen = false
	hud.visible = false; help.visible = false
	rig.enabled = false
	player.frozen = true
	flying = true; fly_cam.current = true
	_titre_t = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	titre = EcranTitre.new(); titre.name = "Titre"
	interface.add_child(titre)
	titre.construire(Sauvegarde.charger(), VERSION_JEU, self, crash_precedent)
	crash_precedent = ""
	_etape("écran titre")
	titre.nouvelle_partie.connect(_nouvelle_partie)
	titre.continuer.connect(_continuer)
	titre.quitter.connect(func(): get_tree().quit())

## derrière l'écran titre : la caméra tourne lentement au-dessus de Magnélia
func _camera_titre(delta: float) -> void:
	_titre_t += delta
	var m: Dictionary = WD.lieu("magnolia")
	var c := Vector3(float(m.x), WD.h0(float(m.x), float(m.z)) + 25.0, float(m.z))
	var a := 2.3 + _titre_t * 0.018
	fly_cam.global_position = c + Vector3(cos(a) * 560.0, 170.0, sin(a) * 560.0)
	fly_cam.look_at(c + Vector3(0, 10, 0), Vector3.UP)

func _nouvelle_partie() -> void:
	if titre: titre.queue_free(); titre = null
	etat = "creation"
	_etape("création du personnage")
	_monde_visible(false)
	sky.sous_terre = true; sky.ambiance_donjon = Color(0.05, 0.05, 0.07); sky.exposition_sous_terre = 1.15
	var m: Dictionary = WD.lieu("magnolia")
	creation = Creation.new(); creation.name = "Creation"
	interface.add_child(creation)
	creation.ouvrir(self, Vector3(float(m.x), -5000.0, float(m.z)), perso_actuel)
	creation.termine.connect(_creation_terminee)
	creation.retour.connect(func():
		creation.fermer(); creation = null
		_monde_visible(true); sky.sous_terre = false
		_ouvrir_titre())

func _creation_terminee(p: Dictionary) -> void:
	perso_actuel = p
	creation.fermer(); creation = null
	_monde_visible(true); sky.sous_terre = false
	_appliquer_perso(p)
	_entrer_en_jeu()
	combat.activer(p, {})
	quetes.depuis_dict({})
	coffres.depuis_dict({}); secrets.depuis([])
	var d := _depart_guilde()
	teleport(d[0].x, d[0].z)
	rig.yaw = atan2(-(d[1] as Vector3).x, -(d[1] as Vector3).z)
	player.facing = atan2((d[1] as Vector3).x, (d[1] as Vector3).z)
	sky.hour = 9.5
	_sauver()
	_toast("Bienvenue à Magnélia, %s ! Ta guilde, Drakaina Tail, est juste devant toi." % String(p.get("nom", "Mage")))

func _continuer() -> void:
	var sv := Sauvegarde.charger()
	if sv.is_empty():
		_nouvelle_partie(); return
	if titre: titre.queue_free(); titre = null
	perso_actuel = sv.get("perso", {})
	_appliquer_perso(perso_actuel)
	_entrer_en_jeu()
	combat.activer(perso_actuel, sv.get("heros", {}) if sv.get("heros", {}) is Dictionary else {})
	quetes.depuis_dict(sv.get("quetes", {}) if sv.get("quetes", {}) is Dictionary else {})
	coffres.depuis_dict(sv.get("coffres", {}) if sv.get("coffres", {}) is Dictionary else {})
	secrets.depuis(sv.get("secrets", []))
	var pos = sv.get("position", null)
	if pos is Array and (pos as Array).size() >= 3: teleport(float(pos[0]), float(pos[2]))
	else:
		var d := _depart_guilde()
		teleport(d[0].x, d[0].z)
	rig.yaw = float(sv.get("regard", 0.0))
	sky.hour = float(sv.get("heure", 10.0))
	_toast("Bon retour, %s !" % String(perso_actuel.get("nom", "Mage")))

func _entrer_en_jeu() -> void:
	etat = "jeu"
	_etape("en jeu (après la création ou « Continuer »)")
	flying = false; fly_cam.current = false; rig.cam.current = true
	player.frozen = false
	hud.visible = true; help.visible = true
	rig.enabled = true
	sky.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## l'apparence choisie : le bon modèle, ses couleurs, son visage, sa silhouette, sa marque
func _appliquer_perso(p: Dictionary) -> void:
	var look: Dictionary = Actor.look_complet(p.get("look", {}))
	var m := String(look.model)
	var c := String(look.coiffure)
	var tn := String(look.tenue)
	if player.actor.model_name != m or player.actor.coiffure_id != c or (player.actor.tenue_id if not Actor.tenue_native(player.actor.tenue_id) else "") != (tn if not Actor.tenue_native(tn) else ""):
		player.changer_modele(m, c, tn)
	player.actor.apply_look(look)

## devant la maison de la guilde Drakaina Tail, à Magnélia : [position, direction de la guilde]
func _depart_guilde() -> Array:
	var m0: Dictionary = WD.lieu("magnolia")
	for b in villes.liste:
		# la maison de la guilde de Magnélia (son plan n'écrit pas de bannière : c'est celle de Drakaina Tail)
		if String(b.type) == "guilde" and int(b.get("banniere", 0)) == 0 and Vector2(float(b.c[0]) - float(m0.x), float(b.c[1]) - float(m0.z)).length() < 1500.0:
			var a := float(b.angle)
			var n := Vector3(-sin(a), 0.0, cos(a))
			var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
			var p := c - n * (float(b.p) * 0.5 + 6.0 + 10.0)
			return [p, n]
	var m: Dictionary = WD.lieu("magnolia")
	return [Vector3(float(m.x), 0, float(m.z)), Vector3.FORWARD]

func _sauver() -> void:
	if perso_actuel.is_empty() or vue != "" or (test != "" and not test in ["creation", "retouches"]): return
	var p := player.global_position
	if donjon: p = _dehors
	var l := WD.lieu_proche(p.x, p.z, 1500.0)
	var d := {"perso": perso_actuel, "position": [p.x, p.y, p.z], "regard": rig.yaw, "heure": sky.hour,
		"lieu": String(l.n) if not l.is_empty() else "royaume de Fiora"}
	if combat and combat.actif: d["heros"] = combat.heros.vers_dict()
	if quetes: d["quetes"] = quetes.vers_dict()
	if coffres: d["coffres"] = coffres.vers_dict()
	if secrets: d["secrets"] = secrets.vers_dict()
	Sauvegarde.enregistrer(d)
	if compte and compte.logged() and not compte.offline:
		var e: Dictionary = Sauvegarde._vers_json(d)
		e["version"] = Sauvegarde.VERSION; e["date"] = Time.get_datetime_string_from_system()
		compte.cloud_put(e)
		compte.heartbeat(combat.heros.niveau if combat else 1)

func _notification(what: int) -> void:
	_arriere_plan(what)
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if etat == "jeu": _sauver()
		_fin_session()

func _exit_tree() -> void:
	_fin_session(); Hd.fermer()

# ---------------------------------------------------------------- démarrage (3.3.1)
var _ecran_ch: Chargement
var _pret := false
var _t_souffle := 0
## avance la barre et laisse la fenêtre respirer (sinon Windows la croit bloquée) ; ne fait rien dans les essais
func _souffle(x: float, t: String, force := false) -> void:
	if _ecran_ch == null: return
	if etat == "chargement": x *= 0.7
	_ecran_ch.etape(x, t)
	if OS.get_cmdline_user_args().has("--mesure"): print("mesure %d ms : %.2f %s" % [Time.get_ticks_msec(), x, t])
	if not force and t == "" and Time.get_ticks_msec() - _t_souffle < 60: return
	await get_tree().process_frame
	await get_tree().process_frame
	_t_souffle = Time.get_ticks_msec()

## les matières fines arrivent quand le jeu est déjà ouvert
func _suivre_hd() -> void:
	match Hd.avancer():
		"debut": _etape_avant = _etape_ici; _etape(ETAPE_HD)
		"pret":
			print("matières fines en place : %d ms" % Time.get_ticks_msec())
			Reglages.appliquer_hd(self)
			if _etape_ici == ETAPE_HD: _etape(_etape_avant)
		"echec":
			if _etape_ici == ETAPE_HD: _etape(_etape_avant)

const ETAPE_HD := "matières haute définition"
var _etape_ici := ""
var _etape_avant := ""

# ---------------------------------------------------------------- journal de session : le jeu s'est-il fermé tout seul ?
const SESSION := "user://session.json"
var _session := false
var _arrets_image := 0

func _debut_session() -> void:
	_session = true
	if FileAccess.file_exists(SESSION):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SESSION))
		if d is Dictionary and bool(d.get("en_cours", false)) and String(d.get("version", "")) == VERSION_JEU:
			crash_precedent = String(d.get("etape", "le jeu"))
			# le jeu s'est arrêté au démarrage ou pendant le chargement des matières fines : on s'en passe cette fois
			if crash_precedent in [ETAPE_HD, "démarrage"]:
				Reglages.valeurs.hd = false
				if crash_precedent == ETAPE_HD: Reglages.sauver()
			# arrêté deux fois de suite pendant la préparation des graphismes : on ouvre en qualité basse, bien plus légère
			_arrets_image = int(d.get("arrets", 0)) + 1 if crash_precedent == ETAPE_IMAGE else 0
			if _arrets_image >= 2: Reglages.preregler(0); quality = 0
	_etape("démarrage")

## ce que fait le joueur (écrit seulement quand ça change) : en cas de fermeture brutale, on saura pendant quoi
func _etape(e: String) -> void:
	_etape_ici = e
	if not _session: return
	var f := FileAccess.open(SESSION, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"en_cours": true, "etape": e, "arrets": _arrets_image, "version": VERSION_JEU, "quand": Time.get_datetime_string_from_system()}))

func _fin_session() -> void:
	if not _session: return
	var f := FileAccess.open(SESSION, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"en_cours": false, "version": VERSION_JEU}))

# ---------------------------------------------------------------- réglages, menu de pause
func regler_qualite(q: int) -> void:
	q = clampi(q, 0, 3)
	if q == quality: return
	quality = q
	if terrain: terrain.set_quality(q)
	if sky: sky.apply_quality(q)
	if couvert: couvert.set_quality(q)
	if foret: foret.set_quality(q)

func _ouvrir_pause() -> void:
	if pause_menu or etat != "jeu": return
	pause_menu = MenuPause.new(); pause_menu.name = "Pause"
	interface.add_child(pause_menu)
	var lieu := WD.lieu_proche(player.global_position.x, player.global_position.z, 900.0)
	var ou: String = String(donjon.def.get("nom", "un donjon")) if donjon else (String(lieu.n) if not lieu.is_empty() else String(WD.region_at(player.global_position.x, player.global_position.z).get("n", "Fiora")))
	pause_menu.construire(self, "%s  ·  %s" % [String(perso_actuel.get("nom", "Mage")), ou])
	pause_menu.reprendre.connect(_fermer_pause)
	pause_menu.vers_titre.connect(func():
		_fermer_pause(false)
		_sauver()
		_retour_titre())
	pause_menu.quitter.connect(func():
		_sauver()
		_fin_session()
		get_tree().quit())
	get_tree().paused = true
	rig.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SonsMonde.ui("ouvrir")
	_sauver()

func _fermer_pause(reprendre_jeu := true) -> void:
	if pause_menu: pause_menu.queue_free(); pause_menu = null
	get_tree().paused = false
	rig.menu_open = false
	if reprendre_jeu:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		SonsMonde.ui("fermer")

## « Sauvegarder et revenir au titre » : on quitte la barque, la monture, le donjon, on range les habitants
func _retour_titre() -> void:
	if deplacements: deplacements.quitter_tout(player.global_position)
	if dialogue and dialogue.ouvert(): dialogue.fermer()
	if donjon: _sortir_donjon(false)
	if habitants: habitants.vider()
	if flying: set_flying(false)
	if map_ui and map_ui.visible: _toggle_map()
	if journal: _fermer_journal()
	if boutique: fermer_boutique()
	if menu_mage: _fermer_menu_mage()
	if menu_social: _fermer_social()
	if discussion and discussion.ouverte: discussion.fermer()
	if combat: combat.desactiver()
	_ouvrir_titre()

# ---------------------------------------------------------------- habitants et dialogues
func _parler(h: Habitants.Habitant) -> void:
	if quetes and quetes.parler(h): return
	if commerces and commerces.parler(h): return
	_parle_a = h
	h.parle = true
	player.frozen = true
	var lignes: Array = h.def.get("lignes", ["Bonjour !"])
	dialogue.ouvrir(h.nom(), lignes, String(perso_actuel.get("nom", "mage")))
	SonsMonde.ui("ouvrir")

func _fin_dialogue() -> void:
	SonsMonde.ui("fermer")
	if _parle_a and is_instance_valid(_parle_a): _parle_a.parle = false
	_parle_a = null
	if etat == "jeu" and not flying: player.frozen = false

# ---------------------------------------------------------------- donjons
func _monde_visible(v: bool) -> void:
	for nd in [terrain, eaux, ponts, couvert, foret, villes, sites, habitants, secrets, details]:
		if nd: nd.visible = v

func _placer(p: Vector3, regard: Vector3) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	rig.yaw = atan2(-regard.x, -regard.z)
	rig.focus = Vector3.ZERO

## un fondu au noir quand on passe une porte de donjon
var _voile: ColorRect
func _fondu() -> void:
	if vue != "" or test != "": return
	if _voile == null:
		_voile = ColorRect.new(); _voile.color = Color(0, 0, 0, 1)
		_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
		var cl := CanvasLayer.new(); cl.layer = 50; add_child(cl); cl.add_child(_voile)
	_voile.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(_voile, "modulate:a", 0.0, 0.7)

func _entrer_donjon(def: Dictionary, dehors: Vector3, regard: Vector3) -> void:
	if donjon or vue != "" and test == "": return
	if deplacements: deplacements.quitter_tout(player.global_position)
	_dehors = dehors; _dehors_regard = regard
	donjon = Donjon.new(); donjon.name = "Donjon"; add_child(donjon)
	donjon.construire(def, Vector3(dehors.x, -2600.0, dehors.z))
	donjon.sortie.connect(func(): _sortir_donjon.call_deferred(true))
	_monde_visible(false)
	_etape("dans le donjon « %s »" % String(def.get("nom", "?")))
	sky.sous_terre = true; sky.ambiance_donjon = donjon.ambiance; sky.exposition_sous_terre = 1.9
	player.sous_terre = true
	_placer.call_deferred(donjon.depart, donjon.regard)
	if combat: combat.entrer_donjon.call_deferred(donjon, dehors)
	if coffres: coffres.entrer.call_deferred()
	_fondu()
	_toast("%s" % String(def.get("nom", "Donjon")))

# ---------------------------------------------------------------- intérieurs des bâtiments (3.2)
## on pousse une porte : le bâtiment est meublé à ce moment-là, toujours de la même façon (scripts/world/interieur.gd)
func entrer_batiment(e: Dictionary, options := {}) -> void:
	if donjon or vue != "" and test == "" and not options.has("vue"): return
	if deplacements: deplacements.quitter_tout(player.global_position)
	var b: Dictionary = e.b
	var genre := Interieur.genre_de(b)
	var seuil: Vector3 = e.p
	_dehors = seuil + (e.dehors as Vector3) * 0.75; _dehors_regard = e.dehors
	var ici := WD.lieu_proche(seuil.x, seuil.z, 900.0)
	var def := {"id": Interieur.id_de(b), "nom": String(Interieur.NOMS.get(genre, "Maison")), "genre": genre, "theme": "interieur", "bat": b, "nuit": sky.night_factor(),
		"lieu": String(ici.get("n", "")), "rumeur": secrets.rumeur(seuil) if secrets and genre in ["taverne", "guilde", "bibliotheque", "maison"] and hash(Interieur.id_de(b)) % 10 < (4 if genre == "maison" else 10) else "", "notre": Vector2(seuil.x - float(WD.lieu("magnolia").x), seuil.z - float(WD.lieu("magnolia").z)).length() < 900.0}
	def.merge(options)
	var it := Interieur.new(); it.name = "Interieur"; add_child(it)
	donjon = it
	it.construire(def, Vector3(roundf(seuil.x), -2600.0, roundf(seuil.z)))
	it.sortie.connect(func(): _sortir_donjon.call_deferred(true))
	it.secret_ouvert.connect(_secret_decouvert)
	# les marchands du lieu vendent la même chose que ceux de la ville
	var rang := 1; var ville := ""; var bd := 1e18
	if commerces:
		for id in commerces.lieux:
			var c: Dictionary = commerces.lieux[id]
			var d := (c.pos as Vector3).distance_squared_to(seuil)
			if String(c.type) == "equipement" and d < bd: bd = d; rang = int(c.rang); ville = String(c.ville)
	for h: Habitants.Habitant in it.gens:
		if h.def.has("commerce"):
			var c: Dictionary = h.def.commerce
			c["rang"] = rang; c["ville"] = ville; c["n"] = h.nom(); c["pos"] = _dehors
	_monde_visible(false)
	_etape("dans un bâtiment (%s)" % genre)
	sky.sous_terre = true; sky.ambiance_donjon = it.ambiance; sky.exposition_sous_terre = 1.25
	player.sous_terre = true
	Interieur.couche(player, true)
	_indice_dit = false
	rig.dist_max = 3.4 if it.petit() else 99.0
	_placer.call_deferred(it.depart, it.regard)
	player.facing = atan2(it.regard.x, it.regard.z)
	if player.actor: player.actor.rotation.y = player.facing
	if combat: combat.entrer_donjon.call_deferred(it, _dehors)
	if coffres: coffres.entrer.call_deferred()
	_fondu()
	if sons: SonsMonde.ui("ouvrir")
	_toast(String(def.nom) + ("  ·  " + String(def.lieu) if String(def.lieu) != "" else ""))

## une bouche de grotte cachée : le lieu secret derrière (scripts/world/lieu_secret.gd)
func entrer_secret(s: Dictionary) -> void:
	if donjon: return
	if deplacements: deplacements.quitter_tout(player.global_position)
	var nouveau: bool = not secrets.trouves.has(String(s.id))
	_dehors = secrets.pos(s) + secrets.devant(s) * 2.6; _dehors_regard = secrets.devant(s)
	var it := LieuSecret.new(); it.name = "LieuSecret"; add_child(it); donjon = it
	it.construire({"id": String(s.id), "nom": String(s.nom), "genre": "secret", "theme": "interieur", "theme_secret": String(s.theme), "secret_lieu": s, "lieu": ""}, Vector3(roundf(float(s.x)), -2600.0, roundf(float(s.z))))
	# la grande barrière ne se relève pas une fois le trésor pris
	if coffres and (coffres.ouverts.get(String(s.id), {}) as Dictionary).has(0): it.ouvrir_tout()
	it.sortie.connect(func(): _sortir_donjon.call_deferred(true))
	it.rune_touchee.connect(func(n: int):
		SonsMonde.ui("valider")
		if n < 3: _toast("La rune s'éveille… Encore %d." % (3 - n)))
	it.barriere_tombee.connect(func():
		_toast("Les trois runes répondent : la barrière tombe !")
		if combat: combat.son("victoire", player.global_position, -2.0))
	_monde_visible(false)
	_etape("dans un lieu secret (%s)" % String(s.theme))
	sky.sous_terre = true; sky.ambiance_donjon = it.ambiance; sky.exposition_sous_terre = 1.3
	player.sous_terre = true; Interieur.couche(player, true); _indice_dit = true; rig.dist_max = 99.0
	_placer.call_deferred(it.depart, it.regard)
	player.facing = atan2(it.regard.x, it.regard.z)
	if player.actor: player.actor.rotation.y = player.facing
	if combat: combat.entrer_donjon.call_deferred(it, _dehors)
	if coffres: coffres.entrer.call_deferred()
	_fondu()
	secrets.trouves[String(s.id)] = true
	if nouveau: _toast("LIEU SECRET DÉCOUVERT : %s  (%d sur %d). Trois runes gardent son trésor." % [String(s.nom), secrets.nb(), secrets.liste.size()])
	else: _toast(String(s.nom))

var _indice_dit := false
## ce que l'on peut faire ici : la chose la plus proche (porte, habitant, meuble suspect)
func _chose_proche() -> Dictionary:
	var best := {}; var bd := 1e9
	if not (donjon is Interieur): return best
	var p := player.global_position
	for it: Dictionary in (donjon as Interieur).inter:
		var q: Vector3 = it.p
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if absf(q.y - p.y) < 1.8 and d < float(it.r) and d < bd: bd = d; best = it
	return best

func invite_interieur() -> String:
	var it := _chose_proche()
	return "" if it.is_empty() else Touches.nom("interagir") + " : " + String(it.t)

func _secret_decouvert() -> void:
	_toast("Un passage secret s'ouvre… Il mène à %s !" % String(donjon.def.get("secret_nom", "une salle cachée")))
	if combat: combat.son("victoire", player.global_position, -4.0)
	if player.has_method("secouer"): player.call("secouer", 0.3)

func _tick_interieur(delta: float) -> void:
	var it := donjon as Interieur
	for h: Habitants.Habitant in it.gens: h.tick(delta, player.global_position)
	if _indice_dit or it.secret.is_empty() or bool(it.secret.ouvert): return
	for x: Dictionary in it.inter:
		if x.get("secret", false) and (x.p as Vector3).distance_to(player.global_position) < 3.6:
			_indice_dit = true
			_toast(["Tu sens un léger courant d'air, tout près…", "Il y a des marques étranges sur le sol…", "Quelque chose sonne creux, par ici…"][randi() % 3])

func _sortir_donjon(replacer := true) -> void:
	if donjon == null: return
	var batiment: bool = donjon is Interieur and not (donjon is LieuSecret)
	if donjon is LieuSecret: Interieur.couche(player, false)
	if batiment: Interieur.couche(player, false); rig.dist_max = 99.0
	if combat: combat.sortir_donjon()
	if coffres: coffres.sortir()
	donjon.queue_free(); donjon = null
	_monde_visible(true)
	sky.sous_terre = false
	player.sous_terre = false
	if replacer:
		var p := Vector3(_dehors.x, WD.h0(_dehors.x, _dehors.z), _dehors.z)
		terrain.update_physics(p, true)
		if foret: foret.update_physics(p)
		# en sortant d'un bâtiment : sur le seuil, sous l'avancée du toit (et pas dessus)
		if batiment: p.y = _sol_reel(p.x, p.z, _dehors.y + 1.3)
		else: p.y = _sol_reel(p.x, p.z, p.y + 25.0)
		_placer(p + Vector3(0, 0.25, 0), _dehors_regard)
		_fondu()

## hauteur du premier sol solide sous (x, y_haut, z) : terrain, perron, soubassement…
func _sol_reel(x: float, z: float, y_haut: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y_haut, z), Vector3(x, y_haut - 80.0, z))
	q.exclude = [player.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return float((r.position as Vector3).y) if not r.is_empty() else WD.h0(x, z)

func _wet(x: float, z: float) -> bool:
	return WD.h0(x, z) < WD.SEA + 0.4 or (eaux != null and eaux.water_level(x, z) > -999.0)

## les modèles qu'on croisera (monstres, personnages, cheval) se chargent en arrière-plan dès l'écran titre,
## puis restent en mémoire : rien n'est plus relu sur le disque pendant qu'on joue
var _precharge: Array[String] = []
var _precharge_lance := false
func _precharger() -> void:
	if not _precharge_lance:
		_precharge_lance = true
		for nom in Actor.MODELS: if Actor.modele_dispo(nom): _precharge.append(String(Actor.MODELS[nom]))
		_precharge.append(Monture.MODELE)
		for nom in Interieur.MEUBLES: _precharge.append(Interieur.DOSSIER + nom + ".glb")
		for dos: String in ["rues", "secrets"]:
			for f in DirAccess.get_files_at("res://assets/" + dos):
				var g := f.trim_suffix(".import").trim_suffix(".remap")
				if g.ends_with(".glb") and not _precharge.has("res://assets/%s/%s" % [dos, g]): _precharge.append("res://assets/%s/%s" % [dos, g])
		var vus := {}
		for id in Bestiaire.M:
			var md := String((Bestiaire.M[id] as Dictionary).get("modele", ""))
			var ch := "res://assets/monstres/%s.glb" % md
			if md != "" and not vus.has(md) and ResourceLoader.exists(ch): vus[md] = true; _precharge.append(ch)
		for p in _precharge: ResourceLoader.load_threaded_request(p)
		return
	if _precharge.is_empty(): return
	var p: String = _precharge[0]
	if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
	_precharge.remove_at(0)
	var ps := ResourceLoader.load_threaded_get(p) as PackedScene
	if ps == null: return
	if p == Monture.MODELE: Monture._scene = ps
	elif p.begins_with(Interieur.DOSSIER): Interieur._modeles[p.get_file().get_basename()] = ps
	elif p.begins_with("res://assets/rues/") or p.begins_with("res://assets/secrets/"): Interieur._modeles[p.trim_prefix("res://assets/").trim_suffix(".glb")] = ps
	elif p.begins_with("res://assets/monstres/"): Monstre._scenes[p.get_file().get_basename()] = ps
	else:
		for nom in Actor.MODELS:
			if String(Actor.MODELS[nom]) != p: continue
			Actor._scenes[nom] = ps
			# ses animations sont préparées tout de suite (la première fois prend un moment)
			if not Actor._libs.has(nom):
				var a := Actor.new(); add_child(a); a.visible = false; a.setup(nom); a.queue_free()

func _process(delta: float) -> void:
	if etat == "chargement": return
	if _pret: _suivre_hd()
	if vue == "" and test == "": _suivre_fenetre(delta)
	if vue == "": _precharger()
	Fluidite.maj(self, delta)
	if _ips and _ips.visible: _ips.text = "%d img/s" % Engine.get_frames_per_second()
	if sons: sons.maj(delta)
	var cp: Vector3 = fly_cam.global_position if flying else rig.cam.global_position
	if etat == "creation": return
	if etat == "jeu" and deplacements: deplacements.tick(delta)
	if etat == "titre": _camera_titre(delta)
	elif flying and vue == "" and etat != "prechauffe": _fly(delta)
	if etat == "jeu" and vue == "" and test == "":
		_t_sauve += delta
		if _t_sauve > float(Reglages.valeurs.sauve): _t_sauve = 0.0; _sauver()
	if donjon:
		# sous terre : le monde du dessus est caché ; on ne tombe pas dans le vide
		if player.global_position.y < donjon.origine.y - 60.0: _placer(donjon.depart, donjon.regard)
		if donjon is Interieur: _tick_interieur(delta)
		RenderingServer.global_shader_parameter_set("player_pos", player.global_position)
		RenderingServer.global_shader_parameter_set("lod_center", cp)
		hud_t -= delta
		if hud_t <= 0.0 and hud:
			hud_t = 0.25
			if donjon is Interieur: hud.text = "%s%s\n%02d h %02d  ·  %d img/s" % [String(donjon.def.nom), "  ·  " + String(donjon.def.lieu) if String(donjon.def.lieu) != "" else "", int(sky.hour), int(fmod(sky.hour, 1.0) * 60.0), Engine.get_frames_per_second()]
			else: hud.text = "%s\n%d salles  ·  %d img/s" % [String(donjon.def.get("nom", "Donjon")), donjon.salles.size(), Engine.get_frames_per_second()]
		return
	terrain.update_view(cp)
	terrain.update_physics(player.global_position)
	if secrets: secrets.maj(delta, cp)
	if details and etat != "creation": details.maj(delta, cp)
	if etat == "jeu" and habitants:
		habitants.nuit = sky.hour > 21.5 or sky.hour < 6.0
		habitants.update(player.global_position, delta)
	eaux.follow(cp)
	couvert.update_view(cp)
	foret.update_view(cp)
	foret.update_physics(player.global_position)
	RenderingServer.global_shader_parameter_set("player_pos", player.global_position)
	RenderingServer.global_shader_parameter_set("lod_center", cp)
	hud_t -= delta
	if hud_t <= 0.0 and hud:
		hud_t = 0.25
		_update_hud(cp)
	if map_ui and map_ui.visible: _place_dot()

func _update_hud(cp: Vector3) -> void:
	var p := player.global_position if not flying else cp
	var r := WD.region_at(p.x, p.z)
	var l := WD.lieu_proche(p.x, p.z, 700.0)
	var t := "%s  (niv. %s)" % [r.get("n", "?"), r.get("lv", "?")]
	if not l.is_empty(): t += "\nPrès de : %s" % l.n
	t += "\nx %.0f  z %.0f  ·  altitude %.0f m" % [p.x, p.z, WD.h0(p.x, p.z)]
	t += "\n%s  ·  %02d h %02d  ·  %d img/s" % ["en vol (%.0f m/s)" % fly_speed if flying else "à pied", int(sky.hour), int(fmod(sky.hour, 1.0) * 60.0), Engine.get_frames_per_second()]
	hud.text = t

func _agir_interieur() -> void:
	var it := _chose_proche()
	if it.is_empty(): return
	if it.has("h"): _parler(it.h)
	else: (it.f as Callable).call()

func _basculer_plein_ecran() -> void:
	Reglages.valeurs.ecran = 0 if int(Reglages.valeurs.ecran) > 0 else 1
	Reglages.appliquer(self); Reglages.sauver()

func _unhandled_input(e: InputEvent) -> void:
	if etat == "chargement": return
	if vue != "": return
	if etat != "jeu":
		if e.is_action_pressed("plein_ecran"):
			_basculer_plein_ecran()
		return
	if map_ui.visible:
		if e.is_action_pressed("carte") or e.is_action_pressed("menu"):
			_toggle_map()
		return
	if e.is_action_pressed("journal") and not dialogue.ouvert():
		_ouvrir_journal(); return
	if e.is_action_pressed("sac") and not dialogue.ouvert():
		_ouvrir_menu_mage(); return
	if e.is_action_pressed("social") and not dialogue.ouvert():
		_ouvrir_social(); return
	if e.is_action_pressed("discuter") and not dialogue.ouvert() and discussion.visible:
		ouvrir_discussion(""); get_viewport().set_input_as_handled(); return
	if e.is_action_pressed("interagir") and donjon is Interieur and dialogue.ouvert():
		dialogue.suivant()
		if dialogue.ouvert(): SonsMonde.ui("suite")
		return
	if e.is_action_pressed("interagir") and donjon and coffres and coffres.proche() >= 0:
		coffres.ouvrir(coffres.proche()); return
	if e.is_action_pressed("interagir") and donjon is Interieur:
		_agir_interieur(); return
	if e.is_action_pressed("carte"): _toggle_map()
	elif e.is_action_pressed("voler"): set_flying(not flying)
	elif e.is_action_pressed("interagir") and not flying and donjon == null:
		if dialogue.ouvert():
			dialogue.suivant()
			if dialogue.ouvert(): SonsMonde.ui("suite")
		else:
			var h: Habitants.Habitant = habitants.proche(player.global_position) if habitants else null
			var sc: Dictionary = secrets.proche(player.global_position) if player.boat == null and player.mount == null else {}
			if not sc.is_empty() and h == null: entrer_secret(sc); return
			var po: Dictionary = villes.porte_proche(player.global_position) if player.boat == null and player.mount == null else {}
			if h and player.boat == null and (po.is_empty() or h.global_position.distance_to(player.global_position) < 1.6 or h.def.has("pnj") or h.def.has("commerce")): _parler(h)
			elif not po.is_empty(): entrer_batiment(po)
			else: deplacements.interagir()
	elif e.is_action_pressed("monture") and not flying: deplacements.touche_monture()
	elif e.is_action_pressed("plein_ecran"):
		_basculer_plein_ecran()
	elif e.is_action_pressed("qualite"):
		regler_qualite((quality + 1) % 4)
		Reglages.preregler(quality); Reglages.graphismes(self); Reglages.sauver()
		_toast("Qualité : %s" % ["basse", "moyenne", "haute", "ultra"][quality])
	elif e.is_action_pressed("heure_moins"): sky.hour = fmod(sky.hour + 23.5, 24.0)
	elif e.is_action_pressed("heure_plus"): sky.hour = fmod(sky.hour + 0.5, 24.0)
	elif e.is_action_pressed("heure_pause"):
		sky.frozen = not sky.frozen
		_toast("Heure figée" if sky.frozen else "Le temps passe")
	elif e.is_action_pressed("menu") and dialogue and dialogue.ouvert():
		dialogue.fermer()
	elif e.is_action_pressed("menu"):
		_ouvrir_pause()
	elif flying and e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		fly_yaw -= e.relative.x * 0.0026
		fly_pitch = clampf(fly_pitch - e.relative.y * 0.0026, -1.5, 1.5)
	elif flying and e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: fly_speed = clampf(fly_speed * 1.25, 5.0, 2500.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: fly_speed = clampf(fly_speed / 1.25, 5.0, 2500.0)
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## vol libre : la caméra se détache, le personnage attend ; en reposant le pied on atterrit dessous
func set_flying(on: bool) -> void:
	if on == flying: return
	flying = on
	if on:
		fly_cam.global_transform = rig.cam.global_transform
		var f := -rig.cam.global_transform.basis.z
		fly_yaw = atan2(-f.x, -f.z); fly_pitch = asin(clampf(f.y, -1.0, 1.0))
		fly_cam.current = true
		rig.enabled = false
		player.frozen = true
		_toast("Vol : ZQSD/WASD, Espace monte, Ctrl descend, Maj accélère, molette = vitesse. F pour atterrir.")
	else:
		var p := fly_cam.global_position
		teleport(p.x, p.z)
		player.frozen = false
		rig.cam.current = true
		rig.enabled = true

func _fly(delta: float) -> void:
	var b := Basis.from_euler(Vector3(fly_pitch, fly_yaw, 0.0))
	var inp := Input.get_vector("gauche", "droite", "avancer", "reculer")
	var mv := b * Vector3(inp.x, 0.0, inp.y)
	if Input.is_action_pressed("sauter"): mv.y += 1.0
	if Input.is_action_pressed("marcher"): mv.y -= 1.0
	var sp := fly_speed * (4.0 if Input.is_action_pressed("sprint") else 1.0)
	var p := fly_cam.global_position + mv * sp * delta
	p.x = clampf(p.x, -WD.HALF, WD.HALF); p.z = clampf(p.z, -WD.HALF, WD.HALF)
	p.y = clampf(p.y, maxf(WD.h0(p.x, p.z), WD.SEA) + 1.5, 6000.0)
	fly_cam.global_transform = Transform3D(b, p)

# ---------------------------------------------------------------- interface
func _build_ui() -> void:
	var cl := CanvasLayer.new(); cl.name = "Interface"; add_child(cl)
	interface = cl
	var font: Font = load("res://assets/fonts/AlegreyaSans-Medium.ttf")
	var bold: Font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
	hud = Label.new(); hud.position = Vector2(18, 14)
	hud.add_theme_font_override("font", bold); hud.add_theme_font_size_override("font_size", 19)
	hud.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75)); hud.add_theme_constant_override("outline_size", 6)
	cl.add_child(hud)
	help = Label.new()
	help.text = "ZQSD : marcher · Maj : courir · Espace : sauter · clic gauche : frapper · 1-4 : sorts · 5 : potion · 6 : éther · clic droit : esquiver · Tab : cible · E : parler · J : quêtes · I : sac · O : amis · T : discuter · X : monture · M : carte · F : voler · Échap : menu"
	help.anchor_top = 1.0; help.anchor_bottom = 1.0; help.offset_top = -34; help.offset_left = 18
	help.add_theme_font_override("font", font); help.add_theme_font_size_override("font_size", 16)
	help.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	help.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7)); help.add_theme_constant_override("outline_size", 5)
	cl.add_child(help)
	carte = CarteRoyaume.new(); carte.name = "Carte"; carte.visible = false
	cl.add_child(carte)
	carte.setup(load("res://assets/ui/carte_fond.jpg"))
	carte.aller.connect(_map_aller)
	map_ui = carte
	_toast_label = Label.new(); _toast_label.anchor_left = 0.5; _toast_label.anchor_right = 0.5; _toast_label.offset_top = 90
	_toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH; _toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_override("font", bold); _toast_label.add_theme_font_size_override("font_size", 20)
	_toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); _toast_label.add_theme_constant_override("outline_size", 6)
	cl.add_child(_toast_label)

var _toast_label: Label
var _toast_id := 0

func _toast(t: String) -> void:
	_toast_label.text = t; _toast_label.visible = true
	_toast_id += 1
	var me := _toast_id
	await get_tree().create_timer(4.0).timeout
	if me == _toast_id: _toast_label.visible = false

func _ouvrir_journal() -> void:
	if journal or quetes == null: return
	journal = Journal.new(); journal.name = "Journal"
	interface.add_child(journal)
	journal.construire(quetes)
	journal.ferme.connect(_fermer_journal)
	rig.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SonsMonde.ui("ouvrir")

func _fermer_journal() -> void:
	if journal == null: return
	journal.queue_free(); journal = null
	rig.menu_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	SonsMonde.ui("fermer")

## la boutique d'un épicier, d'un armurier ou d'un cocher
func ouvrir_boutique(sorte: String, c: Dictionary) -> void:
	if boutique: return
	if dialogue.ouvert(): dialogue.fermer()
	boutique = Boutique.new(); boutique.name = "Boutique"
	interface.add_child(boutique)
	boutique.construire(self, c, sorte)
	boutique.ferme.connect(fermer_boutique)
	rig.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SonsMonde.ui("ouvrir")

func fermer_boutique() -> void:
	if boutique == null: return
	boutique.queue_free(); boutique = null
	if _parle_a and is_instance_valid(_parle_a): _parle_a.parle = false
	_parle_a = null
	player.frozen = false
	rig.menu_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	SonsMonde.ui("fermer")

func _ouvrir_menu_mage() -> void:
	if menu_mage or not combat.actif: return
	menu_mage = MenuMage.new(); menu_mage.name = "MenuMage"
	interface.add_child(menu_mage)
	menu_mage.construire(self)
	menu_mage.ferme.connect(_fermer_menu_mage)
	rig.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SonsMonde.ui("ouvrir")

func _fermer_menu_mage() -> void:
	if menu_mage == null: return
	menu_mage.queue_free(); menu_mage = null
	rig.menu_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	SonsMonde.ui("fermer")

# ---------------------------------------------------------------- en ligne : compte, amis, discussion (étape 17)
func _session_compte() -> void:
	if compte.logged() and not compte.offline: social.start()
	else: social.stop()

## ce que les amis voient de nous (position, apparence, niveau…)
func _moi_reseau() -> Dictionary:
	if etat != "jeu" or player == null or flying: return {}
	var p := player.global_position
	var look: Dictionary = Sauvegarde._vers_json(Actor.look_complet(perso_actuel.get("look", {})))
	var H: Heros = combat.heros
	return {"x": p.x, "y": p.y, "z": p.z, "r": player.facing, "m": player.mount != null, "lv": H.niveau, "hp": [roundi(H.pv), roundi(H.pv_max())],
		"mp": [roundi(H.pm), roundi(H.pm_max())], "nm": String(perso_actuel.get("nom", "Mage")), "look": look,
		"room": String(donjon.def.get("id", "")) if donjon else ""}

func ouvrir_discussion(chan: String) -> void:
	if not discussion.visible: _toast("Connecte-toi (O, onglet Compte) pour discuter."); return
	discussion.ouvrir(chan)
	rig.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _ouvrir_social(depart := "amis") -> void:
	if menu_social: return
	menu_social = MenuSocial.new(); menu_social.name = "MenuSocial"
	interface.add_child(menu_social)
	menu_social.construire(self, depart if compte.logged() else "compte")
	menu_social.ferme.connect(_fermer_social)
	rig.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SonsMonde.ui("ouvrir")

func _fermer_social() -> void:
	if menu_social == null: return
	menu_social.queue_free(); menu_social = null
	rig.menu_open = discussion.ouverte
	if not discussion.ouverte: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	SonsMonde.ui("fermer")

func rejoindre_ami(id: String) -> void:
	var p = social.join_friend(id)
	if p is Vector3:
		_fermer_social()
		teleport((p as Vector3).x, (p as Vector3).z)
		_toast("Te voici à côté de ton ami.")

## reprendre la partie enregistrée en ligne : elle devient la partie de cet ordinateur
func reprendre_en_ligne(partie: Dictionary) -> void:
	if partie.is_empty(): return
	var en_jeu := etat == "jeu"
	if en_jeu:
		_fermer_social()
		_retour_titre()
	Sauvegarde.enregistrer(partie)
	if titre: titre.queue_free(); titre = null
	_continuer()
	_toast("Partie en ligne reprise.")

func _toggle_map() -> void:
	map_ui.visible = not map_ui.visible
	rig.menu_open = map_ui.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if map_ui.visible else Input.MOUSE_MODE_CAPTURED
	if map_ui.visible:
		carte.secrets = secrets.liste.filter(func(x): return secrets.trouves.has(String(x.id)))
		carte.ouvrir(_pos_carte(), player.facing, quetes.marqueurs_carte() if quetes and etat == "jeu" else [])
		SonsMonde.ui("ouvrir")

func _pos_carte() -> Vector3:
	return fly_cam.global_position if flying else player.global_position

func _place_dot() -> void:
	carte.maj(_pos_carte(), player.facing, quetes.marqueurs_carte() if quetes and etat == "jeu" else [])

## un clic sur la carte : on s'y rend
func _map_aller(x: float, z: float) -> void:
	if flying: set_flying(false)
	teleport(x, z)
	_toggle_map()
	var l := WD.lieu_proche(player.global_position.x, player.global_position.z, 1500.0)
	_toast("Téléporté%s" % ((" près de " + l.n) if not l.is_empty() else ""))

# ---------------------------------------------------------------- vues de test (captures)
## --vue=carte[:zoom[:x:z]] : la carte du royaume (M), zoomée sur un point (par défaut là où est le joueur)
func _vue_carte(nm: String, path: String) -> void:
	var parts := nm.split(":")
	RenderingServer.render_loop_enabled = false
	_monde_visible(false)
	var x := float(parts[2]) if parts.size() > 3 else player.global_position.x
	var z := float(parts[3]) if parts.size() > 3 else player.global_position.z
	_toggle_map()
	carte.joueur = Vector3(x, 0, z); carte.cap = 0.6
	carte.zoom = float(parts[1]) if parts.size() > 1 else 1.0
	carte.centre = CarteRoyaume.monde_vers_uv(x, z)
	carte._borner(); carte._maj_zoom(); carte.vue.queue_redraw()
	for i in 4: await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in frames + 2: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("vue enregistrée : ", path)
	_toggle_map()
	_monde_visible(true)

func _run_vue() -> void:
	terrain.matieres(Hd.presente() and not OS.get_cmdline_user_args().has("--sans_sols"))     # (peu de mémoire : sols d'avant)
	hud.visible = false; help.visible = false
	# captures : la lumière du ciel suit tout de suite les changements d'heure
	sky.env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.env.volumetric_fog_temporal_reprojection_enabled = false
	var names := vue.split(",")
	for nm in names:
		if heures_test.is_empty():
			await _one_vue(nm, out_path if names.size() == 1 and out_path != "" else "/tmp/vue_%s.png" % nm)
		else:
			# même vue à plusieurs heures (ciel, lumière)
			for h in heures_test:
				heure_vue = h
				await _one_vue(nm, "/tmp/vue_%s_%s.png" % [nm, str(h).replace(".", "h")])
			heure_vue = -1.0
	get_tree().quit()

func _one_vue(nm: String, path: String) -> void:
	if nm.begins_with("carte"):
		await _vue_carte(nm, path)
		return
	if nm.begins_with("secret:"):
		await _vue_secret(nm, path)
		return
	if nm.begins_with("interieur:"):
		await _vue_interieur(nm, path)
		return
	if nm.begins_with("donjon:"):
		await _vue_donjon(nm, path)
		return
	if nm.begins_with("creation") or nm.begins_with("titre"):
		await _vue_creation(nm, path)
		return
	if nm.begins_with("pose:"):
		await _vue_pose(nm, path)
		return
	if nm == "pause":
		await _vue_pause(path)
		return
	if nm.begins_with("combat"):
		await _vue_combat(nm, path)
		return
	if nm.begins_with("quetes"):
		await _vue_quetes(nm, path)
		return
	if nm.begins_with("boutique"):
		await _vue_boutique(nm, path)
		return
	if nm.begins_with("habitants:"):
		await _vue_habitants(nm, path)
		return
	var v: Array = VUES.get(nm, VUES.plaines)
	if nm.begins_with("libre:"):       # libre:x:z:hauteur:x visé:z visé:hauteur visée (en mètres)
		var w := nm.split(":")
		v = [(float(w[1]) + WD.HALF) / WD.WORLD, (float(w[2]) + WD.HALF) / WD.WORLD, float(w[3]), (float(w[4]) + WD.HALF) / WD.WORLD, (float(w[5]) + WD.HALF) / WD.WORLD, float(w[6]), 10.5, 0.35, 1]
	var x := float(v[0]) * WD.WORLD - WD.HALF; var z := float(v[1]) * WD.WORLD - WD.HALF
	var tx := float(v[3]) * WD.WORLD - WD.HALF; var tz := float(v[4]) * WD.WORLD - WD.HALF
	var y := maxf(WD.h0(x, z), WD.SEA) + float(v[2])
	var ty := maxf(WD.h0(tx, tz), WD.SEA) + float(v[5])
	sky.hour = float(v[6]) if heure_vue < 0.0 else heure_vue
	sky.frozen = true
	if v.size() > 7: sky.couverture = float(v[7])
	elif nuages_test < 0.0: sky.couverture = 0.45
	player.global_position = Vector3(x, WD.h0(x, z), z) + Vector3(3, 0, 3)
	if v.size() > 8 and int(v[8]) == 1:
		# joueur derrière la caméra (hors de l'image)
		var bk := Vector3(x - tx, 0.0, z - tz).normalized() * 4.0
		player.global_position = Vector3(x + bk.x, WD.h0(x + bk.x, z + bk.z), z + bk.z)
	player.frozen = true
	fly_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(x, y, z)).looking_at(Vector3(tx, ty, tz), Vector3.UP)
	fly_cam.current = true
	flying = true
	RenderingServer.global_shader_parameter_set("lod_center", fly_cam.global_position)
	var t0 := Time.get_ticks_msec()
	for i in frames:
		if i < 4 or i == frames - 1: print("  image %d : %d ms  (triangles %d, appels %d, objets %d)" % [i, Time.get_ticks_msec() - t0, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
		terrain.update_view(fly_cam.global_position)
		eaux.follow(fly_cam.global_position)
		couvert.update_view(fly_cam.global_position)
		foret.update_view(fly_cam.global_position)
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("vue enregistrée : ", path)

## captures des habitants : « habitants:guilde » (devant la guilde, dialogue ouvert), « habitants:place », « habitants:crocea »
func _vue_habitants(nm: String, path: String) -> void:
	var sorte := nm.split(":")[1]
	habitants.MAX = 16
	habitants.trace = true
	print("mémoire avant les habitants : %d Mo" % Habitants.rss())
	sky.hour = 10.5 if heure_vue < 0.0 else heure_vue
	sky.frozen = true; sky.couverture = 0.3
	etat = "jeu"
	perso_actuel = EXEMPLES_PERSO[0].duplicate(true)
	_appliquer_perso(perso_actuel)
	var cible := Vector3.ZERO; var cam_pos := Vector3.ZERO
	match sorte:
		"guilde":
			var d := _depart_guilde()
			var dg: Vector3 = d[1]
			player.global_position = Vector3(d[0].x, WD.h(d[0].x, d[0].z), d[0].z) + dg * 5.0
			player.facing = atan2(dg.x, dg.z)
		"place":
			# la vue « ville_place » : le joueur près de ce qu'elle regarde, la caméra à sa place
			var v: Array = VUES.ville_place
			var x := float(v[0]) * WD.WORLD - WD.HALF; var z := float(v[1]) * WD.WORLD - WD.HALF
			var tx := float(v[3]) * WD.WORLD - WD.HALF; var tz := float(v[4]) * WD.WORLD - WD.HALF
			var px := lerpf(x, tx, 0.35); var pz := lerpf(z, tz, 0.35)
			player.global_position = Vector3(px, WD.h(px, pz), pz)
			cam_pos = Vector3(x, WD.h(x, z) + float(v[2]) + 1.2, z)
			cible = Vector3(tx, WD.h(tx, tz) + 2.5, tz)
	player.frozen = true
	# les habitants apparaissent (sans attendre une image à chaque fois : le rendu logiciel est lent)
	for i in 70:
		habitants.update(player.global_position, 1.0 / 30.0)
		if i % 14 == 0:
			terrain.update_view(player.global_position); terrain.update_physics(player.global_position)
			await get_tree().process_frame
	# la caméra derrière le joueur ; devant la guilde, on parle à la réceptionniste
	var r: Habitants.Habitant = habitants.vivants.get("recept") if sorte == "guilde" else null
	if r:
		var f := Vector3(sin(r.cap), 0, cos(r.cap))
		player.global_position = r.global_position + f * 1.7
		player.facing = atan2(-f.x, -f.z); player.actor.rotation.y = player.facing
		_parler(r)
		for i in 40: r.tick(1.0 / 30.0, player.global_position)
		dialogue.texte.visible_characters = -1
		cible = r.global_position + Vector3(0, 1.3, 0)
		cam_pos = player.global_position - Vector3(sin(player.facing), 0, cos(player.facing)) * 2.6 + Vector3(cos(player.facing), 0, -sin(player.facing)) * 0.9 + Vector3(0, 1.75, 0)
	elif cam_pos == Vector3.ZERO:
		cible = player.global_position + Vector3(0, 1.4, 0)
		cam_pos = player.global_position + Vector3(6.0, 3.2, 6.0)
	fly_cam.global_transform = Transform3D(Basis.IDENTITY, cam_pos).looking_at(cible, Vector3.UP)
	fly_cam.current = true; flying = true
	for i in frames + 1:
		for id in habitants.vivants: (habitants.vivants[id] as Habitants.Habitant).tick(1.0 / 30.0, player.global_position)
		terrain.update_view(fly_cam.global_position); eaux.follow(fly_cam.global_position)
		couvert.update_view(fly_cam.global_position); foret.update_view(fly_cam.global_position)
		RenderingServer.global_shader_parameter_set("lod_center", fly_cam.global_position)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("vue enregistrée : ", path, " · ", habitants.vivants.size(), " habitants")
	if dialogue.ouvert(): dialogue.fermer()

## captures des poses : « pose:saut », « pose:chute », « pose:reception », « pose:nage », « pose:crawl », « pose:cheval », « pose:barque »
func _vue_pose(nm: String, path: String) -> void:
	var sorte := nm.split(":")[1]
	sky.hour = 15.5 if heure_vue < 0.0 else heure_vue
	sky.frozen = true; sky.couverture = 0.35
	_appliquer_perso(EXEMPLES_PERSO[0])
	await get_tree().process_frame
	var bq: Barque = deplacements.barques[0] if not deplacements.barques.is_empty() else null
	var d := _depart_guilde()
	var p: Vector3 = d[0]
	var face := atan2((d[1] as Vector3).x, (d[1] as Vector3).z)
	var dist := 3.4; var haut := 1.25; var angle := 0.75; var vise := 1.0
	player.frozen = true
	var a := player.actor
	match sorte:
		"saut", "chute", "reception":
			p.y = WD.h(p.x, p.z) + (0.75 if sorte != "reception" else 0.0)
			player.global_position = p
			a.poses.saut = 1.0 if sorte != "reception" else 0.0
			a.poses.vy = 4.0 if sorte == "saut" else -8.0
			a.poses.reception = 1.0 if sorte == "reception" else 0.0
			a.air = 1.0 if sorte != "reception" else 0.0
			a.position.y = -0.1 if sorte == "reception" else 0.0
		"nage", "crawl":
			if bq:
				var cote := Vector3(cos(bq.heading), 0, -sin(bq.heading))
				for k in [5.0, -5.0, 7.0, -7.0, 9.0]:
					var q: Vector3 = bq.global_position + cote * float(k) + Vector3(sin(bq.heading), 0, cos(bq.heading)) * 2.0
					if deplacements.profondeur(q.x, q.z) > 1.3: p = q; break
				face = bq.heading + PI * 0.5
			var lv: float = eaux.water_level(p.x, p.z)
			player.global_position = Vector3(p.x, lv - 1.25, p.z)
			player.swimming = true
			a.poses.nage = 1.0; a.poses.nage_v = 1.0 if sorte == "crawl" else 0.0
			a.poses.t = 0.35
			a.position.y = 1.25 - player._hips_repos() - (0.12 if sorte == "crawl" else 0.42)
			vise = lv - player.global_position.y + 0.05; haut = vise + 1.15; dist = 3.3; angle = 1.25
		"cheval", "cheval_galop":
			p.y = WD.h(p.x, p.z)
			player.global_position = p
			player.facing = face
			player.mount_up("cheval")
			if sorte == "cheval_galop": player.mount.force_anim = "Run"
			a.position = player._seat()
			dist = 6.0; haut = 1.9; vise = 1.6; angle = 1.0
		"cheval_attend":
			p.y = WD.h(p.x, p.z)
			player.global_position = p
			var ch := Monture.new(); ch.name = "MontureVue"; add_child(ch)
			ch.setup("cheval")
			var droite := Vector3(-cos(face), 0.0, sin(face))
			ch.global_position = p + droite * 1.9; ch.global_position.y = WD.h(ch.global_position.x, ch.global_position.z)
			ch.rotation.y = face; ch.state = "attend"
			dist = 6.5; haut = 1.6; vise = 1.1; angle = 1.9
		"barque":
			if bq:
				player.global_position = bq.global_position
				player.board(bq)
				face = bq.heading
			dist = 9.0; haut = 3.2; vise = 0.8; angle = 0.9
	player.facing = face
	a.rotation.y = face
	var cible := player.global_position + Vector3(0, vise, 0)
	var dir := Vector3(sin(face + angle), 0, cos(face + angle))
	fly_cam.global_transform = Transform3D(Basis.IDENTITY, cible + dir * dist + Vector3(0, haut - vise, 0)).looking_at(cible, Vector3.UP)
	fly_cam.current = true
	flying = true
	for i in frames + 2:
		terrain.update_view(fly_cam.global_position); terrain.update_physics(player.global_position)
		eaux.follow(fly_cam.global_position)
		couvert.update_view(fly_cam.global_position)
		foret.update_view(fly_cam.global_position)
		RenderingServer.global_shader_parameter_set("lod_center", fly_cam.global_position)
		RenderingServer.global_shader_parameter_set("player_pos", player.global_position)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("vue enregistrée : ", path)
	if player.boat: player.leave_boat(p)
	if player.mount: player.dismount()
	player.swimming = false
	a.poses.saut = 0.0; a.poses.reception = 0.0; a.poses.nage = 0.0; a.air = 0.0; a.position = Vector3.ZERO

## captures de l'écran titre et de la création : « titre », « creation:<catégorie>:<exemple> »
const EXEMPLES_PERSO := [
	{"nom": "Lyra", "element": "feu", "look": {"model": "fille", "cheveux": "#f2738c", "yeux": "#d9262e", "haut": "#bf1f1f", "details": "#f2f2ed", "bas": "#141417", "chaussures": "#5c3a20",
		"marque": "ventre", "marque_couleur": "#e6b340", "yeux_taille": 0.45, "regard": 0.35, "sourcils": 0.2, "sourire": 0.4, "crocs": 2, "taille": 1.02}},
	{"nom": "Kaël", "element": "glace", "look": {"model": "homme", "cheveux": "#1a2159", "yeux": "#80bfff", "haut": "#264099", "details": "#f2f2ed", "bas": "#141417", "chaussures": "#141417",
		"marque": "main_droite", "marque_couleur": "#d11f29", "regard": 0.6, "sourcils": 0.6, "corpulence": 0.5, "carrure": 0.7, "taille": 1.05, "peau": "#e6c7ad"}},
	{"nom": "Mira", "element": "celeste", "look": {"model": "fille", "coiffure": "vita", "cheveux": "#f2f2ed", "yeux": "#8c4dd9", "haut": "#26408c", "details": "#e6b340",
		"peau": "#e8c4a8", "marque": "epaule_gauche", "marque_couleur": "#8040cc", "visage_largeur": -0.3, "menton": 0.3, "yeux_ecart": 0.3, "nez": -0.4, "taille": 0.98}},
	{"nom": "Ren", "element": "tenebres", "look": {"model": "homme", "coiffure": "fille_libres", "cheveux": "#141417", "yeux": "#d9262e", "haut": "#141417", "details": "#8c1a26",
		"marque": "cou", "marque_couleur": "#d11f29", "machoire": 0.6, "regard": 0.8, "sourcils": 0.7, "joues": -0.4, "taille": 1.06}},
]
func _vue_creation(nm: String, path: String) -> void:
	var parts := nm.split(":")
	sky.frozen = true
	if nm.begins_with("titre"):
		_ouvrir_titre()
		sky.hour = 17.4
		if parts.size() > 1 and parts[1] == "vide": titre.visible = false     # le survol de Magnélia seul (aperçu, site)
		elif parts.size() > 1: titre.ouvrir_panneau(parts[1])
		for i in frames + 3:
			_camera_titre(1.0 / 60.0)
			terrain.update_view(fly_cam.global_position); eaux.follow(fly_cam.global_position)
			couvert.update_view(fly_cam.global_position); foret.update_view(fly_cam.global_position)
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(path)
		print("vue enregistrée : ", path)
		titre.queue_free(); titre = null
		return
	perso_actuel = (EXEMPLES_PERSO[int(parts[2]) if parts.size() > 2 else 0] as Dictionary).duplicate(true)
	if parts.size() > 3 and parts[3] != "": perso_actuel.look.marque = parts[3]
	# --vue=creation:<catégorie>:<exemple>:<marque>:<coiffure> (la coiffure « fille » ou « homme » : celle d'origine du modèle)
	if parts.size() > 4: perso_actuel.look.coiffure = "" if parts[4] == String(perso_actuel.look.get("model", "fille")) else parts[4]
	_nouvelle_partie()
	creation._categorie(parts[1] if parts.size() > 1 else "base")
	for i in frames + 20:
		await get_tree().process_frame
		if i == 4: creation.instantane()
	get_viewport().get_texture().get_image().save_png(path)
	print("vue enregistrée : ", path)
	creation.fermer(); creation = null
	_monde_visible(true); sky.sous_terre = false
	perso_actuel = {}

## capture du menu de pause, en jeu devant la guilde de Magnélia
func _vue_pause(path: String) -> void:
	etat = "jeu"
	perso_actuel = (EXEMPLES_PERSO[0] as Dictionary).duplicate(true)
	_appliquer_perso(perso_actuel)
	var d := _depart_guilde()
	teleport(d[0].x, d[0].z)
	rig.yaw = atan2(-(d[1] as Vector3).x, -(d[1] as Vector3).z) + PI
	player.facing = atan2((d[1] as Vector3).x, (d[1] as Vector3).z)
	sky.hour = 10.5; sky.frozen = true
	flying = false; fly_cam.current = false; rig.cam.current = true; rig.enabled = true
	for i in 4: await get_tree().process_frame
	_ouvrir_pause()
	for i in frames + 2:
		terrain.update_view(rig.cam.global_position); eaux.follow(rig.cam.global_position)
		couvert.update_view(rig.cam.global_position); foret.update_view(rig.cam.global_position)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("vue enregistrée : ", path)
	_fermer_pause(false)

## capture d'un combat dans un pré : « combat:<élément>:<sort 0 à 3>:<attente en s> » (à lancer avec --fixed-fps 30)
func _vue_combat(nm: String, path: String) -> void:
	var parts := nm.split(":")
	var el := parts[1] if parts.size() > 1 else "feu"
	var i_sort := int(parts[2]) if parts.size() > 2 else 2
	var attente := float(parts[3]) if parts.size() > 3 else 0.75
	# sans dessin pendant la mise en place (le rendu logiciel des essais est très lent) ; temps fixe (--fixed-fps 30)
	RenderingServer.render_loop_enabled = false
	etat = "jeu"
	perso_actuel = (EXEMPLES_PERSO[0] as Dictionary).duplicate(true)
	perso_actuel["element"] = el
	_appliquer_perso(perso_actuel)
	hud.visible = false; help.visible = true
	combat.activer(perso_actuel, {"niveau": 12, "xp": 2600, "joyaux": 1840})
	combat.monstres.max_dehors = 0
	var m0: Dictionary = WD.lieu("magnolia")
	var lieu := Vector2(float(m0.x) + 900.0, float(m0.z) + 200.0)
	for k in 40:
		var a := k * 0.7; var r := 900.0 + k * 25.0
		var x := float(m0.x) + cos(a) * r; var z := float(m0.z) + sin(a) * r
		if combat.monstres.milieu(x, z) in ["herbe", "foret", "route"] and absf(WD.normal(x, z).y) > 0.95: lieu = Vector2(x, z); break
	teleport(lieu.x, lieu.y)
	sky.hour = 16.4; sky.frozen = true
	flying = false; fly_cam.current = false; rig.cam.current = true; rig.enabled = true
	player.facing = 0.4
	rig.yaw = player.facing + PI + 0.95; rig.pitch = -0.24; rig.want_dist = 6.0; rig.dist = 6.0
	_monde_visible(false)
	for i in 30:
		terrain.update_view(rig.cam.global_position); couvert.update_view(rig.cam.global_position); foret.update_view(rig.cam.global_position)
		await get_tree().process_frame
	var l1 := combat.monstres.apparaitre("loup", 11, _devant_joueur(9.0, -2.6), false)
	var g := combat.monstres.apparaitre("gobelin", 11, _devant_joueur(8.0, 1.2), false)
	combat.monstres.apparaitre("loup", 11, _devant_joueur(12.0, 3.2), false)
	combat.monstres.apparaitre("champignon", 11, _devant_joueur(11.0, -0.8), false)
	for i in 20: await get_tree().process_frame
	combat.cible = g if i_sort != 0 else l1
	combat.toucher(l1, 30.0, el, false)
	combat.lancer(i_sort)
	var n := int(attente * 30.0)
	for i in maxi(0, n - frames): await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	_monde_visible(true)
	for i in frames: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("vue enregistrée : ", path)

## capture des quêtes : « quetes:guilde » (devant la guilde : la réceptionniste et son « ! », la quête à faire en haut
## à droite), « quetes:journal » (le journal ouvert). À lancer avec --fixed-fps 30.
func _vue_quetes(nm: String, path: String) -> void:
	var sorte := nm.split(":")[1] if nm.contains(":") else "guilde"
	RenderingServer.render_loop_enabled = false
	habitants.MAX = 8
	etat = "jeu"
	perso_actuel = (EXEMPLES_PERSO[0] as Dictionary).duplicate(true)
	_appliquer_perso(perso_actuel)
	hud.visible = false; help.visible = true
	combat.activer(perso_actuel, {"niveau": 3, "xp": 120, "joyaux": 420})
	combat.monstres.max_dehors = 0
	quetes.depuis_dict({})
	var d := _depart_guilde()
	var n: Vector3 = d[1]
	teleport((d[0] as Vector3).x + n.x * 2.0, (d[0] as Vector3).z + n.z * 2.0)
	player.facing = atan2(n.x, n.z)
	rig.yaw = player.facing + PI + 0.25; rig.pitch = -0.1; rig.want_dist = 4.6; rig.dist = 4.6
	sky.hour = 10.5; sky.frozen = true
	flying = false; fly_cam.current = false; rig.cam.current = true; rig.enabled = true
	_monde_visible(false)
	for i in 50:
		terrain.update_view(rig.cam.global_position); couvert.update_view(rig.cam.global_position); foret.update_view(rig.cam.global_position)
		await get_tree().process_frame
	if sorte == "journal":
		quetes.accepter("m1")
		for q in ["s1", "s4", "s3"]: quetes.accepter(q)
		quetes.etat["m1"].n = 1
		quetes.suivie = "m1"
		_ouvrir_journal()
	for i in 10: await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	_monde_visible(true)
	for i in frames: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("vue enregistrée : ", path)

## capture des commerces : « boutique:armurier » (la boutique de l'armurier de Magnélia), « boutique:menu » (le menu I,
## onglet équipement). À lancer avec --fixed-fps 30.
func _vue_boutique(nm: String, path: String) -> void:
	var sorte := nm.split(":")[1] if nm.contains(":") else "armurier"
	RenderingServer.render_loop_enabled = false
	habitants.MAX = 8
	etat = "jeu"
	perso_actuel = (EXEMPLES_PERSO[0] as Dictionary).duplicate(true)
	_appliquer_perso(perso_actuel)
	hud.visible = false; help.visible = true
	combat.activer(perso_actuel, {"niveau": 6, "xp": 300, "joyaux": 1260, "objets": {"potion": 4, "ether": 2, "hipot": 1, "plume": 1, "pain": 3, "eau": 2},
		"sac": {"baton_1": 1, "tenue_1": 1, "charme_vie": 1}, "equipe": {"arme": "baton_1", "tenue": "tenue_1", "bijou": ""}})
	combat.monstres.max_dehors = 0
	quetes.depuis_dict({"faites": ["m1"], "etat": {"m2": {"e": 0, "n": 0}}, "suivie": "m2"})
	var c: Dictionary = commerces.lieux.gearM
	var cp: Vector3 = c.pos
	teleport(cp.x + 2.0, cp.z + 2.0)
	player.facing = atan2(cp.x - player.global_position.x, cp.z - player.global_position.z)
	rig.yaw = player.facing + PI; rig.pitch = -0.1; rig.want_dist = 4.2; rig.dist = 4.2
	sky.hour = 11.0; sky.frozen = true
	flying = false; fly_cam.current = false; rig.cam.current = true; rig.enabled = true
	_monde_visible(false)
	for i in 50:
		terrain.update_view(rig.cam.global_position); couvert.update_view(rig.cam.global_position); foret.update_view(rig.cam.global_position)
		await get_tree().process_frame
	if sorte == "menu":
		_ouvrir_menu_mage()
		menu_mage.onglet = "equipement"; menu_mage.remplir()
	else:
		ouvrir_boutique("equipement", c)
	for i in 10: await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	_monde_visible(true)
	for i in frames: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("vue enregistrée : ", path)

## capture d'un lieu secret : « secret:<n>[:dehors] »
func _vue_secret(nm: String, path: String) -> void:
	var q := nm.split(":"); var s: Dictionary = secrets.liste[int(q[1])]
	sky.frozen = true; sky.hour = 9.5
	var dedans := q.size() < 3
	if dedans: entrer_secret(s)
	else:
		var p: Vector3 = secrets.pos(s); var d: Vector3 = secrets.devant(s)
		player.visible = false
		terrain.update_physics(p, true); player.global_position = p + d * 5.0 + Vector3(0, 0.3, 0)
		flying = true; fly_cam.current = true; fly_cam.look_at_from_position(p + d * 11.0 + Vector3(0, 3.6, 0) + Vector3(-d.z, 0, d.x) * 3.0, p + Vector3(0, 1.0, 0))
	await get_tree().process_frame
	player.frozen = true
	if dedans: rig.cam.current = true
	for i in frames + (20 if dedans else 6):
		if dedans: rig.yaw = atan2(-donjon.regard.x, -donjon.regard.z) + 0.12
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path); print("vue enregistrée : ", path)
	flying = false
	if dedans: _sortir_donjon(false)

## capture dans un bâtiment : « interieur:<genre>[:secret] », avec le mage du joueur
func _vue_interieur(nm: String, path: String) -> void:
	var q := nm.split(":")
	var e := {}
	for x: Dictionary in villes.portes:
		if Interieur.genre_de(x.b) == q[1] and (q[1] != "guilde" or Vector2(x.p.x - float(WD.lieu("magnolia").x), x.p.z - float(WD.lieu("magnolia").z)).length() < 900.0) and (q[1] != "maison" or int(x.b.etages) >= 2): e = x; break
	if e.is_empty(): print("pas de bâtiment ", q[1]); return
	sky.frozen = true
	entrer_batiment(e, {"vue": true, "force_secret": q.size() > 2})
	await get_tree().process_frame
	await get_tree().process_frame
	player.frozen = true; rig.cam.current = true
	var t0 := Time.get_ticks_msec()
	for i in frames + 20:
		rig.yaw = atan2(-donjon.regard.x, -donjon.regard.z) + 0.12
		await get_tree().physics_frame
	await get_tree().process_frame
	print("intérieur : %d meubles, %d lumières, %d ms" % [(donjon as Interieur).nb_meubles, donjon.nb_lumieres, Time.get_ticks_msec() - t0])
	get_viewport().get_texture().get_image().save_png(path)
	print("vue enregistrée : ", path)
	_sortir_donjon(false)

## capture dans un donjon : « donjon:<id>:<salle> »
func _vue_donjon(nm: String, path: String) -> void:
	var parts := nm.split(":")
	var id := parts[1]; var k := int(parts[2]) if parts.size() > 2 else 1
	var e := {}
	for en in sites.entrees:
		if String(en.def.id) == id: e = en
	if e.is_empty():
		print("pas de donjon ", id); return
	sky.hour = 12.0; sky.frozen = true
	donjon = Donjon.new(); donjon.name = "Donjon"; add_child(donjon)
	donjon.construire(e.def, Vector3((e.sortie as Vector3).x, -2600.0, (e.sortie as Vector3).z))
	_monde_visible(false)
	sky.sous_terre = true; sky.ambiance_donjon = donjon.ambiance; sky.exposition_sous_terre = 1.9
	k = clampi(k, 0, donjon.salles.size() - 1)
	var s: Dictionary = donjon.salles[k]
	var c := donjon.origine + Vector3((s.c as Vector2).x, float(s.y), (s.c as Vector2).y)
	var a: float = s.a; var b: float = s.b
	var cam := c + Vector3(-a * 0.72, 1.75, -b * 0.72)
	var cible := c + Vector3(a * 0.3, float(s.h) * 0.3, b * 0.3)
	player.global_position = c + Vector3(-a * 0.85, 0.3, -b * 0.85); player.frozen = true
	fly_cam.global_transform = Transform3D(Basis.IDENTITY, cam).looking_at(cible, Vector3.UP)
	fly_cam.current = true; flying = true
	var t0 := Time.get_ticks_msec()
	for i in frames:
		if i < 2 or i == frames - 1: print("  image %d : %d ms  (lumières %d)" % [i, Time.get_ticks_msec() - t0, donjon.nb_lumieres])
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("vue enregistrée : ", path)
	donjon.queue_free(); donjon = null
	_monde_visible(true); sky.sous_terre = false

# ---------------------------------------------------------------- test : marcher sur le nouveau sol
func _run_test() -> void:
	hud.visible = false
	# la création commence comme dans le jeu : sur l'écran titre (pas d'habitants qui apparaissent avant)
	if test.begins_with("creation"): _ouvrir_titre()
	await get_tree().create_timer(0.5).timeout
	if test == "tronc":
		await _test_tronc()
		get_tree().quit()
		return
	if test == "nage":
		await _test_nage()
		get_tree().quit()
		return
	if test == "pont":
		await _test_pont()
		get_tree().quit()
		return
	if test == "murs":
		await _test_murs()
		get_tree().quit()
		return
	if test == "secrets":
		await _test_secrets()
		get_tree().quit()
		return
	if test == "reglages":
		await _test_reglages()
		get_tree().quit()
		return
	if test == "interieurs":
		await _test_interieurs()
		get_tree().quit()
		return
	if test == "donjons":
		await _test_donjons()
		get_tree().quit()
		return
	if test == "creation":
		await _test_creation()
		get_tree().quit()
		return
	if test == "montures":
		await _test_montures()
		get_tree().quit()
		return
	if test == "habitants":
		await _test_habitants()
		get_tree().quit()
		return
	if test == "sons":
		await _test_sons()
		get_tree().quit()
		return
	if test == "combat":
		await _test_combat()
		get_tree().quit()
		return
	if test == "quetes":
		await _test_quetes()
		get_tree().quit()
		return
	if test == "commerces":
		await _test_commerces()
		get_tree().quit()
		return
	if test == "social":
		await _test_social()
		get_tree().quit()
		return
	if test == "creation_stress":
		await _test_creation_stress()
		get_tree().quit()
		return
	if test == "retouches":
		await _test_retouches()
		get_tree().quit()
		return
	if test == "ressources":
		_test_ressources()
		get_tree().quit()
		return
	var ok := true
	# on marche dans la grande rue de chaque ville (le joueur suit la rue)
	for spot in [["hargeon", Vector2(60, 40)], ["givrelune", Vector2(30, 0)], ["sablor", Vector2(80, 40)], ["kharzem", Vector2(-60, 20)], ["era", Vector2(0, 30)]]:
		var l: Dictionary = WD.lieu(spot[0])
		var rue := _grande_rue(spot[0])
		if rue.size() >= 2: teleport(rue[0].x, rue[0].y)
		else: teleport(float(l.x) + spot[1].x, float(l.z) + spot[1].y)
		await get_tree().create_timer(0.6).timeout
		var p0 := player.global_position
		player.auto_input = Vector2(0.3, -1.0) if rue.size() < 2 else Vector2(0.0, -1.0)
		player.auto_sprint = true
		var worst := 0.0; var t := 0.0; var k := 1
		while t < 6.0:
			if rue.size() >= 2:
				var pp := Vector2(player.global_position.x, player.global_position.z)
				while k < rue.size() - 1 and pp.distance_to(rue[k]) < 3.0: k += 1
				rig.yaw = atan2(-(rue[k].x - pp.x), -(rue[k].y - pp.y))
			await get_tree().physics_frame
			t += 1.0 / 60.0
			var p := player.global_position
			var g := WD.h0(p.x, p.z)
			if player.is_on_floor(): worst = maxf(worst, absf(p.y - g))
		player.auto_input = Vector2.ZERO; player.auto_sprint = false
		var p1 := player.global_position
		var dist := Vector2(p1.x - p0.x, p1.z - p0.z).length()
		var g1 := WD.h0(p1.x, p1.z)
		var line := "%-10s parcouru %5.1f m  écart au sol %.2f m (pire %.2f)  au sol %s  pente %.2f" % [spot[0], dist, p1.y - g1, worst, player.is_on_floor(), 1.0 - WD.normal(p1.x, p1.z).y]
		print(line)
		if dist < 15.0 or absf(p1.y - g1) > 0.6 or p1.y < g1 - 1.0: ok = false
	print("TEST MARCHE : ", "OK" if ok else "ÉCHEC")
	get_tree().quit()

## donjons : on entre par chaque porte, on marche dans le premier couloir, on ressort par le cercle
## les habitants de Magnélia apparaissent près du joueur, les passants marchent, on parle à la réceptionniste de la guilde
func _test_habitants() -> void:
	var ok := true
	etat = "jeu"
	perso_actuel = {"nom": "Essai"}
	var d := _depart_guilde()
	print("mémoire avant les habitants : %d Mo" % (OS.get_static_memory_usage() / 1048576))
	teleport(d[0].x, d[0].z)
	for i in 60 * 4:
		await get_tree().process_frame
	var n := habitants.vivants.size()
	print("mémoire avec %d habitants : %d Mo" % [n, OS.get_static_memory_usage() / 1048576])
	var prep := 0
	for t in Actor._gris:
		if Actor._gris[t][0] is CompressedTexture2D: prep += 1
	print("textures teintes : %d, dont %d préparées" % [Actor._gris.size(), prep])
	if prep < Actor._gris.size(): print("ÉCHEC : des textures teintes ne sont pas préparées"); ok = false

	print("habitants autour de la guilde : %d (sur %d dans le royaume)" % [n, habitants.defs.size()])
	if n < 8: print("ÉCHEC : trop peu d'habitants"); ok = false
	# un passant a-t-il marché ?
	var pas: Habitants.Habitant = null
	for id in habitants.vivants:
		if (habitants.vivants[id] as Habitants.Habitant).chemin.size() >= 2: pas = habitants.vivants[id]; break
	if pas:
		var p0 := pas.global_position
		for i in 60 * 3: await get_tree().process_frame
		var marche := Vector2(pas.global_position.x - p0.x, pas.global_position.z - p0.z).length()
		var sol := pas.global_position.y - WD.h(pas.global_position.x, pas.global_position.z)
		print("un passant (%s) a marché %.1f m en 3 s, à %.2f m du sol" % [pas.nom(), marche, sol])
		if marche < 0.8 and pas.pause <= 0.0: print("ÉCHEC : les passants ne marchent pas"); ok = false
		if absf(sol) > 0.3: print("ÉCHEC : passant hors du sol"); ok = false
	else:
		print("ÉCHEC : pas de passant"); ok = false
	# on parle à la réceptionniste
	var r: Habitants.Habitant = habitants.vivants.get("recept")
	if r == null: print("ÉCHEC : la réceptionniste n'est pas là"); ok = false
	else:
		var f := Vector3(sin(r.cap), 0, cos(r.cap))
		player.global_position = r.global_position + f * 1.6
		await get_tree().physics_frame
		var h := habitants.proche(player.global_position)
		if h != r: print("ÉCHEC : la réceptionniste n'est pas la plus proche"); ok = false
		else:
			_parler(h)
			await get_tree().process_frame
			print("dialogue : « %s » · %s" % [dialogue.titre.text, dialogue.texte.text])
			if not dialogue.ouvert() or not dialogue.texte.text.contains("Essai"): print("ÉCHEC : dialogue"); ok = false
			for k in 12:
				dialogue.suivant()
				await get_tree().process_frame
				if not dialogue.ouvert(): break
			if dialogue.ouvert() or player.frozen or r.parle: print("ÉCHEC : le dialogue ne se ferme pas"); ok = false
	# personne ne doit être pris dans un escalier, un mur ou un étal
	await get_tree().physics_frame
	var pris := 0; var restes := 0; var loin := 0.0
	for hid in habitants.defs:
		var dh: Dictionary = habitants.defs[hid]
		if dh.has("chemin"): continue
		var hx := float(dh.x); var hz := float(dh.z)
		if not habitants.bloque(hx, hz): continue
		pris += 1
		var pl := habitants.place_libre(hx, hz)
		loin = maxf(loin, pl.distance_to(Vector2(hx, hz)))
		if dh.has("pnj"): print("  %s (%s) écarté de %.1f m" % [dh.n, dh.ville, pl.distance_to(Vector2(hx, hz))])
		if habitants.bloque(pl.x, pl.y): restes += 1; print("  encore pris : %s (%s) %.0f %.0f" % [dh.n, dh.ville, hx, hz])
	print("pris dans un décor : %d, encore pris après correction : %d, plus grand écart %.1f m" % [pris, restes, loin])
	if restes > 0: print("ÉCHEC : habitants coincés"); ok = false
	print("TEST HABITANTS : ", "OK" if ok else "ÉCHEC")

## les sons : banques chargées, sol sous les pieds, pas à la marche, sabots au galop, ambiances du jour et de la nuit,
## mer, ville, montagne, donjon (écho, gouttes, torches), musique de chaque lieu
func _test_sons() -> void:
	var ok := true
	etat = "jeu"
	perso_actuel = {"nom": "Essai"}
	var S := sons
	# banques
	var manque := []
	for k in ["pas/herbe", "pas/terre", "pas/feuilles", "pas/pierre", "pas/sable", "pas/neige", "pas/gravier", "pas/boue", "pas/bois", "pas/eau", "sabots/mou", "sabots/dur", "sabots/bois"]:
		if (S.banques.get(k, []) as Array).size() < 4: manque.append(k)
	for nom in S.LITS.keys():
		if (S.lits[nom].joueur as AudioStreamPlayer).stream == null: manque.append("ambiance " + String(nom))
	for z in S.MORCEAUX.keys():
		for m in S.MORCEAUX[z]:
			if not ResourceLoader.exists("res://assets/musique/%s.ogg" % m): manque.append("musique " + String(m))
	for nm in ["oiseau_1", "chouette", "loup", "coq", "chien", "pigeon", "mouettes", "cloches", "goutte_1", "hennit", "brasse_1", "grince_1", "plouf"]:
		if not ResourceLoader.exists("res://assets/sons/ponctuels/%s.ogg" % nm): manque.append(nm)
	if not FileAccess.file_exists("res://assets/sons/CREDITS.txt"): manque.append("CREDITS.txt")
	print("banques : %d séries de pas, %d ambiances, %d musiques · manquants : %s" % [S.banques.size(), S.lits.size(), S.inv.get("musiques", {}).size(), manque])
	if not manque.is_empty(): print("ÉCHEC : sons manquants"); ok = false
	if SonsMonde.sols.size() != 2049 * 2049: print("ÉCHEC : carte des sols"); ok = false
	# le sol : la carte des routes n'est pas chargée sans écran ; on la lit ici pour l'essai
	if WD.routes_img == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/monde/routes.png")) if FileAccess.file_exists("res://assets/monde/routes.png") else null
		if img == null:
			var tx: Texture2D = load("res://assets/monde/routes.png")
			if tx: img = tx.get_image()
		if img and img.is_compressed(): img.decompress()
		if img and not img.is_empty(): WD.routes_img = img
	var sols_vus := {}
	var rue := _grande_rue("magnolia")
	if WD.routes_img and rue.size() >= 2:
		var q: Vector2 = rue[rue.size() / 2]
		var sr := S.sol_ici(Vector3(q.x, WD.h0(q.x, q.y), q.y))
		sols_vus["rue de Magnélia"] = sr
		if sr != "pierre": print("ÉCHEC : la grande rue de Magnélia n'est pas pavée pour les pas (%s)" % sr); ok = false
	elif WD.routes_img == null: print("(carte des routes illisible ici : rues non vérifiées)")
	# un point de chaque sol de la carte, loin des routes et de l'eau
	var cherche := {"feuilles": "", "sable": "", "neige": "", "herbe": "", "gravier": ""}
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for essai in 30000:
		var x := rng.randf_range(-15000.0, 15000.0); var z := rng.randf_range(-15000.0, 15000.0)
		if SonsMonde.sol_carte(x, z) == "herbe" and cherche.herbe != "": continue
		if WD.h0(x, z) < 2.0: continue
		var sc := SonsMonde.sol_carte(x, z)
		if not cherche.has(sc) or cherche[sc] != "": continue
		# toute la case et ses voisines du même sol, pas de route ni d'eau
		var pareils := 0
		for dd in [Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
			if SonsMonde.sol_carte(x + dd.x, z + dd.y) == sc: pareils += 1
		if pareils < (2 if sc == "gravier" else 4): continue
		if eaux.water_level(x, z) > -999.0: continue
		var r := WD.route_at(x, z)
		if r.w > 0.5 and Vector2(r.x, r.y).length() < r.z + 3.0: continue
		var got := S.sol_ici(Vector3(x, WD.h0(x, z), z))
		cherche[sc] = got
		sols_vus["%s (%.0f, %.0f)" % [sc, x, z]] = got
		if got != sc: print("ÉCHEC : sol %s lu %s en (%.0f, %.0f)" % [sc, got, x, z]); ok = false
	for k in cherche:
		if cherche[k] == "": print("ÉCHEC : pas trouvé de %s sur la carte" % k); ok = false
	# un pont de bois
	for pt in ponts.liste:
		if String(pt.get("type", "")) != "bois": continue
		var a := Vector3(float(pt.a[0]), float(pt.a[1]), float(pt.a[2]))
		var b := Vector3(float(pt.b[0]), float(pt.b[1]), float(pt.b[2]))
		var m := (a + b) * 0.5
		terrain.update_physics(m, true)
		await _attendre_physique(2)
		var hy := _sol_reel(m.x, m.z, m.y + 30.0)
		var sp := S.sol_ici(Vector3(m.x, hy, m.z))
		sols_vus["pont de bois"] = sp
		if sp != "bois": print("ÉCHEC : le pont de bois sonne « %s »" % sp); ok = false
		break
	# de l'eau peu profonde au bord d'un lac
	var bord := Vector3.INF
	for kc in eaux.lake_cells.keys():
		var lv: float = eaux.lake_cells[kc]
		var x := (kc as Vector2i).x * 16.0 - WD.HALF + 8.0; var z := (kc as Vector2i).y * 16.0 - WD.HALF + 8.0
		for k in 16:
			var xx := x + rng.randf_range(-8.0, 8.0); var zz := z + rng.randf_range(-8.0, 8.0)
			var dp := lv - WD.h0(xx, zz)
			if dp > 0.15 and dp < 0.8: bord = Vector3(xx, WD.h0(xx, zz), zz); break
		if bord != Vector3.INF: break
	if bord != Vector3.INF:
		var se := S.sol_ici(bord)
		sols_vus["bord du lac"] = se
		if se != "eau": print("ÉCHEC : on ne patauge pas au bord du lac (%s)" % se); ok = false
	print("sols : ", sols_vus)
	# la marche dans la grande rue de Magnélia : des pas sur la pierre
	sky.hour = 10.0; sky.frozen = true
	if rue.size() >= 2: teleport(rue[0].x, rue[0].y)
	await _attendre_physique(40)
	var pas0 := int(S.stats.get("pas", 0)); var pierre0 := int(S.stats.get("pas_pierre", 0))
	var k2 := 1
	player.auto_input = Vector2(0, -1)
	for i in 60 * 5:
		if rue.size() >= 2:
			var pp := Vector2(player.global_position.x, player.global_position.z)
			while k2 < rue.size() - 1 and pp.distance_to(rue[k2]) < 3.0: k2 += 1
			rig.yaw = atan2(-(rue[k2].x - pp.x), -(rue[k2].y - pp.y))
		await get_tree().physics_frame
	player.auto_input = Vector2.ZERO
	await _attendre_physique(20)
	var npas := int(S.stats.get("pas", 0)) - pas0
	var npierre := int(S.stats.get("pas_pierre", 0)) - pierre0
	print("marche 5 s dans la rue : %d pas (dont %d sur la pierre) · passants entendus : %d" % [npas, npierre, int(S.stats.get("pas_pnj", 0))])
	if npas < 8 or npas > 30: print("ÉCHEC : nombre de pas"); ok = false
	if WD.routes_img and npierre < npas / 2: print("ÉCHEC : les pas de la rue ne sont pas sur la pierre"); ok = false
	# en ville : ambiance, musique
	await get_tree().create_timer(0.6).timeout
	print("ville : %.2f · marché %.2f · zone de musique « %s »" % [float(S.c.get("ville", 0.0)), float(S.c.get("marche", 0.0)), S.zone_voulue()])
	if float(S.c.get("ville", 0.0)) < 0.5 or S.zone_voulue() != "ville": print("ÉCHEC : on n'est pas en ville pour les sons"); ok = false
	# la fontaine de Magnélia
	var fo := S._proches("fontaines", player.global_position, 3000.0, 1)
	if fo.is_empty(): print("ÉCHEC : pas de fontaine"); ok = false
	else:
		var fp: Vector3 = fo[0][1]
		player.global_position = fp + Vector3(6.0, 0.5, 0.0)
		await get_tree().create_timer(0.8).timeout
		print("fontaine à %.1f m : %s" % [fp.distance_to(player.global_position), "on l'entend" if S._fontaines[0].playing else "silence"])
		if not S._fontaines[0].playing: print("ÉCHEC : la fontaine ne coule pas"); ok = false
	# la campagne, le jour puis la nuit (forêt près de Magnélia)
	var foret_pt := Vector2.INF
	var m0: Dictionary = WD.lieu("magnolia")
	for essai in 4000:
		var x := float(m0.x) + rng.randf_range(-2500.0, 2500.0); var z := float(m0.z) + rng.randf_range(-2500.0, 2500.0)
		var s8 := SonsMonde.sols_autour(x, z, 64.0)
		if s8[2] > 0.8 and WD.h0(x, z) > 5.0 and eaux.water_level(x, z) < -999.0 and villes.ville_proche(x, z).is_empty() == false:
			var vp: Dictionary = villes.ville_proche(x, z)
			if Vector2(float(vp.cx) - x, float(vp.cz) - z).length() > float(vp.r) * 1.3: foret_pt = Vector2(x, z); break
	if foret_pt == Vector2.INF: print("ÉCHEC : pas de forêt trouvée"); ok = false
	else:
		teleport(foret_pt.x, foret_pt.y)
		sky.hour = 10.0
		await get_tree().create_timer(1.2).timeout
		var jour := [float(S.lits.jour.cible), float(S.lits.nuit.cible)]
		var zj := S.zone_voulue()
		sky.hour = 23.5
		await get_tree().create_timer(1.2).timeout
		var nuit := [float(S.lits.jour.cible), float(S.lits.nuit.cible)]
		var zn := S.zone_voulue()
		print("forêt (%.0f, %.0f) : le jour oiseaux %.2f insectes %.2f (musique « %s ») ; la nuit oiseaux %.2f insectes %.2f (musique « %s »)" % [foret_pt.x, foret_pt.y, jour[0], jour[1], zj, nuit[0], nuit[1], zn])
		if jour[0] < 0.3 or jour[1] > 0.05 or nuit[1] < 0.3 or nuit[0] > 0.05: print("ÉCHEC : jour et nuit"); ok = false
		if zj != "campagne" or zn != "nuit": print("ÉCHEC : musique de la campagne"); ok = false
		sky.hour = 10.0
	# la mer
	var cote := Vector2.INF
	for essai in 3000:
		var x := rng.randf_range(-14000.0, 14000.0); var z := rng.randf_range(-14000.0, 14000.0)
		var g := WD.h0(x, z)
		if g > 1.0 and g < 4.0 and S._distance_mer(Vector3(x, g, z)) < 35.0: cote = Vector2(x, z); break
	if cote == Vector2.INF: print("ÉCHEC : pas de côte trouvée"); ok = false
	else:
		teleport(cote.x, cote.y)
		await get_tree().create_timer(0.8).timeout
		print("côte (%.0f, %.0f) : vagues %.2f · vent %.2f" % [cote.x, cote.y, float(S.lits.mer.cible), float(S.lits.vent.cible)])
		if float(S.lits.mer.cible) < 0.5: print("ÉCHEC : on n'entend pas la mer"); ok = false
	# une rivière
	if eaux.riv_pts.size() > 0:
		var i := (eaux.riv_pts.size() / 4) / 2
		var rx := eaux.riv_pts[i * 4]; var rz := eaux.riv_pts[i * 4 + 1]; var rw := eaux.riv_pts[i * 4 + 2]
		teleport(rx + rw + 4.0, rz)
		await get_tree().create_timer(0.8).timeout
		print("rivière (%.0f, %.0f) : %.2f" % [rx, rz, float(S.lits.riviere.cible)])
		if float(S.lits.riviere.cible) < 0.3: print("ÉCHEC : la rivière ne s'entend pas"); ok = false
	# la montagne : le vent
	var haut := Vector2.INF; var hmax := 0.0
	for essai in 3000:
		var x := rng.randf_range(-15000.0, 15000.0); var z := rng.randf_range(-15000.0, 15000.0)
		var g := WD.h0(x, z)
		if g > hmax: hmax = g; haut = Vector2(x, z)
	teleport(haut.x, haut.y)
	await get_tree().create_timer(0.8).timeout
	print("sommet (%.0f m) : vent %.2f, vent fort %.2f, hurlant %.2f, oiseaux %.2f" % [hmax, float(S.lits.vent.cible), float(S.lits.vent_fort.cible), float(S.lits.vent_hurle.cible), float(S.lits.jour.cible)])
	if float(S.lits.vent.cible) < 0.6 or float(S.lits.vent_fort.cible) < 0.3 or float(S.lits.jour.cible) > 0.15: print("ÉCHEC : le vent des sommets"); ok = false
	# la monture : les sabots au galop
	var d := _depart_guilde()
	teleport(d[0].x, d[0].z)
	await _attendre_physique(30)
	deplacements.siffler()
	for i in 60 * 14:
		await get_tree().physics_frame
		if deplacements.cheval and deplacements.cheval.state == "attend": break
	await get_tree().create_timer(0.3).timeout
	var hen := int(S.stats.get("p_hennit", 0))
	var sab0 := int(S.stats.get("sabot", 0))
	deplacements.touche_monture()
	await _attendre_physique(70)
	player.auto_input = Vector2(0, -1); player.auto_sprint = true
	await _attendre_physique(60 * 4)
	player.auto_input = Vector2.ZERO; player.auto_sprint = false
	await _attendre_physique(30)
	var nsab := int(S.stats.get("sabot", 0)) - sab0
	print("monture : %s · %d coups de sabot pendant le trajet monté (4 s de galop)" % ["hennissement à l'arrivée" if hen > 0 else "pas de hennissement", nsab])
	if player.mount == null or nsab < 6: print("ÉCHEC : sabots"); ok = false
	if hen == 0: print("ÉCHEC : la monture ne hennit pas en arrivant"); ok = false
	deplacements.touche_monture()
	await _attendre_physique(70)
	# la barque : clapotis et remous, musique de la mer
	if not deplacements.barques.is_empty():
		var bq: Barque = deplacements.barques[0]
		var terre := bq.landing_point()
		if terre != Vector3.INF:
			player.global_position = terre + Vector3(0, 0.3, 0)
			await _attendre_physique(20)
			deplacements.interagir()
			if player.boat == bq:
				var b0 := int(S.stats.get("barque", 0))
				player.auto_input = Vector2(0, -1)
				await _attendre_physique(60 * 4)
				player.auto_input = Vector2.ZERO
				print("barque : clapotis %s, %d remous en 4 s, musique « %s »" % ["oui" if S._coque.playing else "non", int(S.stats.get("barque", 0)) - b0, S.zone_voulue()])
				if not S._coque.playing or int(S.stats.get("barque", 0)) - b0 < 2 or S.zone_voulue() != "mer": print("ÉCHEC : sons de la barque"); ok = false
				deplacements.interagir()
				await _attendre_physique(20)
	# un donjon : écho, gouttes, torches, musique
	var def: Dictionary = {}
	var ent: Dictionary = {}
	for e in sites.entrees:
		if String((e.def as Dictionary).get("theme", "")) == "grotte": def = e.def; ent = e; break
	if def.is_empty() and not sites.entrees.is_empty(): ent = sites.entrees[0]; def = ent.def
	if def.is_empty(): print("ÉCHEC : pas de donjon"); ok = false
	else:
		_entrer_donjon(def, ent.sortie, ent.dehors)
		await _attendre_physique(10)
		await get_tree().create_timer(3.0).timeout
		var echo := AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index("Effets"), 0)
		print("donjon « %s » (%s) : sol %s · grotte %.2f · écho %s · torches proches %d · gouttes %d · musique « %s » · oiseaux %.2f" % [String(def.get("nom", "?")), String(def.get("theme", "?")), S.sol_ici(player.global_position), float(S.lits.grotte.cible), echo, int(S.stats.get("feux", 0)), int(S.stats.get("p_goutte_1", 0)) + int(S.stats.get("p_goutte_2", 0)), S.zone_voulue(), float(S.lits.jour.cible)])
		if float(S.lits.grotte.cible) < 0.5 or not echo or S.zone_voulue() != "donjon" or float(S.lits.jour.cible) > 0.0: print("ÉCHEC : sons du donjon"); ok = false
		if String(def.get("theme", "")) != "cristal" and String(def.get("theme", "")) != "cube" and int(S.stats.get("feux", 0)) == 0: print("ÉCHEC : les torches ne crépitent pas"); ok = false
		_sortir_donjon(true)
		await _attendre_physique(10)
	# le titre
	etat = "titre"
	await get_tree().create_timer(0.6).timeout
	print("écran titre : musique « %s »" % S.zone_voulue())
	if S.zone_voulue() != "titre": print("ÉCHEC : musique du titre"); ok = false
	etat = "jeu"
	print("compteurs : ", S.stats)
	print("TEST SONS : ", "OK" if ok else "ÉCHEC")

## la monture : on la siffle, elle arrive, on monte, on galope, on descend ; puis une barque : à bord, on navigue, on accoste
func _attendre_physique(n: int) -> void:
	for i in n: await get_tree().physics_frame

func _test_montures() -> void:
	var ok := true
	etat = "jeu"
	var d := _depart_guilde()
	teleport(d[0].x, d[0].z)
	player.facing = atan2((d[1] as Vector3).x, (d[1] as Vector3).z)
	await _attendre_physique(30)
	deplacements.siffler()
	var arrive := false
	for i in 60 * 14:
		await get_tree().physics_frame
		if deplacements.cheval and deplacements.cheval.state == "attend": arrive = true; break
	var ch := deplacements.cheval
	var dc := ch.global_position.distance_to(player.global_position) if ch else 999.0
	print("monture : %s, à %.1f m" % ["arrivée" if arrive else "pas arrivée", dc])
	if not arrive or dc > 4.0: print("ÉCHEC : la monture n'est pas venue"); ok = false
	deplacements.touche_monture()
	await _attendre_physique(70)
	if player.mount == null: print("ÉCHEC : pas en selle"); ok = false
	var p0 := player.global_position
	player.auto_input = Vector2(0, -1); player.auto_sprint = true
	await _attendre_physique(60 * 4)
	player.auto_input = Vector2.ZERO; player.auto_sprint = false
	await _attendre_physique(30)
	var parcouru := Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length()
	print("galop : %.1f m en 4 s" % parcouru)
	if parcouru < 12.0: print("ÉCHEC : la monture n'avance pas"); ok = false
	deplacements.touche_monture()
	await _attendre_physique(70)
	if player.mount != null or deplacements.cheval == null or deplacements.cheval.state != "attend": print("ÉCHEC : descente"); ok = false
	# barques
	print("barques : ", deplacements.barques.size())
	if deplacements.barques.size() < 4: print("ÉCHEC : trop peu de barques"); ok = false
	for b in deplacements.barques:
		print("  ", b.get_meta("lieu", "?"), " (%.0f, %.0f) eau %.1f m" % [b.global_position.x, b.global_position.z, deplacements.profondeur(b.global_position.x, b.global_position.z)])
	if not deplacements.barques.is_empty():
		var bq: Barque = deplacements.barques[0]
		var terre := bq.landing_point()
		var pt := get_node_or_null("Ponton_" + String(bq.name).trim_prefix("Barque_"))
		if pt == null: print("ÉCHEC : pas de ponton pour la barque"); ok = false
		if terre == Vector3.INF: print("ÉCHEC : barque %s sans rivage proche" % bq.get_meta("lieu", "?")); ok = false
		else:
			# on marche sur le ponton jusqu'au bout (à côté de la barque)
			player.global_position = terre + Vector3(0, 0.3, 0)
			await _attendre_physique(20)
			print("rivage (%.1f, %.1f, %.1f) · joueur (%.1f, %.1f, %.1f) · à %.1f m de la barque · sol %.1f eau %.1f" % [terre.x, terre.y, terre.z,
				player.global_position.x, player.global_position.y, player.global_position.z,
				Vector2(player.global_position.x - bq.global_position.x, player.global_position.z - bq.global_position.z).length(), WD.h0(terre.x, terre.z), bq.niveau_ici])
			deplacements.interagir()
			if player.boat != bq: print("ÉCHEC : pas à bord"); ok = false
			else:
				var b0 := bq.global_position
				player.auto_input = Vector2(0, -1)
				await _attendre_physique(60 * 6)
				player.auto_input = Vector2.ZERO
				await _attendre_physique(20)
				var nav := Vector2(bq.global_position.x - b0.x, bq.global_position.z - b0.z).length()
				var pr := deplacements.profondeur(bq.global_position.x, bq.global_position.z)
				print("navigation : %.1f m en 6 s, eau sous la coque %.1f m" % [nav, pr])
				if nav < 10.0: print("ÉCHEC : la barque n'avance pas"); ok = false
				if pr < 0.4: print("ÉCHEC : la barque est sortie de l'eau"); ok = false
				# retour au quai, puis on accoste
				bq.global_position = b0; bq.speed = 0.0
				await _attendre_physique(5)
				deplacements.interagir()
				await _attendre_physique(20)
				var hors := player.global_position.y - bq.niveau_ici
				print("accostage : %s, les pieds à %.2f m au-dessus de l'eau" % ["à terre" if player.boat == null else "toujours à bord", hors])
				if player.boat != null or hors < 0.2: print("ÉCHEC : accostage"); ok = false
	print("TEST MONTURES : ", "OK" if ok else "ÉCHEC")

## écran titre -> nouvelle partie -> création -> en jeu devant la guilde -> sauvegarde -> « Continuer » la recharge
## (dans un fichier d'essai : la vraie partie du joueur n'est jamais touchée)
## la création malmenée : modèles, coiffures, couleurs, traits, « Au hasard » à la suite, puis l'entrée en jeu ;
## la mémoire et le nombre d'objets ne doivent pas grimper
func _memoire() -> String:
	var rss := Habitants.rss()
	return "mém %d Mo (rss %d) · objets %d · ressources %d · nœuds %d · vidéo %d Mo" % [OS.get_static_memory_usage() / 1048576, rss,
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576]

func _test_creation_stress() -> void:
	var ok := true
	var n := 120
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.substr(4))
	var vrai := Sauvegarde.fichier
	Sauvegarde.fichier = "user://essai_creation.json"
	Sauvegarde.effacer()
	if titre: titre.queue_free(); titre = null
	_ouvrir_titre()
	for i in 3: await get_tree().process_frame
	print("titre : ", _memoire())
	_nouvelle_partie()
	for i in 5: await get_tree().process_frame
	print("départ : ", _memoire())
	var rng := RandomNumberGenerator.new(); rng.seed = 42
	var m0 := OS.get_static_memory_usage(); var o0 := 0
	for it in n:
		var op := rng.randi_range(0, 6)
		match op:
			0: creation._hasard()
			1:
				var m: String = ["fille", "homme"][rng.randi_range(0, 1)]
				creation._changer_modele(m); creation._categorie("base")
			2:
				creation._categorie("cheveux")
				var c: String = Creation.COIFFURES[rng.randi_range(0, Creation.COIFFURES.size() - 1)]
				creation.look.coiffure = "" if c == String(creation.look.model) else c
				creation._changer_modele(String(creation.look.model)); creation._categorie("cheveux")
			3:
				creation._categorie("visage")
				for k in 6:
					creation.look[Visage.TRAITS[rng.randi_range(0, Visage.TRAITS.size() - 1)]] = rng.randf_range(-1.0, 1.0)
					creation._maj()
					await get_tree().process_frame
			4:
				creation._categorie("couleurs")
				for k in 6:
					creation.look[["peau", "cheveux", "yeux", "haut", "bas"][rng.randi_range(0, 4)]] = Color(rng.randf(), rng.randf(), rng.randf())
					creation._maj()
			5:
				creation._categorie("corps")
				for k in 10:
					creation.look[["taille", "corpulence", "carrure", "tete"][rng.randi_range(0, 3)]] = rng.randf_range(0.9, 1.1)
					creation._maj()
			6:
				creation._categorie("marque")
				creation.look.marque = Creation.PLACES[rng.randi_range(0, Creation.PLACES.size() - 1)][0]
				creation._maj()
		await get_tree().process_frame
		await get_tree().process_frame
		# la première moitié charge tout (les deux modèles, les coiffures, les textures teintes) ; ensuite rien ne doit grimper
		if it == n / 2: m0 = OS.get_static_memory_usage(); o0 = Performance.get_monitor(Performance.OBJECT_COUNT)
		if it % 20 == 19: print("après %d changements : %s" % [it + 1, _memoire()])
	for i in 10: await get_tree().process_frame
	var dm := (OS.get_static_memory_usage() - m0) / 1048576.0
	var do_ := Performance.get_monitor(Performance.OBJECT_COUNT) - o0
	print("création : %+.0f Mo et %+d objets pendant la seconde moitié" % [dm, do_])
	if dm > 80.0: print("ÉCHEC : la mémoire grimpe dans la création"); ok = false
	creation.nom = "Essai"
	creation.termine.emit(creation.perso())
	for i in 240: await get_tree().physics_frame
	print("en jeu : ", _memoire(), " · habitants ", habitants.vivants.size())
	if etat != "jeu": print("ÉCHEC : pas en jeu"); ok = false
	Sauvegarde.effacer()
	Sauvegarde.fichier = vrai
	print("TEST CRÉATION STRESS : ", "OK" if ok else "ÉCHEC")

## --test=retouches (3.1.0) : zoom de la carte, tenues (et leur sauvegarde), cheval appelé puis monté, habitants rapides
func _test_retouches() -> void:
	var ok := true
	Sauvegarde.fichier = "user://essai_retouches.json"; Sauvegarde.effacer()
	# la carte : le point sous la souris ne bouge pas quand on zoome, le zoom est borné
	_nouvelle_partie()
	for i in 4: await get_tree().process_frame
	for m in Actor.MODELS:
		for tn: String in Actor.tenues_de(m):
			creation.look.model = m; creation.look.coiffure = ""; creation.look.tenue = "" if Actor.tenue_native(tn) else tn
			creation._changer_modele(m); creation._categorie("tenue")
			await get_tree().create_timer(0.4).timeout
			var a: Actor = creation.acteur
			var pieces := a.model.find_children("Tenue_*", "MeshInstance3D", true, false).size()
			if Actor.tenue_native(tn) != (pieces == 0): print("ÉCHEC : tenue %s/%s : %d pièces" % [m, tn, pieces]); ok = false
			var p: Dictionary = creation.perso().duplicate(true)
			_appliquer_perso(p)
			if player.actor.tenue_id != String(p.look.tenue): print("ÉCHEC : tenue en jeu ", tn); ok = false
			print("tenue %s/%s : %d pièces" % [m, tn, pieces])
	creation.look.model = "homme"; creation.look.tenue = "manteau"; creation._changer_modele("homme")
	await get_tree().create_timer(0.4).timeout
	creation.termine.emit(creation.perso())
	for i in 90: await get_tree().physics_frame
	_sauver()
	player.changer_modele("fille"); perso_actuel = {}; etat = "titre"; _ouvrir_titre()
	for i in 3: await get_tree().process_frame
	_continuer()
	for i in 60: await get_tree().physics_frame
	if player.actor.model_name != "homme" or player.actor.tenue_id != "manteau": print("ÉCHEC : « Continuer » perd la tenue"); ok = false
	_toggle_map()
	for i in 3: await get_tree().process_frame
	carte.tout_voir()
	var souris := carte.vue.size * Vector2(0.52, 0.47)
	var avant := carte.vue_vers_uv(souris)
	var mol := InputEventMouseButton.new(); mol.button_index = MOUSE_BUTTON_WHEEL_UP; mol.pressed = true; mol.position = souris
	for i in 6: carte._entree(mol)
	if carte.zoom < 3.0 or carte.vue_vers_uv(souris).distance_to(avant) > 0.02: print("ÉCHEC : zoom avant ", carte.zoom, " ", carte.vue_vers_uv(souris), avant); ok = false
	print("carte : zoom ×%.1f à la molette" % carte.zoom)
	mol.button_index = MOUSE_BUTTON_WHEEL_DOWN
	for i in 12: carte._entree(mol)
	if carte.zoom != 1.0: print("ÉCHEC : dézoom ", carte.zoom); ok = false
	_toggle_map()
	# le cheval : on l'appelle, on se déplace pendant qu'il arrive, il nous rejoint, on monte avec E
	for essai in 3:
		deplacements.touche_monture()
		var t := 0.0
		while t < 10.0:
			await get_tree().physics_frame; t += 1.0 / 60.0
			if t < 1.0: player.global_position += Vector3(0.05, 0, 0.03)
			if deplacements.cheval and deplacements.cheval.state == "attend": break
		if deplacements.cheval == null or not deplacements.cheval_a_cote(): print("ÉCHEC : le cheval n'est pas venu (%d)" % essai); ok = false; continue
		if deplacements.cheval.anim != "Idle": print("ÉCHEC : cheval arrêté en « %s »" % deplacements.cheval.anim); ok = false
		deplacements.interagir()
		for i in 70: await get_tree().physics_frame
		if player.mount == null: print("ÉCHEC : pas en selle (%d)" % essai); ok = false; continue
		if absf(wrapf(player.mount.rotation.y - player.actor.rotation.y, -PI, PI)) > 0.05: print("ÉCHEC : cavalier de travers"); ok = false
		print("cheval : en selle après %.1f s" % t)
		player.dismount_anim()
		for i in 70: await get_tree().physics_frame
		teleport(player.global_position.x + 20.0, player.global_position.z + 12.0)
		for i in 20: await get_tree().physics_frame
	# l'image : 100 % par défaut ; l'automatique ne baisse que sur un vrai ralentissement, jamais sous 80 %
	var vp := get_viewport()
	if int(Reglages.valeurs.definition) != 100 or vp.scaling_3d_scale < 1.0: print("ÉCHEC : définition de départ"); ok = false
	Fluidite.appliquer(vp, 0)
	for i in 20: Fluidite.suivre(58.0, vp)
	if vp.scaling_3d_scale != 1.0: print("ÉCHEC : image baissée alors que le jeu est fluide"); ok = false
	for i in 20: Fluidite.suivre(30.0, vp)
	if absf(vp.scaling_3d_scale - 0.8) > 0.01: print("ÉCHEC : automatique ", vp.scaling_3d_scale); ok = false
	for i in 20: Fluidite.suivre(60.0, vp)
	if vp.scaling_3d_scale < 0.99: print("ÉCHEC : l'image ne remonte pas"); ok = false
	Fluidite.appliquer(vp, 100)
	# un habitant de plus ne fige pas le jeu
	var pire := 0.0
	for id in habitants.vivants.keys():
		var h := Habitants.Habitant.new(); add_child(h)
		var t0 := Time.get_ticks_usec(); h.setup(habitants.vivants[id].def, Vector3.ZERO)
		pire = maxf(pire, (Time.get_ticks_usec() - t0) / 1000.0); h.queue_free()
	print("habitant le plus long à créer : %.1f ms" % pire)
	if pire > 60.0: print("ÉCHEC : création trop lente"); ok = false
	Sauvegarde.effacer()
	print("TEST RETOUCHES : ", "OK" if ok else "ÉCHEC")

## --test=ressources : tout ce que le jeu charge par son nom existe et se charge (à lancer sur le paquet publié,
## hors du dossier du projet : un fichier oublié par l'export fermait le jeu, sans qu'un essai le voie)
func _test_ressources() -> void:
	var ok := true
	var n := 0
	for nm in Actor.MODELS:
		n += 1
		var ps := load(String(Actor.MODELS[nm])) as PackedScene if ResourceLoader.exists(String(Actor.MODELS[nm])) else null
		var inst: Node = ps.instantiate() if ps else null
		if inst == null or inst.find_children("*", "Skeleton3D", true, false).is_empty(): print("ÉCHEC : modèle « %s » (%s)" % [nm, Actor.MODELS[nm]]); ok = false
		if inst: inst.free()
	for id in Actor.COIFFURES:
		n += 1
		var d: Dictionary = Actor.COIFFURES[id]
		if d.has("kit") and not (ResourceLoader.exists(String(d.kit)) and load(String(d.kit)) != null): print("ÉCHEC : coiffure « %s » (%s)" % [id, d.kit]); ok = false
		if d.has("source") and not Actor.modele_dispo(String(d.source)): print("ÉCHEC : coiffure « %s » : modèle %s absent" % [id, d.source]); ok = false
	for id in Actor.TENUES:
		n += 1
		if not (id in Actor.tenues_de(String(Actor.TENUES[id].pour))): print("ÉCHEC : tenue « %s »" % id); ok = false
	for p in [Monture.MODELE, "res://assets/ui/carte_fond.jpg"]:
		n += 1
		if not ResourceLoader.exists(p) or load(p) == null: print("ÉCHEC : ", p); ok = false
	if not FileAccess.file_exists("res://assets/ui/carte_noms.json"): print("ÉCHEC : noms de la carte"); ok = false
	var vus := {}
	for id in Bestiaire.M:
		var md := String((Bestiaire.M[id] as Dictionary).get("modele", ""))
		if md == "" or vus.has(md): continue
		vus[md] = true; n += 1
		var p := "res://assets/monstres/%s.glb" % md
		if not ResourceLoader.exists(p) or load(p) == null: print("ÉCHEC : monstre « %s » (%s)" % [id, p]); ok = false
	for p in ["res://assets/anims/Xbot.glb", "res://assets/anims/kaykit.glb", "res://assets/quetes/quetes.json", "res://assets/ui/marque.png"]:
		n += 1
		if not ResourceLoader.exists(p) and not FileAccess.file_exists(p): print("ÉCHEC : ", p); ok = false
	for nom in Interieur.MEUBLES:
		n += 1
		if Interieur._modele(String(nom)) == null: print("ÉCHEC : meuble ", nom); ok = false
	for f in ["mat/matieres.json", "CREDITS.txt"]: if not FileAccess.file_exists(Interieur.DOSSIER + f): print("ÉCHEC : ", f); ok = false
	for dos: String in ["rues", "secrets"]:
		for nom: String in (["lanterne", "jardiniere", "mums", "banc", "chat", "tonneau", "souche_mousse"] if dos == "rues" else ["entree", "rocher_mousse", "cristal", "rune", "tas_or", "squelette", "chaloupe", "cerf"]):
			n += 1
			if Interieur._modele(dos + "/" + nom) == null: print("ÉCHEC : modèle ", dos, "/", nom); ok = false
	if secrets.liste.size() < 18: print("ÉCHEC : lieux secrets"); ok = false
	if Hd.ACTIVES and not Hd.presente(): print("ÉCHEC : matières haute définition absentes"); ok = false
	elif Hd.ACTIVES:
		for f: String in ["sols_alb_ht.png", "sols_nrm_rgh.png", "facades.png", "macro.png", "mat/g_mousse_alb.png", "mat/wall_plaster_white_nrm.png"]:
			if not ResourceLoader.exists(Hd.DOSSIER + f): print("ÉCHEC : ", f); ok = false
	for mt in ["floor_oak", "wall_plaster_white", "wall_stone", "wall_walnut", "fabric_velvet"]: if Interieur.matiere(mt).albedo_texture == null: print("ÉCHEC : matière ", mt); ok = false
	print("ressources vérifiées : %d" % n)
	print("TEST RESSOURCES : ", "OK" if ok else "ÉCHEC")

func _test_creation() -> void:
	var ok := true
	var vrai := Sauvegarde.fichier
	Sauvegarde.fichier = "user://essai_creation.json"
	Sauvegarde.effacer()
	if titre: titre.queue_free(); titre = null
	_ouvrir_titre()
	for i in 3: await get_tree().process_frame
	var textes := []
	for b in titre.find_children("*", "Button", true, false): textes.append((b as Button).text.strip_edges())
	if "Continuer" in textes: print("ÉCHEC titre : « Continuer » sans partie enregistrée"); ok = false
	if not "Nouvelle partie" in textes: print("ÉCHEC titre : pas de « Nouvelle partie »"); ok = false
	_nouvelle_partie()
	for i in 5: await get_tree().process_frame
	if creation == null or creation.acteur == null: print("ÉCHEC création : pas de studio"); ok = false
	else:
		for cat in ["base", "corps", "visage", "couleurs", "tenue", "marque", "magie", "nom"]:
			creation._categorie(cat)
			await get_tree().process_frame
			if creation.contenu.get_child_count() == 0: print("ÉCHEC création : catégorie vide ", cat); ok = false
		creation._hasard()
		await get_tree().process_frame
		creation.look.model = "homme"; creation.look.coiffure = "vita"; creation._changer_modele("homme")
		creation.look.cheveux = Color(0.2, 0.55, 0.9); creation.look.marque = "bras_gauche"; creation.look.taille = 1.04
		creation.look.machoire = 0.6; creation.look.yeux_ecart = -0.4
		creation.nom = "Essai"; creation.element = "foudre"; creation._maj()
		await get_tree().process_frame
		creation.termine.emit(creation.perso())
	for i in 90: await get_tree().physics_frame
	if etat != "jeu": print("ÉCHEC : pas en jeu après « Terminer » (", etat, ")"); ok = false
	if player.actor.model_name != "homme": print("ÉCHEC : modèle ", player.actor.model_name); ok = false
	if player.actor.model == null or not player.actor.model.scene_file_path.ends_with("homme.vrm"): print("ÉCHEC : le modèle du Garçon n'est pas chargé"); ok = false
	if player.actor.coiffure_id != "vita" or player.actor.model.find_children("Coiffure_*", "MeshInstance3D", true, false).is_empty(): print("ÉCHEC : coiffure ", player.actor.coiffure_id); ok = false
	var d := _depart_guilde()
	var ecart := Vector2(player.global_position.x - d[0].x, player.global_position.z - d[0].z).length()
	var sol := WD.h0(player.global_position.x, player.global_position.z)
	print("départ : à %.1f m du perron de la guilde, %.2f m au-dessus du sol" % [ecart, player.global_position.y - sol])
	if ecart > 6.0: print("ÉCHEC : départ loin de la guilde"); ok = false
	if absf(player.global_position.y - sol) > 3.0: print("ÉCHEC : le joueur n'est pas sur le sol"); ok = false
	if not Sauvegarde.existe(): print("ÉCHEC : pas de sauvegarde"); ok = false
	var sv := Sauvegarde.charger()
	var pe: Dictionary = sv.get("perso", {})
	print("sauvegarde : ", pe.get("nom", "?"), " · ", pe.get("element", "?"), " · cheveux ", (pe.get("look", {}) as Dictionary).get("cheveux", "?"), " · ", sv.get("lieu", "?"))
	if String(pe.get("nom", "")) != "Essai" or String(pe.get("element", "")) != "foudre": print("ÉCHEC : sauvegarde incomplète"); ok = false
	# on « relance » le jeu : écran titre, puis Continuer
	player.changer_modele("fille"); perso_actuel = {}
	teleport(float(d[0].x) + 300.0, float(d[0].z))
	etat = "titre"; _ouvrir_titre()
	for i in 3: await get_tree().process_frame
	textes.clear()
	for b in titre.find_children("*", "Button", true, false): textes.append((b as Button).text.strip_edges())
	if not "Continuer" in textes: print("ÉCHEC titre : pas de « Continuer » avec une partie"); ok = false
	_continuer()
	for i in 30: await get_tree().physics_frame
	var c: Color = player.actor.look_actuel.get("cheveux", Color.WHITE)
	var revenu := Vector2(player.global_position.x - d[0].x, player.global_position.z - d[0].z).length()
	print("continuer : ", perso_actuel.get("nom", "?"), " · modèle ", player.actor.model_name, " · coiffure ", player.actor.coiffure_id, " · mâchoire %.1f" % float(player.actor.look_actuel.get("machoire", 0.0)), " · cheveux ", c.to_html(false), " · à %.1f m du départ" % revenu)
	if player.actor.coiffure_id != "vita" or absf(float(player.actor.look_actuel.get("machoire", 0.0)) - 0.6) > 0.01: print("ÉCHEC : coiffure ou traits perdus"); ok = false
	if player.actor.model_name != "homme" or String(perso_actuel.get("nom", "")) != "Essai": print("ÉCHEC : « Continuer » n'a pas rechargé le personnage"); ok = false
	if absf(c.b - 0.9) > 0.02: print("ÉCHEC : couleur des cheveux perdue"); ok = false
	if revenu > 8.0: print("ÉCHEC : « Continuer » ne ramène pas à l'endroit enregistré"); ok = false
	Sauvegarde.effacer()
	Sauvegarde.fichier = vrai
	print("TEST CRÉATION : ", "OK" if ok else "ÉCHEC")

## --test=combat : coups, sorts, potion, esquive, monstres (apparition, poursuite, attaque, mort), niveaux,
## perte de connaissance et réveil, donjon et gardien, enregistrement du mage
func _attendre(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _devant_joueur(d: float, cote := 0.0) -> Vector3:
	var f := player.facing
	var p := player.global_position + Vector3(sin(f), 0, cos(f)) * d + Vector3(cos(f), 0, -sin(f)) * cote
	p.y = WD.h(p.x, p.z) if donjon == null else player.global_position.y
	return p

func _test_combat() -> void:
	var ok := true
	var pj := {"nom": "Essai", "element": "feu", "look": {}}
	perso_actuel = pj
	_appliquer_perso(pj)
	_entrer_en_jeu()
	combat.activer(pj, {})
	var H := combat.heros
	# un pré à l'est de Magnélia, loin des maisons
	var m0: Dictionary = WD.lieu("magnolia")
	var lieu := Vector2(float(m0.x) + 900.0, float(m0.z) + 200.0)
	for k in 40:
		var a := k * 0.7; var r := 900.0 + k * 25.0
		var x := float(m0.x) + cos(a) * r; var z := float(m0.z) + sin(a) * r
		if combat.monstres.milieu(x, z) in ["herbe", "foret", "route"] and absf(WD.normal(x, z).y) > 0.95: lieu = Vector2(x, z); break
	teleport(lieu.x, lieu.y)
	sky.hour = 11.0
	await _attendre(1.0)
	print("pré d'essai : %s (%s, région %s)" % [str(player.global_position.snapped(Vector3.ONE)), combat.monstres.milieu(lieu.x, lieu.y), String(WD.region_at(lieu.x, lieu.y).get("n", "?"))])
	combat.monstres.max_dehors = 0
	combat.monstres.vider()
	# 1) l'enchaînement de coups
	player.facing = 0.0
	var loup := combat.monstres.apparaitre("loup", 1, _devant_joueur(2.0), false)
	var pv0 := loup.pv
	var coups := 0
	for k in 24:
		if not loup.vivant: break
		combat.frapper(); coups += 1
		await _attendre(0.3)
	print("coups : %d clics, loup %s (PV %d -> %d), XP %d, joyaux %d" % [coups, "vaincu" if not loup.vivant else "debout", roundi(pv0), roundi(loup.pv), H.xp, H.joyaux])
	if loup.vivant: print("ÉCHEC : le loup résiste aux coups"); ok = false
	if H.xp <= 0 and H.niveau == 1: print("ÉCHEC : pas d'expérience gagnée"); ok = false
	await _attendre(0.8)
	# 2) Flamme (touche 1)
	var gelee := combat.monstres.apparaitre("gelee", 1, _devant_joueur(9.0), false)
	var pm0 := H.pm
	combat.lancer(0)
	await _attendre(1.6)
	print("Flamme : PM %d -> %d, gelée PV %d / %d" % [roundi(pm0), roundi(H.pm), roundi(gelee.pv), roundi(gelee.pv_max)])
	if H.pm >= pm0 or (gelee.vivant and gelee.pv >= gelee.pv_max): print("ÉCHEC : la Flamme n'a rien fait"); ok = false
	combat.monstres.vider(); await _attendre(0.3)
	# 3) niveau 4 : Tornade de feu (touche 2) sur trois monstres
	while H.niveau < 4: H.gagner_xp(Heros.xp_requise(H.niveau) - H.xp)
	H.pm = H.pm_max(); combat.recharges = [0.0, 0.0, 0.0, 0.0]
	var trio := []
	for k in 3: trio.append(combat.monstres.apparaitre("champignon", 3, _devant_joueur(2.5 + k * 0.8, -2.0 + k * 2.0), false))
	await _attendre(0.2)
	combat.lancer(1)
	await _attendre(1.4)
	var touches := 0
	for m in trio: if not (m as Monstre).vivant or (m as Monstre).pv < (m as Monstre).pv_max: touches += 1
	print("niveau %d ; Tornade de feu : %d / 3 touchés" % [H.niveau, touches])
	if touches < 2: print("ÉCHEC : le sort de zone ne touche pas les monstres autour"); ok = false
	# 4) sorts 3 (trait) et 4 (grand coup, niveau 20)
	while H.niveau < 20: H.gagner_xp(Heros.xp_requise(H.niveau) - H.xp)
	combat.monstres.vider(); await _attendre(0.3)
	H.pm = H.pm_max(); combat.recharges = [0.0, 0.0, 0.0, 0.0]
	var cible3 := combat.monstres.apparaitre("brute", 20, _devant_joueur(10.0), false)
	combat.lancer(2); await _attendre(1.6)
	var p3 := cible3.pv
	var cible4 := combat.monstres.apparaitre("yeti", 20, _devant_joueur(14.0, 3.0), false)
	combat.cible = cible4
	combat.lancer(3); await _attendre(2.6)
	print("Rugissement des flammes : brute PV %d / %d ; Enfer pourpre : yéti PV %d / %d" % [roundi(p3), roundi(cible3.pv_max), roundi(cible4.pv), roundi(cible4.pv_max)])
	if p3 >= cible3.pv_max or (cible4.vivant and cible4.pv >= cible4.pv_max): print("ÉCHEC : sort 3 ou 4 sans effet"); ok = false
	combat.monstres.vider(); await _attendre(0.3)
	# 5) potion
	H.pv = 10.0
	var np0 := int(H.objets.potion)
	combat.objet("potion"); await _attendre(1.6)
	print("potion : PV 10 -> %d, potions %d -> %d" % [roundi(H.pv), np0, int(H.objets.potion)])
	if H.pv <= 10.0 or int(H.objets.potion) != np0 - 1: print("ÉCHEC : la potion ne soigne pas"); ok = false
	# 6) un monstre nous repère, nous poursuit et nous attaque
	H.pv = H.pv_max()
	var agr := combat.monstres.apparaitre("loup", 3, _devant_joueur(7.0), false)
	var t := 0.0; var vu := false
	while t < 9.0 and H.pv >= H.pv_max() - 0.01:
		if agr.etat in ["poursuit", "attaque"]: vu = true
		await get_tree().physics_frame; t += 1.0 / 60.0
	print("attaque du loup : repéré %s, PV %d / %d après %.1f s, en combat %s, musique « %s »" % [str(vu), roundi(H.pv), roundi(H.pv_max()), t, str(combat.en_combat()), sons.zone_voulue()])
	if H.pv >= H.pv_max() - 0.01: print("ÉCHEC : le monstre n'attaque pas"); ok = false
	if sons.zone_voulue() != "combat": print("ÉCHEC : pas de musique de combat"); ok = false
	# 7) esquive : rien ne touche pendant le roulé-boulé
	combat.invulnerable = 1.0
	var pv1 := H.pv
	combat.blesser_joueur(40.0, null)
	if H.pv != pv1: print("ÉCHEC : l'esquive n'évite pas le coup"); ok = false
	combat.invulnerable = 0.0
	combat.esquiver()
	await _attendre(0.6)
	# 8) perte de connaissance : la plume du phénix relève sur place, sans plume on se réveille au refuge
	var plumes := int(H.objets.get("plume", 0))
	H.pv = 1.0
	combat.blesser_joueur(999.0, null)
	await _attendre(2.8)
	print("plume du phénix : relevé %s, PV %d, plumes %d -> %d" % [str(not combat.ko), roundi(H.pv), plumes, int(H.objets.get("plume", 0))])
	if plumes > 0 and (combat.ko or int(H.objets.get("plume", 0)) != plumes - 1): print("ÉCHEC : la plume du phénix"); ok = false
	H.objets["plume"] = 0
	combat.invulnerable = 0.0
	await _attendre(0.2)
	H.pv = 1.0
	combat.blesser_joueur(999.0, null)
	var ko_vu := combat.ko
	await _attendre(4.6)
	var ou := WD.lieu_proche(player.global_position.x, player.global_position.z, 400.0)
	print("perte de connaissance %s ; réveil : %s, PV %d, près de %s" % [str(ko_vu), str(not combat.ko), roundi(H.pv), String(ou.get("n", "?"))])
	if not ko_vu or combat.ko or H.pv <= 0.0 or ou.is_empty(): print("ÉCHEC : la perte de connaissance ou le réveil"); ok = false
	# 9) les monstres apparaissent dehors (jamais en ville)
	teleport(lieu.x, lieu.y); await _attendre(0.6)
	combat.monstres.max_dehors = 7
	await _attendre(9.0)
	var vivants := combat.monstres.vivants()
	var en_ville := 0
	var ids := {}
	for m in vivants:
		ids[(m as Monstre).id] = true
		if combat.en_ville_xz((m as Monstre).global_position.x, (m as Monstre).global_position.z, 0.0): en_ville += 1
	print("apparitions : %d monstres (%s), %d en ville" % [vivants.size(), ", ".join(ids.keys()), en_ville])
	if vivants.is_empty() or en_ville > 0: print("ÉCHEC : apparitions"); ok = false
	# 10) un donjon : ses monstres et son gardien
	var ent: Dictionary = {}
	for e in sites.entrees:
		if String((e.def as Dictionary).get("theme", "")) == "crypte": ent = e; break
	if ent.is_empty(): ent = sites.entrees[0]
	_entrer_donjon(ent.def, ent.sortie, ent.dehors)
	await _attendre(1.5)
	var g := combat.monstres.gardien
	var nb := combat.monstres.vivants().size()
	print("donjon « %s » : %d monstres, gardien %s (niv. %d)" % [String(ent.def.nom), nb, g.nom() if g else "aucun", g.niveau if g else 0])
	if g == null or nb < 3: print("ÉCHEC : donjon sans monstres ni gardien"); ok = false
	if g:
		var j0 := H.joyaux; var hp0 := int(H.objets.get("hipot", 0))
		combat.toucher(g, 1e7, "", false)
		await _attendre(0.5)
		print("gardien vaincu : joyaux %d -> %d, grandes potions %d -> %d" % [j0, H.joyaux, hp0, int(H.objets.get("hipot", 0))])
		if H.joyaux <= j0 or int(H.objets.get("hipot", 0)) <= hp0: print("ÉCHEC : butin du gardien"); ok = false
	_sortir_donjon(false)
	await _attendre(0.3)
	# 11) le mage s'enregistre avec la partie
	var d := H.vers_dict()
	var H2 := Heros.new(); H2.depuis_dict(JSON.parse_string(JSON.stringify(d)), "feu")
	print("enregistrement : niveau %d, XP %d, joyaux %d, objets %s, vaincus %s" % [H2.niveau, H2.xp, H2.joyaux, str(H2.objets), str(H2.vaincus)])
	if H2.niveau != H.niveau or H2.xp != H.xp or H2.joyaux != H.joyaux: print("ÉCHEC : enregistrement du mage"); ok = false
	print("sons de combat joués : %d (%s)" % [int(sons.stats.get("combat", 0)), ", ".join(sons.stats.keys().filter(func(k): return String(k).begins_with("c_")).map(func(k): return String(k).substr(2)))])
	if int(sons.stats.get("combat", 0)) < 5: print("ÉCHEC : sons de combat"); ok = false
	print("TEST combat : OK" if ok else "TEST combat : ÉCHEC")

## --test=quetes : toutes les quêtes se tiennent (personnages, monstres, gardiens, lieux), les personnages sont sur la
## terre ferme ; « Premiers pas » se prend, se fait et se rend ; un gardien dehors, un lieu, un éclat, un gardien de
## donjon, un passeur ; l'enregistrement
func _lire_dialogue() -> void:
	for i in 80:
		if not dialogue.ouvert(): return
		dialogue.suivant()
		await get_tree().process_frame
		await get_tree().process_frame

func _habitant_de(id: String) -> Habitants.Habitant:
	var hid := String(quetes.pnj[id].hab)
	for i in 120:
		if habitants.vivants.has(hid): return habitants.vivants[hid]
		await get_tree().create_timer(0.05).timeout
	print("  (habitant %s introuvable : joueur en %s, donjon %s, %d habitants : %s)" % [hid, str(player.global_position.snapped(Vector3.ONE)), str(donjon != null), habitants.vivants.size(), str(habitants.vivants.keys().slice(0, 6))])
	return null

func _test_quetes() -> void:
	var ok := true
	var pj := {"nom": "Essai", "element": "glace", "look": {}}
	perso_actuel = pj
	_appliquer_perso(pj)
	_entrer_en_jeu()
	combat.activer(pj, {})
	quetes.depuis_dict({})
	var H := combat.heros
	# 0) tout se tient
	var manque := []
	for qid in quetes.Q:
		var q: Dictionary = quetes.Q[qid]
		if not quetes.pnj.has(String(q.g)): manque.append("%s : donneur %s" % [qid, q.g])
		for st in q.steps:
			match String(st.k):
				"talk":
					if not quetes.pnj.has(String(st.npc)): manque.append("%s : %s" % [qid, st.npc])
				"kill":
					for k in st.kinds:
						if not Bestiaire.M.has(String(Bestiaire.DE_15.get(String(k), "?"))): manque.append("%s : monstre %s" % [qid, k])
				"boss":
					if not Bestiaire.M.has(String(Bestiaire.DE_15.get(String(st.boss), "?"))) or not quetes.gardiens.has(String(st.boss)): manque.append("%s : gardien %s" % [qid, st.boss])
				"goto":
					if not st.has("rx"): manque.append("%s : lieu" % qid)
	var mouilles := []
	for id in quetes.pnj:
		var pp: Vector3 = quetes.pnj[id].pos
		if String(quetes.pnj[id].hab).begins_with("q_") and _wet(pp.x, pp.z): mouilles.append(id)
	print("quêtes : %d ; personnages placés : %d ; gardiens dans un donjon : %s ; manques : %s ; dans l'eau : %s" % [quetes.Q.size(), quetes.pnj.size(), str(quetes.donjon_de), str(manque), str(mouilles)])
	if not manque.is_empty() or not mouilles.is_empty(): print("ÉCHEC : quêtes incomplètes"); ok = false
	# 1) la réceptionniste propose « Premiers pas »
	var rp: Vector3 = quetes.pnj.recept.pos
	teleport(rp.x + 2.0, rp.z + 2.0)
	var h := await _habitant_de("recept")
	quetes._marques()
	var marque := h != null and h.marque != null and h.marque.visible and h.marque.text == "!"
	if h: _parler(h)
	var offre := dialogue.ouvert() and dialogue.choix.size() == 2
	await _lire_dialogue()
	print("réceptionniste : %s, marque « ! » %s, offre avec choix %s, quête prise %s" % ["là" if h else "absente", str(marque), str(offre), str(quetes.etat.has("m1"))])
	if h == null or not marque or not offre or not quetes.etat.has("m1"): print("ÉCHEC : la première quête ne se prend pas"); ok = false
	# 2) trois monstres dans les plaines de Magnélia
	var m0: Dictionary = WD.lieu("magnolia")
	var pre := Vector2(float(m0.x) + 900.0, float(m0.z) + 200.0)
	for k in 40:
		var a := k * 0.7; var r := 900.0 + k * 25.0
		var x := float(m0.x) + cos(a) * r; var z := float(m0.z) + sin(a) * r
		if combat.monstres.milieu(x, z) in ["herbe", "foret", "route"] and String(WD.region_at(x, z).get("n", "")) == "Plaines de Magnélia": pre = Vector2(x, z); break
	teleport(pre.x, pre.y)
	combat.monstres.max_dehors = 0
	await _attendre(0.5)
	for k in 3:
		var mm := combat.monstres.apparaitre("loup" if k < 2 else "champignon", 1, _devant_joueur(3.0 + k), false)
		combat.toucher(mm, 1e6, "", false)
	await _attendre(0.4)
	print("plaines : étape %d de « Premiers pas » (%s)" % [int(quetes.etat.get("m1", {"e": -1}).e) + 1, quetes.objectif("m1")])
	if int(quetes.etat.get("m1", {"e": 0}).e) != 1: print("ÉCHEC : les monstres ne comptent pas"); ok = false
	# 3) retour à la réceptionniste : quête rendue, récompenses, Mina rejoint l'équipe
	var pot0 := int(H.objets.potion); var xp0 := H.xp + Heros.xp_requise(1) * (H.niveau - 1)
	teleport(rp.x + 2.0, rp.z + 2.0)
	h = await _habitant_de("recept")
	quetes._marques()
	var marque2 := h != null and h.marque != null and h.marque.visible and h.marque.text == "?"
	if h: _parler(h)
	await _lire_dialogue()
	print("quête rendue %s (marque « ? » %s) ; potions %d -> %d ; niveau %d, XP %d ; équipe %s ; suivante disponible %s" % [str(quetes.faites.has("m1")), str(marque2), pot0, int(H.objets.potion), H.niveau, H.xp, str(quetes.compagnons), str(quetes.disponible("m2"))])
	if not quetes.faites.has("m1") or int(H.objets.potion) != pot0 + 3 or not ("mina" in quetes.compagnons) or not quetes.disponible("m2"): print("ÉCHEC : la quête ne se rend pas"); ok = false
	# 4) un gardien dehors : le golem de mousse (m3)
	quetes.faites["m2"] = true
	quetes.accepter("m3")
	var bp := quetes._point_boss("golem")
	teleport(bp.x + 25.0, bp.z)
	await _attendre(1.6)
	var g = quetes.boss.get("m3")
	var gid := String((g as Monstre).id) if g != null and is_instance_valid(g) else "aucun"
	if g != null and is_instance_valid(g): combat.toucher(g, 1e7, "", false)
	await _attendre(0.4)
	print("gardien de quête : %s ; étape suivante : %s" % [gid, quetes.objectif("m3")])
	if gid != "golem_mousse" or int(quetes.etat.get("m3", {"e": 0}).e) != 1: print("ÉCHEC : le gardien de la quête"); ok = false
	# 5) aller quelque part (s2 : le chat perdu)
	var ig := -1
	for k in (quetes.Q.s2.steps as Array).size():
		if String(quetes.Q.s2.steps[k].k) == "goto": ig = k
	quetes.etat["s2"] = {"e": ig, "n": 0}
	var c2 := quetes.cible("s2")
	teleport(c2.x, c2.z)
	await _attendre(1.2)
	print("lieu à atteindre (s2) : étape %d -> %d" % [ig + 1, int(quetes.etat.get("s2", {"e": 99}).e) + 1])
	if int(quetes.etat.get("s2", {"e": ig}).e) == ig: print("ÉCHEC : le lieu n'est pas reconnu"); ok = false
	# 6) un éclat de lacrima
	var e0: Vector3 = quetes.eclats[0]
	teleport(e0.x, e0.z)
	player.global_position = Vector3(e0.x, WD.h(e0.x, e0.z) + 0.2, e0.z)
	await _attendre(1.2)
	print("éclats : %d trouvés sur %d" % [quetes.eclats_pris.size(), quetes.eclats.size()])
	if not quetes.eclats_pris.has(0): print("ÉCHEC : l'éclat ne se ramasse pas"); ok = false
	# 7) un gardien de donjon : Vesper attend au fond du manoir (m10)
	quetes.etat["m10"] = {"e": 0, "n": 0}
	var ent: Dictionary = {}
	for e in sites.entrees:
		if String((e.def as Dictionary).get("id", "")) == "manoir": ent = e
	_entrer_donjon(ent.def, ent.sortie, ent.dehors)
	await _attendre(1.5)
	var gv: Monstre = combat.monstres.gardien
	var gvid := gv.id if gv and is_instance_valid(gv) else "aucun"
	if gv and is_instance_valid(gv): combat.toucher(gv, 1e7, "", false)
	await _attendre(0.4)
	print("donjon du manoir : gardien %s ; « Le manoir de Vesper » étape %d" % [gvid, int(quetes.etat.get("m10", {"e": -1}).e) + 1])
	if gvid != "vesper" or int(quetes.etat.get("m10", {"e": 0}).e) != 1: print("ÉCHEC : le gardien du donjon"); ok = false
	_sortir_donjon(false)
	await _attendre(0.3)
	# 8) le passeur d'Akaré emmène à Galunéa (m12, étape 2)
	quetes.etat["m12"] = {"e": 1, "n": 0}
	var pp2: Vector3 = quetes.pnj.passeur.pos
	teleport(pp2.x + 2.0, pp2.z + 2.0)
	var hp := await _habitant_de("passeur")
	var trouve := hp != null
	if hp: _parler(hp)
	await _lire_dialogue()
	await _attendre(0.3)
	var gal: Dictionary = WD.lieu("galuna")
	var dg := Vector2(player.global_position.x - float(gal.x), player.global_position.z - float(gal.z)).length()
	print("passeur : %s ; à %.0f m de Galunéa" % ["là" if trouve else "absent", dg])
	if not trouve or dg > 600.0: print("ÉCHEC : le passeur"); ok = false
	# 9) enregistrement
	var d := quetes.vers_dict()
	var n_faites := quetes.faites.size(); var n_etat := quetes.etat.size(); var n_ecl := quetes.eclats_pris.size()
	quetes.depuis_dict(JSON.parse_string(JSON.stringify(d)))
	print("enregistrement : %d terminées, %d en cours, %d éclats, suivie « %s »" % [quetes.faites.size(), quetes.etat.size(), quetes.eclats_pris.size(), quetes.suivie])
	if quetes.faites.size() != n_faites or quetes.etat.size() != n_etat or quetes.eclats_pris.size() != n_ecl: print("ÉCHEC : enregistrement des quêtes"); ok = false
	print("TEST quetes : OK" if ok else "TEST quetes : ÉCHEC")

## --test=commerces : épiciers, armuriers, auberges et coches en place ; acheter une potion, un bâton (porté : l'attaque
## augmente), revendre, dormir à l'auberge, voyager en coche ; ouvrir un coffre de donjon ; l'enregistrement
func _habitant_hab(hid: String) -> Habitants.Habitant:
	for i in 120:
		if habitants.vivants.has(hid): return habitants.vivants[hid]
		await get_tree().create_timer(0.05).timeout
	return null

func _bouton(n: Node, debut: String) -> Button:
	for c in n.get_children():
		if c is Button and (c as Button).text.begins_with(debut) and not (c as Button).disabled: return c
		var b := _bouton(c, debut)
		if b: return b
	return null

func _test_commerces() -> void:
	var ok := true
	var pj := {"nom": "Essai", "element": "foudre", "look": {}}
	perso_actuel = pj
	_appliquer_perso(pj)
	_entrer_en_jeu()
	combat.activer(pj, {})
	quetes.depuis_dict({}); coffres.depuis_dict({})
	var H := combat.heros
	var n := {"objets": 0, "equipement": 0, "auberge": 0, "voyage": 0}
	for id in commerces.lieux: n[String(commerces.lieux[id].type)] = int(n[String(commerces.lieux[id].type)]) + 1
	print("commerces : %s" % str(n))
	if int(n.objets) < 15 or int(n.equipement) < 8 or int(n.auberge) < 15 or int(n.voyage) < 12: print("ÉCHEC : commerces manquants"); ok = false
	H.joyaux = 2000
	# l'épicier de Magnélia
	var c: Dictionary = commerces.lieux.shopM
	teleport((c.pos as Vector3).x + 1.5, (c.pos as Vector3).z + 1.5)
	var h := await _habitant_hab(String(c.hab))
	if h: _parler(h)
	await get_tree().process_frame
	var p0 := int(H.objets.potion); var j0 := H.joyaux
	var b := _bouton(boutique.liste, "Acheter") if boutique else null
	if b: b.pressed.emit()
	await get_tree().process_frame
	print("épicier : %s, boutique %s ; potions %d -> %d ; joyaux %d -> %d" % ["là" if h else "absent", str(boutique != null), p0, int(H.objets.potion), j0, H.joyaux])
	if boutique == null or int(H.objets.potion) != p0 + 1 or H.joyaux != j0 - 50: print("ÉCHEC : l'épicier"); ok = false
	# revendre
	if boutique:
		boutique.onglet = "vendre"; boutique.remplir()
		await get_tree().process_frame
		j0 = H.joyaux
		var bv := _bouton(boutique.liste, "Vendre")
		if bv: bv.pressed.emit()
		await get_tree().process_frame
		print("revente : joyaux %d -> %d" % [j0, H.joyaux])
		if H.joyaux <= j0: print("ÉCHEC : la revente"); ok = false
	fermer_boutique()
	# l'armurier : acheter et porter un bâton
	c = commerces.lieux.gearM
	teleport((c.pos as Vector3).x + 1.5, (c.pos as Vector3).z + 1.5)
	h = await _habitant_hab(String(c.hab))
	if h: _parler(h)
	await get_tree().process_frame
	var a0 := H.attaque()
	b = _bouton(boutique, "Acheter et porter") if boutique else null
	if b: b.pressed.emit()
	await get_tree().process_frame
	print("armurier : bâton porté « %s », attaque %d -> %d, sac %s" % [String(H.equipe.arme), roundi(a0), roundi(H.attaque()), str(H.sac)])
	if String(H.equipe.arme) == "" or H.attaque() <= a0: print("ÉCHEC : l'armurier"); ok = false
	fermer_boutique()
	# l'auberge
	c = commerces.lieux.barman
	teleport((c.pos as Vector3).x + 1.5, (c.pos as Vector3).z + 1.5)
	h = await _habitant_hab(String(c.hab))
	H.pv = 10.0
	j0 = H.joyaux
	if h: _parler(h)
	await _lire_dialogue()
	print("auberge : PV %d / %d, joyaux %d -> %d" % [roundi(H.pv), roundi(H.pv_max()), j0, H.joyaux])
	if H.pv < H.pv_max() - 0.5 or H.joyaux >= j0: print("ÉCHEC : l'auberge"); ok = false
	# le coche
	c = commerces.lieux.coachM
	teleport((c.pos as Vector3).x + 1.5, (c.pos as Vector3).z + 1.5)
	h = await _habitant_hab(String(c.hab))
	var avant := player.global_position
	if h: _parler(h)
	await get_tree().process_frame
	b = _bouton(boutique, "Partir") if boutique else null
	if b: b.pressed.emit()
	await _attendre(0.5)
	var trajet := Vector2(player.global_position.x - avant.x, player.global_position.z - avant.z).length()
	print("coche : %.0f m parcourus" % trajet)
	if trajet < 800.0: print("ÉCHEC : le coche"); ok = false
	if boutique: fermer_boutique()
	# le menu du mage (I) : boire une potion depuis le sac, ôter puis remettre le bâton
	H.pv = 20.0
	_ouvrir_menu_mage()
	var bu := _bouton(menu_mage.liste, "Utiliser") if menu_mage else null
	if bu: bu.pressed.emit()
	await get_tree().process_frame
	var pv_sac := H.pv
	menu_mage.onglet = "equipement"; menu_mage.remplir()
	await get_tree().process_frame
	var bo := _bouton(menu_mage.liste, "Ôter")
	if bo: bo.pressed.emit()
	await get_tree().process_frame
	var ote := String(H.equipe.arme) == ""
	var bp2 := _bouton(menu_mage.liste, "Porter")
	if bp2: bp2.pressed.emit()
	await get_tree().process_frame
	menu_mage.onglet = "fiche"; menu_mage.remplir()
	await get_tree().process_frame
	print("menu du mage : potion bue (PV 20 -> %d), bâton ôté %s puis remis « %s », fiche %d lignes" % [roundi(pv_sac), str(ote), String(H.equipe.arme), menu_mage.liste.get_child_count()])
	if pv_sac <= 20.0 or not ote or String(H.equipe.arme) == "": print("ÉCHEC : le menu du mage"); ok = false
	_fermer_menu_mage()
	# un coffre de donjon
	var ouvert := false
	for e in sites.entrees:
		_entrer_donjon(e.def, e.sortie, e.dehors)
		await _attendre(0.8)
		if donjon and donjon.coffres.size() > 0:
			var cp: Vector3 = donjon.coffres[0]
			player.global_position = cp + Vector3(1.2, 0.3, 0.0)
			await _attendre(0.2)
			var k := coffres.proche()
			j0 = H.joyaux
			coffres.ouvrir(k)
			print("coffre du donjon « %s » : indice %d, joyaux %d -> %d" % [String(e.def.nom), k, j0, H.joyaux])
			ouvert = k == 0 and H.joyaux > j0 and coffres.proche() == -1
			_sortir_donjon(false)
			break
		_sortir_donjon(false)
		await _attendre(0.2)
	if not ouvert: print("ÉCHEC : le coffre"); ok = false
	# enregistrement
	var H2 := Heros.new(); H2.depuis_dict(JSON.parse_string(JSON.stringify(H.vers_dict())), "foudre")
	var cd: Dictionary = coffres.vers_dict()
	coffres.depuis_dict(JSON.parse_string(JSON.stringify(cd)))
	print("enregistrement : bâton %s, sac %s, coffres ouverts %s" % [String(H2.equipe.arme), str(H2.sac), str(coffres.vers_dict())])
	if String(H2.equipe.arme) != String(H.equipe.arme) or str(coffres.vers_dict()) != str(cd): print("ÉCHEC : enregistrement"); ok = false
	print("TEST commerces : OK" if ok else "TEST commerces : ÉCHEC")

## --test=social (hors ligne : rien ne part vers le serveur) : le compte, le menu des amis et la discussion se montrent
## sans compte connecté ; ce que les amis voient de nous ; un ami de la Refonte apparaît dans le monde, pas celui d'une
## autre version ; la sauvegarde en ligne ne part pas sans compte
func _test_social() -> void:
	var ok := true
	var pj := {"nom": "Essai", "element": "celeste", "look": {}}
	perso_actuel = pj
	_appliquer_perso(pj)
	_entrer_en_jeu()
	combat.activer(pj, {}); quetes.depuis_dict({})
	print("serveur interdit pendant l'essai : %s ; connecté : %s" % [str(Compte.interdit), str(compte.logged())])
	if not Compte.interdit or compte.logged(): print("ÉCHEC : l'essai pourrait parler au serveur"); ok = false
	_ouvrir_social()
	await get_tree().process_frame
	var onglet := menu_social.onglet if menu_social else "?"
	var champs := menu_social.find_children("*", "LineEdit", true, false).size() if menu_social else 0
	print("menu des amis : ouvert %s, onglet « %s », %d champs (e-mail, mot de passe)" % [str(menu_social != null), onglet, champs])
	if menu_social == null or onglet != "compte" or champs < 2: print("ÉCHEC : le menu des amis sans compte"); ok = false
	for o in ["amis", "groupe", "guildes"]:
		menu_social.onglet = o; menu_social.remplir()
		await get_tree().process_frame
	_fermer_social()
	print("discussion visible sans compte : %s" % str(discussion.visible))
	if discussion.visible: print("ÉCHEC : la discussion sans compte"); ok = false
	var moi := _moi_reseau()
	print("ce que les amis voient : niveau %d, PV %s, nom %s, apparence %d clés, salle « %s »" % [int(moi.get("lv", 0)), str(moi.get("hp", [])), String(moi.get("nm", "")), (moi.get("look", {}) as Dictionary).size(), String(moi.get("room", "?"))])
	if moi.is_empty() or (moi.get("look", {}) as Dictionary).is_empty(): print("ÉCHEC : la position partagée"); ok = false
	# un ami de la Refonte à côté de nous, un autre dans la 2.2.1
	var p := player.global_position
	social.ghosts["ami_test"] = {"x": p.x + 3.0, "y": p.y, "z": p.z, "r": 0.0, "t": social.now(), "m": false, "monde": "refonte", "room": "", "look": moi.look, "bub": "Salut !", "bub_t": social.now()}
	social.ghosts["ami_autre"] = {"x": p.x - 3.0, "y": p.y, "z": p.z, "r": 0.0, "t": social.now(), "m": false, "monde": "autre", "room": ""}
	await _attendre(0.6)
	print("joueurs dans le monde : %s" % str(joueurs.corps.keys()))
	if not joueurs.corps.has("ami_test") or joueurs.corps.has("ami_autre"): print("ÉCHEC : les amis dans le monde"); ok = false
	social.ghosts.clear()
	await _attendre(0.3)
	if not joueurs.corps.is_empty(): print("ÉCHEC : l'ami parti reste affiché"); ok = false
	_sauver()
	print("sauvegarde en ligne sans compte : %s" % str(compte._pending_save.is_empty()))
	if not compte._pending_save.is_empty(): print("ÉCHEC : sauvegarde en ligne sans compte"); ok = false
	print("TEST social : OK" if ok else "TEST social : ÉCHEC")

## Peut-on marcher jusque-là ? Parcours de proche en proche (pas de 25 cm) avec la capsule du joueur : sol, murs,
## meubles et marches compris. Rend les points atteints.
func _explorer(o: Vector3, nmax := 60000) -> Dictionary:
	var w := get_world_3d().direct_space_state
	var vus := {}; var file_q := [[0, 0, o.y]]
	var cap := CapsuleShape3D.new(); cap.radius = 0.3; cap.height = 1.5
	var qs := PhysicsShapeQueryParameters3D.new(); qs.shape = cap; qs.exclude = [player.get_rid()]
	while not file_q.is_empty() and vus.size() < nmax:
		var c: Array = file_q.pop_front()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var i: int = c[0] + d.x; var k: int = c[1] + d.y
			var x := o.x + i * 0.25; var z := o.z + k * 0.25; var y: float = c[2]
			var r := PhysicsRayQueryParameters3D.create(Vector3(x, y + 0.9, z), Vector3(x, y - 0.9, z)); r.exclude = [player.get_rid()]
			var h := w.intersect_ray(r)
			if h.is_empty(): continue
			var s: float = h.position.y
			if absf(s - y) > 0.42: continue
			var cle := Vector3i(i, k, roundi(s / 0.8))
			if vus.has(cle): continue
			qs.transform = Transform3D(Basis.IDENTITY, Vector3(x, s + 1.12, z))
			if not w.intersect_shape(qs, 1).is_empty(): continue
			vus[cle] = Vector3(x, s, z)
			file_q.append([i, k, s])
	return vus

func _atteint(vus: Dictionary, p: Vector3, r: float) -> bool:
	for k in vus:
		var v: Vector3 = vus[k]
		if Vector2(v.x - p.x, v.z - p.z).length() < r and absf(v.y - p.y) < 1.8: return true
	return false

## le menu des réglages : chaque page se construit, chaque réglage agit, les touches se changent et s'échangent,
## un ancien fichier (avant la 3.2) est repris, tout revient au départ
func _test_reglages() -> void:
	var ok := true
	var R := Reglages.new(); interface.add_child(R); R.construire(self)
	await get_tree().process_frame
	for k in R._pages:
		R._montrer(k); await get_tree().process_frame
		var n := (R._pages[k] as Control).find_children("*", "Control", true, false).size()
		print("page %s : %d éléments" % [k, n])
		if n < 15: print("ÉCHEC : page vide ", k); ok = false
	# qualité d'ensemble, puis un détail
	Reglages.preregler(0); Reglages.appliquer(self, false)
	if sky.env.ssr_enabled or sky.env.ssao_enabled or couvert.quality != 0: print("ÉCHEC : préréglage Basse"); ok = false
	Reglages.valeurs.herbe = 3; Reglages.valeurs.reflets = true; Reglages.appliquer(self, false)
	if couvert.quality != 3 or not sky.env.ssr_enabled or foret.quality != 0: print("ÉCHEC : réglage de détail"); ok = false
	Reglages.preregler(2); Reglages.appliquer(self, false)
	if couvert.quality != 2 or foret.quality != 2 or not sky.env.volumetric_fog_enabled: print("ÉCHEC : préréglage Haute"); ok = false
	Reglages.valeurs.champ = 80.0; Reglages.valeurs.luminosite = 1.2; Reglages.valeurs.lissage = 3; Reglages.valeurs.interface = 1.1; Reglages.appliquer(self, false)
	if rig.cam.fov != 80.0 or not is_equal_approx(sky.env.adjustment_brightness, 1.2) or get_viewport().msaa_3d != Viewport.MSAA_4X: print("ÉCHEC : image"); ok = false
	# les touches : A pour parler ; puis « parler » prend la touche du cheval, qui reçoit A
	R._montrer("commandes"); R._attend = "interagir"
	var ev := InputEventKey.new(); ev.physical_keycode = KEY_Q; ev.pressed = true
	R._input(ev)
	if not ev.is_action_pressed("interagir") or Touches.code(Touches.principal("interagir")) != "p%d" % KEY_Q: print("ÉCHEC : nouvelle touche"); ok = false
	R._attend = "interagir"; var ex := InputEventKey.new(); ex.physical_keycode = KEY_X; ex.pressed = true; R._input(ex)
	if not ex.is_action_pressed("interagir") or ex.is_action_pressed("monture") or not ev.is_action_pressed("monture"): print("ÉCHEC : échange de touches"); ok = false
	R._attend = "sauter"; var es := InputEventKey.new(); es.physical_keycode = KEY_ESCAPE; es.pressed = true; R._input(es)
	if Touches.code(Touches.principal("sauter")) != Touches.defaut("sauter"): print("ÉCHEC : Échap n'annule pas"); ok = false
	R._attend = "frapper"; var em := InputEventMouseButton.new(); em.button_index = MOUSE_BUTTON_MIDDLE; em.pressed = true; R._input(em)
	if not em.is_action_pressed("frapper"): print("ÉCHEC : bouton de souris"); ok = false
	var fl := InputEventKey.new(); fl.keycode = KEY_UP; fl.pressed = true
	if not fl.is_action_pressed("avancer"): print("ÉCHEC : les flèches ne marchent plus"); ok = false
	for p in Reglages.PAR_PAGE: R._page = p; R._retablir(); await get_tree().process_frame
	ev.physical_keycode = KEY_E
	if not ev.is_action_pressed("interagir") or rig.cam.fov != 64.0: print("ÉCHEC : rétablir"); ok = false
	for k in Reglages.DEPART: if Reglages.valeurs[k] != Reglages.DEPART[k]: print("ÉCHEC : « %s » n'est pas revenu au départ (%s)" % [k, str(Reglages.valeurs[k])]); ok = false
	# un fichier de la 3.1
	Reglages.depuis({"plein_ecran": true, "qualite": 1, "vsync": false, "images_max": 60, "definition": 100, "sensibilite": 1.5, "inverser": true})
	if int(Reglages.valeurs.ecran) != 1 or int(Reglages.valeurs.synchro) != 0 or int(Reglages.valeurs.herbe) != 1 or bool(Reglages.valeurs.reflets): print("ÉCHEC : ancien fichier"); ok = false
	print("TEST REGLAGES : ", "OK" if ok else "ÉCHEC")

## les lieux secrets : l'entrée est à pied sec et à portée, tout est accessible, l'énigme protège bien le trésor
func _test_secrets() -> void:
	var ok := true; var H: Heros = combat.heros; var tres := {}
	var ev := InputEventAction.new(); ev.action = "interagir"; ev.pressed = true
	etat = "jeu"; habitants.vider()
	for s: Dictionary in secrets.liste:
		var pb := []; var p: Vector3 = secrets.pos(s); var dv: Vector3 = secrets.devant(s)
		if not Objets.EQUIPEMENTS.has(String(s.tresor)) or tres.has(s.tresor): pb.append("trésor inconnu ou en double")
		tres[s.tresor] = true
		terrain.update_physics(p, true); secrets._t = 0.0; secrets.maj(1.0, p)
		var q := p + dv * 2.4; player.global_position = Vector3(q.x, WD.h0(q.x, q.z) + 0.3, q.z); player.velocity = Vector3.ZERO
		await get_tree().create_timer(0.3).timeout
		if absf(player.global_position.y - p.y) > 2.4: pb.append("devant l'entrée : %.1f m" % (player.global_position.y - p.y))
		var rue := _explorer(player.global_position, 900)
		if rue.size() < 400: pb.append("coincé devant l'entrée (%d pas)" % rue.size())
		var t0 := Time.get_ticks_msec()
		_unhandled_input(ev)
		if not (donjon is LieuSecret): print("ÉCHEC : ", s.nom, " : E n'ouvre pas ", pb); ok = false; continue
		var dt := Time.get_ticks_msec() - t0; var it := donjon as LieuSecret
		await get_tree().create_timer(0.5).timeout
		if not player.is_on_floor(): pb.append("arrivée dans le vide")
		if rig.cam.global_position.distance_to(player.global_position) > 7.0: pb.append("caméra perdue")
		if it.coffres.size() < 3: pb.append("%d coffres" % it.coffres.size())
		var vus := _explorer(it.depart)
		for x: Dictionary in it.inter: if not x.has("barriere") and not _atteint(vus, x.p, float(x.r) - 0.1): pb.append("« %s » inaccessible" % String(x.t))
		for i in range(1, it.coffres.size()): if not _atteint(vus, it.coffres[i], 2.0): pb.append("petit coffre inaccessible")
		if _atteint(vus, it.coffres[0], 1.9): pb.append("le trésor est ouvert d'avance")
		player.global_position = it.coffres[0] + Vector3(0, 0.3, 1.5); await get_tree().physics_frame
		if coffres.proche() == 0: pb.append("le grand coffre s'ouvre sans l'énigme")
		for k in 3:
			for x: Dictionary in it.inter.duplicate():
				if not x.has("rune"): continue
				player.global_position = (x.p as Vector3) + ((it.origine - (x.p as Vector3)) * Vector3(1, 0, 1)).normalized() * 1.1 + Vector3(0, 0.4, 0); await get_tree().physics_frame
				_unhandled_input(ev); break
		if it.runes != 3 or it.verrou != -1: pb.append("l'énigme ne se résout pas (%d)" % it.runes)
		await get_tree().create_timer(0.2).timeout
		vus = _explorer(it.depart)
		if not _atteint(vus, it.coffres[0], 2.0): pb.append("grand trésor inaccessible")
		var j0: int = H.joyaux
		player.global_position = it.coffres[0] + Vector3(0, 0.3, 1.5); await get_tree().physics_frame
		_unhandled_input(ev)
		if H.joyaux < j0 + 4000 or int(H.sac.get(String(s.tresor), 0)) != 1: pb.append("pas de récompense")
		print("%-30s %-8s %3d objets %2d lumières %4d ms %5d pas +%d joyaux · %s  %s" % [s.nom, s.theme, it.nb_meubles, it.nb_lumieres, dt, vus.size(), H.joyaux - j0, Objets.EQUIPEMENTS[s.tresor].n, "OK" if pb.is_empty() else "ÉCHEC : " + ", ".join(pb)])
		if not pb.is_empty(): ok = false
		_sortir_donjon(true); await get_tree().create_timer(0.25).timeout
		if absf(player.global_position.y - p.y) > 3.0: print("   ÉCHEC : sortie mal placée"); ok = false
	if int(H.sac.get("couronne_secrets", 0)) != 1: print("ÉCHEC : pas de couronne des secrets"); ok = false
	var tt = JSON.parse_string(JSON.stringify(secrets.vers_dict())); secrets.depuis([]); secrets.depuis(tt)
	if secrets.nb() != secrets.liste.size(): print("ÉCHEC : enregistrement"); ok = false
	# on revient : la barrière reste baissée
	entrer_secret(secrets.liste[0]); if (donjon as LieuSecret).verrou != -1: print("ÉCHEC : barrière relevée"); ok = false
	_sortir_donjon(true); secrets.depuis([]); await get_tree().create_timer(0.3).timeout
	print("rumeur à Magnélia : ", secrets.rumeur(Vector3(-4224, 0, -248)))
	# les petits détails en ville, puis en forêt
	var po: Dictionary = villes.portes[0]; terrain.update_physics(po.p, true); player.global_position = (po.p as Vector3) + (po.dehors as Vector3) * 2.0
	var ici_d := player.global_position; details.vider(); details.nb_objets = 0; var t1 := Time.get_ticks_usec(); var pire := 0
	for k in 240:
		var a := Time.get_ticks_usec(); details.maj(0.05, ici_d); pire = maxi(pire, Time.get_ticks_usec() - a)
		if k % 20 == 0: await get_tree().process_frame
	print("détails en ville : %d portes, %d objets, %d lanternes ; pire image %.1f ms, moyenne %.2f ms" % [details._portes.size(), details.nb_objets, details._lampes.size(), pire / 1000.0, (Time.get_ticks_usec() - t1) / 240000.0])
	if details.nb_objets < 8 or details._portes.size() < 5: print("ÉCHEC : pas de détails en ville"); ok = false
	details.vider()
	print("TEST SECRETS : ", "OK" if ok else "ÉCHEC")

func _test_interieurs() -> void:
	var ok := true
	var par := {}; var secrets := 0
	for e: Dictionary in villes.portes: par[Interieur.genre_de(e.b)] = int(par.get(Interieur.genre_de(e.b), 0)) + 1
	print("portes : %d pour %d bâtiments · %s" % [villes.portes.size(), villes.liste.size(), str(par)])
	# 1) un échantillon de bâtiments : tout est-il accessible ?
	var vus_g := {}; var essais := []
	for i in villes.portes.size():
		var e: Dictionary = villes.portes[(i * 137) % villes.portes.size()]
		var g := Interieur.genre_de(e.b)
		var mx := 14 if g == "maison" else 4
		if int(vus_g.get(g, 0)) >= mx: continue
		vus_g[g] = int(vus_g.get(g, 0)) + 1; essais.append(e)
	var duree := 0
	for e: Dictionary in essais:
		var t0 := Time.get_ticks_msec()
		entrer_batiment(e)
		var dt := Time.get_ticks_msec() - t0; duree = maxi(duree, dt)
		var it := donjon as Interieur
		await get_tree().create_timer(0.35).timeout
		var pb := []
		if not player.is_on_floor() or absf(player.global_position.y - it.depart.y) > 0.6: pb.append("arrivée dans le vide ou dans un meuble")
		if rig.cam.global_position.distance_to(player.global_position) > 7.0: pb.append("caméra à %.0f m" % rig.cam.global_position.distance_to(player.global_position))
		if combat.monstres.liste.size() > 0: pb.append("des monstres")
		var nc := it.coffres.size()
		var vus := _explorer(it.depart)
		for x: Dictionary in it.inter: if not _atteint(vus, x.p, float(x.r)): pb.append("« %s » inaccessible" % String(x.t))
		var haut := false; var ymax := -1e9
		for k in vus: ymax = maxf(ymax, (vus[k] as Vector3).y - it.origine.y)
		if it.genre in ["maison", "taverne", "tailleur", "forge", "atelier", "boulangerie", "alchimiste", "bibliotheque"]:
			haut = ymax > 3.2
			if it.a_etage and not haut: pb.append("l'étage est inaccessible")
			if it.a_etage and haut: 
				var n := 0
				for k in vus: if (vus[k] as Vector3).y - it.origine.y > 3.2: n += 1
				if n < 60: pb.append("presque pas de place à l'étage (%d)" % n)
		if not it.secret.is_empty():
			secrets += 1
			if nc > 0 and _atteint(vus, it.coffres[0], 2.0): pb.append("la salle secrète est ouverte d'avance")
			it.ouvrir_secret()
			await get_tree().create_timer(float(it.secret.duree) + 0.3).timeout
			vus = _explorer(it.depart)
			if nc == 0: pb.append("pas de coffre secret")
			elif not _atteint(vus, it.coffres[0], 2.0): pb.append("coffre secret inaccessible")
		print("%-16s %-22s %3d meubles %2d lumières %4d ms %5d pas%s%s  %s" % [it.genre, String(it.def.id), it.nb_meubles, it.nb_lumieres, dt, vus.size(), " · étage" if haut else "", " · " + String(it.def.secret_nom) if it.def.has("secret_nom") else "", "OK" if pb.is_empty() else "ÉCHEC : " + ", ".join(pb)])
		if not pb.is_empty(): ok = false
		# on ressort : devant la porte, debout, dehors
		_sortir_donjon(true)
		await get_tree().create_timer(0.3).timeout
		var pp := player.global_position
		var d := Vector2(pp.x - (e.p as Vector3).x, pp.z - (e.p as Vector3).z).length()
		if donjon != null or pp.y < WD.h0(pp.x, pp.z) - 0.6 or absf(pp.y - (e.p as Vector3).y) > 2.2 or d > 3.0:
			print("   ÉCHEC : sortie mal placée (%.1f m de la porte, %.1f m plus haut, sol %.1f)" % [d, pp.y - (e.p as Vector3).y, pp.y - WD.h0(pp.x, pp.z)]); ok = false
		var rue := _explorer(pp + Vector3(0, 0.1, 0), 700)
		if rue.size() < 500: print("   ÉCHEC : on est coincé devant la porte (%d pas ; seuil à %.1f m du sol)" % [rue.size(), (e.p as Vector3).y - WD.h0(pp.x, pp.z)]); ok = false
		if villes.porte_proche(pp, 2.6).is_empty(): print("   ÉCHEC : la porte n'est plus à portée"); ok = false
	print("bâtiments visités : %d · passages secrets : %d · plus longue entrée : %d ms" % [essais.size(), secrets, duree])
	if secrets < 8: print("ÉCHEC : trop peu de passages secrets"); ok = false
	# 2) les touches : entrer, parler, ouvrir un coffre secret, sortir avec E
	var ev := InputEventAction.new(); ev.action = "interagir"; ev.pressed = true
	for e: Dictionary in villes.portes:
		if Interieur.genre_de(e.b) != "guilde": continue
		terrain.update_physics(e.p, true)
		player.global_position = (e.p as Vector3) + (e.dehors as Vector3) * 1.2 + Vector3(0, 0.1, 0); player.velocity = Vector3.ZERO
		habitants.vider()
		await get_tree().physics_frame
		etat = "jeu"; _unhandled_input(ev)
		if not (donjon is Interieur): print("ÉCHEC : E n'ouvre pas la porte"); ok = false; break
		await get_tree().create_timer(0.3).timeout
		var it := donjon as Interieur
		var h: Habitants.Habitant = it.gens[0]
		player.global_position = h.global_position + Vector3(-1.4, 0.1, 0); await get_tree().physics_frame
		_unhandled_input(ev)
		if not dialogue.ouvert(): print("ÉCHEC : on ne peut pas parler dans la guilde"); ok = false
		for k in 12: if dialogue.ouvert(): _unhandled_input(ev); await get_tree().process_frame
		if dialogue.ouvert(): dialogue.fermer()
		await get_tree().process_frame
		for x: Dictionary in it.inter.duplicate(): if x.get("secret", false): player.global_position = (x.p as Vector3) + Vector3(0, 0.1, 0)
		await get_tree().physics_frame
		_unhandled_input(ev)
		if not bool(it.secret.ouvert): print("ÉCHEC : E n'ouvre pas le passage secret"); ok = false
		var j0: int = combat.heros.joyaux
		player.global_position = it.coffres[0] + (it.depart - it.coffres[0]).normalized() * 1.2; await get_tree().physics_frame
		_unhandled_input(ev)
		if combat.heros.joyaux <= j0: print("ÉCHEC : le coffre secret ne s'ouvre pas"); ok = false
		player.global_position = it.depart + Vector3(0, 0, 0.5); await get_tree().physics_frame
		_unhandled_input(ev)
		await get_tree().create_timer(0.3).timeout
		if donjon != null: print("ÉCHEC : E ne fait pas sortir"); ok = false
		print("touches : entrer, parler, passage, coffre (+%d joyaux), sortir" % (combat.heros.joyaux - j0))
		break
	print("TEST INTERIEURS : ", "OK" if ok else "ÉCHEC")

func _test_donjons() -> void:
	var ok := true
	print("sites : %d, entrées : %d" % [sites.sites.size(), sites.entrees.size()])
	for e in sites.entrees:
		var def: Dictionary = e.def
		# on arrive devant la porte et on avance vers elle
		var dehors: Vector3 = e.dehors
		var sortie: Vector3 = e.sortie
		terrain.update_physics(sortie, true)
		await get_tree().physics_frame
		_placer(Vector3(sortie.x, _sol_reel(sortie.x, sortie.z, sortie.y + 25.0) + 0.3, sortie.z), -dehors)
		await get_tree().create_timer(0.4).timeout
		player.auto_input = Vector2(0.0, -1.0)
		var t := 0.0
		while t < 5.0 and donjon == null:
			rig.yaw = atan2(dehors.x, dehors.z)
			await get_tree().physics_frame
			t += 1.0 / 60.0
		player.auto_input = Vector2.ZERO
		if donjon == null:
			var pp := player.global_position
			var q := PhysicsRayQueryParameters3D.create(pp + Vector3(0, 0.6, 0), pp + Vector3(0, 0.6, 0) - dehors * 3.0)
			q.exclude = [player.get_rid()]
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			print("%-32s ÉCHEC : la porte ne mène nulle part (joueur à %.1f m de l'entrée ; joueur %s, sortie %s, au sol %s ; devant : %s)" % [def.nom, Vector2(pp.x - (e.p as Vector3).x, pp.z - (e.p as Vector3).z).length(),
				str(pp), str(sortie), str(player.is_on_floor()), (str(hit.position) + " " + str(hit.collider.name)) if not hit.is_empty() else "rien"])
			ok = false; continue
		await get_tree().create_timer(0.8).timeout
		var sol_ok := player.is_on_floor() and absf(player.global_position.y - donjon.depart.y) < 1.5
		if rig.cam.global_position.distance_to(player.global_position) > 12.0: print("   ÉCHEC : la caméra n'est pas dans le donjon (%.0f m)" % rig.cam.global_position.distance_to(player.global_position)); ok = false
		# on suit le premier couloir jusqu'à la salle suivante
		var c1: Dictionary = donjon.couloirs[0] if not donjon.couloirs.is_empty() else {}
		var loin := 0.0
		if not c1.is_empty():
			var s1: Dictionary = donjon.salles[int(c1.vers)]
			var cible := donjon.origine + Vector3((s1.c as Vector2).x, float(s1.y), (s1.c as Vector2).y)
			player.auto_input = Vector2(0.0, -1.0); player.auto_sprint = true
			t = 0.0
			while t < 7.0:
				var pp := player.global_position
				rig.yaw = atan2(-(cible.x - pp.x), -(cible.z - pp.z))
				await get_tree().physics_frame
				t += 1.0 / 60.0
				if Vector2(cible.x - pp.x, cible.z - pp.z).length() < 2.0: break
			player.auto_input = Vector2.ZERO; player.auto_sprint = false
			loin = Vector2(player.global_position.x - cible.x, player.global_position.z - cible.z).length()
		var dedans := player.global_position.y > donjon.origine.y - 5.0
		if loin >= 4.0 or not sol_ok:
			var pp := player.global_position
			var q := PhysicsRayQueryParameters3D.create(pp + Vector3(0, 0.6, 0), pp + Vector3(0, 0.6, 0) + Vector3(-sin(rig.yaw), 0, -cos(rig.yaw)) * 3.0)
			q.exclude = [player.get_rid()]
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			print("   joueur %s (départ %s, au sol %s) · devant : %s" % [str(pp - donjon.origine), str(donjon.depart - donjon.origine), str(player.is_on_floor()),
				(str((hit.position as Vector3) - donjon.origine) + " " + str(hit.collider.name)) if not hit.is_empty() else "rien"])
		var nb := donjon.salles.size(); var nl := donjon.nb_lumieres
		var r_ok := sol_ok and dedans and loin < 4.0
		# la sortie
		_sortir_donjon(true)
		await get_tree().create_timer(0.5).timeout
		var dehors_ok := player.global_position.y > -100.0 and donjon == null
		print("%-32s %2d salles %3d lumières · arrivée %s · salle suivante à %.1f m · sortie %s" % [def.nom, nb, nl, "OK" if sol_ok else "NON", loin, "OK" if dehors_ok else "NON"])
		if not (r_ok and dehors_ok): ok = false
		await get_tree().create_timer(0.6).timeout
	print("TEST DONJONS : ", "OK" if ok else "ÉCHEC")

## la plus longue rue d'une ville (pour le test de marche), en points (x, z)
func _grande_rue(id: String) -> Array:
	var f := "res://assets/villes/%s.json" % id
	if not FileAccess.file_exists(f): return []
	var d = JSON.parse_string(FileAccess.get_file_as_string(f))
	if d == null: return []
	# la place (fontaine, puits, étals) n'est pas une rue : on la contourne
	var centre := Vector2(1e9, 1e9)
	for b in d.batiments:
		if String(b.type) in ["fontaine", "puits"]: centre = Vector2(float(b.c[0]), float(b.c[1]))
	var best := []; var bl := 0.0
	for r in d.rues:
		if not (String(r.classe) in ["principale", "rue"]): continue
		var pts := []
		for q in r.pts:
			var v := Vector2(float(q[0]), float(q[1]))
			if v.distance_to(centre) < 28.0:
				if pts.size() >= 2: break
				pts.clear(); continue
			pts.append(v)
		var L := 0.0
		for i in range(1, pts.size()): L += (pts[i] as Vector2).distance_to(pts[i - 1])
		if L > bl: bl = L; best = pts
	return best

# ---------------------------------------------------------------- test : les troncs sont solides
func _test_tronc() -> void:
	var ok := true
	var n := 0
	for spot in [[0.44174, 0.48166], [0.27878, 0.19839], [0.5007, 0.71951]]:
		var bx: float = spot[0] * WD.WORLD - WD.HALF
		var bz: float = spot[1] * WD.WORLD - WD.HALF
		var ci0 := floori((bx + WD.HALF) / Foret.CASE); var cj0 := floori((bz + WD.HALF) / Foret.CASE)
		var tree := []
		var from := Vector2.ZERO
		for r in range(0, 40):
			for dj in range(-r, r + 1):
				for di in range(-r, r + 1):
					if maxi(absi(di), absi(dj)) != r or not tree.is_empty(): continue
					var a := Foret.arbre(ci0 + di, cj0 + dj)
					if a.is_empty() or Foret.troncs[a[0]] * a[3] < 0.2: continue
					# un côté dégagé sur 5 m pour s'élancer vers le tronc
					for k in 8:
						var ang := k * TAU / 8.0
						var ok_path := true
						for st in [1.6, 2.5, 3.5, 4.5, 5.5]:
							var px: float = a[1] + cos(ang) * st; var pz: float = a[2] + sin(ang) * st
							var aa := Foret.arbre(floori((px + WD.HALF) / Foret.CASE), floori((pz + WD.HALF) / Foret.CASE))
							if not aa.is_empty() and aa != a: ok_path = false
						if ok_path and absf(WD.normal(a[1] + cos(ang) * 5.0, a[2] + sin(ang) * 5.0).y) > 0.9:
							tree = a; from = Vector2(a[1] + cos(ang) * 5.0, a[2] + sin(ang) * 5.0); break
		if tree.is_empty(): continue
		n += 1
		var T := Vector2(tree[1], tree[2])
		player.global_position = Vector3(from.x, WD.h0(from.x, from.y) + 0.2, from.y)
		player.velocity = Vector3.ZERO
		terrain.update_physics(player.global_position, true)
		foret.update_physics(player.global_position)
		await get_tree().create_timer(0.4).timeout
		rig.yaw = atan2(-(T.x - from.x), -(T.y - from.y))
		player.auto_input = Vector2(0.0, -1.0)
		var t := 0.0
		var closest := 99.0
		while t < 3.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			closest = minf(closest, Vector2(player.global_position.x, player.global_position.z).distance_to(T))
		player.auto_input = Vector2.ZERO
		var r: float = Foret.troncs[tree[0]] * tree[3] * 0.85
		print("tronc %s : rayon %.2f m, le joueur s'est arrêté à %.2f m du centre" % [Foret.meta.variantes[tree[0]].nom, r, closest])
		if closest < r: ok = false
	print("TEST TRONCS : ", "OK" if ok and n > 0 else "ÉCHEC")

# ---------------------------------------------------------------- test : on nage dans les lacs et les rivières profondes
func _test_nage() -> void:
	var ok := true
	for spot in [["lac", 0.56491, 0.47032], ["riviere", 0.37011, 0.4942]]:
		var x: float = spot[1] * WD.WORLD - WD.HALF; var z: float = spot[2] * WD.WORLD - WD.HALF
		var lvl := eaux.water_level(x, z)
		player.global_position = Vector3(x, lvl + 0.5, z)
		player.velocity = Vector3.ZERO
		terrain.update_physics(player.global_position, true)
		var t := 0.0
		while t < 2.5:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		var g := WD.h0(x, z)
		print("%-8s niveau de l'eau %.2f m, fond %.2f m, joueur %.2f m, nage %s" % [spot[0], lvl, g, player.global_position.y, player.swimming])
		if lvl > -999.0 and lvl - g > 1.6 and not player.swimming: ok = false
	print("TEST NAGE : ", "OK" if ok else "ÉCHEC")

# ---------------------------------------------------------------- test : on traverse les ponts à pied, au sec
func _test_pont() -> void:
	var ok := true
	var tri: Array = ponts.liste.duplicate()
	if tri.is_empty():
		print("TEST PONT : ÉCHEC (aucun pont)")
		return
	var lg := func(p): return Vector2(float(p.b[0]) - float(p.a[0]), float(p.b[2]) - float(p.a[2])).length()
	tri.sort_custom(func(a, b): return lg.call(a) > lg.call(b))
	var choix := [tri[0], tri[tri.size() / 2]]
	for p in tri:
		if p.type == "bois":
			choix.append(p); break
	for p in choix:
		var A := Vector3(float(p.a[0]), float(p.a[1]), float(p.a[2])); var B := Vector3(float(p.b[0]), float(p.b[1]), float(p.b[2]))
		var u := Vector3(B.x - A.x, 0.0, B.z - A.z).normalized()
		var L: float = lg.call(p)
		if OS.get_environment("DEBUG_PONT") != "":
			var l := []
			for k in range(-10, 1):
				var q2 := A + u * (k * 2.0)
				l.append("%.1f" % WD.h0(q2.x, q2.z))
			print("  A.y %.2f B.y %.2f eau %.2f · sol avant A (tous les 2 m) : %s" % [A.y, B.y, float(p.eau), " ".join(l)])
		if OS.get_environment("DEBUG_CHUTE") != "":
			var M := (A + B) * 0.5
			player.global_position = M + Vector3(0, 2.0, 0)
			player.velocity = Vector3.ZERO
			terrain.update_physics(player.global_position, true)
			await get_tree().create_timer(1.5).timeout
			print("  chute au milieu : joueur %.2f, tablier ~%.2f, sol %.2f, sur le sol : %s" % [player.global_position.y, M.y, WD.h0(M.x, M.z), player.is_on_floor()])
			if player.get_slide_collision_count() > 0:
				var sc := player.get_slide_collision(0)
				print("    le joueur repose sur %s (%s) à %.2f" % [sc.get_collider().name, sc.get_collider().get_class(), sc.get_position().y])
			var space := get_world_3d().direct_space_state
			for off in [Vector3.ZERO, u * 3.0, -u * 3.0, Vector3(0, 0, 0.5)]:
				var qq := PhysicsRayQueryParameters3D.create(M + off + Vector3(0, 6, 0), M + off + Vector3(0, -12, 0))
				qq.exclude = [player.get_rid()]
				var hit := space.intersect_ray(qq)
				print("    rayon %s : %s" % [off, ("touche %s à %.2f" % [hit.collider.name, hit.position.y]) if hit else "rien"])
			var nb := 0
			for c in ponts.get_children():
				if c is StaticBody3D and c.global_position.distance_to(M) < 2.0: nb += 1
			print("  corps de collision à cet endroit : %d" % nb)
		var from := A - u * 6.0
		player.global_position = Vector3(from.x, maxf(WD.h0(from.x, from.z), A.y - 0.3) + 0.4, from.z)
		player.velocity = Vector3.ZERO
		terrain.update_physics(player.global_position, true)
		await get_tree().create_timer(1.2).timeout
		# remis sur l'axe (il a pu glisser sur la pente de la rive pendant l'attente)
		player.global_position = Vector3(from.x, player.global_position.y, from.z)
		player.velocity = Vector3.ZERO
		rig.yaw = atan2(-u.x, -u.z)
		player.auto_input = Vector2(0.0, -1.0); player.auto_sprint = true
		var t := 0.0; var nage := false; var bas := 1e9; var maxs := -1e9
		while t < (L + 14.0) / 3.0 + 2.0 and maxs < L + 5.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			var q := player.global_position
			var sx := (q - A).dot(u)
			maxs = maxf(maxs, sx)
			if sx > 1.0 and sx < L - 1.0: bas = minf(bas, q.y - float(p.eau))
			if player.swimming: nage = true
			if OS.get_environment("DEBUG_PONT") != "" and int(t * 60.0) % 10 == 0:
				var Aa := Vector3(A.x, maxf(A.y, WD.h0(A.x, A.z) + 0.05), A.z); var Bb := Vector3(B.x, maxf(B.y, WD.h0(B.x, B.z) + 0.05), B.z)
				var ex := Ponts._rampes(Aa, Bb, u)
				var dk := Ponts._dessus(Aa, Bb, u, L, ex, 0.0, sx + ex.x) if p.type == "bois" else -1.0
				var lat := (q - A).dot(Vector3(-u.z, 0, u.x))
				print("   t %.2f  s %.1f  lat %.2f  y %.2f  tablier %.2f  sol %.2f  au sol %s  nage %s  rampes %s" % [t, sx, lat, q.y, dk, WD.h0(q.x, q.z), player.is_on_floor(), player.swimming, ex])
		player.auto_input = Vector2.ZERO; player.auto_sprint = false
		print("pont %-6s de %5.1f m (classe %d) : traversé jusqu'à %5.1f m, au plus bas %.2f m au-dessus de l'eau, nage %s" % [p.type, L, int(p.classe), maxs, bas, nage])
		if nage or maxs < L + 1.0 or bas < 0.3: ok = false
	print("TEST PONT : ", "OK" if ok else "ÉCHEC")

# ---------------------------------------------------------------- test : on ne traverse pas les maisons
func _test_murs() -> void:
	var ok := true
	var n := 0
	var maisons := []
	for b in villes.liste:
		if b.type == "maison" and float(b.l) > 7.0 and float(b.p) > 8.0: maisons.append(b)
	for k in [0, maisons.size() / 3, (maisons.size() * 2) / 3]:
		if k >= maisons.size(): continue
		var b: Dictionary = maisons[k]
		var a := float(b.angle)
		var t := Vector3(cos(a), 0, sin(a)); var nn := Vector3(-sin(a), 0, cos(a))
		var dirs := [-nn, nn, -t, t]
		var dv: Vector3 = dirs[int(b.face)]
		var half := float(b.p) * 0.5 if int(b.face) <= 1 else float(b.l) * 0.5
		var c := Vector3(float(b.c[0]), 0, float(b.c[1]))
		var from := c + dv * (half + 4.0)
		player.global_position = Vector3(from.x, WD.h0(from.x, from.z) + 0.3, from.z)
		player.velocity = Vector3.ZERO
		terrain.update_physics(player.global_position, true)
		await get_tree().create_timer(0.8).timeout
		player.global_position = Vector3(from.x, player.global_position.y, from.z)
		var vers := -dv
		rig.yaw = atan2(-vers.x, -vers.z)
		player.auto_input = Vector2(0.0, -1.0)
		var t2 := 0.0
		var plus_pres := 1e9
		while t2 < 3.0:
			await get_tree().physics_frame
			t2 += 1.0 / 60.0
			var q := player.global_position
			plus_pres = minf(plus_pres, absf((q - c).dot(dv)))
		player.auto_input = Vector2.ZERO
		n += 1
		print("maison %d : le joueur s'est arrêté à %.2f m du centre (mur à %.2f m)" % [k, plus_pres, half])
		if plus_pres < half - 0.2: ok = false
	print("TEST MURS : ", "OK" if ok and n > 0 else "ÉCHEC")
