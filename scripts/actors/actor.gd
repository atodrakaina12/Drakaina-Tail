class_name Actor extends Node3D
## Un personnage VRM animé par de vraies captures de mouvement (marche, course, attente),
## avec mélange selon la vitesse, foulée calée sur le déplacement et inclinaison dans les virages.

const RT = preload("res://scripts/anim/retarget.gd")
const MODELS := {
	"fille": "res://assets/chars/fille.vrm",
	"homme": "res://assets/chars/homme.vrm",
}
## les coiffures : source (modèle dont on prend les cheveux, « kit » : fichier extrait), coupe (hauteur sous la tête), surfaces laissées
const COIFFURES := {
	"fille": {"nom": "Longs à oreillettes", "source": "fille"},
	"fille_libres": {"nom": "Longs", "source": "fille", "sans": ["HAIR_06"]},
	"fille_mi": {"nom": "Mi-longs", "source": "fille", "coupe": -0.33, "sans": ["HAIR_06"]},
	"homme": {"nom": "Courts en bataille", "source": "homme"},
	"vita": {"nom": "Carré court", "kit": "res://assets/coiffures/vita.res"},
}
static var _kits := {}           # coiffure -> Coiffure prête à greffer
## les tenues : celle d'origine de chaque modèle, et d'autres vêtements greffés (d'un autre modèle, ou d'un kit extrait)
const TENUES := {
	"robe": {"nom": "Robe de Magnélia", "pour": "fille"},
	"aventuriere": {"nom": "Tenue d'aventurière", "pour": "fille", "source": "homme", "principal": "TOPS_01_CLOTH_04"},
	"veste_f": {"nom": "Veste courte", "pour": "fille", "source": "homme", "principal": "TOPS_01_CLOTH_04", "taille": [0.93, 0.0]},
	"legere": {"nom": "Robe légère", "pour": "fille", "kit": "res://assets/tenues/vita.res", "principal": "ONEPICE"},
	"veste": {"nom": "Veste de guilde", "pour": "homme"},
	"courte": {"nom": "Veste courte", "pour": "homme", "source": "homme", "principal": "TOPS_01_CLOTH_04", "taille": [0.93, 0.0]},
	"manteau": {"nom": "Manteau long", "pour": "homme", "source": "homme", "principal": "TOPS_01_CLOTH_04", "taille": [0.95, 1.75]},
}
static var _kits_tenues := {}    # tenue -> Tenue prête à greffer
var tenue_id := ""               # "" : la tenue d'origine du modèle
var _principal_tenue := ""       # la pièce teinte avec « Haut » pour cette tenue
static var _invisible: ShaderMaterial
var coiffure_id := ""            # "" : les cheveux du modèle
var _cle_visage := ""
static var _libs := {}        # modèle -> [AnimationLibrary, vitesses]
static var _src := {}         # source -> Retarget.Src

var model_name := "fille"
var model: Node3D
var pivot: Node3D
var skel: Skeleton3D
var ap: AnimationPlayer
var tree: AnimationTree
var secondary: Node
var walk_speed := 1.4
var run_speed := 3.6
var speed := 0.0
var lean := 0.0
var pitch := 0.0
var air := 0.0
var idle_var := 0.0
var poses: PosesDuCorps          # saut, réception, nage : par-dessus les animations
var vy := 0.0                    # vitesse verticale (le joueur la donne à chaque image)
var nage_cible := 0.0            # 1 : dans l'eau
var nage_vitesse := 0.0          # 0 sur place, 1 crawl
var _vy_min := 0.0
var _en_l_air := false

static func _source(path: String):
	if not _src.has(path): _src[path] = RT.load_source(path)
	return _src[path]

## les gestes de combat (nom -> clip KayKit)
const ACTIONS := {
	"coup1": "Melee_Unarmed_Attack_Punch_A", "coup2": "Melee_1H_Attack_Slice_Horizontal", "coup3": "Melee_Unarmed_Attack_Kick",
	"coup4": "Melee_2H_Attack_Spin", "estoc": "Melee_1H_Attack_Stab", "garde": "Melee_Unarmed_Idle",
	"tir": "Ranged_Magic_Shoot", "incanter": "Ranged_Magic_Spellcasting", "lever": "Ranged_Magic_Raise", "invoquer": "Ranged_Magic_Summon",
	"esquive": "Dodge_Forward", "esquive_ar": "Dodge_Backward", "esquive_g": "Dodge_Left", "esquive_d": "Dodge_Right",
	"touche": "Hit_A", "touche2": "Hit_B", "mort": "Death_A", "boire": "Use_Item", "ramasser": "PickUp", "lancer": "Throw",
	"joie": "Cheering", "salut": "Waving", "toucher": "Interact",
}

static func _source_kaykit():
	var p := "res://assets/anims/kaykit.glb"
	if not _src.has(p): _src[p] = RT.load_source(p, RT.MAP_KAYKIT, "T-Pose")
	return _src[p]

## le modèle peut-il être chargé ? (un fichier absent du jeu ne doit jamais le fermer)
static func modele_dispo(nom: String) -> bool:
	return MODELS.has(nom) and ResourceLoader.exists(String(MODELS[nom]))

static var _scenes := {}         # modèle -> PackedScene, gardée en mémoire (relire le fichier figeait le jeu 200 ms par habitant)
static func _scene_modele(nom: String) -> PackedScene:
	if _scenes.has(nom): return _scenes[nom]
	if not modele_dispo(nom): return null
	_scenes[nom] = load(String(MODELS[nom])) as PackedScene
	return _scenes[nom]

