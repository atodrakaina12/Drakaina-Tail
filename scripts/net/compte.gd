class_name Compte extends Node
## Comptes Drakaina Tail : mêmes comptes et même serveur que la 1.5.0 (Supabase).
## Connexion, inscription (pseudo + e-mail), mot de passe oublié, profil Pseudo#1234,
## sauvegarde en ligne : la partie de la Refonte est rangée dans data.refonte, à côté de celles de la 1.5.0 et de la 2.2.1
## (data.g2), sans les écraser.
## Seule la clé publique est utilisée ici : jamais de clé secrète dans le jeu.

const URL := "https://xvvfemiwgiwrpyxyacls.supabase.co"
const KEY := "sb_publishable_OfKqOmim3SVc2cVmKsIvqg_Koq2zDaY"
const SITE := "https://atodrakaina12.github.io/Drakaina-Tail/"
const SESS := "user://compte.json"
const PSEUDO_RE := "^[A-Za-z0-9_À-ÖØ-öø-ÿ-]{3,16}$"

signal session_changed
signal profile_changed
signal cloud_changed

var s := {}            # access_token, refresh_token, expires_at, user {id, email}
var prof := {}
var keep := true
var offline := false
var cloud := ""        # "", "ok", "envoi", "erreur"
var cloud_t := 0.0
var _refreshing := false
var _beat := 0.0
var _pending_save := {}
static var interdit := false   # essais (--test) : rien ne part vers le serveur
var _save_wait := 0.0

func _ready():
	add_to_group("compte")
	_load_sess()

func uid() -> String:
	if s.is_empty(): return ""
	return str((s.get("user", {}) as Dictionary).get("id", ""))

func logged() -> bool:
	return not s.is_empty() and uid() != ""

func tag_text() -> String:
	if prof.is_empty(): return "#????"
	return "%s#%s" % [prof.get("pseudo", "Mage"), _tag(prof)]

static func _tag(p: Dictionary) -> String:
	var t = p.get("tag", null)
	if t == null: return "????"
	return "%04d" % int(t)

