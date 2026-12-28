class_name Partie extends RefCounted
## La partie en cours : le mage, ses PV et PM, son sac, ses montures, ses quêtes, sa sauvegarde.

const SAVE := "user://sauvegarde.json"
const ELEMENTS := {
	"feu": {"name": "Feu", "col": Color("#ff5a2c"), "info": "Fort contre les champignons, sangliers, Vulcains, yétis et le golem."},
	"glace": {"name": "Glace", "col": Color("#7fd8ff"), "info": "Fort contre les loups, les golems de pierre et la wyverne d'ombre."},
	"foudre": {"name": "Foudre", "col": Color("#ffd000"), "info": "Fort contre les crabes, les bandits, les chevaliers et le colosse de fer."},
	"celeste": {"name": "Céleste", "col": Color("#c07bff"), "info": "Fort contre les spectres, les démons et Vesper."},
	"tenebres": {"name": "Ténèbres", "col": Color("#b04aff"), "info": "Magie violette des ombres : un peu plus puissante, et forte contre tout ce qui craint la lumière céleste."},
}
## objets des quêtes de Magnélia (les autres viennent de la 1.5.0)
const QUEST_ITEMS := {
	"eclat_noir": {"n": "Éclat de cristal noir", "d": "Gravé d'une lune barrée.", "cat": "quete"},
	"herbe": {"n": "Herbe aromatique", "d": "Pour la cuisine de Margot.", "cat": "quete"},
	"colis": {"n": "Colis de l'épicier", "d": "À livrer au barman de la guilde.", "cat": "quete"},
	"appat": {"n": "Pot d'appâts", "d": "Pour le pêcheur du lac.", "cat": "quete"},
}
static var ITEMS := {}
static var cur: Partie
static var on_saved: Callable      # sauvegarde en ligne (compte)

var name := "Mage"
var element := "feu"
var look := {}
var lvl := 1
var xp := 0
var jw := 200
var hp := -1
var mp := -1
var faim := 100.0
var soif := 100.0
var q := {}          # id -> {"st": "on"/"done", "s": étape, "n": compteur}
var items := {"potion": 5, "ether": 2, "plume": 1, "pain": 3, "eau": 3}
var mounts := ["cheval"]
var mount := "cheval"
var gear := 0        # rang d'équipement acheté (0 = tenue de départ)
var visited := {}    # lieux vus pour les quêtes d'exploration
var found := {}      # coffres, éclats, découvertes
var pos := Vector3.ZERO
var facing := 0.0
var hour := 9.5
var playtime := 0.0
var fresh := true
var riding := false
var last_inn := Vector3.ZERO
var hotbar := ["potion", "pain", "eau", "ether"]   # touches 1 à 4
var saved_t := 0.0

static func init_items():
	if not ITEMS.is_empty(): return
	for k in WD.d.items: ITEMS[k] = WD.d.items[k]
	for k in QUEST_ITEMS: ITEMS[k] = QUEST_ITEMS[k]

static func has_save() -> bool:
	return FileAccess.file_exists(SAVE)

func need_xp() -> int:
	return 60 + lvl * lvl * 30

func gear_info() -> Dictionary:
	var g: Array = WD.d.gear
	for e in g:
		if int(e.t) == gear: return e
	return {"t": 0, "arme": "Bâton d'apprenti", "tenue": "Tenue de la guilde", "a": 0, "d": 0, "hp": 0}

func max_hp() -> int:
	var base := 60 + (lvl - 1) * 18 + int(gear_info().get("hp", 0))
	return base + (10 if element == "glace" else 0)

func max_mp() -> int:
	return 24 + (lvl - 1) * 6 + (8 if element in ["celeste", "tenebres"] else 0)

func fix_bars():
	if hp < 0 or hp > max_hp(): hp = max_hp()
	if mp < 0 or mp > max_mp(): mp = max_mp()

## renvoie les messages de montée de niveau
func gain_xp(n: int) -> Array:
	xp += n
	var out := []
	while xp >= need_xp():
		xp -= need_xp()
		lvl += 1
		hp = max_hp(); mp = max_mp()
		out.append("Niveau %d atteint !" % lvl)
	return out

func add_item(id: String, n := 1):
	items[id] = int(items.get(id, 0)) + n
	if items[id] <= 0: items.erase(id)

func count(id: String) -> int:
	return int(items.get(id, 0))

