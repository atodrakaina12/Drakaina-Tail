class_name Social extends Node
## Amis (demandes Pseudo#1234), discussions (général, messages privés, groupes de discussion),
## groupe de jeu (invitations, chef, expulsion) et amis visibles dans le monde.
## Même protocole que la 1.5.0 et la 2.2.1 (Supabase Realtime) : on discute et on joue en groupe entre versions ;
## dans le monde, on ne voit que les joueurs de la Refonte (positions envoyées sous « rhi » et « rpos »).

signal changed                 # amis, demandes, groupes de discussion
signal chat_changed(chan: String)
signal party_changed
signal invited(from_id: String)
signal note(text: String, kind: String)

const MAX_PARTY := 6
var C: Compte
var ws: WebSocketPeer
var ws_open := false
var ref := 0
var joins := {}               # topic -> {cfg, ok, jr, kind, id}
var retry := 0
var retry_t := -1.0
var hb_t := 0.0
var started := false
var prof := {}                # id -> profil
var friends := []             # [{f, p}]
var req_in := []
var req_out := []
var groups := []
var msgs := {}                # canal -> [messages]
var unread := {}
var last_id := 0
var ghosts := {}              # id -> {x, y, z, r, t, m, lv, look, room, hp, mp, nm, bub, bub_t}
var party := {"leader": "", "members": []}
var invites_sent := {}
var invites_got := {}
var my_t := ""
var last := {}
var last_send := 0.0
var hi_t := -100.0
var poll_t := 0.0
var beat_t := 0.0
var tok_t := 0.0
var open_chan := ""           # discussion affichée (pas de « non lu » dessus)
var me_info: Callable         # -> {x, y, z, r, m, lv, hp, mp, nm, look}

func _ready():
	add_to_group("social")

func now() -> float:
	return Time.get_unix_time_from_system()

func me() -> String:
	return C.uid() if C else ""

static func name_of(p) -> String:
	if not p is Dictionary or p.is_empty(): return "Mage"
	return "%s#%s" % [p.get("pseudo", "?"), Compte._tag(p)]

func dm_chan(id: String) -> String:
	var a := me()
	return "dm:" + (a + ":" + id if a < id else id + ":" + a)

func is_online(p: Dictionary) -> bool:
	var id := str(p.get("id", ""))
	if ghosts.has(id) and now() - float(ghosts[id].t) < 15.0: return true
	var ls = p.get("last_seen", null)
	if ls is String and ls != "":
		var t := Time.get_unix_time_from_datetime_string(str(ls).substr(0, 19))
		return now() - t < 180.0
	return false

## ---------- démarrage ----------
func start() -> void:
	if started or C == null or not C.logged() or C.offline: return
	started = true
	_connect()
	my_t = "realtime:drk-p-" + me()
	join(my_t, {}, "me", me())
	join("realtime:drk-chat", {"postgres_changes": [{"event": "INSERT", "schema": "public", "table": "messages"}]}, "chat", "")
	await load_friends()
	await load_groups()
	await poll()
	var r = await C.req("GET", "/rest/v1/friendships?select=id&status=eq.attente&addressee=eq." + me())
	if r.ok and r.data is Array and (r.data as Array).size() > 0:
		var n: int = (r.data as Array).size()
		note.emit("%d demande%s d'ami en attente (menu → Amis)" % [n, "s" if n > 1 else ""], "gold")

func stop() -> void:
	if not started: return
	if my_t != "": bc(my_t, "bye", {})
	started = false
	for t in joins.keys(): leave(t)
	joins.clear()
	if ws: ws.close(); ws = null
	ws_open = false
	friends = []; req_in = []; req_out = []; groups = []; msgs = {}; unread = {}; ghosts = {}
	party = {"leader": "", "members": []}
	changed.emit(); party_changed.emit()

## ---------- temps réel (protocole Phoenix) ----------
func _connect() -> void:
	if not started: return
	ws = WebSocketPeer.new()
	var url = Compte.URL.replace("https://", "wss://") + "/realtime/v1/websocket?apikey=" + Compte.KEY.uri_encode() + "&vsn=1.0.0"
	if ws.connect_to_url(url) != OK:
		ws = null; _retry()

func _retry() -> void:
	retry_t = minf(30.0, 1.5 * pow(2.0, retry)); retry += 1

