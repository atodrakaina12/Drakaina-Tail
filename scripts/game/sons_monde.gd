class_name SonsMonde extends Node
## Les sons du monde (étape 13 de la Refonte).
## - Pas selon le sol (herbe, terre, feuilles mortes, pierre et pavés, sable, neige, gravier, boue, bois des
##   ponts et des pontons, eau peu profonde), calés sur les pieds de l'animation ; ceux des passants proches.
## - Sabots du cheval calés sur le galop, nage, barque (clapotis, remous, grincements), réception d'un saut.
## - Ambiances qui se mêlent selon le lieu, l'heure et le temps : oiseaux le jour, insectes et grenouilles la
##   nuit, vent (plus fort en altitude), rivières, mer, lacs, rumeur des marchés, cigales du sud, grottes.
## - Bruits proches : feux des torches et des braseros, fontaines, chutes d'eau, cloches à l'heure pleine.
## - Bruits ponctuels autour du joueur : oiseaux, pic, coq à l'aube, chiens, pigeons, mouettes, bêtes des
##   champs, chouette et loups la nuit, gouttes et chauves-souris sous terre.
## - Musique de chaque lieu (titre, campagne, ville, nuit, donjon, mer), avec des silences entre deux morceaux.
## Tous les sons sont libres (CC0 ou CC BY) : assets/sons/CREDITS.txt.

static var ici: SonsMonde = null

# ------------------------------------------------------------------ réglages (volumes)
const REGLAGES := "user://reglages_son.json"
const DEPART := {"General": 1.0, "Musique": 0.7, "Ambiance": 0.85, "Effets": 0.9, "Interface": 0.9}
static var volumes := DEPART.duplicate()
static var muet := false

static func charger_reglages() -> void:
	if not FileAccess.file_exists(REGLAGES): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(REGLAGES))
	if d is Dictionary:
		for k in volumes.keys():
			if (d as Dictionary).has(k): volumes[k] = clampf(float(d[k]), 0.0, 1.0)

static func sauver_reglages() -> void:
	var f := FileAccess.open(REGLAGES, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(volumes))

static func appliquer_volumes() -> void:
	for k in volumes.keys(): Sound.set_bus_volume("Master" if k == "General" else String(k), 0.0 if k == "General" and muet else float(volumes[k]))

## petit bruit de l'interface (boutons, dialogues)
static func ui(nom: String) -> void:
	if ici: ici.jouer_ui(nom)

# ------------------------------------------------------------------ carte des sols (tools/sons/sols.py)
const NOMS_SOLS := ["herbe", "terre", "feuilles", "pierre", "sable", "neige", "gravier", "boue"]
static var sols := PackedByteArray()

static func sol_carte(x: float, z: float) -> String:
	if sols.is_empty(): return "herbe"
	var i := clampi(roundi((x + WD.HALF) / 16.0), 0, 2048)
	var j := clampi(roundi((z + WD.HALF) / 16.0), 0, 2048)
	return NOMS_SOLS[sols[j * 2049 + i]]

## part de chaque sol autour de (x, z) dans un rayon d'environ r (cases de 16 m)
static func sols_autour(x: float, z: float, r := 48.0) -> PackedFloat32Array:
	var res := PackedFloat32Array(); res.resize(8)
	if sols.is_empty(): res[0] = 1.0; return res
	var n := maxi(1, int(r / 16.0))
	var ci := roundi((x + WD.HALF) / 16.0); var cj := roundi((z + WD.HALF) / 16.0)
	var tot := 0.0
	for dj in range(-n, n + 1, maxi(1, n / 3)):
		for di in range(-n, n + 1, maxi(1, n / 3)):
			var i := clampi(ci + di, 0, 2048); var j := clampi(cj + dj, 0, 2048)
			res[sols[j * 2049 + i]] += 1.0; tot += 1.0
	for k in 8: res[k] /= tot
	return res

## température selon la latitude (même table que le shader du sol) : 0 grand nord, 1 grand sud
static func lat_temp(z: float) -> float:
	var v := clampf((z + WD.HALF) / WD.WORLD, 0.0, 1.0)
	var xs := [0.0, 0.12, 0.2, 0.3, 0.5, 0.7, 0.85, 1.0]
	var ys := [0.05, 0.12, 0.26, 0.42, 0.6, 0.76, 0.92, 1.0]
	for k in range(1, xs.size()):
		if v <= float(xs[k]): return lerpf(float(ys[k - 1]), float(ys[k]), (v - float(xs[k - 1])) / (float(xs[k]) - float(xs[k - 1])))
	return 1.0

# ------------------------------------------------------------------ banques
var inv := {}
var banques := {}                  # « pas/herbe » -> Array de AudioStream
var flux := {}                     # chemin -> AudioStream (boucles, ponctuels)
var stats := {}                    # compteurs pour les essais

func _serie(dossier: String, nom: String, n: int) -> Array:
	var a := []
	for k in n:
		var s: AudioStream = load("res://assets/sons/%s/%s_%02d.ogg" % [dossier, nom, k])
		if s: a.append(s)
	return a

func _flux(chemin: String, boucle := false) -> AudioStream:
	if flux.has(chemin): return flux[chemin]
	if not ResourceLoader.exists(chemin): return null
	var s: AudioStream = load(chemin)
	if s is AudioStreamOggVorbis:
		s = (s as AudioStreamOggVorbis).duplicate() if boucle else s
		(s as AudioStreamOggVorbis).loop = boucle
	flux[chemin] = s
	return s

func _compte(k: String) -> void:
	stats[k] = int(stats.get(k, 0)) + 1