## ---------- appels au serveur ----------
func req(method: String, path: String, body = null, headers := {}, auth := true, timeout := 15.0) -> Dictionary:
	if interdit: return {"ok": false, "code": 0, "net": true, "msg": "Hors ligne (essai)."}
	if auth and logged():
		await fresh()
	var http := HTTPRequest.new(); http.timeout = timeout; http.use_threads = true
	add_child(http)
	var h := PackedStringArray(["apikey: " + KEY, "Content-Type: application/json"])
	for k in headers: h.append("%s: %s" % [k, headers[k]])
	if auth and logged(): h.append("Authorization: Bearer " + str(s.access_token))
	var methods := {"GET": HTTPClient.METHOD_GET, "POST": HTTPClient.METHOD_POST, "PATCH": HTTPClient.METHOD_PATCH,
		"DELETE": HTTPClient.METHOD_DELETE, "PUT": HTTPClient.METHOD_PUT}
	var err := http.request(URL + path, h, methods[method], "" if body == null else JSON.stringify(body))
	if err != OK:
		http.queue_free()
		return {"ok": false, "code": 0, "net": true, "msg": "Le serveur du jeu est injoignable. Vérifie ta connexion internet."}
	var r: Array = await http.request_completed
	http.queue_free()
	if int(r[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "code": 0, "net": true, "msg": "Le serveur du jeu est injoignable. Vérifie ta connexion internet."}
	var code := int(r[1])
	var txt := (r[3] as PackedByteArray).get_string_from_utf8()
	var data = JSON.parse_string(txt) if txt.strip_edges() != "" else null
	if code < 200 or code >= 300:
		return {"ok": false, "code": code, "data": data, "msg": err_msg(data, code)}
	return {"ok": true, "code": code, "data": data}

static func err_msg(j, st: int) -> String:
	var m := ""; var c := ""
	if j is Dictionary:
		for k in ["msg", "message", "error_description", "error", "hint"]:
			if j.has(k) and j[k] != null: m = str(j[k]); break
		c = str(j.get("error_code", j.get("code", "")))
	var mc := (m + " " + c).to_lower()
	if "invalid login" in mc or "invalid_credentials" in mc: return "E-mail ou mot de passe incorrect."
	if "already registered" in mc or "user_already_exists" in mc or "email_exists" in mc: return "Un compte existe déjà avec cet e-mail."
	if "not confirmed" in mc or "email_not_confirmed" in mc: return "Confirme d'abord ton e-mail (regarde ta boîte mail, et les spams)."
	if "weak_password" in mc or ("password" in mc and ("at least" in mc or "short" in mc)): return "Mot de passe trop faible : 8 caractères minimum, avec des lettres et des chiffres."
	if "database error saving new user" in mc or "profiles_pseudo_unique" in mc or "duplicate key" in mc: return "Ce pseudo est déjà pris."
	if "pseudo_format" in mc: return "Pseudo invalide : 3 à 16 lettres, chiffres, - ou _."
	if st == 429 or "rate limit" in mc: return "Trop d'essais d'un coup : attends quelques minutes puis réessaie."
	if "invalid" in mc and "email" in mc: return "Cette adresse e-mail n'est pas valide."
	if "signup" in mc and ("disabled" in mc or "not allowed" in mc): return "Inscription impossible pour le moment sur le serveur du jeu."
	if st == 401 or "jwt" in mc: return "Ta session a expiré : reconnecte-toi."
	return "Erreur du serveur" + (" (%d)" % st if st else "") + (" : " + m if m != "" else "")

## jeton à jour (renouvelé 90 s avant la fin)
func fresh(force := false) -> bool:
	if s.is_empty(): return false
	if not force and float(s.get("expires_at", 0)) - Time.get_unix_time_from_system() > 90.0: return true
	if _refreshing:
		while _refreshing: await get_tree().process_frame
		return logged()
	_refreshing = true
	var r := await req("POST", "/auth/v1/token?grant_type=refresh_token", {"refresh_token": s.get("refresh_token", "")}, {}, false)
	_refreshing = false
	if r.ok:
		_set_sess(r.data); return true
	if not r.get("net", false):
		s = {}; _save_sess(); session_changed.emit()
	return false

func _set_sess(j: Dictionary) -> void:
	var u: Dictionary = j.get("user", {})
	var exp := float(j.get("expires_at", Time.get_unix_time_from_system() + float(j.get("expires_in", 3600))))
	s = {"access_token": j.get("access_token", ""), "refresh_token": j.get("refresh_token", ""), "expires_at": exp,
		"user": {"id": u.get("id", ""), "email": u.get("email", "")}}
	_save_sess()

func _save_sess() -> void:
	var f := FileAccess.open(SESS, FileAccess.WRITE)
	if f == null: return
	var d := {"keep": keep, "prof": prof, "mail": (s.get("user", {}) as Dictionary).get("email", "") if not s.is_empty() else ""}
	if keep and not s.is_empty(): d["s"] = s
	f.store_string(JSON.stringify(d))

func _load_sess() -> void:
	if not FileAccess.file_exists(SESS): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SESS))
	if not d is Dictionary: return
	keep = bool(d.get("keep", true))
	if d.has("s") and d.s is Dictionary: s = d.s
	if d.has("prof") and d.prof is Dictionary: prof = d.prof

func last_mail() -> String:
	if not FileAccess.file_exists(SESS): return ""
	var d = JSON.parse_string(FileAccess.get_file_as_string(SESS))
	return str(d.get("mail", "")) if d is Dictionary else ""

## au lancement : session gardée sur ce PC ?
func boot() -> void:
	if s.is_empty(): return
	var ok := await fresh(true)
	if ok:
		await _after_login()
	elif not s.is_empty():
		offline = true
		session_changed.emit()

## ---------- connexion, inscription ----------
func login(mail: String, pw: String, keep_me: bool) -> String:
	keep = keep_me
	var r := await req("POST", "/auth/v1/token?grant_type=password", {"email": mail.strip_edges(), "password": pw}, {}, false)
	if not r.ok: return r.msg
	_set_sess(r.data)
	await _after_login()
	return ""

