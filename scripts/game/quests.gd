class_name Quests extends Node
## Habitants de Magnélia, quêtes (principale et secondaires) et leur déroulement.

signal toast(text: String, kind: String)
signal changed

## id : nom, modèle, position, regard (angle), voix (f/m), hauteur de voix, couleurs, phrases
const NPCS := {
	"recept": {"n": "Réceptionniste de la guilde", "m": "fille", "p": Vector2(139.0, -5.0), "a": -1.57, "v": "f", "pitch": 1.12, "tenue": "#c0392b", "acc": "#f3d36b",
		"say": ["Bienvenue à la guilde Drakaina Tail ! Le tableau des missions est juste à l'intérieur.", "Le doyen Albéric est à côté de moi, si tu le cherches."]},
	"doyen": {"n": "Doyen Albéric", "m": "homme", "p": Vector2(139.0, -13.0), "a": -1.57, "v": "m", "pitch": 0.78, "tenue": "#5a3a7a", "cheveux": "#e8e8e8",
		"say": ["Le maître est au Conseil de la magie. En attendant, c'est moi qui veille sur la guilde.", "Une guilde, c'est une famille. N'oublie jamais ça."]},
	"barman": {"n": "Barman de la guilde", "m": "ato", "p": Vector2(143.5, 7.5), "a": -2.4, "v": "m", "pitch": 0.92, "tenue": "#333333",
		"say": ["Un jus de fruit ? La maison offre la première tournée aux nouveaux.", "La dernière fois que deux mages se sont disputés ici, il a fallu refaire le toit."]},
	"shopM": {"n": "Épicier de Magnélia", "m": "homme", "p": Vector2(90.5, -29.6), "a": 0.0, "v": "m", "pitch": 1.0, "tenue": "#2f8f7a",
		"say": ["Potions, éthers, plumes de phénix… Tout ce qu'il faut pour une mission !", "Les mages de la guilde sont mes meilleurs clients. Et les plus bruyants."]},
	"gearM": {"n": "Armurier de Magnélia", "m": "ato", "p": Vector2(113.5, -29.6), "a": 0.0, "v": "m", "pitch": 0.85, "tenue": "#6a4a3a",
		"say": ["Une bonne tenue, ça peut te sauver la vie. Reviens me voir quand tu auras des joyaux à dépenser."]},
	"ambulante": {"n": "Marchande ambulante", "m": "violette", "p": Vector2(94.5, 11.4), "a": 3.14, "v": "f", "pitch": 1.0, "tenue": "#b0702f",
		"say": ["Des tissus de Hargane, des épices d'Onibra… Je parcours tout le royaume !", "On dit que la cathédrale Kardéa sonne toute seule les soirs de pleine lune."]},
	"cuisine": {"n": "Cuisinière Margot", "m": "violette", "p": Vector2(76.0, 16.0), "a": 2.4, "v": "f", "pitch": 0.95, "tenue": "#e8e0d0", "acc": "#c04040",
		"say": ["Ma soupe aux herbes est la meilleure de Magnélia. Demande à n'importe qui !"]},
	"lisa": {"n": "Petite Lisa", "m": "fille", "p": Vector2(97.0, -1.0), "a": 2.6, "v": "f", "pitch": 1.45, "tenue": "#f0a0c0", "cheveux": "#e8c060", "taille": 0.78,
		"say": ["Quand je serai grande, je serai une mage de Drakaina Tail !", "Tu sais faire de la magie ? Montre-moi !"]},
	"coachM": {"n": "Cocher de Magnélia", "m": "homme", "p": Vector2(-2.0, 7.5), "a": 3.14, "v": "m", "pitch": 0.9, "tenue": "#3a5a3a",
		"say": ["Mes chevaux se reposent. Bientôt, je pourrai t'emmener dans tout le royaume."]},
	"bucheron": {"n": "Bûcheron Bran", "m": "homme", "p": Vector2(268.0, -12.0), "a": 0.4, "v": "m", "pitch": 0.72, "tenue": "#6a8f3a",
		"say": ["La forêt de l'Est est belle, mais depuis quelque temps, elle est trop silencieuse."]},
	"gaspard": {"n": "Fermier Gaspard", "m": "ato", "p": Vector2(198.0, 176.0), "a": 3.6, "v": "m", "pitch": 0.82, "tenue": "#8a7a3a",
		"say": ["Les champs au sud de Magnélia donnent les meilleures pommes de terre du royaume."]},
	"pecheur": {"n": "Pêcheur Marius", "m": "homme", "p": Vector2(38.5, 13.0), "a": -1.57, "v": "m", "pitch": 0.88, "tenue": "#2f5f8f",
		"say": ["Le fleuve est généreux, ce matin. Enfin… pour les autres pêcheurs."]},
	"habitante": {"n": "Habitante", "m": "violette", "p": Vector2(112.0, 9.0), "a": 2.0, "v": "f", "pitch": 1.08, "tenue": "#d97aa0",
		"say": ["La guilde a encore abîmé la place du marché… comme chaque semaine !", "Tu es nouvelle, toi ? Bienvenue à Magnélia !"]},
	"vieil": {"n": "Vieil homme", "m": "homme", "p": Vector2(-44.0, -45.0), "a": -1.57, "v": "m", "pitch": 0.68, "tenue": "#7a6a5a", "cheveux": "#dddddd",
		"say": ["De mon temps, on racontait que la guilde avait été fondée par une certaine Mavis Vermillion.", "Le mont Hakoré est au nord. Il y neige toute l'année, même en plein été !"]},
}