func setup(name_: String, coiffure := "", tenue := "") -> void:
	if not MODELS.has(name_): name_ = "fille"
	var ps := _scene_modele(name_)
	if ps == null and name_ != "fille":
		push_error("Modèle « %s » introuvable : la Fille le remplace." % name_)
		name_ = "fille"; coiffure = ""
		ps = _scene_modele(name_)
	model_name = name_
	pivot = Node3D.new(); pivot.name = "Pivot"; add_child(pivot)
	model = ps.instantiate()
	pivot.add_child(model)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	secondary = model.find_child("secondary", true, false)
	_poser_tenue(tenue)
	_poser_coiffure(coiffure)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var root: Node = ap.get_node(ap.root_node)
	var skp := String(root.get_path_to(skel))
	if not _libs.has(name_):
		var lib := AnimationLibrary.new()
		var xb = _source("res://assets/anims/Xbot.glb")
		var clips := {
			"idle": [xb, "idle"], "walk": [xb, "walk"], "run": [xb, "run"],
			"idle2": [xb, "idle"], "agree": [xb, "agree"], "shake": [xb, "headShake"],
		}
		var speeds := {}
		for c in clips:
			var a: Animation = RT.bake(clips[c][0], clips[c][1], skel, skp, {"loop": Animation.LOOP_LINEAR})
			lib.add_animation(c, a)
			speeds[c] = a.get_meta("natural_speed", 0.0)
		# combat, magie, esquives, gestes : animations KayKit (Kay Lousberg, CC0), reciblées sur le modèle
		var kk = _source_kaykit()
		for c in ACTIONS:
			if not kk.anims.has(ACTIONS[c]): continue
			var a2: Animation = RT.bake(kk, ACTIONS[c], skel, skp, {"loop": Animation.LOOP_LINEAR if c == "garde" else Animation.LOOP_NONE, "bras": 0.8})
			lib.add_animation(c, a2)
		_libs[name_] = [lib, speeds]
	var entry: Array = _libs[name_]
	ap.add_animation_library("m", entry[0])
	var sp: Dictionary = entry[1]
	walk_speed = clampf(sp.get("walk", 1.4), 1.0, 2.0)
	run_speed = clampf(sp.get("run", 3.6), 2.6, 5.0)
	_build_tree()
	poses = PosesDuCorps.new(); poses.name = "Poses"
	skel.add_child(poses)

# ---------------------------------------------------------------- coiffures
## les cheveux d'origine du modèle, sans greffe ni coupe ?
static func coiffure_native(model: String, id: String) -> bool:
	if id == "" or not COIFFURES.has(id): return true
	var d: Dictionary = COIFFURES[id]
	return String(d.get("source", "-")) == model and not d.has("coupe") and not d.has("sans")

static func _kit(id: String) -> Coiffure:
	if _kits.has(id): return _kits[id]
	var d: Dictionary = COIFFURES[id]
	var c: Coiffure = null
	if d.has("kit"):
		if ResourceLoader.exists(String(d.kit)):
			c = load(String(d.kit)) as Coiffure
			if c: c.charger_textures()
	elif String(d.get("source", "")) != "":
		var ps := _scene_modele(String(d.source))
		if ps == null: return null      # modèle source absent : pas de greffe (sans mettre en cache)
		var inst: Node = ps.instantiate()
		c = Coiffure.extraire(inst, String(d.nom), "c_%s_" % id, PackedStringArray(d.get("sans", [])))
		inst.free()
	if c and d.has("coupe"): c = c.coupee(float(d.coupe))
	_kits[id] = c
	return c

func _poser_coiffure(id: String) -> void:
	coiffure_id = id if COIFFURES.has(id) else ""
	if coiffure_native(model_name, coiffure_id): return
	var c: Coiffure = _kit(coiffure_id)
	if c == null:
		coiffure_id = ""   # coiffure indisponible : on garde les cheveux du modèle plutôt qu'une tête sans cheveux
		return
	_cacher_cheveux()
	_greffer(c)
	if secondary and secondary.has_method("_ready"):
		# les ressorts sont repris de zéro (le module VRM ne vide pas lui-même cette liste)
		if "springs_centers" in secondary: secondary.springs_centers = PackedInt32Array()
		secondary._ready()

## cache les cheveux du modèle (maillage ou surfaces) et retire les ressorts de ses mèches
func _cacher_cheveux() -> void:
	if _invisible == null:
		_invisible = ShaderMaterial.new(); _invisible.shader = Shader.new()
		_invisible.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() { discard; }\n"
	var natifs := {}
	for b in Coiffure.os_meches(skel): natifs[skel.get_bone_name(b)] = true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null: continue
		var caches := []; var tous := true
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat and Coiffure.est_cheveux(mat.resource_name): caches.append(i)
			else: tous = false
		if caches.is_empty(): continue
		if tous: m.visible = false; m.set_meta("cache", true)
		else: _cacher_surfaces(m, caches)
	if secondary:
		var garder := []
		for sb in secondary.spring_bones:
			if sb and not sb.joint_nodes.is_empty() and natifs.has(String(sb.joint_nodes[0])): continue
			garder.append(sb)
		var arr = secondary.spring_bones.duplicate()   # copie : le tableau peut être partagé par toutes les instances du modèle
		arr.clear()
		for sb in garder: arr.append(sb)
		secondary.spring_bones = arr

## greffe une coiffure sur la tête : os des mèches, maillages liés au squelette, ressorts ; à l'échelle du crâne
## cache ces surfaces (on garde la liste de celles déjà cachées : cheveux et vêtements)
func _cacher_surfaces(m: MeshInstance3D, idx: Array) -> void:
	if _invisible == null:
		_invisible = ShaderMaterial.new(); _invisible.shader = Shader.new()
		_invisible.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() { discard; }\n"
	var deja: Array = m.get_meta("surfaces_cachees", [])
	for i in idx:
		if not (i in deja): deja.append(i)
		m.set_surface_override_material(i, _invisible)
	m.set_meta("surfaces_cachees", deja)
	var tout := true
	for i in m.mesh.get_surface_count():
		if not (i in deja): tout = false
	if tout: m.visible = false; m.set_meta("cache", true)

# ---------------------------------------------------------------- tenues
## les tenues que ce modèle peut porter (la première : celle d'origine)
static func tenues_de(model: String) -> Array:
	var l := []
	for id in TENUES:
		var d: Dictionary = TENUES[id]
		if String(d.get("pour", "")) != model: continue
		if d.has("kit") and not ResourceLoader.exists(String(d.kit)): continue
		if d.has("source") and not modele_dispo(String(d.source)): continue
		l.append(id)
	return l

static func tenue_native(id: String) -> bool:
	if id == "" or not TENUES.has(id): return true
	var d: Dictionary = TENUES[id]
	return not d.has("source") and not d.has("kit") and not d.has("cacher")

