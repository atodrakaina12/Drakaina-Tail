class_name Touches
## Les touches du jeu, que le joueur peut changer (Réglages > Commandes). Une action garde ses touches secondaires
## (les flèches, la manette) ; seule la touche principale change. Gardées dans Reglages.valeurs.touches.

const LISTE := [
	["Se déplacer", [["avancer", "Avancer"], ["reculer", "Reculer"], ["gauche", "À gauche"], ["droite", "À droite"], ["sprint", "Courir"], ["sauter", "Sauter"],
		["marcher", "Marcher (maintenir)"], ["marche_bascule", "Marcher / courir"], ["monture", "Cheval : siffler, monter"], ["voler", "Voler (visite libre)"]]],
	["Agir et combattre", [["interagir", "Parler, entrer, ouvrir"], ["frapper", "Frapper"], ["esquiver", "Esquiver"], ["cible", "Choisir la cible"],
		["sort_1", "Sort 1"], ["sort_2", "Sort 2"], ["sort_3", "Sort 3"], ["sort_4", "Sort 4"], ["potion", "Boire une potion"], ["ether", "Boire un éther"]]],
	["Menus", [["carte", "Carte du royaume"], ["journal", "Journal des quêtes"], ["sac", "Sac et équipement"], ["social", "Amis et guildes"], ["discuter", "Discuter"],
		["plein_ecran", "Plein écran"], ["qualite", "Changer la qualité"]]],
	["Le temps", [["heure_moins", "Reculer l'heure"], ["heure_plus", "Avancer l'heure"], ["heure_pause", "Figer l'heure"]]]]

static var _defaut := {}          # action -> code de départ

static func actions() -> Array:
	var o := []
	for c in LISTE: for a in c[1]: o.append(String(a[0]))
	return o

## les touches ajoutées par la 3.2 (elles étaient fixes avant)
static func installer() -> void:
	var sup := {"journal": [KEY_J], "sac": [KEY_I], "social": [KEY_O], "discuter": [KEY_T, KEY_ENTER, KEY_KP_ENTER], "sort_1": [KEY_1], "sort_2": [KEY_2], "sort_3": [KEY_3], "sort_4": [KEY_4],
		"potion": [KEY_5], "ether": [KEY_6], "cible": [KEY_TAB]}
	for a: String in sup:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.2)
		for k: int in sup[a]:
			var e := InputEventKey.new(); e.physical_keycode = k as Key; InputMap.action_add_event(a, e)
	for q in [["frapper", MOUSE_BUTTON_LEFT], ["esquiver", MOUSE_BUTTON_RIGHT]]:
		if not InputMap.has_action(q[0]): InputMap.add_action(q[0], 0.2)
		var e := InputEventMouseButton.new(); e.button_index = q[1]; InputMap.action_add_event(q[0], e)
	for a in actions(): _defaut[a] = code(principal(a))

static func principal(a: String) -> InputEvent:
	if not InputMap.has_action(a): return null
	for e in InputMap.action_get_events(a): if e is InputEventKey or e is InputEventMouseButton: return e
	return null

## « p87 » (touche à cette place du clavier), « k4194305 » (touche qui porte ce nom), « m1 » (bouton de souris)
static func code(e: InputEvent) -> String:
	if e is InputEventMouseButton: return "m%d" % (e as InputEventMouseButton).button_index
	if e is InputEventKey:
		var k := e as InputEventKey
		return "p%d" % k.physical_keycode if k.physical_keycode != 0 else "k%d" % k.keycode
	return ""

static func evenement(c: String) -> InputEvent:
	if c.length() < 2 or not c.substr(1).is_valid_int(): return null
	var n := int(c.substr(1))
	if c[0] == "m":
		var m := InputEventMouseButton.new(); m.button_index = n as MouseButton; return m
	var k := InputEventKey.new()
	if c[0] == "p": k.physical_keycode = n as Key
	else: k.keycode = n as Key
	return k

static func choisir(a: String, c: String) -> void:
	var e := evenement(c)
	if e == null or not InputMap.has_action(a): return
	var tous := InputMap.action_get_events(a); var vieux := principal(a)
	InputMap.action_erase_events(a)
	InputMap.action_add_event(a, e)
	for x in tous: if x != vieux and code(x) != c: InputMap.action_add_event(a, x)

## au démarrage et après un changement : les choix du joueur, ou la touche de départ
static func appliquer(choix: Dictionary) -> void:
	for a: String in _defaut: choisir(a, String(choix.get(a, _defaut[a])))

static func defaut(a: String) -> String: return String(_defaut.get(a, ""))

## l'action qui utilise déjà cette touche
static func prise(c: String, sauf: String) -> String:
	for a: String in _defaut: if a != sauf and code(principal(a)) == c: return a
	return ""

static func libelle(a: String) -> String:
	for c in LISTE: for q in c[1]: if String(q[0]) == a: return String(q[1])
	return a

const NOMS := {"Space": "Espace", "Shift": "Maj", "Ctrl": "Ctrl", "Escape": "Échap", "Tab": "Tab", "Enter": "Entrée", "Backspace": "Retour", "Delete": "Suppr", "Insert": "Inser", "Up": "↑", "Down": "↓", "Left": "←", "Right": "→",
	"PageUp": "Page ↑", "PageDown": "Page ↓", "Home": "Début", "End": "Fin", "CapsLock": "Verr. maj", "BracketLeft": "[", "BracketRight": "]", "Comma": ",", "Period": ".", "Semicolon": ";", "Minus": "-", "Equal": "=", "Slash": "/", "Apostrophe": "'", "QuoteLeft": "²", "BackSlash": "\\", "Alt": "Alt"}
const SOURIS := {1: "Clic gauche", 2: "Clic droit", 3: "Clic molette", 8: "Souris 4", 9: "Souris 5"}

static func nom_ev(e: InputEvent) -> String:
	if e is InputEventMouseButton: return String(SOURIS.get(int((e as InputEventMouseButton).button_index), "Souris %d" % (e as InputEventMouseButton).button_index))
	if not (e is InputEventKey): return "—"
	var k := e as InputEventKey
	var kc: Key = k.keycode
	if k.physical_keycode != 0:
		var p := k.physical_keycode
		# les chiffres du haut du clavier : « 1 » même sur un clavier français, où la touche donne « & »
		if p >= KEY_0 and p <= KEY_9: return char(p)
		kc = DisplayServer.keyboard_get_label_from_physical(p) if DisplayServer.get_name() != "headless" else p
		if kc == KEY_NONE: kc = p
	var s := OS.get_keycode_string(kc)
	return String(NOMS.get(s, s))

## le nom de la touche d'une action, pour les messages à l'écran (« E : parler »)
static func nom(a: String) -> String: return nom_ev(principal(a))