const Q := {
	"m1": {"main": true, "ch": 1, "t": "Premiers pas", "g": "recept", "req": [],
		"offer": ["Bienvenue à Drakaina Tail, {nom} ! Ici, on apprend en partant en mission.", "Avant tout, va te présenter au doyen Albéric. Il est juste à côté de moi, devant la guilde."],
		"steps": [{"k": "talk", "npc": "doyen", "o": "Présente-toi au doyen Albéric, devant la guilde",
			"say": ["Ah, te voilà, {nom}. Bienvenue dans la famille.", "Écoute bien : des lacrimas sacrées disparaissent dans tout Fiora.", "Les voleurs laissent derrière eux un emblème noir : une lune barrée. Une guilde clandestine, l'Ombre de Minuit, serait derrière tout ça."]}],
		"xp": 80, "jw": 200, "items": {"potion": 3}},
	"m2": {"main": true, "ch": 1, "t": "L'emblème noir", "g": "doyen", "req": ["m1"],
		"offer": ["Le bûcheron Bran, à la sortie est de la ville, a vu cet emblème dans la forêt.", "Va le voir. Suis la grande rue vers l'est, au-delà de la place."],
		"steps": [
			{"k": "talk", "npc": "bucheron", "o": "Rejoins le bûcheron Bran, à la sortie est de Magnélia",
				"say": ["Un mage de la guilde ? Enfin !", "Hier soir, un homme en noir a brisé un cristal dans la forêt, juste derrière moi.", "Les éclats brillent encore entre les arbres. Ramasse-les, je n'ose pas y toucher."]},
			{"k": "collect", "item": "eclat_noir", "n": 3, "o": "Ramasse 3 éclats de cristal noir dans la forêt de l'Est"},
			{"k": "talk", "npc": "bucheron", "o": "Rapporte les éclats au bûcheron Bran",
				"say": ["C'est bien ça : la lune barrée est gravée sur chaque éclat.", "Apporte-les au doyen. Il saura quoi en faire."]},
			{"k": "talk", "npc": "doyen", "o": "Remets les éclats au doyen Albéric", "take": {"eclat_noir": 3},
				"say": ["Ces éclats… ils transforment les lacrimas volées en catalyseurs.", "Tu as fait du bon travail, {nom}. L'Ombre de Minuit ne nous échappera pas.", "Repose-toi un peu. La suite de l'enquête t'attend : le port de Hargane, à l'ouest."]}],
		"xp": 260, "jw": 600, "items": {"potion": 2, "ether": 2}},
	"s1": {"main": false, "t": "Les herbes de Margot", "g": "cuisine", "req": [],
		"offer": ["Ma soupe manque d'herbes aromatiques… Il en pousse sur les berges du fleuve, au sud de la ville.", "Tu m'en rapportes cinq ? Je te paierai, promis !"],
		"steps": [
			{"k": "collect", "item": "herbe", "n": 5, "o": "Cueille 5 herbes aromatiques sur les berges, au sud de Magnélia"},
			{"k": "talk", "npc": "cuisine", "o": "Rapporte les herbes à la cuisinière Margot", "take": {"herbe": 5},
				"say": ["Elles sentent divinement bon ! Ce soir, toute la guilde mangera de la soupe.", "Tiens, pour ta peine."]}],
		"xp": 90, "jw": 250},
	"s2": {"main": false, "t": "Le chat de Lisa", "g": "lisa", "req": [],
		"offer": ["Mon chat Moka a disparu ! Il adore se cacher près de la cathédrale, de l'autre côté du fleuve…", "Tu veux bien le chercher ?"],
		"steps": [
			{"k": "find", "obj": "moka", "o": "Retrouve Moka, le chat de Lisa, près de la cathédrale Kardéa"},
			{"k": "talk", "npc": "lisa", "o": "Rassure la petite Lisa : Moka va bien",
				"say": ["Moka est rentré tout seul en ronronnant ! Merci, merci !", "Plus tard, je serai une mage aussi forte que toi."]}],
		"xp": 70, "jw": 150},
	"s3": {"main": false, "t": "Une livraison pour la guilde", "g": "shopM", "req": [],
		"offer": ["Le barman de la guilde attend sa commande. Tu peux lui porter ce colis ?"], "give": {"colis": 1},
		"steps": [
			{"k": "talk", "npc": "barman", "o": "Porte le colis au barman, à côté de la guilde", "take": {"colis": 1},
				"say": ["Ah, mes fruits de Hargane ! Juste à temps pour les cocktails de ce soir.", "Dis merci à l'épicier de ma part. Et voilà pour toi."]}],
		"xp": 60, "jw": 180},
	"s4": {"main": false, "t": "Le carillon de minuit", "g": "vieil", "req": [],
		"offer": ["On raconte que les cloches de la cathédrale Kardéa sonnent toutes seules, la nuit.", "Va voir sur le parvis après la tombée de la nuit, et reviens me raconter."],
		"steps": [
			{"k": "go", "at": Vector2(-62.0, -52.0), "r": 14.0, "night": true, "o": "Rends-toi sur le parvis de la cathédrale, la nuit (après 21 h)",
				"say": ["(Les cloches sonnent doucement… alors que personne n'est dans le clocher.)"]},
			{"k": "talk", "npc": "vieil", "o": "Raconte au vieil homme ce que tu as entendu",
				"say": ["Alors c'est vrai ! Je le savais.", "Ma grand-mère disait que c'est l'esprit de la fondatrice qui veille sur la ville."]}],
		"xp": 110, "jw": 300},
	"s5": {"main": false, "t": "Le tour de Magnélia", "g": "coachM", "req": [],
		"offer": ["Un nouveau mage doit connaître sa ville ! Va voir le Grand Pont, le pont de bois, la cathédrale et la fontaine de la place."],
		"steps": [
			{"k": "visit", "places": ["grand_pont", "pont_bois", "cathedrale", "fontaine"], "o": "Visite le Grand Pont, le pont de bois, la cathédrale et la fontaine"},
			{"k": "talk", "npc": "coachM", "o": "Retourne voir le cocher, près du Grand Pont",
				"say": ["Alors, elle est belle, notre Magnélia ?", "Maintenant, tu ne te perdras plus."]}],
		"xp": 80, "jw": 200},
	"s6": {"main": false, "t": "La pêche du jour", "g": "pecheur", "req": [],
		"offer": ["Rien ne mord, aujourd'hui. Le fermier Gaspard, au sud, fabrique des appâts magiques…", "Tu irais lui en demander un pot ?"],
		"steps": [
			{"k": "talk", "npc": "gaspard", "o": "Demande un pot d'appâts au fermier Gaspard, au sud de la ville", "give": {"appat": 1},
				"say": ["Des appâts pour Marius ? Encore ! Il n'attrape jamais rien, celui-là.", "Tiens, et dis-lui de ne pas tout utiliser d'un coup."]},
			{"k": "talk", "npc": "pecheur", "o": "Rapporte les appâts au pêcheur Marius, sur le quai", "take": {"appat": 1},
				"say": ["Merveilleux ! Avec ça, le fleuve n'a qu'à bien se tenir.", "Si j'attrape quelque chose, je t'invite à dîner."]}],
		"xp": 90, "jw": 220},
}