# ------------------------------------------------------------------ lecteurs
var jeu: Node                      # main.gd
var _pas2d: Array[AudioStreamPlayer] = []
var _pas_i := 0
var _p3d: Array[AudioStreamPlayer3D] = []
var _p3d_i := 0
var _ui: Array[AudioStreamPlayer] = []
var _ui_i := 0
var lits := {}                     # nom -> {joueur, cible, vol, base}
var _feux: Array[AudioStreamPlayer3D] = []
var _fontaines: Array[AudioStreamPlayer3D] = []
var _chutes: Array[AudioStreamPlayer3D] = []
var _cloches: AudioStreamPlayer3D
var _coque: AudioStreamPlayer
var musique: AudioStreamPlayer
var _reverb: AudioEffectReverb
var _bus_effets := -1

const LITS := {
	"jour": -7.0, "nuit": -9.0, "nuit_eau": -9.0, "grillons": -15.0, "cigales": -14.0,
	"vent": -11.0, "vent_fort": -10.0, "vent_hurle": -12.0, "riviere": -5.0, "mer": -4.0, "lac": -7.0,
	"foule": -12.0, "grotte": -6.0,
}

func setup(j: Node) -> void:
	jeu = j
	ici = self
	_creer_bus()
	charger_reglages()
	appliquer_volumes()
	if FileAccess.file_exists("res://assets/monde/sols.u8"): sols = FileAccess.get_file_as_bytes("res://assets/monde/sols.u8")
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sons/sons.json"))
	inv = d if d is Dictionary else {}
	for s in (inv.get("pas", {}) as Dictionary).keys(): banques["pas/" + String(s)] = _serie("pas", String(s), int(inv.pas[s]))
	for s in (inv.get("sabots", {}) as Dictionary).keys(): banques["sabots/" + String(s)] = _serie("sabots", String(s), int(inv.sabots[s]))
	for k in 4:
		var a := AudioStreamPlayer.new(); a.bus = "Effets"; add_child(a); _pas2d.append(a)
	for k in 10:
		var a3 := AudioStreamPlayer3D.new(); a3.bus = "Effets"; a3.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		a3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(a3); _p3d.append(a3)
	for k in 3:
		var u := AudioStreamPlayer.new(); u.bus = "Interface"; add_child(u); _ui.append(u)
	for nom in LITS.keys():
		var p := AudioStreamPlayer.new(); p.bus = "Ambiance"; p.name = "Lit_" + String(nom); add_child(p)
		p.stream = _flux("res://assets/sons/ambiances/%s.ogg" % nom, true)
		lits[nom] = {"joueur": p, "cible": 0.0, "vol": 0.0, "base": float(LITS[nom]), "muet": 0.0}
	_feux = _boucles3d(4, "res://assets/sons/ambiances/torche.ogg", 2.2, 16.0, -6.0)
	_fontaines = _boucles3d(2, "res://assets/sons/ambiances/fontaine.ogg", 4.0, 40.0, -8.0)
	_chutes = _boucles3d(2, "res://assets/sons/ambiances/riviere.ogg", 14.0, 110.0, 0.0)
	_cloches = AudioStreamPlayer3D.new(); _cloches.bus = "Effets"; _cloches.unit_size = 60.0; _cloches.max_distance = 1100.0
	_cloches.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(_cloches)
	_coque = AudioStreamPlayer.new(); _coque.bus = "Effets"; _coque.stream = _flux("res://assets/sons/ambiances/lac.ogg", true); add_child(_coque)
	musique = AudioStreamPlayer.new(); musique.bus = "Musique"; musique.name = "Musique"; add_child(musique)
	musique.finished.connect(_musique_finie)

func _boucles3d(n: int, chemin: String, unite: float, portee: float, vol: float) -> Array[AudioStreamPlayer3D]:
	var a: Array[AudioStreamPlayer3D] = []
	for k in n:
		var p := AudioStreamPlayer3D.new(); p.bus = "Effets"; p.stream = _flux(chemin, true)
		p.unit_size = unite; p.max_distance = portee; p.volume_db = vol
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		p.set_meta("vol", vol)
		add_child(p); a.append(p)
	return a

func _creer_bus() -> void:
	for b in ["Musique", "Ambiance", "Effets", "Interface"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	_bus_effets = AudioServer.get_bus_index("Effets")
	# l'écho des salles de pierre (allumé dans les donjons)
	if AudioServer.get_bus_effect_count(_bus_effets) == 0:
		_reverb = AudioEffectReverb.new()
		_reverb.room_size = 0.6; _reverb.damping = 0.45; _reverb.wet = 0.22; _reverb.dry = 1.0; _reverb.spread = 0.8
		_reverb.predelay_msec = 22.0
		AudioServer.add_bus_effect(_bus_effets, _reverb)
	else:
		_reverb = AudioServer.get_bus_effect(_bus_effets, 0) as AudioEffectReverb
	AudioServer.set_bus_effect_enabled(_bus_effets, 0, false)

func _echo(on: bool, grande := 0.6) -> void:
	if _bus_effets < 0: return
	if _reverb: _reverb.room_size = grande
	AudioServer.set_bus_effect_enabled(_bus_effets, 0, on)

# ------------------------------------------------------------------ jouer
func jouer_ui(nom: String) -> void:
	var s := _flux("res://assets/sons/interface/%s.ogg" % nom)
	if s == null: return
	var a := _ui[_ui_i]; _ui_i = (_ui_i + 1) % _ui.size()
	a.stream = s; a.volume_db = 0.0; a.pitch_scale = randf_range(0.97, 1.03); a.play()
	_compte("ui")

func _choisir(banque: String) -> AudioStream:
	var a: Array = banques.get(banque, [])
	if a.is_empty(): return null
	return a[randi() % a.size()]

## un son sans position (le joueur lui-même : ses pas, sa monture, sa barque)
func jouer2d(s: AudioStream, vol_db: float, hauteur := 1.0) -> void:
	if s == null: return
	var a := _pas2d[_pas_i]; _pas_i = (_pas_i + 1) % _pas2d.size()
	a.stream = s; a.volume_db = vol_db; a.pitch_scale = hauteur; a.play()

## un son posé dans le monde
func jouer3d(s: AudioStream, p: Vector3, vol_db: float, hauteur := 1.0, unite := 6.0, portee := 120.0) -> void:
	if s == null: return
	var a := _p3d[_p3d_i]; _p3d_i = (_p3d_i + 1) % _p3d.size()
	a.stop()
	a.stream = s; a.global_position = p; a.volume_db = vol_db; a.pitch_scale = hauteur
	a.unit_size = unite; a.max_distance = portee
	a.play()

## les sons du combat (étape 14) : variantes « nom_1.ogg », « nom_2.ogg »… dans assets/sons/combat
var _combat := {}
func combat(nom: String, p: Vector3, vol_db := 0.0, hauteur := -1.0) -> void:
	if not _combat.has(nom):
		var l := []
		for k in range(1, 7):
			var s := _flux("res://assets/sons/combat/%s_%d.ogg" % [nom, k])
			if s == null: break
			l.append(s)
		_combat[nom] = l
	var liste: Array = _combat[nom]
	if liste.is_empty(): return
	jouer3d(liste[randi() % liste.size()], p, vol_db, randf_range(0.93, 1.07) * (hauteur if hauteur > 0.0 else 1.0), 9.0, 110.0)
	_compte("combat")
	_compte("c_" + nom)

func ponctuel(nom: String, p: Vector3, vol_db := 0.0, unite := 8.0, portee := 160.0, hauteur := -1.0) -> void:
	var s := _flux("res://assets/sons/ponctuels/%s.ogg" % nom)
	if s == null: return
	jouer3d(s, p, vol_db, randf_range(0.94, 1.06) if hauteur < 0.0 else hauteur, unite, portee)
	_compte("ponctuel")
	_compte("p_" + nom)

# ------------------------------------------------------------------ le sol sous les pieds
## ce qu'il y a juste sous un point : pont, ponton, perron, quai (méta « sol » des corps de collision)
func _sous_les_pieds(p: Vector3, exclure: RID) -> String:
	var w := (jeu as Node3D).get_world_3d()
	if w == null: return ""
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p - Vector3(0, 0.45, 0))
	if exclure.is_valid(): q.exclude = [exclure]
	var r := w.direct_space_state.intersect_ray(q)
	if r.is_empty(): return ""
	var c: Object = r.collider
	if c and c.has_meta("sol"): return String(c.get_meta("sol"))
	return ""