## la tenue prête à greffer (extraite une fois de son modèle, ou chargée de son kit)
static func _kit_tenue(id: String) -> Tenue:
	if _kits_tenues.has(id): return _kits_tenues[id]
	var d: Dictionary = TENUES[id]
	var t: Tenue = null
	if d.has("kit"):
		if ResourceLoader.exists(String(d.kit)):
			t = load(String(d.kit)) as Tenue
			if t: t.charger_textures()
	elif d.has("source"):
		var ps := _scene_modele(String(d.source))
		if ps == null: return null
		var inst: Node = ps.instantiate()
		t = Tenue.extraire(inst, String(d.nom), "t_%s_" % id)
		inst.free()
		if d.has("taille"): t = t.taillee(float(d.taille[0]), float(d.taille[1]))
	_kits_tenues[id] = t
	return t

func _poser_tenue(id: String) -> void:
	tenue_id = ""; _principal_tenue = ""
	if id == "" or not TENUES.has(id): return
	var d: Dictionary = TENUES[id]
	if String(d.get("pour", "")) != model_name: return
	if tenue_native(id): tenue_id = id; return
	if d.has("cacher"):
		# la même tenue, sans certaines pièces (la veste…)
		_cacher_vetements(PackedStringArray(d.cacher))
		tenue_id = id; _principal_tenue = String(d.get("principal", ""))
		return
	var t := _kit_tenue(id)
	if t == null or t.maillages.is_empty(): return      # tenue indisponible : on garde celle d'origine
	_cacher_vetements(PackedStringArray())
	_greffer_tenue(t)
	tenue_id = id; _principal_tenue = String(d.get("principal", ""))

## cache les vêtements du modèle (tous, ou seulement ces pièces), et les ressorts de leurs jupes et de leurs pans
func _cacher_vetements(pieces: PackedStringArray) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.name.begins_with("Tenue_") or m.name.begins_with("Coiffure_"): continue
		var caches := []
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat == null or not Tenue.est_vetement(mat.resource_name): continue
			var garder := not pieces.is_empty()
			for pc in pieces:
				if mat.resource_name.to_upper().contains(String(pc).to_upper()): garder = false
			if not garder: caches.append(i)
		if not caches.is_empty(): _cacher_surfaces(m, caches)

func _greffer_tenue(t: Tenue) -> void:
	for i in t.os_noms.size():
		var idx := skel.find_bone(t.os_noms[i])
		if idx < 0: idx = skel.add_bone(t.os_noms[i])
		var pi := skel.find_bone(t.os_parents[i])
		if pi >= 0 and pi != idx: skel.set_bone_parent(idx, pi)
		skel.set_bone_rest(idx, t.os_repos[i])
		skel.reset_bone_pose(idx)
	for m in t.maillages.size():
		var mi := MeshInstance3D.new(); mi.name = "Tenue_%d" % m
		mi.mesh = t.maillages[m]
		var sk := Skin.new()
		var ps: Array = t.poses[m]
		for b in t.liaisons[m].size():
			var nm: String = t.liaisons[m][b]
			if skel.find_bone(nm) < 0: nm = "Hips"
			sk.add_named_bind(nm, ps[b])
		mi.skin = sk
		skel.add_child(mi)
		mi.skeleton = NodePath("..")
		mi.custom_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3.0, 3.0, 3.0))
	if secondary:
		for r in t.ressorts: secondary.spring_bones.append(r)

func _greffer(c: Coiffure) -> void:
	var hb := skel.find_bone("Head")
	if hb < 0: return
	var ht := skel.get_bone_global_rest(hb)
	var crane := Coiffure.boite_crane(model, skel)
	var cs := c.crane
	var k := 1.0
	if cs.size.x > 0.01 and crane.size.x > 0.01:
		k = (crane.size.x / cs.size.x + crane.size.y / maxf(cs.size.y, 0.01) + crane.size.z / maxf(cs.size.z, 0.01)) / 3.0
	# repère de la tête d'origine -> repère de la tête de ce personnage (centres des crânes alignés)
	var a := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), crane.get_center() - cs.get_center() * k)
	for i in c.os_noms.size():
		var idx := skel.find_bone(c.os_noms[i])
		if idx < 0: idx = skel.add_bone(c.os_noms[i])
		var pn := c.os_parents[i]
		var pi := hb if pn == "" else skel.find_bone(pn)
		skel.set_bone_parent(idx, pi)
		var r: Transform3D = c.os_repos[i]
		r = Transform3D(r.basis, a * r.origin) if pn == "" else Transform3D(r.basis, r.origin * k)
		skel.set_bone_rest(idx, r)
		skel.reset_bone_pose(idx)
	for m in c.maillages.size():
		var mi := MeshInstance3D.new(); mi.name = "Coiffure_%d" % m
		mi.mesh = c.maillages[m]
		var sk := Skin.new()
		for nm in c.liaisons[m]:
			var bi := skel.find_bone(nm)
			var n2 := nm
			if bi < 0: bi = hb; n2 = skel.get_bone_name(hb)
			sk.add_named_bind(n2, skel.get_bone_global_rest(bi).affine_inverse() * ht * a)
		mi.skin = sk
		skel.add_child(mi)
		mi.skeleton = NodePath("..")
		mi.custom_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3.0, 3.0, 3.0))
	if secondary:
		for r in c.ressorts: secondary.spring_bones.append(r)