const PLACES := {
	"grand_pont": {"n": "Grand Pont", "at": Vector2(22.8, 0.0), "r": 9.0},
	"pont_bois": {"n": "Pont de bois", "at": Vector2(-6.5, 80.0), "r": 8.0},
	"cathedrale": {"n": "Cathédrale Kardéa", "at": Vector2(-62.0, -52.0), "r": 14.0},
	"fontaine": {"n": "Fontaine de la place", "at": Vector2(102.0, -9.0), "r": 9.0},
}

var P: Partie
var hour_func: Callable

func fmt(t: String) -> String:
	return t.replace("{nom}", P.name if P else "Mage")

func done(id: String) -> bool:
	return P.q.has(id) and P.q[id].st == "done"

func active(id: String) -> bool:
	return P.q.has(id) and P.q[id].st == "on"

func available(id: String) -> bool:
	if P.q.has(id): return false
	for r in Q[id].req:
		if not done(r): return false
	return true

func actives() -> Array:
	var out := []
	for id in Q:
		if active(id): out.append(id)
	return out

func step(id: String) -> Dictionary:
	return Q[id].steps[int(P.q[id].s)]

func step_text(id: String) -> String:
	var s := step(id)
	var o: String = s.o
	if s.k == "collect": o += " (%d / %d)" % [mini(P.count(s.item), s.n), s.n]
	if s.k == "visit":
		var seen := 0
		for pl in s.places:
			if P.visited.has(id + ":" + pl): seen += 1
		o += " (%d / %d)" % [seen, s.places.size()]
	return o