func sol_ici(p: Vector3, exclure := RID()) -> String:
	if jeu.donjon is Interieur:
		var si := _sous_les_pieds(p, exclure)
		return si if si != "" else "bois"
	if jeu.donjon:
		var th := String(jeu.donjon.def.get("theme", "crypte"))
		return "bois" if th == "manoir" else "pierre"
	var c := _sous_les_pieds(p, exclure)
	if c != "": return c
	var g := WD.h0(p.x, p.z)
	if jeu.eaux:
		var wl: float = jeu.eaux.water_level(p.x, p.z)
		if wl > -999.0 and wl - g > 0.05: return "eau"
	var r := WD.route_at(p.x, p.z)
	if r.w > 0.5 and r.w < 3.5:
		var d := Vector2(r.x, r.y).length()
		if d < r.z: return "pierre" if r.w < 1.5 else "terre"
		if r.w < 1.5 and d < r.z + 1.2: return "gravier"
	return sol_carte(p.x, p.z)

const GAIN_SOL := {"herbe": -2.0, "terre": -1.0, "feuilles": -1.0, "pierre": 0.0, "sable": -2.5, "neige": -1.5, "gravier": -1.0, "boue": -1.0, "bois": 0.0, "eau": 0.0}

func pas(sol: String, vol_db: float, p := Vector3.INF, unite := 3.0) -> void:
	var s := _choisir("pas/" + sol)
	if s == null: s = _choisir("pas/herbe")
	var v := vol_db + float(GAIN_SOL.get(sol, 0.0))
	if p == Vector3.INF: jouer2d(s, v, randf_range(0.93, 1.07))
	else: jouer3d(s, p, v, randf_range(0.93, 1.07), unite, 28.0)
	_compte("pas")
	_compte("pas_" + sol)

## les pieds d'un personnage : un pas quand un pied, en descendant, s'arrête (il vient de toucher le sol)
class Pieds:
	var sk: Skeleton3D
	var os := PackedInt32Array()
	var y := PackedFloat32Array()
	var vy := PackedFloat32Array()
	var bas := PackedFloat32Array()
	var leve := PackedByteArray()
	func _init(s: Skeleton3D) -> void:
		sk = s
		for n in ["LeftFoot", "RightFoot"]:
			var b := s.find_bone(n)
			if b >= 0: os.append(b)
		y.resize(os.size()); vy.resize(os.size()); bas.resize(os.size()); leve.resize(os.size())
		for k in os.size():
			y[k] = _h(k); bas[k] = y[k]; leve[k] = 1
	func _h(k: int) -> float:
		return (sk.global_transform.basis * sk.get_bone_global_pose(os[k]).origin).y
	func poses(delta: float) -> int:
		var n := 0
		if delta <= 0.0: return 0
		for k in os.size():
			var h := _h(k)
			var v := (h - y[k]) / delta
			bas[k] = minf(bas[k] + delta * 0.04, h)
			if h > bas[k] + 0.03: leve[k] = 1
			if leve[k] == 1 and vy[k] < -0.16 and v > -0.05 and h < bas[k] + 0.06:
				leve[k] = 0; n += 1
			vy[k] = v; y[k] = h
		return n

var _pieds_joueur: Pieds = null
var _pieds_skel: Skeleton3D = null
var _pieds_pnj := {}               # Habitant -> Pieds
var _t_pnj := 0.0
var _en_l_air := 0.0
var _vy_min := 0.0
var _nage_t := 0.0
var _nageait := false
var _cheval_phase := {}            # Monture -> phase du galop
var _cheval_etat := {}             # Monture -> état (arrive, attend…)
var _t_ebroue := 12.0
var _barque_t := 0.0
var _grince_t := 6.0