func _send(topic: String, event: String, payload: Dictionary, jr = null, r := "") -> String:
	if ws == null or not ws_open: return ""
	if r == "": ref += 1; r = str(ref)
	ws.send_text(JSON.stringify({"topic": topic, "event": event, "payload": payload, "ref": r, "join_ref": jr}))
	return r

func join(topic: String, cfg: Dictionary, kind: String, id: String) -> void:
	if joins.has(topic): return
	joins[topic] = {"cfg": cfg, "ok": false, "jr": "", "kind": kind, "id": id}
	_join_send(topic)

func _join_send(topic: String) -> void:
	var j: Dictionary = joins.get(topic, {})
	if j.is_empty() or not ws_open: return
	ref += 1; var r := str(ref); j.jr = r
	var cfg := {"broadcast": {"ack": false, "self": false}, "presence": {"key": ""}, "postgres_changes": [], "private": false}
	cfg.merge(j.cfg, true)
	_send(topic, "phx_join", {"config": cfg, "access_token": C.s.get("access_token", "")}, r, r)

func leave(topic: String) -> void:
	var j: Dictionary = joins.get(topic, {})
	if j.is_empty(): return
	_send(topic, "phx_leave", {}, j.jr)
	joins.erase(topic)

func bc(topic: String, event: String, payload: Dictionary) -> bool:
	var j: Dictionary = joins.get(topic, {})
	if j.is_empty() or not j.ok: return false
	return _send(topic, "broadcast", {"type": "broadcast", "event": event, "payload": payload}, j.jr) != ""

func _process(delta: float) -> void:
	if not started: return
	if ws == null:
		if retry_t >= 0.0:
			retry_t -= delta
			if retry_t < 0.0: _connect()
	else:
		ws.poll()
		var stt := ws.get_ready_state()
		if stt == WebSocketPeer.STATE_OPEN:
			if not ws_open:
				ws_open = true; retry = 0; hb_t = 0.0
				for t in joins: _join_send(t)
			while ws.get_available_packet_count() > 0:
				var m = JSON.parse_string(ws.get_packet().get_string_from_utf8())
				if m is Dictionary: _on_msg(m)
			hb_t += delta
			if hb_t > 25.0:
				hb_t = 0.0; _send("phoenix", "heartbeat", {})
			tok_t += delta
			if tok_t > 600.0:
				tok_t = 0.0
				_refresh_tokens()
		elif stt == WebSocketPeer.STATE_CLOSED:
			ws = null; ws_open = false
			for t in joins: joins[t].ok = false
			_retry()
	# messages manqués si le temps réel est coupé
	poll_t += delta
	var live: bool = joins.has("realtime:drk-chat") and joins["realtime:drk-chat"].ok
	if poll_t > (60.0 if live else 8.0):
		poll_t = 0.0; poll()
	beat_t += delta
	if beat_t > 60.0:
		beat_t = 0.0
		var lv := 1
		if me_info.is_valid(): lv = int(me_info.call().get("lv", 1))
		C.heartbeat(lv)
		load_friends()
	_send_pos(false)

func _on_msg(m: Dictionary) -> void:
	var topic := str(m.get("topic", ""))
	var j: Dictionary = joins.get(topic, {})
	if j.is_empty(): return
	var ev := str(m.get("event", ""))
	var pl = m.get("payload", {})
	if ev == "phx_reply" and str(m.get("ref", "")) == str(j.jr):
		j.ok = pl is Dictionary and pl.get("status", "") == "ok"
		if j.ok and j.kind == "me": _send_pos(true)
		return
	if ev == "broadcast" and pl is Dictionary:
		var e := str(pl.get("event", "")); var d = pl.get("payload", {})
		if not d is Dictionary: d = {}
		if j.kind == "me":
			if e.begins_with("p") and e != "pos": _party_on(e, d, str(d.get("from", "")))
		elif j.kind == "ami":
			if e.begins_with("p") and e != "pos": _party_on(e, d, j.id)
			else: _ghost(j.id, e, d)
	elif ev == "postgres_changes" and pl is Dictionary and j.kind == "chat":
		var data = pl.get("data", {})
		if data is Dictionary:
			var rec = data.get("record", data.get("new", null))
			if rec is Dictionary: _ingest(rec, true)
	elif ev == "phx_error" or ev == "phx_close":
		j.ok = false
		get_tree().create_timer(4.0).timeout.connect(_rejoin.bind(topic))

func _rejoin(topic: String) -> void:
	if joins.has(topic): _join_send(topic)