func next_main() -> String:
	for id in Q:
		if Q[id].main and available(id): return id
	return ""

## « ! » doré, « ! » argenté, « ? » ou rien au-dessus d'un habitant
func marker_for(npc: String) -> String:
	for id in actives():
		var s := step(id)
		if s.k == "talk" and s.npc == npc and _talk_ready(id, s): return "?main" if Q[id].main else "?side"
	for id in Q:
		if Q[id].g == npc and available(id): return "!main" if Q[id].main else "!side"
	return ""

func _talk_ready(id: String, s: Dictionary) -> bool:
	if s.has("take"):
		for it in s.take:
			if P.count(it) < int(s.take[it]): return false
	return true

func accept(id: String):
	P.q[id] = {"st": "on", "s": 0, "n": 0}
	var d: Dictionary = Q[id]
	if d.has("give"):
		for it in d.give: P.add_item(it, int(d.give[it]))
	toast.emit(("Quête principale : " if d.main else "Nouvelle quête : ") + d.t, "quete")
	_auto(id)
	changed.emit()
	P.save()

## avance l'étape en cours ; renvoie les phrases à dire
func advance(id: String) -> Array:
	var s := step(id)
	var lines := []
	if s.has("take"):
		for it in s.take: P.add_item(it, -int(s.take[it]))
	if s.has("give"):
		for it in s.give: P.add_item(it, int(s.give[it]))
	if s.has("say"):
		for l in s.say: lines.append(fmt(l))
	P.q[id].s = int(P.q[id].s) + 1
	if int(P.q[id].s) >= (Q[id].steps as Array).size():
		_finish(id)
	else:
		_auto(id)
	changed.emit()
	P.save()
	return lines

func _finish(id: String):
	var d: Dictionary = Q[id]
	P.q[id].st = "done"
	P.jw += int(d.jw)
	if d.has("items"):
		for it in d.items: P.add_item(it, int(d.items[it]))
	var lv := P.gain_xp(int(d.xp))
	toast.emit("Quête terminée : %s  ·  +%d XP, +%d J" % [d.t, d.xp, d.jw], "finie")
	for l in lv: toast.emit(l, "niveau")