## phases du galop (animation du cheval, 1,5 s) où les sabots touchent le sol : l'arrière puis l'avant
const SABOTS := [0.885, 0.925, 0.035, 0.075]

func _passe(a: float, b: float, x: float) -> bool:
	if b >= a: return x > a and x <= b
	return x > a or x <= b

func _sabots(m: Monture, monte: bool) -> void:
	if m == null or not is_instance_valid(m) or m.ap == null: return
	if not m.ap.is_playing() or m.speed < 0.3 or m.ap.current_animation == "":
		_cheval_phase[m] = -1.0; return
	var L: float = m.ap.current_animation_length
	if L <= 0.0: return
	var ph := fposmod(m.ap.current_animation_position / L, 1.0)
	var prev: float = _cheval_phase.get(m, -1.0)
	_cheval_phase[m] = ph
	if prev < 0.0: return
	for b in SABOTS:
		if not _passe(prev, ph, float(b)): continue
		var sol := sol_ici(m.global_position)
		var banque := "sabots/mou"; var h := randf_range(0.92, 1.08); var gain := 0.0
		match sol:
			"pierre", "gravier": banque = "sabots/dur"
			"bois": banque = "sabots/bois"
			"eau": banque = "pas/eau"; h *= 0.8; gain = 2.0
			"neige": banque = "pas/neige"; h *= 0.75; gain = 3.0
			"sable": banque = "pas/sable"; h *= 0.75; gain = 3.0
		var v := lerpf(-12.0, -3.0, clampf(m.speed / 9.0, 0.0, 1.0)) + gain
		var s := _choisir(banque)
		if monte: jouer2d(s, v, h)
		else: jouer3d(s, m.global_position, v + 4.0, h, 5.0, 70.0)
		_compte("sabot")

func _joueur(delta: float) -> void:
	var pl: Player = jeu.player
	if pl == null or pl.actor == null: return
	var pp := pl.global_position
	# monture : les sabots ; le cheval laissé dans le monde aussi
	var dp: Deplacements = jeu.deplacements
	if pl.mount: _sabots(pl.mount, true)
	if dp and dp.cheval and is_instance_valid(dp.cheval) and dp.cheval != pl.mount:
		_sabots(dp.cheval, false)
		var e := dp.cheval.state
		if String(_cheval_etat.get(dp.cheval, "")) == "arrive" and e == "attend":
			ponctuel("hennit", dp.cheval.global_position + Vector3(0, 1.6, 0), 0.0, 10.0, 120.0)
		_cheval_etat[dp.cheval] = e
		if e == "attend" and pp.distance_to(dp.cheval.global_position) < 25.0:
			_t_ebroue -= delta
			if _t_ebroue <= 0.0:
				_t_ebroue = randf_range(14.0, 40.0)
				ponctuel("ebroue_%d" % (randi() % 2 + 1), dp.cheval.global_position + Vector3(0, 1.5, 0.8), -4.0, 5.0, 40.0)
	if pl.mount:
		_t_ebroue -= delta
		if _t_ebroue <= 0.0:
			_t_ebroue = randf_range(20.0, 50.0)
			jouer2d(_flux("res://assets/sons/ponctuels/ebroue_%d.ogg" % (randi() % 2 + 1)), -10.0, randf_range(0.95, 1.05))
		return
	# barque : clapotis contre la coque, remous selon la vitesse, grincements du bois
	if pl.boat:
		var v := absf(pl.boat.speed)
		if not _coque.playing: _coque.play(); _coque.volume_db = -30.0
		_coque.volume_db = lerpf(_coque.volume_db, lerpf(-17.0, -6.0, clampf(v / 6.0, 0.0, 1.0)), 1.0 - exp(-delta * 2.0))
		_barque_t -= delta * (0.35 + v * 0.22)
		if _barque_t <= 0.0:
			_barque_t = randf_range(0.6, 1.4)
			jouer2d(_flux("res://assets/sons/ponctuels/brasse_%d.ogg" % (randi() % 4 + 1)), lerpf(-20.0, -9.0, clampf(v / 6.0, 0.0, 1.0)), randf_range(0.8, 1.0))
			_compte("barque")
		_grince_t -= delta
		if _grince_t <= 0.0:
			_grince_t = randf_range(4.0, 11.0)
			jouer2d(_flux("res://assets/sons/ponctuels/grince_%d.ogg" % (randi() % 3 + 1)), -16.0, randf_range(0.85, 1.1))
		return
	elif _coque.playing:
		_coque.volume_db -= delta * 20.0
		if _coque.volume_db < -40.0: _coque.stop()
	# nage
	if pl.swimming:
		if not _nageait and pl.velocity.y < -2.0: jouer2d(_flux("res://assets/sons/ponctuels/plouf.ogg"), -4.0)
		_nageait = true
		_nage_t -= delta
		if _nage_t <= 0.0:
			var bouge := pl.spd > 0.4
			_nage_t = randf_range(0.75, 0.95) if bouge else randf_range(2.0, 3.2)
			jouer2d(_flux("res://assets/sons/ponctuels/brasse_%d.ogg" % (randi() % 4 + 1)), -9.0 if bouge else -17.0, randf_range(0.9, 1.1))
			_compte("brasse")
		return
	_nageait = false
	# à pied : un pas chaque fois qu'un pied se pose
	var sk: Skeleton3D = pl.actor.skel
	if sk != _pieds_skel:
		_pieds_skel = sk
		_pieds_joueur = Pieds.new(sk) if sk else null
	var au_sol := pl.is_on_floor()
	if not au_sol:
		_en_l_air += delta; _vy_min = minf(_vy_min, pl.velocity.y)
	else:
		if _en_l_air > 0.25 and _vy_min < -4.0:
			# réception d'un saut ou d'une chute : les deux pieds, plus fort
			var sol0 := sol_ici(pp, pl.get_rid())
			var v0 := clampf(-4.0 + (-_vy_min - 4.0) * 0.8, -4.0, 2.0)
			pas(sol0, v0); pas(sol0, v0 - 3.0)
			_compte("reception")
		_en_l_air = 0.0; _vy_min = 0.0
	if _pieds_joueur and au_sol:
		var n := _pieds_joueur.poses(delta)
		if n > 0 and pl.spd > 0.25:
			var vol := lerpf(-14.0, -3.0, clampf((pl.spd - 0.5) / 6.0, 0.0, 1.0))
			pas(sol_ici(pp, pl.get_rid()), vol)