func _refresh_tokens() -> void:
	await C.fresh()
	for t in joins:
		if joins[t].ok: _send(t, "access_token", {"access_token": C.s.get("access_token", "")}, joins[t].jr)

## ---------- profils et amis ----------
func profiles(ids: Array) -> void:
	var need := []
	for i in ids:
		if i is String and i != "" and not prof.has(i) and not need.has(i): need.append(i)
	var k := 0
	while k < need.size():
		var part := need.slice(k, k + 60)
		var r = await C.req("GET", "/rest/v1/profiles?select=id,pseudo,tag,hero,lvl,tower,last_seen,look&id=in.(" + ",".join(part) + ")")
		if r.ok and r.data is Array:
			for p in r.data: prof[str(p.id)] = p
		k += 60

func load_friends() -> void:
	if not C.logged(): return
	var r = await C.req("GET", "/rest/v1/friendships?select=id,requester,addressee,status,created_at&order=created_at.desc")
	if not r.ok or not r.data is Array: return
	var mid := me(); var ids := []
	for f in r.data: ids.append(str(f.addressee) if str(f.requester) == mid else str(f.requester))
	for i in ids: prof.erase(i)        # dernières nouvelles (en ligne, niveau)
	await profiles(ids)
	friends = []; req_in = []; req_out = []
	for f in r.data:
		var oid := str(f.addressee) if str(f.requester) == mid else str(f.requester)
		var e := {"f": f, "p": prof.get(oid, {"id": oid, "pseudo": "?"})}
		if f.status == "ami": friends.append(e)
		elif str(f.requester) == mid: req_out.append(e)
		else: req_in.append(e)
	_watch()
	changed.emit()

func _watch() -> void:
	var keep := {}
	for e in friends:
		var id := str(e.p.get("id", ""))
		if id == "": continue
		keep["realtime:drk-p-" + id] = true
		join("realtime:drk-p-" + id, {}, "ami", id)
	for id in party.members:
		if id != me():
			keep["realtime:drk-p-" + id] = true
			join("realtime:drk-p-" + id, {}, "ami", id)
	for t in joins.keys():
		if str(t).begins_with("realtime:drk-p-") and t != my_t and not keep.has(t): leave(t)

func add_friend(q: String) -> String:
	q = q.strip_edges()
	var re := RegEx.create_from_string("^(.{3,16})#(\\d{4})$")
	var m := re.search(q)
	if m == null: return "Écris le pseudo complet avec son numéro, par exemple Lyra#4821."
	var ps := m.get_string(1); var tg := int(m.get_string(2))
	if not C.prof.is_empty() and ps.to_lower() == str(C.prof.get("pseudo", "")).to_lower() and tg == int(C.prof.get("tag", -1)):
		return "C'est ton propre pseudo !"
	var esc := ""
	for ch in ps:
		if ch in ["\\", "_", "%", "*"]: esc += "\\"
		esc += ch
	var r = await C.req("GET", "/rest/v1/profiles?select=id,pseudo,tag&pseudo=ilike." + esc.uri_encode() + "&tag=eq." + str(tg) + "&limit=1")
	if not r.ok: return r.msg
	if not r.data is Array or (r.data as Array).is_empty(): return "Aucun joueur ne s'appelle « %s »." % q
	var w = await C.req("POST", "/rest/v1/friendships", {"requester": me(), "addressee": r.data[0].id}, {"Prefer": "return=minimal"})
	if not w.ok:
		if w.code == 409: return "Vous êtes déjà amis, ou une demande est déjà en cours."
		return w.msg
	note.emit("Demande d'ami envoyée à " + str(r.data[0].pseudo), "gold")
	await load_friends()
	return ""

func accept(fid) -> void:
	var r = await C.req("PATCH", "/rest/v1/friendships?id=eq." + str(fid), {"status": "ami"}, {"Prefer": "return=minimal"})
	if r.ok: note.emit("Nouvel ami !", "gold")
	else: note.emit(r.msg, "")
	await load_friends()

func remove(fid) -> void:
	var r = await C.req("DELETE", "/rest/v1/friendships?id=eq." + str(fid))
	if not r.ok: note.emit(r.msg, "")
	await load_friends()

