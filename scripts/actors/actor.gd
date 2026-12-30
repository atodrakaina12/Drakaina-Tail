class_name Actor extends Node3D
## Un personnage VRM animé par de vraies captures de mouvement (marche, course, attente),
## avec mélange selon la vitesse, foulée calée sur le déplacement et inclinaison dans les virages.

const RT = preload("res://scripts/anim/retarget.gd")
const MODELS := {
	"fille": "res://assets/chars/fille.vrm",
	"homme": "res://assets/chars/homme.vrm",
	"ato": "res://assets/chars/v243.vrm",
	"violette": "res://assets/chars/v242.vrm",
}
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

func setup(name_: String) -> void:
	model_name = name_
	pivot = Node3D.new(); pivot.name = "Pivot"; add_child(pivot)
	model = load(MODELS[name_]).instantiate()
	pivot.add_child(model)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	secondary = model.find_child("secondary", true, false)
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
		_libs[name_] = [lib, speeds]
	var entry: Array = _libs[name_]
	ap.add_animation_library("m", entry[0])
	var sp: Dictionary = entry[1]
	walk_speed = clampf(sp.get("walk", 1.4), 1.0, 2.0)
	run_speed = clampf(sp.get("run", 3.6), 2.6, 5.0)
	_build_tree()
	poses = PosesDuCorps.new(); poses.name = "Poses"
	skel.add_child(poses)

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
	bt.connect_node("output", 0, "ts")
	tree.tree_root = bt
	tree.active = true
	tree.set("parameters/ts/scale", 1.0)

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
static func _texture_grise(t: Texture2D) -> Array:
	if t == null: return [null, 1.0]
	if _gris.has(t): return _gris[t]
	var img := t.get_image()
	if img == null: return [t, 1.0]
	img = img.duplicate() as Image
	if img.is_compressed(): img.decompress()
	var e := _echantillons(img)
	var base := 0.5
	if e.size() >= 12:
		var c: Color = e[int(e.size() * 0.7)]
		base = maxf((c.r + c.g + c.b) / 3.0, 0.03)
	var f := clampf(0.85 / base, 0.6, 4.0)
	img.adjust_bcs(f, 1.0, 0.0)
	img.generate_mipmaps()
	var r := [ImageTexture.create_from_image(img), clampf(base * f, 0.1, 1.0)]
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
	if nm.contains("TOPS") or nm.contains("ONEPIECE"):
		var principal: String = HAUT_PRINCIPAL.get(model_name, "CLOTH_01")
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
		"model": String(look.get("model", "fille")),
		"taille": float(look.get("taille", 1.0)), "corpulence": float(look.get("corpulence", 0.0)),
		"carrure": float(look.get("carrure", 0.0)), "tete": float(look.get("tete", 0.0)),
		"yeux_taille": float(look.get("yeux_taille", 0.0)), "regard": float(look.get("regard", 0.0)),
		"sourcils": float(look.get("sourcils", 0.0)), "bouche": float(look.get("bouche", 0.0)),
		"sourire": float(look.get("sourire", 0.0)), "crocs": int(look.get("crocs", 0)),
		"peau": _coul(look, "peau"), "cheveux": _coul(look, "cheveux"), "yeux": _coul(look, "yeux"),
		"haut": Sauvegarde.couleur(look.get("haut", tenue), tenue), "details": _coul(look, "details"),
		"bas": Sauvegarde.couleur(look.get("bas", acc), acc), "chaussures": Sauvegarde.couleur(look.get("chaussures", acc), acc),
		"marque": String(look.get("marque", "main_droite")), "marque_couleur": Sauvegarde.couleur(look.get("marque_couleur", MARQUES[0]), MARQUES[0]),
	}

func apply_look(look_in: Dictionary):
	var look := look_complet(look_in)
	look_actuel = look
	_mats_marque.clear()
	# 1) couleurs : peau teintée, cheveux, yeux et vêtements teints à partir d'une texture en gris
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		m.layers = 1 | 2
		for i in m.mesh.get_surface_count():
			var base: Material = m.mesh.surface_get_material(i)
			if base == null: continue
			var role := _role(base.resource_name, look)
			if role.is_empty():
				m.set_surface_override_material(i, null)
				continue
			var c: Color = role[0]
			var gris: bool = role[1] and c != Color.WHITE
			var mat: Material = base.duplicate()
			if mat is ShaderMaterial and not base.resource_name.to_upper().contains("HAIR") and not base.resource_name.to_upper().contains("EYE"):
				_mats_marque.append(mat)
			if mat is ShaderMaterial:
				var sm := mat as ShaderMaterial
				# visage : ombre douce et décalée (sinon le seuil franc du rendu « toon » dessine des pavés clairs sur les joues)
				if base.resource_name.to_upper().contains("FACE_00_SKIN"):
					var sh = sm.get_shader_parameter("_ShadeShift")
					if sh is float and sh > 0.2:
						sm.set_shader_parameter("_ShadeShift", -0.05); sm.set_shader_parameter("_ShadeToony", 0.3)
				var oc = sm.get_shader_parameter("_Color")
				var os = sm.get_shader_parameter("_ShadeColor")
				var k := 1.0
				if role.size() > 2 and c != Color.WHITE:
					var b0 := _couleur_base(sm.get_shader_parameter("_MainTex"))
					c = Color(clampf(c.r / maxf(b0.r, 0.05), 0.2, 3.0), clampf(c.g / maxf(b0.g, 0.05), 0.2, 3.0), clampf(c.b / maxf(b0.b, 0.05), 0.2, 3.0))
				if gris:
					var g := _texture_grise(sm.get_shader_parameter("_MainTex"))
					if g[0]:
						sm.set_shader_parameter("_MainTex", g[0]); sm.set_shader_parameter("_ShadeTexture", g[0])
						k = 1.0 / float(g[1])
						oc = Color.WHITE; os = Color(0.8, 0.8, 0.85)
				if oc is Color: sm.set_shader_parameter("_Color", Color((oc as Color).r * c.r * k, (oc as Color).g * c.g * k, (oc as Color).b * c.b * k, (oc as Color).a))
				if os is Color: sm.set_shader_parameter("_ShadeColor", Color((os as Color).r * c.r * k, (os as Color).g * c.g * k, (os as Color).b * c.b * k, (os as Color).a))
			elif mat is StandardMaterial3D:
				var st := mat as StandardMaterial3D
				var k := 1.0
				if gris and st.albedo_texture:
					var g := _texture_grise(st.albedo_texture)
					if g[0]: st.albedo_texture = g[0]; k = 1.0 / float(g[1])
				st.albedo_color = Color(st.albedo_color.r * c.r * k, st.albedo_color.g * c.g * k, st.albedo_color.b * c.b * k, st.albedo_color.a)
			m.set_surface_override_material(i, mat)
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
	if secondary: secondary.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
