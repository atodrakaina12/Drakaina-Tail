class_name Hd
## Les matières en haute définition (3.3). Elles sont dans un fichier à part, posé à côté du jeu (DrakainaTailHD.pck) :
## d'une version à l'autre il ne change pas. S'il manque, le jeu marche avec les matières d'avant.

const FICHIER := "DrakainaTailHD.pck"
const DOSSIER := "res://assets/hd/"
static var _fait := false
static var _present := false

static func presente() -> bool:
	if not _fait:
		_fait = true
		if not ResourceLoader.exists(DOSSIER + "sols_alb_ht.png"):
			var p := OS.get_executable_path().get_base_dir().path_join(FICHIER)
			for a in OS.get_cmdline_user_args(): if a.begins_with("--hd="): p = a.substr(5)
			if FileAccess.file_exists(p): ProjectSettings.load_resource_pack(p, false)
		_present = ResourceLoader.exists(DOSSIER + "sols_alb_ht.png") and FileAccess.file_exists(DOSSIER + "couches_hd.json")
		print("matières haute définition : ", "oui" if _present else "non")
	return _present

static func voulue() -> bool: return bool(Reglages.valeurs.get("hd", true)) and presente()

static func tex(nom: String) -> Texture2D:
	var p := DOSSIER + nom
	return load(p) as Texture2D if presente() and ResourceLoader.exists(p) else null