func signup(pseudo: String, mail: String, pw: String, keep_me: bool) -> String:
	keep = keep_me
	var re := RegEx.new(); re.compile(PSEUDO_RE)
	if re.search(pseudo.strip_edges()) == null: return "Pseudo invalide : 3 à 16 lettres, chiffres, - ou _."
	if pw.length() < 8 or RegEx.create_from_string("[A-Za-z]").search(pw) == null or RegEx.create_from_string("[0-9]").search(pw) == null:
		return "Mot de passe trop faible : 8 caractères minimum, avec des lettres et des chiffres."
	var libre := await req("POST", "/rest/v1/rpc/pseudo_libre", {"p": pseudo.strip_edges()}, {}, false)
	if libre.ok and libre.data == false: return "Ce pseudo est déjà pris, choisis-en un autre."
	var r := await req("POST", "/auth/v1/signup", {"email": mail.strip_edges(), "password": pw, "data": {"pseudo": pseudo.strip_edges()}}, {}, false)
	if not r.ok: return r.msg
	if r.data is Dictionary and (r.data as Dictionary).has("access_token"):
		_set_sess(r.data)
		await _after_login()
		return ""
	return "CONFIRM"

func forgot(mail: String) -> String:
	var r := await req("POST", "/auth/v1/recover?redirect_to=" + SITE.uri_encode(), {"email": mail.strip_edges()}, {}, false)
	return "" if r.ok else r.msg

func logout() -> void:
	if logged() and not offline:
		req("POST", "/auth/v1/logout", {})
	s = {}; prof = {}; offline = false
	_save_sess()
	session_changed.emit()

func _after_login() -> void:
	offline = false
	var pr := await req("GET", "/rest/v1/profiles?select=*&id=eq." + uid())
	if pr.ok and pr.data is Array and (pr.data as Array).size() > 0: prof = pr.data[0]
	elif prof.is_empty(): prof = {"pseudo": "Mage", "lvl": 1}
	_save_sess()
	session_changed.emit(); profile_changed.emit()

## ---------- profil ----------
func heartbeat(lvl: int) -> void:
	if not logged() or offline: return
	var body := {"last_seen": Time.get_datetime_string_from_system(true) + "Z"}
	if lvl > int(prof.get("lvl", 0)): body["lvl"] = lvl; prof["lvl"] = lvl
	req("PATCH", "/rest/v1/profiles?id=eq." + uid(), body, {"Prefer": "return=minimal"})

func leaderboard() -> Array:
	var r := await req("GET", "/rest/v1/profiles?select=id,pseudo,tag,lvl,hero,last_seen&order=lvl.desc,last_seen.desc.nullslast&limit=50")
	return r.data if r.ok and r.data is Array else []

## ---------- sauvegarde en ligne ----------
## la partie de la Refonte est rangée dans data.refonte ; le reste (1.5.0, 2.2.1 dans data.g2) est gardé tel quel
func cloud_get() -> Dictionary:
	if not logged() or offline: return {}
	var r := await req("GET", "/rest/v1/saves?select=data,updated_at&user_id=eq." + uid())
	if not r.ok or not (r.data is Array) or (r.data as Array).is_empty(): return {}
	return r.data[0]

func cloud_put(save: Dictionary) -> void:
	_pending_save = save
	_save_wait = 2.0

func _upload() -> void:
	var save := _pending_save; _pending_save = {}
	if save.is_empty() or not logged() or offline: return
	cloud = "envoi"; cloud_changed.emit()
	var cur := await cloud_get()
	var data: Dictionary = {}
	if cur.has("data") and cur.data is Dictionary: data = cur.data
	data["refonte"] = save
	var t := Time.get_datetime_string_from_system(true) + "Z"
	var r := await req("POST", "/rest/v1/saves", {"user_id": uid(), "data": data, "updated_at": t},
		{"Prefer": "resolution=merge-duplicates,return=minimal"})
	cloud = "ok" if r.ok else "erreur"
	if r.ok: cloud_t = Time.get_unix_time_from_system()
	cloud_changed.emit()

func _process(delta: float) -> void:
	if _save_wait > 0.0:
		_save_wait -= delta
		if _save_wait <= 0.0: _upload()
