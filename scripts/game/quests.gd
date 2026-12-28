class_name Quests extends Node
## Quêtes de Magnélia (principale et secondaires) et leur déroulement.

signal toast(text: String, kind: String)
signal changed

## répliques des habitants de Magnélia (les autres parlent selon leur métier, voir Folk)
const LINES := {
	"recept": ["Bienvenue à la guilde Drakaina Tail ! Le tableau des missions est juste à l'intérieur.", "Le doyen Albéric est à côté de moi, si tu le cherches."],
	"doyen": ["Le maître est au Conseil de la magie. En attendant, c'est moi qui veille sur la guilde.", "Une guilde, c'est une famille. N'oublie jamais ça."],
	"barman": ["Un jus de fruit ? La maison offre la première tournée aux nouveaux.", "La dernière fois que deux mages se sont disputés ici, il a fallu refaire le toit."],
	"shopM": ["Potions, éthers, plumes de phénix… Tout ce qu'il faut pour une mission !", "Les mages de la guilde sont mes meilleurs clients. Et les plus bruyants."],
	"gearM": ["Une bonne tenue, ça peut te sauver la vie. Reviens me voir quand tu auras des joyaux à dépenser."],
	"ambulante": ["Des tissus de Hargane, des épices d'Onibra… Je parcours tout le royaume !", "On dit que la cathédrale Kardéa sonne toute seule les soirs de pleine lune."],
	"cuisine": ["Ma soupe aux herbes est la meilleure de Magnélia. Demande à n'importe qui !"],
	"lisa": ["Quand je serai grande, je serai une mage de Drakaina Tail !", "Tu sais faire de la magie ? Montre-moi !"],
	"coachM": ["Mes chevaux t'emmènent dans toutes les villes du royaume, pour quelques joyaux."],
	"bucheron": ["La forêt de l'Est est belle, mais depuis quelque temps, elle est trop silencieuse."],
	"gaspard": ["Les champs autour de Magnélia donnent les meilleures pommes de terre du royaume."],
	"pecheurLac": ["Le lac est généreux, ce matin. Enfin… pour les autres pêcheurs."],
	"ecurie_magnolia": ["Ton cheval est le plus brave de l'écurie. Prends-en soin !"],
}