## ---------- discussions ----------
func history(chan: String) -> void:
	var r = await C.req("GET", "/rest/v1/messages?select=id,chan,sender,body,created_at&chan=eq." + chan.uri_encode() + "&order=id.desc&limit=60")
	if not r.ok or not r.data is Array: return
	var L: Array = r.data; L.reverse()
	var ids := []
	for m in L: ids.append(str(m.sender)); last_id = maxi(last_id, int(m.id))
	await profiles(ids)
	msgs[chan] = L
	chat_changed.emit(chan)

func send_msg(chan: String, body: String) -> void:
	body = body.strip_edges().substr(0, 300)
	if body == "": return
	var r = await C.req("POST", "/rest/v1/messages", {"chan": chan, "body": body}, {"Prefer": "return=representation"})
	if r.ok and r.data is Array and (r.data as Array).size() > 0: _ingest(r.data[0], false)
	elif not r.ok: note.emit(r.msg, "")

func poll() -> void:
	if not C.logged() or C.offline: return
	if last_id == 0:
		var r = await C.req("GET", "/rest/v1/messages?select=id&order=id.desc&limit=1")
		if r.ok and r.data is Array and (r.data as Array).size() > 0: last_id = int(r.data[0].id)
		return
	var r2 = await C.req("GET", "/rest/v1/messages?select=id,chan,sender,body,created_at&id=gt." + str(last_id) + "&order=id.asc&limit=80")
	if r2.ok and r2.data is Array:
		for m in r2.data: _ingest(m, true)

func _ingest(m: Dictionary, live: bool) -> void:
	if not m.has("id") or not m.has("chan"): return
	var chan := str(m.chan)
	var L: Array = msgs.get(chan, [])
	for x in L:
		if int(x.id) == int(m.id): return
	last_id = maxi(last_id, int(m.id))
	if msgs.has(chan):
		L.append(m)
		if L.size() > 200: L.pop_front()
	var mine := str(m.sender) == me()
	if not mine and open_chan != chan: unread[chan] = int(unread.get(chan, 0)) + 1
	if live:
		var g = ghosts.get(str(m.sender), null)
		if g != null and (chan == "general" or chan.begins_with("dm:")):
			g.bub = str(m.body); g.bub_t = now()
		if not mine and chan.begins_with("dm:") and open_chan != chan:
			await profiles([str(m.sender)])
			note.emit("💬 %s : %s" % [name_of(prof.get(str(m.sender), {})), str(m.body).substr(0, 60)], "gold")
	await profiles([str(m.sender)])
	chat_changed.emit(chan)

func load_groups() -> void:
	var r = await C.req("GET", "/rest/v1/chat_groups?select=id,name,owner,group_members(user_id)&order=id.asc")
	if not r.ok or not r.data is Array: return
	groups = r.data
	var ids := []
	for g in groups:
		for mm in g.get("group_members", []): ids.append(str(mm.user_id))
	await profiles(ids)
	changed.emit()

func create_group(n: String) -> void:
	n = n.strip_edges().substr(0, 40)
	if n == "": return
	var r = await C.req("POST", "/rest/v1/chat_groups", {"name": n, "owner": me()}, {"Prefer": "return=minimal"})
	if not r.ok: note.emit(r.msg, "")
	await load_groups()

func group_add(gid, uid: String) -> void:
	var r = await C.req("POST", "/rest/v1/group_members", {"group_id": int(gid), "user_id": uid}, {"Prefer": "return=minimal"})
	if not r.ok: note.emit(r.msg, "")
	await load_groups()

func leave_group(g: Dictionary) -> void:
	var r: Dictionary
	if str(g.get("owner", "")) == me(): r = await C.req("DELETE", "/rest/v1/chat_groups?id=eq." + str(g.id))
	else: r = await C.req("DELETE", "/rest/v1/group_members?group_id=eq." + str(g.id) + "&user_id=eq." + me())
	if not r.ok: note.emit(r.msg, "")
	await load_groups()

func unread_total() -> int:
	var n := 0
	for k in unread: n += int(unread[k])
	return n + req_in.size()