## utilise un objet du sac ; renvoie le message à afficher (vide si impossible)
func use_item(id: String) -> String:
	if count(id) <= 0 or not ITEMS.has(id): return ""
	var it: Dictionary = ITEMS[id]
	var msg := []
	match id:
		"potion": msg.append(_heal(80))
		"hipot": msg.append(_heal(300))
		"ether": msg.append(_mana(30))
		"hiether": msg.append(_mana(100))
		"plume": return "La plume du phénix ranime un allié tombé au combat."
	if it.has("f"): faim = minf(100.0, faim + float(it.f)); msg.append("+%d faim" % int(it.f))
	if it.has("w"): soif = minf(100.0, soif + float(it.w)); msg.append("+%d soif" % int(it.w))
	if it.has("hp") and not id.begins_with("hi"): msg.append(_heal(int(it.hp)))
	if it.has("mp"): msg.append(_mana(int(it.mp)))
	if msg.is_empty(): return ""
	add_item(id, -1)
	return "%s : %s" % [it.n, ", ".join(msg)]

func _heal(n: int) -> String:
	var before := hp
	hp = mini(max_hp(), hp + n)
	return "+%d PV" % (hp - before)

func _mana(n: int) -> String:
	var before := mp
	mp = mini(max_mp(), mp + n)
	return "+%d PM" % (mp - before)

func _col(c) -> String:
	return (c as Color).to_html() if c is Color else str(c)

func to_dict() -> Dictionary:
	var lk := {}
	for k in look: lk[k] = _col(look[k]) if look[k] is Color else look[k]
	return {"v": 3, "name": name, "element": element, "look": lk, "lvl": lvl, "xp": xp, "jw": jw, "hp": hp, "mp": mp,
		"faim": faim, "soif": soif, "q": q, "items": items, "mounts": mounts, "mount": mount, "gear": gear,
		"visited": visited, "found": found, "pos": [pos.x, pos.y, pos.z], "facing": facing, "hour": hour,
		"playtime": playtime, "riding": riding, "inn": [last_inn.x, last_inn.y, last_inn.z], "hotbar": hotbar,
		"_t": saved_t}

func save():
	saved_t = Time.get_unix_time_from_system()
	var d := to_dict()
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d, "  "))
	if on_saved.is_valid(): on_saved.call(d)

static func from_dict(d: Dictionary) -> Partie:
	var p := Partie.new()
	p.name = d.get("name", "Mage"); p.element = d.get("element", "feu")
	var lk: Dictionary = d.get("look", {})
	for k in lk:
		var v = lk[k]
		p.look[k] = Color.html(v) if v is String and k != "model" and (v as String).is_valid_html_color() else v
	p.lvl = int(d.get("lvl", 1)); p.xp = int(d.get("xp", 0)); p.jw = int(d.get("jw", 200))
	p.hp = int(d.get("hp", -1)); p.mp = int(d.get("mp", -1))
	p.faim = float(d.get("faim", 100.0)); p.soif = float(d.get("soif", 100.0))
	p.q = d.get("q", {}); p.items = d.get("items", {}); p.visited = d.get("visited", {}); p.found = d.get("found", {})
	p.mounts = d.get("mounts", ["cheval"]); p.mount = d.get("mount", "cheval"); p.gear = int(d.get("gear", 0))
	var ps: Array = d.get("pos", [0, 0, 0])
	p.pos = Vector3(ps[0], ps[1], ps[2])
	var inn: Array = d.get("inn", [0, 0, 0])
	p.last_inn = Vector3(inn[0], inn[1], inn[2])
	p.facing = float(d.get("facing", 0.0)); p.hour = float(d.get("hour", 9.5)); p.playtime = float(d.get("playtime", 0.0))
	p.riding = bool(d.get("riding", false))
	var hb = d.get("hotbar", null)
	if hb is Array and (hb as Array).size() == 4: p.hotbar = hb
	p.saved_t = float(d.get("_t", 0.0))
	# sauvegardes de la 2.0 (petite Magnélia) : on repart de la place de la nouvelle Magnélia
	if int(d.get("v", 2)) < 3:
		p.pos = Vector3.ZERO
		if not p.mounts.has("cheval"): p.mounts.append("cheval")
		var start := {"pain": 3, "eau": 3, "plume": 1}
		for k in start:
			if not p.items.has(k): p.items[k] = start[k]
	p.fix_bars()
	p.fresh = false
	return p

static func load_save() -> Partie:
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f == null: return null
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY: return null
	return from_dict(d)