func _passants(delta: float) -> void:
	var hb: Habitants = jeu.habitants
	if hb == null or jeu.player == null: return
	var pp: Vector3 = jeu.player.global_position
	_t_pnj -= delta
	if _t_pnj <= 0.0:
		_t_pnj = 0.5
		var proches := []
		for h in hb.vivants.values():
			var hab: Habitants.Habitant = h
			if not is_instance_valid(hab) or hab.acteur == null: continue
			var d := hab.global_position.distance_to(pp)
			if d < 13.0: proches.append([d, hab])
		proches.sort_custom(func(a, b): return a[0] < b[0])
		var garde := {}
		for k in mini(3, proches.size()):
			var hab: Habitants.Habitant = proches[k][1]
			garde[hab] = _pieds_pnj[hab] if _pieds_pnj.has(hab) else (Pieds.new(hab.acteur.skel) if hab.acteur.skel else null)
		_pieds_pnj = garde
	for h in _pieds_pnj.keys():
		if not is_instance_valid(h): continue
		var hab: Habitants.Habitant = h
		var pd: Pieds = _pieds_pnj[h]
		if pd == null: continue
		var n := pd.poses(delta)
		if n > 0 and hab.acteur.speed > 0.3:
			pas(sol_ici(hab.global_position), -9.0, hab.global_position + Vector3(0, 0.05, 0), 2.0)
			_compte("pas_pnj")

# ------------------------------------------------------------------ ambiances
var c := {}                        # le contexte (lieu, heure, temps), recalculé quatre fois par seconde
var _t_ctx := 0.0
var _t_pos := 0.0
var _heure_prec := -1.0

func ecoute() -> Vector3:
	if jeu.flying: return (jeu.fly_cam as Camera3D).global_position
	if jeu.player: return (jeu.player as Node3D).global_position
	return Vector3.ZERO

## distance à la mer la plus proche (points du relief sous le niveau de la mer), jusqu'à 320 m
func _distance_mer(p: Vector3) -> float:
	if WD.h0(p.x, p.z) < -0.3: return 0.0
	for r: float in [12.0, 30.0, 60.0, 100.0, 150.0, 220.0, 320.0]:
		var n := 8 if r < 50.0 else 16
		for k in n:
			var a := TAU * k / n
			var x := p.x + cos(a) * r; var z := p.z + sin(a) * r
			var i := roundi((x + WD.HALF) / WD.STEP); var j := roundi((z + WD.HALF) / WD.STEP)
			if WD.hs(i, j) < -0.5: return r
	return 1e9

func _contexte() -> void:
	var p := ecoute()
	var sky: SkyCycle = jeu.sky
	c["p"] = p
	c["nuit"] = sky.night_factor() if sky else 0.0
	c["heure"] = sky.hour if sky else 12.0
	c["meteo"] = sky.meteo() if sky else 0.3
	c["donjon"] = jeu.donjon != null
	c["titre"] = jeu.etat != "jeu"
	if jeu.donjon:
		c["theme"] = String(jeu.donjon.def.get("theme", "crypte"))
		return
	var s := sols_autour(p.x, p.z, 64.0)
	c["foret"] = s[2]; c["neige"] = s[5]; c["sable"] = s[4]; c["herbe"] = s[0] + s[1]; c["boue"] = s[7]
	var g := WD.h0(p.x, p.z)
	c["alt"] = smoothstep(260.0, 1150.0, maxf(g, p.y - 30.0))
	var tl := lat_temp(p.z)
	c["chaud"] = smoothstep(0.8, 0.93, tl) * (1.0 - float(c.alt))
	c["froid"] = maxf(smoothstep(0.28, 0.12, tl), float(c.neige))
	var dm := _distance_mer(p)
	if jeu.player and jeu.player.boat and dm > 1e8 and g < 0.0: dm = 0.0
	c["mer"] = 1.0 - smoothstep(20.0, 260.0, dm)
	# rivières, lacs, chutes
	var riv := 0.0; var lac := 0.0
	var ex: Eaux = jeu.eaux
	if ex:
		var rr := ex.riviere_proche(p.x, p.z, 140.0)
		if rr.x < 1e8:
			riv = (1.0 - smoothstep(3.0 + rr.y, 60.0 + rr.y * 2.5, rr.x)) * (0.55 + 0.45 * clampf(rr.z * 10.0, 0.0, 1.0))
		lac = 1.0 - smoothstep(12.0, 120.0, ex.lac_proche(p.x, p.z, 128.0))
	c["riviere"] = riv; c["lac"] = lac * (1.0 - float(c.mer))
	# villes : le centre, les marchés
	var vl := 0.0; var marche := 0.0
	var vv: Villes = jeu.villes
	if vv:
		var r := vv.ville_proche(p.x, p.z)
		if not r.is_empty():
			var d := Vector2(float(r.cx) - p.x, float(r.cz) - p.z).length()
			vl = 1.0 - smoothstep(float(r.r) * 0.55, float(r.r) * 1.05, d)
			c["ville_id"] = String(r.id)
			var best := 1e9
			for q in (r.marches as PackedVector2Array): best = minf(best, q.distance_to(Vector2(p.x, p.z)))
			marche = 1.0 - smoothstep(10.0, 60.0, best)
	c["ville"] = vl; c["marche"] = marche * vl
	c["vent"] = clampf(0.2 + float(c.alt) * 0.75 + float(c.meteo) * 0.25 + float(c.mer) * 0.15 + float(c.neige) * 0.25 - float(c.foret) * 0.12 - vl * 0.12, 0.0, 1.0)