## ---------- amis visibles dans le monde ----------
func _ghost(id: String, ev: String, d: Dictionary) -> void:
	var g = ghosts.get(id, null)
	if g == null:
		g = {"x": float(d.get("x", 0.0)), "y": float(d.get("y", 0.0)), "z": float(d.get("z", 0.0)), "r": float(d.get("r", 0.0)), "t": 0.0, "m": false}
		ghosts[id] = g
	if ev == "hi" or ev == "pos":
		# un joueur de la 1.5 ou de la 2.2.1 : en ligne, mais pas dans le même monde
		g.t = now(); g.monde = "autre"
		if ev == "hi" and not g.get("greeted", false):
			g.greeted = true
			note.emit("🟢 %s est en ligne" % name_of(prof.get(id, {})), "gold")
	elif ev == "rhi" or ev == "rpos":
		g.monde = "refonte"
		if d.has("look") and d.look is Dictionary: g.look = d.look
		if d.has("x"):
			g.x = float(d.x); g.z = float(d.get("z", 0.0)); g.y = float(d.get("y", 0.0)); g.r = float(d.get("r", 0.0))
			g.m = int(d.get("m", 0)) == 1; g.room = str(d.get("room", "")); g.t = now(); g.lv = int(d.get("lv", 1))
			if d.has("hp"): g.hp = d.hp
			if d.has("mp"): g.mp = d.mp
			if d.has("nm"): g.nm = str(d.nm)
		if ev == "rhi" and not g.get("greeted", false):
			g.greeted = true
			note.emit("🟢 %s est en ligne" % name_of(prof.get(id, {})), "gold")
	elif ev == "bye":
		g.t = 0.0

func _send_pos(force: bool) -> void:
	if my_t == "" or not me_info.is_valid(): return
	var t := now()
	var info: Dictionary = me_info.call()
	if info.is_empty(): return
	var d := {"x": snappedf(float(info.x), 0.01), "z": snappedf(float(info.z), 0.01), "y": snappedf(float(info.y), 0.01),
		"r": snappedf(float(info.r), 0.01), "m": 1 if info.get("m", false) else 0, "room": str(info.get("room", "")), "lv": int(info.get("lv", 1)),
		"hp": info.get("hp", [0, 0]), "mp": info.get("mp", [0, 0]), "nm": str(info.get("nm", ""))}
	var moved: bool = last.is_empty() or absf(float(last.x) - d.x) > 0.08 or absf(float(last.z) - d.z) > 0.08 or absf(float(last.r) - d.r) > 0.1 or int(last.m) != d.m
	if not force and not moved and t - last_send < 4.0: return
	if not force and t - last_send < 0.22: return
	var hi := force or t - hi_t > 20.0
	if hi:
		d["look"] = info.get("look", {}); hi_t = t
	if bc(my_t, "rhi" if hi else "rpos", d):
		last_send = t; last = d

## ---------- groupe de jeu ----------
func in_party() -> bool:
	return (party.members as Array).size() > 1

func is_leader() -> bool:
	return party.leader == me()

func _psend(to: String, ev: String, d := {}) -> bool:
	var p := {"to": to, "from": me()}
	p.merge(d, true)
	return bc("realtime:drk-p-" + to, ev, p)

func _pstate() -> void:
	if not is_leader(): return
	bc(my_t, "pstate", {"to": "*", "leader": party.leader, "members": (party.members as Array).duplicate()})

func _pset(leader: String, members: Array) -> void:
	party = {"leader": leader if members.size() > 1 else "", "members": members.duplicate() if members.size() > 1 else []}
	await profiles(party.members)
	_watch()
	party_changed.emit()

func invite(id: String) -> void:
	if (party.members as Array).size() >= MAX_PARTY: note.emit("Le groupe est complet (6 joueurs).", ""); return
	if in_party() and not is_leader(): note.emit("Seul le chef du groupe peut inviter.", ""); return
	if not in_party(): party = {"leader": me(), "members": [me()]}
	invites_sent[id] = now()
	if _psend(id, "pinv", {"leader": party.leader, "members": party.members}):
		note.emit("Invitation envoyée à " + name_of(prof.get(id, {})), "gold")
	else:
		note.emit("Ton ami n'est pas joignable pour le moment.", "")

func answer_invite(from: String, yes: bool) -> void:
	invites_got.erase(from)
	if yes:
		_psend(from, "pacc")
		note.emit("Tu rejoins le groupe de " + name_of(prof.get(from, {})), "gold")

func kick(id: String) -> void:
	if not is_leader() or id == me(): return
	var mem: Array = party.members
	mem.erase(id)
	_psend(id, "pkick")
	_pstate()
	if mem.size() < 2: _pset("", [])
	note.emit(name_of(prof.get(id, {})) + " a été expulsé du groupe.", "")
	party_changed.emit()