func _auto(id: String):
	# une étape de ramassage déjà remplie passe toute seule
	if not active(id): return
	var s := step(id)
	if s.k == "collect" and P.count(s.item) >= int(s.n):
		advance(id)

## appelé quand on ramasse un objet
func on_pickup(item: String):
	P.add_item(item, 1)
	toast.emit("+1 " + Partie.ITEMS[item].n, "objet")
	for id in actives():
		var s := step(id)
		if s.k == "collect" and s.item == item:
			if P.count(item) >= int(s.n): advance(id)
			else: changed.emit()
	P.save()

func on_found(obj: String) -> Array:
	for id in actives():
		var s := step(id)
		if s.k == "find" and s.obj == obj:
			return advance(id)
	return []

## suivi de la position du joueur : lieux à visiter, endroits à atteindre
func on_position(p: Vector3) -> Array:
	var out := []
	for id in actives():
		var s := step(id)
		if s.k == "go":
			if Vector2(p.x, p.z).distance_to(s.at) < s.r:
				var h: float = hour_func.call() if hour_func.is_valid() else 12.0
				if not s.get("night", false) or h >= 21.0 or h < 4.5:
					out.append(["Magnélia", advance(id)])
		elif s.k == "visit":
			for pl in s.places:
				var key: String = id + ":" + pl
				if not P.visited.has(key) and Vector2(p.x, p.z).distance_to(PLACES[pl].at) < PLACES[pl].r:
					P.visited[key] = true
					toast.emit("Lieu découvert : " + PLACES[pl].n, "objet")
					changed.emit()
					var all := true
					for pl2 in s.places:
						if not P.visited.has(id + ":" + pl2): all = false
					if all: advance(id)
	return out

## dialogue avec un habitant : renvoie {lines, choices}
func talk(npc: String) -> Dictionary:
	var d: Dictionary = NPCS[npc]
	for id in actives():
		var s := step(id)
		if s.k == "talk" and s.npc == npc:
			if _talk_ready(id, s):
				return {"lines": advance(id), "choices": []}
			else:
				var need := []
				for it in s.take: need.append("%d × %s" % [s.take[it], Partie.ITEMS[it].n])
				return {"lines": ["Il me faut encore : " + ", ".join(need) + "."], "choices": []}
	for id in Q:
		if Q[id].g == npc and available(id):
			var lines := []
			for l in Q[id].offer: lines.append(fmt(l))
			return {"lines": lines, "choices": [["Accepter la quête principale" if Q[id].main else "Accepter la mission", id], ["Plus tard", ""]]}
	for id in actives():
		if Q[id].g == npc:
			return {"lines": ["Tu t'en sors ? " + step_text(id) + "."], "choices": []}
	var arr: Array = d.say
	return {"lines": [fmt(arr[randi() % arr.size()])], "choices": []}

## objectif suivi : position à montrer à l'écran (ou null)
func tracked_target(npc_pos: Callable, pickups: Callable) -> Variant:
	var ids := actives()
	ids.sort_custom(func(a, b): return Q[a].main and not Q[b].main)
	for id in ids:
		var s := step(id)
		match s.k:
			"talk":
				return [npc_pos.call(s.npc), Q[id].t, step_text(id)]
			"collect":
				var p = pickups.call(s.item)
				if p != null: return [p, Q[id].t, step_text(id)]
			"find":
				var p2 = pickups.call(s.obj)
				if p2 != null: return [p2, Q[id].t, step_text(id)]
			"go":
				return [Vector3(s.at.x, 0, s.at.y), Q[id].t, step_text(id)]
			"visit":
				for pl in s.places:
					if not P.visited.has(id + ":" + pl):
						var a: Vector2 = PLACES[pl].at
						return [Vector3(a.x, 0, a.y), Q[id].t, step_text(id)]
	var nm := next_main()
	if nm != "":
		return [npc_pos.call(Q[nm].g), Q[nm].t, "Parle à %s (« ! » doré)" % NPCS[Q[nm].g].n]
	return null