func _cibles() -> void:
	for nom in lits.keys(): (lits[nom] as Dictionary)["cible"] = 0.0
	if c.is_empty(): return
	var etat := String(jeu.etat)
	if etat == "creation": return
	var t := lits
	if bool(c.get("donjon", false)):
		var th := String(c.get("theme", "crypte"))
		if th == "interieur":
			# dans une maison : le dehors s'entend à peine ; une rumeur à la taverne et à la guilde
			if String(jeu.donjon.genre) in ["taverne", "guilde"]: t.foule.cible = 0.35
			return
		t.grotte.cible = 1.0 if th in ["grotte", "cristal"] else 0.65
		return
	var nuit := float(c.nuit); var jour := 1.0 - nuit
	var h := float(c.heure)
	var aube := 1.0 + 0.35 * (smoothstep(4.8, 6.0, h) * (1.0 - smoothstep(7.5, 9.0, h)))
	var vl := float(c.ville)
	t.jour.cible = jour * aube * (0.35 + 0.65 * float(c.foret)) * (1.0 - float(c.neige) * 0.85) * (1.0 - float(c.sable) * 0.7) * (1.0 - float(c.alt) * 0.8) * (1.0 - vl * 0.55) * (1.0 - float(c.mer) * 0.4)
	t.nuit.cible = nuit * (1.0 - float(c.froid) * 0.85) * (1.0 - float(c.alt) * 0.9) * (1.0 - vl * 0.5) * (1.0 - float(c.mer) * 0.5)
	t.nuit_eau.cible = nuit * maxf(maxf(float(c.lac), float(c.riviere) * 0.6), float(c.boue) * 2.0) * (1.0 - float(c.froid))
	t.grillons.cible = (nuit * 0.7 + jour * 0.25 * float(c.chaud)) * clampf(float(c.herbe) * 1.3, 0.0, 1.0) * (1.0 - float(c.froid)) * (1.0 - float(c.alt)) * (1.0 - vl * 0.6)
	t.cigales.cible = jour * float(c.chaud) * (1.0 - vl * 0.5) * (1.0 - float(c.sable) * 0.4)
	var v := float(c.vent)
	t.vent.cible = v * (1.0 - float(c.mer) * 0.3)
	t.vent_fort.cible = maxf(smoothstep(0.55, 1.0, v), float(c.neige) * float(c.alt) * 0.8) * 0.9
	t.vent_hurle.cible = float(c.alt) * smoothstep(0.55, 1.0, v) * 0.8
	t.riviere.cible = float(c.riviere)
	t.mer.cible = float(c.mer)
	t.lac.cible = float(c.lac)
	t.foule.cible = float(c.marche) * jour * smoothstep(6.5, 8.0, h) * (1.0 - smoothstep(19.5, 21.0, h))
	if etat == "titre":
		for nom in t.keys(): (t[nom] as Dictionary)["cible"] = float((t[nom] as Dictionary).cible) * 0.45

func _lits(delta: float) -> void:
	for nom in lits.keys():
		var l: Dictionary = lits[nom]
		var p: AudioStreamPlayer = l.joueur
		var cible := float(l.cible)
		l.vol = move_toward(float(l.vol), cible, delta * (0.5 if cible > float(l.vol) else 0.35))
		var v := float(l.vol)
		if v > 0.004:
			if not p.playing and p.stream:
				p.play(randf() * maxf(0.0, p.stream.get_length() - 1.0))
			p.volume_db = float(l.base) + linear_to_db(v)
			l.muet = 0.0
		elif p.playing:
			p.volume_db = -60.0
			l.muet = float(l.muet) + delta
			if float(l.muet) > 2.0: p.stop()

# ------------------------------------------------------------------ bruits proches (feux, fontaines, chutes, cloches)
func _proches(groupe: String, p: Vector3, rmax: float, n: int) -> Array:
	var res := []
	for nd in get_tree().get_nodes_in_group(groupe):
		var n3 := nd as Node3D
		if n3 == null or not n3.is_visible_in_tree(): continue
		var d := n3.global_position.distance_to(p)
		if d < rmax: res.append([d, n3.global_position])
	res.sort_custom(func(a, b): return a[0] < b[0])
	return res.slice(0, n)

func _assigner(lecteurs: Array[AudioStreamPlayer3D], pts: Array) -> void:
	for k in lecteurs.size():
		var a := lecteurs[k]
		if k < pts.size():
			a.global_position = pts[k][1]
			if not a.playing: a.play(randf() * maxf(0.0, a.stream.get_length() - 0.5) if a.stream else 0.0)
		elif a.playing:
			a.stop()

func _bruits_proches() -> void:
	var p := ecoute()
	if String(jeu.etat) != "jeu":
		_assigner(_feux, []); _assigner(_fontaines, []); _assigner(_chutes, [])
		return
	var fx := _proches("feux", p, 16.0, _feux.size())
	_assigner(_feux, fx)
	stats["feux"] = fx.size()
	_assigner(_fontaines, _proches("fontaines", p, 40.0, _fontaines.size()))
	var ch := []
	if jeu.eaux and not jeu.donjon:
		for q in (jeu.eaux as Eaux).chutes_proches(p, 110.0, _chutes.size()): ch.append([0.0, q])
	_assigner(_chutes, ch)
	_compte("proches")

func _cloches_heure() -> void:
	var h := float(c.get("heure", 12.0))
	var prec := _heure_prec
	_heure_prec = h
	if prec < 0.0 or String(jeu.etat) != "jeu" or jeu.donjon: return
	if floorf(h) == floorf(prec) or h < 7.0 or h > 21.5: return
	var p := ecoute()
	var cl := _proches("clochers", p, 1100.0, 1)
	if cl.is_empty(): return
	_cloches.stream = _flux("res://assets/sons/ponctuels/cloches.ogg" if int(floorf(h)) % 3 != 0 else "res://assets/sons/ponctuels/cloche.ogg")
	_cloches.global_position = cl[0][1]
	_cloches.volume_db = 2.0
	_cloches.play()
	_compte("cloches")

