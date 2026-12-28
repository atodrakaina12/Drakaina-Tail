class_name Partie extends RefCounted
## La partie en cours : le mage, sa progression, ses quêtes, sa sauvegarde.

const SAVE := "user://sauvegarde.json"
const ELEMENTS := {
	"feu": {"name": "Feu", "col": Color("#ff5a2c"), "info": "Fort contre les champignons, sangliers, Vulcains, yétis et le golem."},
	"glace": {"name": "Glace", "col": Color("#7fd8ff"), "info": "Fort contre les loups, les golems de pierre et la wyverne d'ombre."},
	"foudre": {"name": "Foudre", "col": Color("#ffd000"), "info": "Fort contre les crabes, les bandits, les chevaliers et le colosse de fer."},
	"celeste": {"name": "Céleste", "col": Color("#c07bff"), "info": "Fort contre les spectres, les démons et Vesper."},
	"tenebres": {"name": "Ténèbres", "col": Color("#b04aff"), "info": "Magie violette des ombres : un peu plus puissante, et forte contre tout ce qui craint la lumière céleste."},
}
const ITEMS := {
	"potion": {"n": "Potion", "d": "Rend 80 PV"},
	"ether": {"n": "Éther", "d": "Rend 30 PM"},
	"eclat_noir": {"n": "Éclat de cristal noir", "d": "Gravé d'une lune barrée."},
	"herbe": {"n": "Herbe aromatique", "d": "Pour la cuisine de Margot."},
	"colis": {"n": "Colis de l'épicier", "d": "À livrer au barman de la guilde."},
	"appat": {"n": "Pot d'appâts", "d": "Pour le pêcheur Marius."},
}

static var cur: Partie

var name := "Mage"
var element := "feu"
var look := {}
var lvl := 1
var xp := 0
var jw := 300
var q := {}          # id -> {"st": "on"/"done", "s": étape, "n": compteur}
var items := {}
var visited := {}    # lieux vus pour les quêtes d'exploration
var pos := Vector3.ZERO
var facing := 0.0
var hour := 9.5
var playtime := 0.0
var fresh := true

static func has_save() -> bool:
	return FileAccess.file_exists(SAVE)

func need_xp() -> int:
	return 60 + lvl * lvl * 30

## renvoie les messages de montée de niveau
func gain_xp(n: int) -> Array:
	xp += n
	var out := []
	while xp >= need_xp():
		xp -= need_xp()
		lvl += 1
		out.append("Niveau %d atteint !" % lvl)
	return out

func add_item(id: String, n := 1):
	items[id] = int(items.get(id, 0)) + n
	if items[id] <= 0: items.erase(id)

func count(id: String) -> int:
	return int(items.get(id, 0))

func _col(c) -> String:
	return (c as Color).to_html() if c is Color else str(c)

func to_dict() -> Dictionary:
	var lk := {}
	for k in look: lk[k] = _col(look[k]) if look[k] is Color else look[k]
	return {"v": 2, "name": name, "element": element, "look": lk, "lvl": lvl, "xp": xp, "jw": jw, "q": q, "items": items,
		"visited": visited, "pos": [pos.x, pos.y, pos.z], "facing": facing, "hour": hour, "playtime": playtime}

func save():
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(to_dict(), "  "))

static func load_save() -> Partie:
	var p := Partie.new()
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f == null: return null
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY: return null
	p.name = d.get("name", "Mage"); p.element = d.get("element", "feu")
	var lk: Dictionary = d.get("look", {})
	for k in lk:
		var v = lk[k]
		p.look[k] = Color.html(v) if v is String and k != "model" and (v as String).is_valid_html_color() else v
	p.lvl = int(d.get("lvl", 1)); p.xp = int(d.get("xp", 0)); p.jw = int(d.get("jw", 300))
	p.q = d.get("q", {}); p.items = d.get("items", {}); p.visited = d.get("visited", {})
	var ps: Array = d.get("pos", [0, 0, 0])
	p.pos = Vector3(ps[0], ps[1], ps[2])
	p.facing = float(d.get("facing", 0.0)); p.hour = float(d.get("hour", 9.5)); p.playtime = float(d.get("playtime", 0.0))
	p.fresh = false
	return p
