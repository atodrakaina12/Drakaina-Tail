class_name Hd
## Les matières en haute définition (3.3). Elles sont dans un fichier à part, posé à côté du jeu (DrakainaTailHD.pck) :
## d'une version à l'autre il ne change pas. S'il manque, le jeu marche avec les matières d'avant.
## Depuis la 3.3.1, elles se chargent en arrière-plan, une fois l'écran titre affiché : le jeu s'ouvre tout de suite
## avec les matières simples, puis les fines prennent leur place. (Les essais et les captures les chargent d'un coup.)

## 3.3.3 : retirées du jeu publié (1 Go à télécharger et à installer pour un petit gain). Le code reste, éteint.
const ACTIVES := false
const FICHIER := "DrakainaTailHD.pck"
const DOSSIER := "res://assets/hd/"
const GROSSES := ["facades.png", "macro.png", "sols_alb_ht.png", "sols_nrm_rgh.png"]
static var arriere := false       # le vrai jeu : ne rien charger d'un coup
static var _ouvert := false
static var _present := false
static var _fil: Thread
static var _phase := 0            # 0 rien, 1 le fichier est lu une première fois, 2 chargement, 3 prêt, -1 échec
static var _k := 0
static var _gardees := {}

static func _chemin() -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--hd="): return a.substr(5)
	return OS.get_executable_path().get_base_dir().path_join(FICHIER)

static func presente() -> bool:
	if not ACTIVES: return false
	if arriere and _phase < 2: return false
	if not _ouvert:
		_ouvert = true
		if not ResourceLoader.exists(DOSSIER + "sols_alb_ht.png"):
			var p := _chemin()
			if FileAccess.file_exists(p): ProjectSettings.load_resource_pack(p, false)
		_present = ResourceLoader.exists(DOSSIER + "sols_alb_ht.png") and FileAccess.file_exists(DOSSIER + "couches_hd.json")
		print("matières haute définition : ", "oui" if _present else "non")
	return _present

## peut-on s'en servir maintenant ?
static func prete() -> bool: return presente() and (not arriere or _phase == 3)
static func voulue() -> bool: return bool(Reglages.valeurs.get("hd", true)) and prete()

static func _lire(p: String) -> void:
	# l'antivirus examine un gros fichier à sa première ouverture : ici, pas dans le fil de l'image
	var f := FileAccess.open(p, FileAccess.READ)
	if f: f.get_buffer(4096); f.seek(maxi(0, f.get_length() - 4096)); f.get_buffer(4096); f.close()

## appelé à chaque image du vrai jeu ; rend « debut », « pret » ou « echec » quand il se passe quelque chose
static func avancer() -> String:
	match _phase:
		0:
			if not ACTIVES or not bool(Reglages.valeurs.get("hd", true)): return ""
			_phase = 1; _fil = Thread.new(); _fil.start(_lire.bind(_chemin()))
			return "debut"
		1:
			if _fil.is_alive(): return ""
			_fil.wait_to_finish(); _fil = null; _phase = 2; _k = 0
			if not presente(): _phase = -1; return "echec"
			ResourceLoader.load_threaded_request(DOSSIER + GROSSES[0])
		2:
			var p: String = DOSSIER + GROSSES[_k]; var s := ResourceLoader.load_threaded_get_status(p)
			if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return ""
			var t: Resource = ResourceLoader.load_threaded_get(p) if s == ResourceLoader.THREAD_LOAD_LOADED else null
			if t == null: _phase = -1; _gardees.clear(); return "echec"
			_gardees[p] = t; _k += 1
			if _k >= GROSSES.size(): _phase = 3; return "pret"
			ResourceLoader.load_threaded_request(DOSSIER + GROSSES[_k])
	return ""

## en quittant
static func fermer() -> void:
	if _fil: _fil.wait_to_finish(); _fil = null
	_gardees.clear()