# ------------------------------------------------------------------ bruits ponctuels (oiseaux, bêtes…)
var _t_ponct := 0.0

func _hasard(taux: float, dt: float) -> bool:
	return randf() < taux * dt

func _autour(p: Vector3, rmin: float, rmax: float, haut := 4.0) -> Vector3:
	var a := randf() * TAU; var r := randf_range(rmin, rmax)
	var x := p.x + cos(a) * r; var z := p.z + sin(a) * r
	return Vector3(x, WD.h0(x, z) + randf_range(1.0, haut), z)

func _ponctuels(dt: float) -> void:
	if c.is_empty() or String(jeu.etat) != "jeu": return
	var p := ecoute()
	if bool(c.get("donjon", false)):
		var th := String(c.get("theme", "crypte"))
		if th == "interieur": return
		var humide := 1.0 if th in ["grotte", "cristal"] else 0.35
		if _hasard(0.22 * humide, dt): ponctuel("goutte_%d" % (randi() % 2 + 1), p + Vector3(randf_range(-9, 9), randf_range(1.0, 4.0), randf_range(-9, 9)), -6.0, 3.0, 40.0)
		if th == "grotte" and _hasard(0.012, dt): ponctuel("chauves_souris", p + Vector3(randf_range(-12, 12), 4.0, randf_range(-12, 12)), -8.0, 6.0, 50.0)
		return
	var nuit := float(c.nuit); var jour := 1.0 - nuit; var h := float(c.heure)
	var foret := float(c.foret); var vl := float(c.ville); var mer := float(c.mer)
	var nature := (1.0 - float(c.neige) * 0.8) * (1.0 - float(c.alt) * 0.7) * (1.0 - float(c.sable) * 0.6)
	# le jour : oiseaux, pic, grincements des arbres
	var oiseaux := jour * nature * (0.3 + 0.7 * foret) * (1.0 - vl * 0.6)
	if _hasard(0.18 * oiseaux, dt):
		var nom := ("oiseau_%d" % (randi() % 3 + 1)) if randf() < 0.75 else ("serin_%d" % (randi() % 3 + 1))
		ponctuel(nom, _autour(p, 10.0, 34.0, 9.0), -7.0, 6.0, 70.0)
	if _hasard(0.025 * jour * foret * nature, dt): ponctuel("pic", _autour(p, 18.0, 45.0, 8.0), -4.0, 8.0, 90.0)
	if _hasard(0.02 * foret * float(c.vent), dt): ponctuel("arbre", _autour(p, 8.0, 25.0, 3.0), -9.0, 5.0, 50.0)
	# la nuit : chouette, loups au loin (loin des villes), grenouilles près de l'eau
	if _hasard(0.03 * nuit * foret * nature, dt): ponctuel("chouette", _autour(p, 20.0, 55.0, 10.0), -5.0, 10.0, 120.0)
	if _hasard(0.006 * nuit * (1.0 - vl) * maxf(foret, float(c.neige)), dt): ponctuel("loup", _autour(p, 140.0, 320.0, 5.0), 2.0, 60.0, 600.0)
	if _hasard(0.06 * nuit * maxf(float(c.lac), float(c.boue) * 2.0), dt): ponctuel("grenouille", _autour(p, 6.0, 25.0, 0.5), -8.0, 4.0, 40.0)
	# la côte : mouettes
	if _hasard(0.04 * jour * mer, dt):
		var nm := "mouettes" if randf() < 0.3 else ("mouette_%d" % (randi() % 2 + 1))
		ponctuel(nm, _autour(p, 15.0, 60.0, 18.0), -4.0, 12.0, 140.0)
	# les villes et leurs abords : coq à l'aube, chiens, pigeons, bêtes des champs, forge
	var abords := (1.0 - smoothstep(0.0, 1.0, absf(vl - 0.25) * 3.0)) if vl > 0.0 else 0.0
	var aube := smoothstep(4.8, 5.6, h) * (1.0 - smoothstep(7.5, 8.6, h))
	if _hasard(0.05 * aube * maxf(vl, abords), dt): ponctuel("coq", _autour(p, 30.0, 120.0, 2.0), 0.0, 20.0, 300.0)
	if _hasard(0.018 * maxf(vl, abords) * (0.4 + 0.6 * jour), dt): ponctuel("chien", _autour(p, 25.0, 110.0, 1.0), -2.0, 14.0, 220.0)
	if _hasard(0.04 * vl * jour, dt): ponctuel("pigeon", _autour(p, 6.0, 26.0, 8.0), -9.0, 4.0, 45.0)
	var champs := abords * jour * float(c.herbe)
	if _hasard(0.03 * champs, dt):
		var bete: String = ["mouton", "vache_1", "vache_2", "chevre_1", "chevre_2", "agneau"][randi() % 6]
		ponctuel(bete, _autour(p, 40.0, 140.0, 1.0), -3.0, 16.0, 260.0)
	var forge := 0.02 * vl * jour * smoothstep(7.0, 8.0, h) * (1.0 - smoothstep(18.0, 19.0, h))
	if String(c.get("ville_id", "")) == "forgerons": forge *= 12.0
	if _hasard(forge, dt):
		var q := _autour(p, 20.0, 60.0, 1.0)
		for k in randi_range(3, 7):
			get_tree().create_timer(k * randf_range(0.55, 0.75)).timeout.connect(func(): ponctuel("forge_%d" % (randi() % 3 + 1), q, -8.0, 8.0, 120.0))

# ------------------------------------------------------------------ musique
## zones : titre, campagne, ville, nuit, donjon, mer ; chaque zone a ses morceaux et ses silences
const MORCEAUX := {
	"titre": ["titre"], "campagne": ["campagne_1", "campagne_2", "campagne_3"], "ville": ["ville_1", "ville_2"],
	"nuit": ["nuit_1"], "donjon": ["donjon_1", "donjon_2"], "mer": ["mer_1", "mer_2"],
	"combat": ["combat_1", "combat_2", "combat_3"], "boss": ["boss_1"],
}
const SILENCES := {"titre": [0.5, 1.0], "campagne": [45.0, 110.0], "ville": [14.0, 32.0], "nuit": [80.0, 170.0], "donjon": [4.0, 10.0], "mer": [25.0, 60.0],
	"combat": [0.5, 1.0], "boss": [0.3, 0.6]}
