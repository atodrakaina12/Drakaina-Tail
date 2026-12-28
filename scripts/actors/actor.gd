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

## couleurs et taille choisies dans la création du personnage
const SKINS := [Color(1, 1, 1), Color(1.0, 0.93, 0.86), Color(0.93, 0.8, 0.68), Color(0.78, 0.6, 0.47), Color(0.56, 0.41, 0.31)]
const HAIRS := [Color(1, 1, 1), Color(0.26, 0.22, 0.25), Color(0.58, 0.4, 0.27), Color(1.0, 0.86, 0.55), Color(0.92, 0.36, 0.26),
	Color(1.0, 0.62, 0.82), Color(0.48, 0.62, 1.0), Color(0.52, 0.86, 0.58), Color(0.9, 0.92, 0.98), Color(0.72, 0.52, 1.0)]
const EYES := [Color(1, 1, 1), Color(0.45, 0.65, 1.0), Color(0.45, 0.85, 0.5), Color(0.8, 0.5, 0.25), Color(0.95, 0.35, 0.35), Color(0.75, 0.5, 1.0), Color(1.0, 0.82, 0.3)]
const CLOTHES := [Color(1, 1, 1), Color(0.75, 0.22, 0.2), Color(0.22, 0.4, 0.72), Color(0.25, 0.55, 0.32), Color(0.4, 0.26, 0.55),
	Color(0.95, 0.78, 0.35), Color(0.2, 0.2, 0.24), Color(0.95, 0.95, 0.95), Color(0.9, 0.55, 0.7), Color(0.55, 0.38, 0.25)]

func supports(part: String) -> bool:
	if model_name == "fille" or model_name == "homme": return true
	return part == "peau" or part == "tenue"

func apply_look(look: Dictionary):
	var hair: Color = look.get("cheveux", Color.WHITE)
	var skin: Color = look.get("peau", Color.WHITE)
	var eyes: Color = look.get("yeux", Color.WHITE)
	var outfit: Color = look.get("tenue", Color.WHITE)
	var acc: Color = look.get("accents", Color.WHITE)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		for i in m.mesh.get_surface_count():
			var base: Material = m.mesh.surface_get_material(i)
			if base == null: continue
			var nm := base.resource_name.to_upper()
			var c := Color.WHITE
			if nm.contains("_HAIR"): c = hair
			elif nm.contains("_SKIN") or nm.begins_with("BODY_"): c = skin
			elif nm.contains("EYEIRIS"): c = eyes
			elif nm.contains("TOPS") or nm.contains("ONEPIECE") or nm.begins_with("CLOTHING"): c = outfit
			elif nm.contains("BOTTOMS") or nm.contains("SHOES"): c = acc
			else: continue
			var mat: Material = base.duplicate()
			if mat is ShaderMaterial:
				var sm := mat as ShaderMaterial
				var oc = sm.get_shader_parameter("_Color")
				var os = sm.get_shader_parameter("_ShadeColor")
				if oc is Color: sm.set_shader_parameter("_Color", (oc as Color) * c)
				if os is Color: sm.set_shader_parameter("_ShadeColor", (os as Color) * c)
			elif mat is StandardMaterial3D:
				(mat as StandardMaterial3D).albedo_color = (mat as StandardMaterial3D).albedo_color * c
			m.set_surface_override_material(i, mat)
	var hgt: float = look.get("taille", 1.0)
	pivot.scale = Vector3.ONE * hgt

func set_lod(near: bool):
	if secondary: secondary.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