func _build_tree():
	tree = AnimationTree.new(); tree.name = "Anim"
	model.add_child(tree)
	tree.anim_player = tree.get_path_to(ap)
	var bt := AnimationNodeBlendTree.new()
	var bs := AnimationNodeBlendSpace1D.new()
	bs.sync = true
	bs.min_space = 0.0; bs.max_space = 10.0
	var idle_bs := AnimationNodeBlendSpace1D.new()
	idle_bs.min_space = 0.0; idle_bs.max_space = 1.0
	var ia := AnimationNodeAnimation.new(); ia.animation = "m/idle"
	var ib := AnimationNodeAnimation.new(); ib.animation = "m/idle2"
	idle_bs.add_blend_point(ia, 0.0, -1, "a"); idle_bs.add_blend_point(ib, 1.0, -1, "b")
	bs.add_blend_point(idle_bs, 0.0, -1, "idle")
	var wa := AnimationNodeAnimation.new(); wa.animation = "m/walk"
	bs.add_blend_point(wa, walk_speed, -1, "walk")
	var ra := AnimationNodeAnimation.new(); ra.animation = "m/run"
	bs.add_blend_point(ra, run_speed, -1, "run")
	bt.add_node("loco", bs, Vector2(0, 0))
	var ts := AnimationNodeTimeScale.new()
	bt.add_node("ts", ts, Vector2(200, 0))
	bt.connect_node("ts", 0, "loco")
	# actions par-dessus : « coup » pour tout le corps (attaques, esquives, coups reçus), « haut » pour le buste
	# et les bras seulement (sorts, potions) : les jambes continuent de courir
	var coup := AnimationNodeOneShot.new(); coup.fadein_time = 0.07; coup.fadeout_time = 0.2
	var haut := AnimationNodeOneShot.new(); haut.fadein_time = 0.1; haut.fadeout_time = 0.25
	haut.filter_enabled = true
	var root: Node = ap.get_node(ap.root_node)
	var skp := String(root.get_path_to(skel))
	for i in skel.get_bone_count():
		var nm := skel.get_bone_name(i)
		if nm in ["Spine", "Chest", "UpperChest", "Neck", "Head"] or nm.contains("Shoulder") or nm.contains("Arm") or nm.contains("Hand") \
			or nm.contains("Thumb") or nm.contains("Index") or nm.contains("Middle") or nm.contains("Ring") or nm.contains("Little"):
			haut.set_filter_path(NodePath(skp + ":" + nm), true)
	var act := AnimationNodeAnimation.new(); act.animation = "m/idle"
	var act_h := AnimationNodeAnimation.new(); act_h.animation = "m/idle"
	bt.add_node("act", act, Vector2(200, 200)); bt.add_node("act_h", act_h, Vector2(400, 200))
	bt.add_node("ts_act", AnimationNodeTimeScale.new(), Vector2(300, 200)); bt.add_node("ts_h", AnimationNodeTimeScale.new(), Vector2(500, 200))
	bt.add_node("coup", coup, Vector2(400, 0)); bt.add_node("haut", haut, Vector2(600, 0))
	bt.connect_node("ts_act", 0, "act"); bt.connect_node("ts_h", 0, "act_h")
	bt.connect_node("coup", 0, "ts"); bt.connect_node("coup", 1, "ts_act")
	bt.connect_node("haut", 0, "coup"); bt.connect_node("haut", 1, "ts_h")
	bt.connect_node("output", 0, "haut")
	tree.tree_root = bt
	tree.active = true
	tree.set("parameters/ts/scale", 1.0)
	tree.set("parameters/ts_act/scale", 1.0)
	tree.set("parameters/ts_h/scale", 1.0)