const VOL_MUSIQUE := {"titre": -3.0, "campagne": -7.0, "ville": -8.0, "nuit": -10.0, "donjon": -6.0, "mer": -7.0, "combat": -6.0, "boss": -5.0}
var zone := ""
var morceau := ""
var _attente := 0.0                # silence avant le prochain morceau
var _dernier := {}                 # zone -> dernier morceau joué
var _tw_musique: Tween

func zone_voulue() -> String:
	var etat := String(jeu.etat)
	if etat == "titre" or etat == "creation": return "titre"
	# combat (étape 14) : la musique change dès qu'un monstre nous poursuit, et pour les gardiens
	if jeu.get("combat") and jeu.combat.en_combat(): return "boss" if jeu.combat.boss_actif else "combat"
	if jeu.donjon is Interieur: return "ville"
	if jeu.donjon: return "donjon"
	if c.is_empty(): return "campagne"
	if jeu.player and jeu.player.boat: return "mer"
	# un peu d'hystérésis : on ne change pas de musique à chaque pas au bord d'une ville ou au crépuscule
	var vl := float(c.get("ville", 0.0))
	if vl > (0.35 if zone == "ville" else 0.55): return "ville"
	var nf := float(c.get("nuit", 0.0))
	if nf > (0.45 if zone == "nuit" else 0.65): return "nuit"
	return "campagne"

func _musique(delta: float) -> void:
	var z := zone_voulue()
	if z != zone:
		var ancienne := zone
		zone = z
		_fondre((0.9 if z in ["combat", "boss"] else 1.8) if ancienne != "" else 0.01)
		# on entre dans un lieu : sa musique vient vite (sauf la nuit, qui reste calme)
		_attente = {"titre": 0.3, "donjon": 1.5, "ville": 3.0, "mer": 4.0, "campagne": 8.0 if ancienne == "titre" else 20.0, "nuit": 30.0, "combat": 0.2, "boss": 0.1}.get(z, 10.0)
		# après un combat, la musique du lieu revient plus vite
		if ancienne in ["combat", "boss"] and z in ["campagne", "nuit", "donjon"]: _attente = 6.0
		return
	if musique.playing: return
	_attente -= delta
	if _a_charger != "":
		# la musique se charge en arrière-plan : le jeu ne se fige plus au début d'un combat
		if ResourceLoader.load_threaded_get_status(_a_charger) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		_flux_pret(_a_charger); _a_charger = ""
	if _attente <= 0.0: _jouer_morceau()

var _a_charger := ""               # morceau en cours de chargement
var _suivant := ""                 # celui qu'on jouera dès qu'il est prêt

func _flux_pret(chemin: String) -> void:
	var s := ResourceLoader.load_threaded_get(chemin) as AudioStream
	if s == null: return
	var nom := chemin.get_file().get_basename()
	var boucle := nom == "titre" or nom.begins_with("combat") or nom.begins_with("boss")
	if s is AudioStreamOggVorbis: (s as AudioStreamOggVorbis).loop = boucle
	flux[chemin] = s

func _jouer_morceau() -> void:
	var liste: Array = MORCEAUX.get(zone, [])
	if liste.is_empty(): return
	var choix := String(liste[randi() % liste.size()])
	if _suivant in liste: choix = _suivant; _dernier.erase(zone)
	if liste.size() > 1:
		while choix == String(_dernier.get(zone, "")): choix = String(liste[randi() % liste.size()])
	var chemin := "res://assets/musique/%s.ogg" % choix
	if not flux.has(chemin) and ResourceLoader.exists(chemin):
		_a_charger = chemin; _suivant = choix
		ResourceLoader.load_threaded_request(chemin)
		return
	_suivant = ""
	_dernier[zone] = choix
	var s := _flux(chemin, zone in ["titre", "combat", "boss"])
	if s == null: return
	morceau = choix
	if _tw_musique: _tw_musique.kill()
	musique.stream = s
	musique.volume_db = -40.0
	musique.play()
	_tw_musique = create_tween()
	_tw_musique.tween_property(musique, "volume_db", float(VOL_MUSIQUE.get(zone, -7.0)), 2.5)
	_compte("musique")

func _fondre(duree: float) -> void:
	if not musique.playing: morceau = ""; return
	if _tw_musique: _tw_musique.kill()
	_tw_musique = create_tween()
	_tw_musique.tween_property(musique, "volume_db", -45.0, duree)
	_tw_musique.tween_callback(func(): musique.stop(); morceau = "")

func _musique_finie() -> void:
	morceau = ""
	var s: Array = SILENCES.get(zone, [30.0, 60.0])
	_attente = randf_range(float(s[0]), float(s[1]))

# ------------------------------------------------------------------ chaque image
func maj(delta: float) -> void:
	if jeu == null: return
	_t_ctx -= delta
	if _t_ctx <= 0.0:
		_t_ctx = 0.25
		_contexte()
		_cibles()
		_ponctuels(0.25)
		_cloches_heure()
		var don: bool = jeu.donjon != null and (not (jeu.donjon is Interieur) or jeu.donjon.genre in ["eglise", "cathedrale", "palais"])
		_echo(don, 0.75 if don and String(c.get("theme", "")) in ["grotte", "cristal", "lune", "nirvanis"] else 0.5)
	_t_pos -= delta
	if _t_pos <= 0.0:
		_t_pos = 0.5
		_bruits_proches()
	_lits(delta)
	_musique(delta)
	if String(jeu.etat) == "jeu":
		_joueur(delta)
		if not jeu.donjon: _passants(delta)
