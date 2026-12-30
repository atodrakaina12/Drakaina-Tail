class_name Sauvegarde
## La partie de la Refonte, enregistrée sur l'ordinateur (user://refonte_partie.json) :
## le personnage créé (nom, magie, apparence) et l'endroit où l'on était.
## Les couleurs sont écrites en « #rrggbb » ; les anciennes clés (tenue, accents) restent comprises.

static var fichier := "user://refonte_partie.json"   # les essais (--test=creation) en prennent un autre
const VERSION := 1

static func existe() -> bool:
	return FileAccess.file_exists(fichier)

static func charger() -> Dictionary:
	if not existe(): return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(fichier))
	return d if d is Dictionary else {}

static func enregistrer(d: Dictionary) -> void:
	var e := d.duplicate(true)
	e["version"] = VERSION
	e["date"] = Time.get_datetime_string_from_system()
	var f := FileAccess.open(fichier, FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(_vers_json(e), "\t"))
	f.close()

static func effacer() -> void:
	if existe(): DirAccess.remove_absolute(ProjectSettings.globalize_path(fichier))

## couleurs -> texte (pour le JSON), récursivement
static func _vers_json(v):
	if v is Color: return "#" + (v as Color).to_html(false)
	if v is Dictionary:
		var o := {}
		for k in v: o[k] = _vers_json(v[k])
		return o
	if v is Array:
		var a := []
		for x in v: a.append(_vers_json(x))
		return a
	if v is Vector3: return [v.x, v.y, v.z]
	return v

## une couleur lue (Color, « #rrggbb » ou [r, g, b]) ; défaut sinon
static func couleur(v, defaut := Color.WHITE) -> Color:
	if v is Color: return v
	if v is String and (v as String).begins_with("#"): return Color.html(v)
	if v is Array and (v as Array).size() >= 3: return Color(float(v[0]), float(v[1]), float(v[2]))
	return defaut