func promote(id: String) -> void:
	if not is_leader() or not (party.members as Array).has(id): return
	party.leader = id
	bc(my_t, "pstate", {"to": "*", "leader": id, "members": (party.members as Array).duplicate()})
	_psend(id, "plead", {"members": (party.members as Array).duplicate()})
	note.emit(name_of(prof.get(id, {})) + " est maintenant chef du groupe.", "")
	party_changed.emit()

func leave_party() -> void:
	if not in_party(): return
	var mid := me()
	if is_leader():
		var rest := (party.members as Array).filter(func(m): return m != mid)
		if rest.size() >= 2:
			bc(my_t, "pstate", {"to": "*", "leader": mid, "members": (party.members as Array).duplicate()})
			_psend(rest[0], "plead", {"members": rest})
		elif rest.size() == 1:
			_psend(rest[0], "pkick", {"soft": 1})
	else:
		_psend(party.leader, "pleave")
	_pset("", [])
	note.emit("Tu as quitté le groupe.", "")

## « Rejoindre » un ami : on va à côté de lui et on entre dans son groupe
func join_friend(id: String) -> Variant:
	var g = ghosts.get(id, null)
	if g == null or now() - float(g.t) > 15.0:
		note.emit("Ton ami n'est pas visible pour le moment.", ""); return null
	if str(g.get("monde", "")) != "refonte":
		note.emit("Ton ami joue à une autre version du jeu : vous pouvez discuter et faire groupe, mais pas vous rejoindre.", ""); return null
	if str(g.get("room", "")) != "":
		note.emit("Ton ami est dans un donjon : attends qu'il ressorte.", ""); return null
	if not (party.members as Array).has(id):
		if in_party() and not is_leader(): leave_party()
		_psend(id, "pjoin")
	return Vector3(float(g.x) + 1.6, float(g.y), float(g.z) + 1.2)

func _is_friend(id: String) -> bool:
	for e in friends:
		if str(e.p.get("id", "")) == id: return true
	return false

func _party_on(ev: String, d: Dictionary, via: String) -> void:
	var mid := me()
	var to := str(d.get("to", ""))
	if to != mid and to != "*": return
	var from := str(d.get("from", via))
	if from == "": from = via
	match ev:
		"pinv":
			if in_party() and party.leader != from: _psend(from, "pbusy"); return
			invites_got[from] = now()
			await profiles([from])
			invited.emit(from)
		"pacc", "pjoin":
			if not (is_leader() or not in_party()): _psend(from, "pnot", {"leader": party.leader}); return
			if ev == "pjoin" and not _is_friend(from) and not (party.members as Array).has(from): return
			if ev == "pacc" and not invites_sent.has(from) and not is_leader(): return
			if not in_party(): party = {"leader": mid, "members": [mid]}
			if (party.members as Array).size() >= MAX_PARTY: _psend(from, "pfull"); return
			if not (party.members as Array).has(from): (party.members as Array).append(from)
			await _pset(party.leader, party.members)
			_pstate()
			note.emit("👥 %s a rejoint ton groupe. Tu es le chef : tu peux l'expulser depuis le Social (O)." % name_of(prof.get(from, {})), "gold")
		"pstate":
			var mem = d.get("members", [])
			if not mem is Array or not (mem as Array).has(mid):
				if in_party() and party.leader == from and from != mid:
					_pset("", [])
					note.emit("Tu n'es plus dans le groupe.", "")
				return
			_pset(str(d.get("leader", "")), mem)
		"plead":
			var mem2 = d.get("members", [])
			if mem2 is Array and (mem2 as Array).has(mid):
				await _pset(mid, mem2)
				_pstate()
				note.emit("👑 Tu es maintenant chef du groupe.", "gold")
		"pkick":
			if party.leader == from or not in_party():
				_pset("", [])
				note.emit("Le groupe a été dissous." if d.has("soft") else "Tu as été retiré du groupe.", "")
		"pleave":
			if is_leader():
				var mem3: Array = party.members
				mem3.erase(from)
				if mem3.size() < 2:
					_pset("", [])
				else:
					_pset(party.leader, mem3)
					_pstate()
				note.emit(name_of(prof.get(from, {})) + " a quitté le groupe.", "")
		"pbusy": note.emit(name_of(prof.get(from, {})) + " est déjà dans un autre groupe.", "")
		"pfull": note.emit("Ce groupe est complet.", "")
		"pnot": note.emit("Ce joueur n'est pas le chef de son groupe.", "")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and started and my_t != "":
		bc(my_t, "bye", {})