## joue un geste (ACTIONS) par-dessus la marche : tout le corps, ou le haut seulement ; rend sa durée
func action(nom: String, haut := false, vitesse := 1.0) -> float:
	var n := "m/" + nom
	if tree == null or not ap.has_animation(n): return 0.0
	var bt: AnimationNodeBlendTree = tree.tree_root
	(bt.get_node("act_h" if haut else "act") as AnimationNodeAnimation).animation = n
	tree.set("parameters/%s/scale" % ("ts_h" if haut else "ts_act"), vitesse)
	tree.set("parameters/%s/request" % ("haut" if haut else "coup"), AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	return ap.get_animation(n).length / maxf(vitesse, 0.01)

func arreter_action() -> void:
	if tree == null: return
	tree.set("parameters/coup/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	tree.set("parameters/haut/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func en_action() -> bool:
	return tree != null and (bool(tree.get("parameters/coup/active")) or bool(tree.get("parameters/haut/active")))

## à terre (mort) : l'animation reste sur sa dernière image ; relever() rend la marche
func tomber() -> void:
	tree.active = false
	ap.play("m/mort", 0.15)

func relever() -> void:
	ap.stop()
	tree.active = true

## vitesse (m/s), virage (rad/s), en l'air
func drive(delta: float, spd: float, turn: float, accel: float, in_air: bool):
	speed = spd
	var pos := clampf(spd, 0.0, run_speed)
	tree.set("parameters/loco/blend_position", pos)
	var sc := 1.0
	# au-delà de la course naturelle : on allonge la foulée plutôt que d'accélérer les jambes
	if spd > run_speed: sc = pow(spd / run_speed, 0.5)
	elif spd > walk_speed * 0.5 and spd < walk_speed: sc = lerpf(0.85, 1.0, (spd - walk_speed * 0.5) / (walk_speed * 0.5))
	air = move_toward(air, 1.0 if in_air else 0.0, delta * 6.0)
	if air > 0.0: sc = lerpf(sc, 0.25, air)
	# saut, retombée, réception
	if in_air: _vy_min = minf(_vy_min, vy)
	elif _en_l_air:
		if _vy_min < -5.0 and poses: poses.reception = clampf((-_vy_min - 5.0) / 6.0 + 0.55, 0.0, 1.0)
		_vy_min = 0.0
	_en_l_air = in_air
	if poses:
		poses.saut = air if nage_cible < 0.5 else 0.0
		poses.vy = vy
		poses.reception = move_toward(poses.reception, 0.0, delta * 3.2)
		poses.nage = move_toward(poses.nage, nage_cible, delta * 2.5)
		poses.nage_v = lerpf(poses.nage_v, nage_vitesse, 1.0 - exp(-delta * 2.5))
		if poses.nage > 0.0: sc = lerpf(sc, 0.4, poses.nage)
	tree.set("parameters/ts/scale", sc)
	# légère variation de l'attente (respiration, poids d'une jambe sur l'autre)
	idle_var = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.00011 + get_instance_id() % 97)
	tree.set("parameters/loco/idle/blend_position", idle_var)
	# inclinaison dans les virages et en accélérant
	var target_lean := clampf(-turn * spd * 0.022, -0.2, 0.2)
	lean = lerpf(lean, target_lean, 1.0 - exp(-delta * 6.0))
	var target_pitch := clampf(accel * 0.012, -0.06, 0.1)
	pitch = lerpf(pitch, target_pitch, 1.0 - exp(-delta * 5.0))
	pivot.rotation = Vector3(pitch, 0.0, lean)

## ---------------------------------------------------------------- apparence (création du personnage)
## palettes : la première couleur de chaque liste (blanc) garde la couleur d'origine du modèle
const SKINS := [Color(1, 1, 1), Color(1.0, 0.95, 0.92), Color(0.98, 0.88, 0.8), Color(0.95, 0.82, 0.7), Color(0.9, 0.74, 0.6), Color(0.84, 0.66, 0.52),
	Color(0.76, 0.58, 0.45), Color(0.66, 0.48, 0.36), Color(0.56, 0.4, 0.3), Color(0.46, 0.32, 0.24), Color(0.38, 0.27, 0.21), Color(0.3, 0.21, 0.17)]
const HAIRS := [Color(1, 1, 1), Color(0.07, 0.06, 0.07), Color(0.2, 0.12, 0.08), Color(0.38, 0.24, 0.14), Color(0.7, 0.28, 0.1), Color(0.5, 0.16, 0.1),
	Color(0.85, 0.65, 0.32), Color(0.93, 0.88, 0.75), Color(0.95, 0.95, 0.97), Color(0.55, 0.55, 0.58), Color(0.95, 0.45, 0.65), Color(0.85, 0.1, 0.12),
	Color(0.2, 0.35, 0.85), Color(0.1, 0.13, 0.35), Color(0.2, 0.65, 0.35), Color(0.5, 0.25, 0.75), Color(0.15, 0.7, 0.75), Color(0.95, 0.5, 0.12)]
const EYES := [Color(1, 1, 1), Color(0.4, 0.25, 0.12), Color(0.55, 0.4, 0.18), Color(0.2, 0.6, 0.3), Color(0.25, 0.45, 0.9), Color(0.5, 0.75, 1.0),
	Color(0.55, 0.58, 0.62), Color(0.9, 0.6, 0.15), Color(0.85, 0.15, 0.15), Color(0.55, 0.3, 0.85), Color(1.0, 0.82, 0.3), Color(0.08, 0.08, 0.1)]
const CLOTHES := [Color(1, 1, 1), Color(0.95, 0.95, 0.93), Color(0.08, 0.08, 0.09), Color(0.45, 0.45, 0.48), Color(0.75, 0.12, 0.12), Color(0.45, 0.08, 0.12),
	Color(0.9, 0.45, 0.1), Color(0.95, 0.8, 0.2), Color(0.2, 0.55, 0.25), Color(0.1, 0.3, 0.18), Color(0.15, 0.35, 0.8), Color(0.08, 0.12, 0.3),
	Color(0.15, 0.6, 0.65), Color(0.42, 0.22, 0.65), Color(0.95, 0.55, 0.7), Color(0.4, 0.25, 0.15), Color(0.8, 0.7, 0.52), Color(0.85, 0.65, 0.25)]
const MARQUES := [Color(0.82, 0.12, 0.16), Color(0.95, 0.45, 0.65), Color(0.15, 0.3, 0.85), Color(0.45, 0.75, 1.0), Color(0.2, 0.6, 0.3), Color(0.5, 0.25, 0.8),
	Color(0.05, 0.05, 0.06), Color(0.96, 0.96, 0.96), Color(0.9, 0.7, 0.25), Color(0.95, 0.5, 0.12), Color(0.15, 0.7, 0.72), Color(0.5, 0.5, 0.55)]
## emplacements de la marque de guilde : os, décalage (repère de l'os en pose T, le modèle regarde vers +Z), sens de projection
## la pièce principale du haut, teinte avec « Haut » (les autres prennent « Détails du haut ») : la veste du garçon, la robe de la fille
const HAUT_PRINCIPAL := {"homme": "TOPS_01_CLOTH_04", "fille": "TOPS_01_CLOTH_01"}
const EPAISSEUR_MARQUE := 0.09   # la marque traverse jusqu'à 9 cm de part et d'autre (robes amples), seulement sur les faces de son côté
const PLACES_MARQUE := {
	"main_droite": ["RightHand", Vector3(-0.045, 0.022, 0.0), "haut", 0.075],
	"main_gauche": ["LeftHand", Vector3(0.045, 0.022, 0.0), "haut", 0.075],
	"epaule_droite": ["RightUpperArm", Vector3(-0.035, 0.05, 0.0), "haut", 0.11],
	"epaule_gauche": ["LeftUpperArm", Vector3(0.035, 0.05, 0.0), "haut", 0.11],
	"bras_droit": ["RightUpperArm", Vector3(-0.13, 0.045, 0.0), "haut", 0.1],
	"bras_gauche": ["LeftUpperArm", Vector3(0.13, 0.045, 0.0), "haut", 0.1],
	"cou": ["Neck", Vector3(0.045, 0.035, 0.0), "gauche", 0.07],
	"ventre": ["Spine", Vector3(0.0, 0.02, 0.1), "devant", 0.12],
	"dos": ["UpperChest", Vector3(0.0, 0.06, -0.12), "derriere", 0.16],
	"cuisse_gauche": ["LeftUpperLeg", Vector3(0.075, -0.16, 0.0), "gauche", 0.12],
}
static var _gris := {}            # texture d'origine -> [texture en gris, luminance moyenne]
var look_actuel := {}
var _formes := {}                 # forme du visage -> poids
var _os_echelle := {}             # os -> échelle
var _os_pos := {}                 # os -> décalage de position
var marque: Decal                  # repli pour les modèles sans MToon (Ato, Violette)
var _marque_def := []              # [os, décalage, base, taille]
var _mats_marque := []             # matériaux MToon qui portent la marque
var _mats_surface := {}            # « instance:surface » -> la copie du matériau de cette surface (réutilisée)

func supports(part: String) -> bool:
	if model_name == "fille" or model_name == "homme": return true
	return part in ["peau", "tenue", "haut", "taille", "corps", "marque"]

## texture en niveaux de gris (pour teindre cheveux et vêtements de n'importe quelle couleur)
static func _echantillons(img: Image) -> Array:
	var petit: Image = img.duplicate() as Image
	if petit.get_format() != Image.FORMAT_RGBA8: petit.convert(Image.FORMAT_RGBA8)
	petit.resize(64, 64, Image.INTERPOLATE_NEAREST)
	var r := []
	for y in 64:
		for x in 64:
			var c := petit.get_pixel(x, y)
			if c.a > 0.5: r.append(c)
	r.sort_custom(func(a: Color, b: Color): return a.r + a.g + a.b < b.r + b.g + b.b)
	return r

## texture en gris, ramenée pour que le ton de base du tissu (70e centile) vaille environ 0,85 : la couleur choisie
## devient alors celle du tissu, les plis plus sombres et les broderies plus claires restent visibles
## l'image en gris ramenée à son ton de base : [image, luminance obtenue]
static func image_grise(img: Image) -> Array:
	img = img.duplicate() as Image
	if img.is_compressed(): img.decompress()
	var e := _echantillons(img)
	var base := 0.5
	if e.size() >= 12:
		var c: Color = e[int(e.size() * 0.7)]
		base = maxf((c.r + c.g + c.b) / 3.0, 0.03)
	var f := clampf(0.85 / base, 0.6, 4.0)
	img.adjust_bcs(f, 1.0, 0.0)
	return [img, clampf(base * f, 0.1, 1.0)]

## les textures en gris préparées une fois pour toutes (compressées pour la carte graphique) : tools/teintes/gris.gd
static var _preparees := {}
static func _charger_preparees() -> void:
	if not _preparees.is_empty() or not FileAccess.file_exists("res://assets/teintes/teintes.json"): return
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/teintes/teintes.json"))
	if d is Dictionary: _preparees = d
	if _preparees.is_empty(): _preparees = {"": []}

static func _texture_grise(t: Texture2D) -> Array:
	if t == null: return [null, 1.0]
	if _gris.has(t): return _gris[t]
	_charger_preparees()
	var p: Array = _preparees.get(t.resource_path, [])
	if p.size() == 2 and ResourceLoader.exists(String(p[0])):
		var r0 := [load(String(p[0])), float(p[1])]
		_gris[t] = r0
		return r0
	var img := t.get_image()
	if img == null: return [t, 1.0]
	var g := image_grise(img)
	var gi: Image = g[0]
	gi.generate_mipmaps()
	var r := [ImageTexture.create_from_image(gi), g[1]]
	_gris[t] = r
	return r

## couleur de base d'une texture (peau) : moyenne des tons entre la médiane et le 90e centile
static var _bases := {}
static func _couleur_base(t: Texture2D) -> Color:
	if t == null: return Color.WHITE
	if _bases.has(t): return _bases[t]
	var img := t.get_image()
	if img == null: return Color.WHITE
	img = img.duplicate() as Image
	if img.is_compressed(): img.decompress()
	var e := _echantillons(img)
	var c := Color(0, 0, 0); var n := 0
	for k in range(int(e.size() * 0.5), int(e.size() * 0.9)):
		c += e[k]; n += 1
	var r := Color(c.r / n, c.g / n, c.b / n) if n > 0 else Color.WHITE
	_bases[t] = r
	return r

## quelle couleur du look pour ce matériau (null : on n'y touche pas) ; [couleur, teindre en gris ?]
func _role(nm: String, look: Dictionary) -> Array:
	nm = nm.to_upper()
	if nm.contains("_HAIR"): return [look.cheveux, true]
	if nm.contains("FACEBROW"): return [look.cheveux * 0.8 if look.cheveux != Color.WHITE else Color.WHITE, true]
	if nm.contains("_SKIN") or nm.begins_with("BODY_"): return [look.peau, false, "rapport"]
	if nm.contains("EYEIRIS"): return [look.yeux, true]
	if nm.contains("TOPS") or nm.contains("ONEPIECE") or nm.contains("ONEPICE"):
		var principal: String = _principal_tenue if _principal_tenue != "" else HAUT_PRINCIPAL.get(model_name, "CLOTH_01")
		return [look.haut if nm.contains(principal) or nm.ends_with("CLOTH (INSTANCE)") else look.details, true]
	if nm.begins_with("CLOTHING"): return [look.haut, true]
	if nm.contains("BOTTOMS"): return [look.bas, true]
	if nm.contains("SHOES"): return [look.chaussures, true]
	return []

## le look complet, avec ses valeurs par défaut (et les anciennes clés « tenue » et « accents »)
static func _coul(look: Dictionary, k: String, d := Color.WHITE) -> Color:
	return Sauvegarde.couleur(look.get(k, d), d)

static func look_complet(look: Dictionary) -> Dictionary:
	var tenue: Color = _coul(look, "tenue")
	var acc: Color = _coul(look, "accents")
	return {
		"model": {"ato": "homme", "violette": "fille"}.get(String(look.get("model", "fille")), String(look.get("model", "fille"))),
		"taille": float(look.get("taille", 1.0)), "corpulence": float(look.get("corpulence", 0.0)),
		"carrure": float(look.get("carrure", 0.0)), "tete": float(look.get("tete", 0.0)),
		"yeux_taille": float(look.get("yeux_taille", 0.0)), "regard": float(look.get("regard", 0.0)),
		"sourcils": float(look.get("sourcils", 0.0)), "bouche": float(look.get("bouche", 0.0)),
		"sourire": float(look.get("sourire", 0.0)), "crocs": int(look.get("crocs", 0)),
		"peau": _coul(look, "peau"), "cheveux": _coul(look, "cheveux"), "yeux": _coul(look, "yeux"),
		"haut": Sauvegarde.couleur(look.get("haut", tenue), tenue), "details": _coul(look, "details"),
		"bas": Sauvegarde.couleur(look.get("bas", acc), acc), "chaussures": Sauvegarde.couleur(look.get("chaussures", acc), acc),
		"marque": String(look.get("marque", "main_droite")), "marque_couleur": Sauvegarde.couleur(look.get("marque_couleur", MARQUES[0]), MARQUES[0]),
		"coiffure": String(look.get("coiffure", "")), "tenue": String(look.get("tenue", "")),
		"visage_largeur": float(look.get("visage_largeur", 0.0)), "machoire": float(look.get("machoire", 0.0)),
		"menton": float(look.get("menton", 0.0)), "joues": float(look.get("joues", 0.0)), "nez": float(look.get("nez", 0.0)),
		"yeux_ecart": float(look.get("yeux_ecart", 0.0)), "yeux_hauteur": float(look.get("yeux_hauteur", 0.0)),
	}

func apply_look(look_in: Dictionary):
	var look := look_complet(look_in)
	look_actuel = look
	_mats_marque.clear()
	# 0) traits du visage : le maillage du visage est déformé (seulement si les traits ont changé)
	var face := model.find_child("Face", true, false) as MeshInstance3D
	if face and supports("visage"):
		if not face.has_meta("maillage_origine"): face.set_meta("maillage_origine", face.mesh)
		var cle := ""
		for n in Visage.TRAITS: cle += "%.3f," % float(look.get(n, 0.0))
		if cle != _cle_visage:
			_cle_visage = cle
			var orig: ArrayMesh = face.get_meta("maillage_origine")
			var dm := Visage.deformer(orig, look)
			face.mesh = dm if dm else orig
	# 1) couleurs : peau teintée, cheveux, yeux et vêtements teints à partir d'une texture en gris.
	# Chaque surface garde UNE copie de son matériau, réglée à nouveau à chaque changement (avant : une copie
	# neuve à chaque clic ou à chaque cran de curseur, des milliers de matériaux créés puis jetés).
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		m.layers = 1 | 2
		if m.has_meta("cache"): continue
		var caches: Array = m.get_meta("surfaces_cachees", [])
		for i in m.mesh.get_surface_count():
			if i in caches: continue
			var base: Material = m.mesh.surface_get_material(i)
			if base == null: continue
			var role := _role(base.resource_name, look)
			if role.is_empty():
				if m.get_surface_override_material(i) != null: m.set_surface_override_material(i, null)
				continue
			var c: Color = role[0]
			var gris: bool = role[1] and c != Color.WHITE
			var cle_m := "%d:%d" % [m.get_instance_id(), i]
			var mat: Material = _mats_surface.get(cle_m)
			if mat == null or mat.get_meta("base", null) != base:
				mat = base.duplicate()
				mat.set_meta("base", base)
				_mats_surface[cle_m] = mat
			if mat is ShaderMaterial and not base.resource_name.to_upper().contains("HAIR") and not base.resource_name.to_upper().contains("EYE"):
				_mats_marque.append(mat)
			if mat is ShaderMaterial:
				var sm := mat as ShaderMaterial
				var bsm := base as ShaderMaterial
				# on repart des valeurs du matériau d'origine (textures, couleurs)
				var tex0 = bsm.get_shader_parameter("_MainTex")
				sm.set_shader_parameter("_MainTex", tex0)
				sm.set_shader_parameter("_ShadeTexture", bsm.get_shader_parameter("_ShadeTexture"))
				# visage : ombre douce et décalée (sinon le seuil franc du rendu « toon » dessine des pavés clairs sur les joues)
				if base.resource_name.to_upper().contains("FACE_00_SKIN"):
					var sh = bsm.get_shader_parameter("_ShadeShift")
					if sh is float and sh > 0.2:
						sm.set_shader_parameter("_ShadeShift", -0.05); sm.set_shader_parameter("_ShadeToony", 0.3)
				var oc = bsm.get_shader_parameter("_Color")
				var os = bsm.get_shader_parameter("_ShadeColor")
				var k := 1.0
				if role.size() > 2 and c != Color.WHITE:
					var b0 := _couleur_base(tex0)
					c = Color(clampf(c.r / maxf(b0.r, 0.05), 0.2, 3.0), clampf(c.g / maxf(b0.g, 0.05), 0.2, 3.0), clampf(c.b / maxf(b0.b, 0.05), 0.2, 3.0))
				if gris:
					var g := _texture_grise(tex0)
					if g[0]:
						sm.set_shader_parameter("_MainTex", g[0]); sm.set_shader_parameter("_ShadeTexture", g[0])
						k = 1.0 / float(g[1])
						oc = Color.WHITE; os = Color(0.8, 0.8, 0.85)
				if oc is Color: sm.set_shader_parameter("_Color", Color((oc as Color).r * c.r * k, (oc as Color).g * c.g * k, (oc as Color).b * c.b * k, (oc as Color).a))
				if os is Color: sm.set_shader_parameter("_ShadeColor", Color((os as Color).r * c.r * k, (os as Color).g * c.g * k, (os as Color).b * c.b * k, (os as Color).a))
			elif mat is StandardMaterial3D:
				var st := mat as StandardMaterial3D
				var bst := base as StandardMaterial3D
				st.albedo_texture = bst.albedo_texture
				var k := 1.0
				if gris and bst.albedo_texture:
					var g := _texture_grise(bst.albedo_texture)
					if g[0]: st.albedo_texture = g[0]; k = 1.0 / float(g[1])
				st.albedo_color = Color(bst.albedo_color.r * c.r * k, bst.albedo_color.g * c.g * k, bst.albedo_color.b * c.b * k, bst.albedo_color.a)
			if m.get_surface_override_material(i) != mat: m.set_surface_override_material(i, mat)
	# 2) visage (formes VRoid) : yeux, regard, sourcils, bouche, sourire, crocs
	_formes.clear()
	if supports("visage"):
		_formes["Fcl_EYE_Spread"] = clampf(look.yeux_taille, 0.0, 1.0) * 0.8
		_formes["Fcl_EYE_Angry"] = maxf(look.regard, 0.0) * 0.55
		_formes["Fcl_EYE_Sorrow"] = maxf(-look.regard, 0.0) * 0.5
		_formes["Fcl_BRW_Angry"] = maxf(look.sourcils, 0.0) * 0.8
		_formes["Fcl_BRW_Sorrow"] = maxf(-look.sourcils, 0.0) * 0.7
		_formes["Fcl_MTH_Large"] = maxf(look.bouche, 0.0) * 0.6
		_formes["Fcl_MTH_Small"] = maxf(-look.bouche, 0.0) * 0.7
		_formes["Fcl_MTH_Up"] = maxf(look.sourire, 0.0) * 0.6
		_formes["Fcl_MTH_Down"] = maxf(-look.sourire, 0.0) * 0.5
		for k in 3: _formes["Fcl_HA_Fung%d" % (k + 1)] = 1.0 if look.crocs == k + 1 else 0.0
	# 3) silhouette : os
	_os_echelle.clear(); _os_pos.clear()
	var kc := 1.0 + 0.07 * clampf(look.corpulence, -1.0, 1.0)
	var kj := 1.0 + 0.05 * clampf(look.corpulence, -1.0, 1.0)
	_os_echelle["Spine"] = kc
	for nm in ["Neck", "LeftShoulder", "RightShoulder"]: _os_echelle[nm] = 1.0 / kc
	for sd in ["Left", "Right"]:
		_os_echelle[sd + "UpperLeg"] = kj; _os_echelle[sd + "LowerLeg"] = 1.0 / kj
		_os_echelle[sd + "UpperArm"] = kj; _os_echelle[sd + "LowerArm"] = 1.0 / kj
	_os_echelle["Head"] = 1.0 + 0.07 * clampf(look.tete, -1.0, 1.0)
	var dc := 0.022 * clampf(look.carrure, -1.0, 1.0)
	_os_pos["LeftShoulder"] = Vector3(dc, 0, 0); _os_pos["RightShoulder"] = Vector3(-dc, 0, 0)
	_appliquer_formes()
	if tree and not tree.mixer_applied.is_connected(_appliquer_formes): tree.mixer_applied.connect(_appliquer_formes)
	# 4) marque de guilde
	_poser_marque(look)
	pivot.scale = Vector3.ONE * float(look.taille)

## centre de la marque dans le monde (création : la caméra s'y tourne)
func position_marque() -> Vector3:
	if _marque_def.is_empty(): return global_position + Vector3(0, 1.0, 0)
	return _repere_marque().origin

func _repere_marque() -> Transform3D:
	var bt: Transform3D = skel.global_transform * skel.get_bone_global_pose(int(_marque_def[0]))
	return bt * (_marque_def[1] as Transform3D)

func _maj_marque() -> void:
	if _marque_def.is_empty() or _mats_marque.is_empty(): return
	var t := _repere_marque()
	var h: float = float(_marque_def[2]) * 0.5 * pivot.scale.x
	var b := t.basis.orthonormalized()
	var u := Transform3D(Basis(b.x * h, b.y * EPAISSEUR_MARQUE, b.z * h), t.origin).affine_inverse()
	for m in _mats_marque: (m as ShaderMaterial).set_shader_parameter("marque_monde", u)

## formes du visage et silhouette : remises après chaque passage des animations
func _appliquer_formes() -> void:
	if model == null: return
	_maj_marque()
	if not _formes.is_empty():
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			if m.mesh.get_blend_shape_count() == 0: continue
			for nm in _formes:
				var k := m.find_blend_shape_by_name(nm)
				if k >= 0: m.set_blend_shape_value(k, float(_formes[nm]))
	if skel:
		for nm in _os_echelle:
			var b := skel.find_bone(nm)
			if b >= 0: skel.set_bone_pose_scale(b, Vector3.ONE * float(_os_echelle[nm]))
		for nm in _os_pos:
			var b := skel.find_bone(nm)
			if b >= 0: skel.set_bone_pose_position(b, skel.get_bone_rest(b).origin + (_os_pos[nm] as Vector3))

func _poser_marque(look: Dictionary) -> void:
	if marque and is_instance_valid(marque):
		var p := marque.get_parent()
		if p is BoneAttachment3D: p.queue_free()
		else: marque.queue_free()
		marque = null
	_marque_def = []
	var place: Array = PLACES_MARQUE.get(String(look.marque), [])
	if place.is_empty() or skel == null or skel.find_bone(place[0]) < 0:
		for m in _mats_marque: (m as ShaderMaterial).set_shader_parameter("marque_couleur", Color(0, 0, 0, 0))
		return
	var bs0 := Basis.IDENTITY
	match String(place[2]):
		"gauche": bs0 = Basis(Vector3(0, 0, 1), -PI * 0.5)
		"devant": bs0 = Basis(Vector3(1, 0, 0), PI * 0.5)
		"derriere": bs0 = Basis(Vector3(1, 0, 0), -PI * 0.5)
	# décalage donné dans le repère du personnage en pose T (il regarde vers +Z) : on le passe dans le repère de l'os
	var bi := skel.find_bone(place[0])
	var rest := skel.get_bone_global_rest(bi)
	var local := rest.affine_inverse() * Transform3D(bs0, rest.origin + (place[1] as Vector3))
	_marque_def = [bi, local, float(place[3])]
	if not _mats_marque.is_empty():
		# la marque est peinte par le shader MToon des vêtements et de la peau
		var tex: Texture2D = load("res://assets/ui/marque.png")
		var c: Color = look.marque_couleur
		for m in _mats_marque:
			var sm := m as ShaderMaterial
			sm.set_shader_parameter("marque_tex", tex)
			sm.set_shader_parameter("marque_couleur", Color(c.r, c.g, c.b, 1.0))
		_maj_marque()
		return
	var ba := BoneAttachment3D.new(); ba.bone_name = place[0]
	skel.add_child(ba)
	marque = Decal.new(); marque.name = "MarqueDeGuilde"
	var t: float = place[3]
	marque.size = Vector3(t, 0.07, t)
	marque.texture_albedo = load("res://assets/ui/marque.png")
	marque.modulate = look.marque_couleur
	marque.albedo_mix = 1.0
	marque.normal_fade = 0.45
	marque.upper_fade = 0.15; marque.lower_fade = 0.15
	marque.cull_mask = 2
	marque.transform = local
	ba.add_child(marque)

func set_lod(near: bool):
	if secondary:
		secondary.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		# les ressorts (cheveux, jupes) tournent dans un modificateur du squelette : c'est lui qu'il faut arrêter
		var m = secondary.get("internal_modifier_node")
		if m is SkeletonModifier3D: m.active = near

## un habitant : pas de saut ni de nage, et c'est lui qui fait avancer son animation (moins souvent de loin, pas du tout hors de la vue)
func mode_habitant() -> void:
	if poses: poses.active = false
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.advance(0.01)

var _ombre := true
func porter_ombre(oui: bool) -> void:
	if oui == _ombre: return
	_ombre = oui
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if oui else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