const Q := {
	"m1": {"main": true, "ch": 1, "t": "Premiers pas", "g": "recept", "req": [],
		"offer": ["Bienvenue à Drakaina Tail, {nom} ! Ici, on apprend en partant en mission.", "Avant tout, va te présenter au doyen Albéric. Il est juste à côté de moi, devant la guilde."],
		"steps": [{"k": "talk", "npc": "doyen", "o": "Présente-toi au doyen Albéric, devant la guilde",
			"say": ["Ah, te voilà, {nom}. Bienvenue dans la famille.", "Écoute bien : des lacrimas sacrées disparaissent dans tout Fiora.", "Les voleurs laissent derrière eux un emblème noir : une lune barrée. Une guilde clandestine, l'Ombre de Minuit, serait derrière tout ça."]}],
		"xp": 80, "jw": 200, "items": {"potion": 3}},
	"m2": {"main": true, "ch": 1, "t": "L'emblème noir", "g": "doyen", "req": ["m1"],
		"offer": ["Le bûcheron Bran a vu cet emblème dans la forêt de l'Est.", "Il est sur la place, côté est. Va le voir."],
		"steps": [
			{"k": "talk", "npc": "bucheron", "o": "Rejoins le bûcheron Bran, à l'est de la place de Magnélia",
				"say": ["Un mage de la guilde ? Enfin !", "Hier soir, un homme en noir a brisé un cristal dans la forêt de l'Est, à l'est de la ville.", "Les éclats brillent encore entre les arbres. Ramasse-les, je n'ose pas y toucher."]},
			{"k": "collect", "item": "eclat_noir", "n": 3, "o": "Ramasse 3 éclats de cristal noir dans la forêt de l'Est"},
			{"k": "talk", "npc": "bucheron", "o": "Rapporte les éclats au bûcheron Bran",
				"say": ["C'est bien ça : la lune barrée est gravée sur chaque éclat.", "Apporte-les au doyen. Il saura quoi en faire."]},
			{"k": "talk", "npc": "doyen", "o": "Remets les éclats au doyen Albéric", "take": {"eclat_noir": 3},
				"say": ["Ces éclats… ils transforment les lacrimas volées en catalyseurs.", "Tu as fait du bon travail, {nom}. L'Ombre de Minuit ne nous échappera pas.", "Repose-toi un peu. La suite de l'enquête t'attend : le port de Hargane, à l'ouest."]}],
		"xp": 260, "jw": 600, "items": {"potion": 2, "ether": 2}},
	"s1": {"main": false, "t": "Les herbes de Margot", "g": "cuisine", "req": [],
		"offer": ["Ma soupe manque d'herbes aromatiques… Il en pousse sur les rives du lac, au sud-est de la ville.", "Tu m'en rapportes cinq ? Je te paierai, promis !"],
		"steps": [
			{"k": "collect", "item": "herbe", "n": 5, "o": "Cueille 5 herbes aromatiques sur les rives du lac, au sud-est de Magnélia"},
			{"k": "talk", "npc": "cuisine", "o": "Rapporte les herbes à la cuisinière Margot", "take": {"herbe": 5},
				"say": ["Elles sentent divinement bon ! Ce soir, toute la guilde mangera de la soupe.", "Tiens, pour ta peine."]}],
		"xp": 90, "jw": 250},
	"s2": {"main": false, "t": "Le chat de Lisa", "g": "lisa", "req": [],
		"offer": ["Mon chat Moka a disparu ! Il adore se cacher près de la cathédrale Kardéa…", "Tu veux bien le chercher ?"],
		"steps": [
			{"k": "find", "obj": "moka", "o": "Retrouve Moka, le chat de Lisa, près de la cathédrale Kardéa"},
			{"k": "talk", "npc": "lisa", "o": "Rassure la petite Lisa : Moka va bien",
				"say": ["Moka est rentré tout seul en ronronnant ! Merci, merci !", "Plus tard, je serai une mage aussi forte que toi."]}],
		"xp": 70, "jw": 150},
	"s3": {"main": false, "t": "Une livraison pour la guilde", "g": "shopM", "req": [],
		"offer": ["Le barman de la guilde attend sa commande. Tu peux lui porter ce colis ?"], "give": {"colis": 1},
		"steps": [
			{"k": "talk", "npc": "barman", "o": "Porte le colis au barman, devant la guilde", "take": {"colis": 1},
				"say": ["Ah, mes fruits de Hargane ! Juste à temps pour les cocktails de ce soir.", "Dis merci à l'épicier de ma part. Et voilà pour toi."]}],
		"xp": 60, "jw": 180},
	"s4": {"main": false, "t": "Le carillon de minuit", "g": "p2", "req": [],
		"offer": ["On raconte que les cloches de la cathédrale Kardéa sonnent toutes seules, la nuit.", "Va voir devant la cathédrale après la tombée de la nuit, et reviens me raconter."],
		"steps": [
			{"k": "go", "at": Vector2(-1250.0, -14.0), "r": 16.0, "night": true, "o": "Rends-toi devant la cathédrale Kardéa, la nuit (après 21 h)",
				"say": ["(Les cloches sonnent doucement… alors que personne n'est dans le clocher.)"]},
			{"k": "talk", "npc": "p2", "o": "Raconte au vieil homme ce que tu as entendu",
				"say": ["Alors c'est vrai ! Je le savais.", "Ma grand-mère disait que c'est l'esprit de la fondatrice qui veille sur la ville."]}],
		"xp": 110, "jw": 300},
	"s5": {"main": false, "t": "Le tour de Magnélia", "g": "coachM", "req": [],
		"offer": ["Un nouveau mage doit connaître sa ville ! Va voir le quai des Fraises, le canal, la cathédrale et le marché de la place."],
		"steps": [
			{"k": "visit", "places": ["quai", "canal", "cathedrale", "marche"], "o": "Visite le quai des Fraises, le canal, la cathédrale et le marché"},
			{"k": "talk", "npc": "coachM", "o": "Retourne voir le cocher, à l'ouest de la place",
				"say": ["Alors, elle est belle, notre Magnélia ?", "Maintenant, tu ne te perdras plus."]}],
		"xp": 80, "jw": 200},
	"s6": {"main": false, "t": "La pêche du jour", "g": "pecheurLac", "req": [],
		"offer": ["Rien ne mord, aujourd'hui. Le fermier Gaspard, à Magnélia, fabrique des appâts magiques…", "Tu irais lui en demander un pot ?"],
		"steps": [
			{"k": "talk", "npc": "gaspard", "o": "Demande un pot d'appâts au fermier Gaspard, sur la place de Magnélia", "give": {"appat": 1},
				"say": ["Des appâts pour le pêcheur du lac ? Encore ! Il n'attrape jamais rien, celui-là.", "Tiens, et dis-lui de ne pas tout utiliser d'un coup."]},
			{"k": "talk", "npc": "pecheurLac", "o": "Rapporte les appâts au pêcheur, au bord du lac", "take": {"appat": 1},
				"say": ["Merveilleux ! Avec ça, le lac n'a qu'à bien se tenir.", "Si j'attrape quelque chose, je t'invite à dîner."]}],
		"xp": 90, "jw": 220},
}

const PLACES := {
	"quai": {"n": "Quai des Fraises", "at": Vector2(-1310.0, -10.0), "r": 10.0},
	"canal": {"n": "Canal de Magnélia", "at": Vector2(-1324.0, 20.0), "r": 10.0},
	"cathedrale": {"n": "Cathédrale Kardéa", "at": Vector2(-1250.0, -14.0), "r": 15.0},
	"marche": {"n": "Marché de la place", "at": Vector2(-1280.0, 4.0), "r": 12.0},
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
func npc_name(id: String) -> String:
	return Folk.name_of(id)

func talk(npc: String, default_lines: Array) -> Dictionary:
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
	var arr: Array = LINES.get(npc, default_lines)
	if arr.is_empty(): arr = ["Bonne journée !"]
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
		return [npc_pos.call(Q[nm].g), Q[nm].t, "Parle à %s (« ! » doré)" % npc_name(Q[nm].g)]
	return null
