class_name Monture extends Node3D
## Monture du joueur (cheval de Magnélia au départ) : le cheval sellé de Polyfork (CC BY 4.0), avec ses animations
## à l'arrêt, au pas et au galop ; le cavalier est assis sur la selle, qui suit le dos de l'animal.

const MODELE := "res://assets/anims/cheval.glb"
const ECHELLE := 1.02
const COLORS := {
	"cheval": Color(1.0, 1.0, 1.0), "loup": Color(1.6, 1.65, 1.75), "chameau": Color(1.45, 1.2, 0.8),
	"lezard": Color(0.65, 1.1, 0.55), "licorne": Color(1.9, 1.85, 1.9), "griffon": Color(1.25, 0.95, 0.55), "destrier": Color(0.35, 0.3, 0.32),
}
const PRICES := {"loup": 18000, "chameau": 15000, "lezard": 32000, "destrier": 25000, "licorne": 60000, "griffon": 90000}
## vitesses au sol (m/s) qui vont avec chaque animation, à vitesse normale
const PAS := 1.7
const GALOP := 9.0
static var _scene: PackedScene
var kind := "cheval"
var model: Node3D
var ap: AnimationPlayer
var anim := ""
var speed := 0.0
## monture laissée dans le monde : elle accourt quand on la siffle, puis attend
var state := ""            # "" (montée ou absente), "arrive", "attend"
var target := Vector3.ZERO
var face := 0.0
var suivre: Node3D         # pendant qu'elle accourt : le joueur, qu'elle rejoint où qu'il aille
var force_anim := ""       # captures : une animation imposée (« Run »…)
var body: StaticBody3D
signal arrived

## la selle : un point du dos qui suit l'os sur lequel elle est posée
var skel: Skeleton3D
var os_selle := -1
var selle_os := Vector3.ZERO      # le point de la selle, dans le repère de cet os (au repos)
var back_y0 := 1.5
var seat_z := 0.0

func setup(k: String) -> void:
	kind = k
	if _scene == null: _scene = load(MODELE)
	model = _scene.instantiate()
	model.scale = Vector3.ONE * ECHELLE
	add_child(model)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.size() > 0:
		ap = aps[0]
		for nom in ["Idle", "Walk", "Run"]:
			if ap.has_animation(nom): ap.get_animation(nom).loop_mode = Animation.LOOP_LINEAR
		if ap.has_animation("Idle"):
			anim = "Idle"; ap.play("Idle"); ap.seek(randf() * 5.0, true)
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if sks.size() > 0: skel = sks[0]
	_trouver_selle()
	var tint: Color = COLORS.get(k, Color.WHITE)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# la robe se teinte selon la monture ; la selle, le collier et la bride gardent leurs couleurs
		if tint != Color.WHITE and m.name == "body" and m.mesh:
			for i in m.mesh.get_surface_count():
				var base := m.mesh.surface_get_material(i)
				if base is StandardMaterial3D:
					var mat := (base as StandardMaterial3D).duplicate() as StandardMaterial3D
					mat.albedo_color = mat.albedo_color * tint
					m.set_surface_override_material(i, mat)
	if kind == "licorne" and skel and skel.find_bone("Head") >= 0:
		var ba := BoneAttachment3D.new(); ba.bone_name = "Head"
		skel.add_child(ba)
		var horn := MeshInstance3D.new(); var cm := CylinderMesh.new()
		cm.top_radius = 0.0; cm.bottom_radius = 0.04; cm.height = 0.38; horn.mesh = cm
		var hm := StandardMaterial3D.new(); hm.albedo_color = Color(1.0, 0.85, 0.4); hm.metallic = 0.6; hm.roughness = 0.3
		horn.material_override = hm
		horn.position = Vector3(0, 0.2, 0.17); horn.rotation = Vector3(0.55, 0, 0)
		ba.add_child(horn)

## le dessus de la selle, au repos : on le rattache à l'os le plus proche du dos (il bouge avec le galop)
func _trouver_selle() -> void:
	var haut := Vector3(0, 1.3, 0)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh and String(m.name).contains("saddle"):
			var bb := m.mesh.get_aabb()
			haut = Vector3(bb.get_center().x, bb.end.y - 0.06, bb.get_center().z)
			break
	back_y0 = haut.y * ECHELLE
	seat_z = haut.z * ECHELLE
	if skel == null: return
	var meilleur := 1e9
	for nom in ["Hips", "Spine", "Chest"]:
		var b := skel.find_bone(nom)
		if b < 0: continue
		var d := skel.get_bone_global_rest(b).origin.distance_to(haut)
		if d < meilleur: meilleur = d; os_selle = b
	if os_selle >= 0: selle_os = skel.get_bone_global_rest(os_selle).affine_inverse() * haut

## le point de la selle à cet instant (repère de la monture)
func siege() -> Vector3:
	if skel == null or os_selle < 0: return Vector3(0, back_y0, seat_z)
	return model.transform * (skel.get_bone_global_pose(os_selle) * selle_os)

## hauteur du dos (repère de la monture) à cet instant du galop
func back_height() -> float:
	return siege().y

## obstacle quand elle attend (on ne lui passe pas au travers)
func set_solid(on: bool) -> void:
	if on and body == null:
		body = StaticBody3D.new(); body.name = "Obstacle"
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.7, 1.6, 2.5)
		cs.shape = bs; cs.position = Vector3(0, 1.0, 0.05); body.add_child(cs)
		add_child(body)
	elif not on and body != null:
		body.queue_free(); body = null

## accourir jusqu'à p, puis se tourner vers face
func come_to(p: Vector3, face_yaw: float, qui: Node3D = null) -> void:
	target = p; face = face_yaw; state = "arrive"; suivre = qui
	set_solid(false)

func tick(delta: float) -> void:
	if state == "arrive":
		# elle vient jusqu'au joueur, même s'il s'est déplacé depuis le coup de sifflet : elle s'arrête à son côté
		if suivre and is_instance_valid(suivre):
			var pj := suivre.global_position
			var depuis := Vector3(global_position.x - pj.x, 0.0, global_position.z - pj.z)
			if depuis.length() > 0.5 and Vector2(target.x - pj.x, target.z - pj.z).length() > 2.6:
				target = pj + depuis.normalized() * 1.9
				target.y = WD.h(target.x, target.z)
		var to := target - global_position; to.y = 0.0
		var d := to.length()
		if d < 0.3:
			state = "attend"; suivre = null; drive(0.0, delta); set_solid(true); arrived.emit(); return
		var v := clampf(d * 1.3, 1.7, 9.5)
		var dir := to / d
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-delta * (6.0 if d > 3.0 else 3.0)))
		var fw := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		var stp := minf(d, v * delta) * clampf(fw.dot(dir) * 1.3, 0.25, 1.0)
		global_position += dir * stp
		global_position.y = lerpf(global_position.y, WD.h(global_position.x, global_position.z), 1.0 - exp(-delta * 12.0))
		drive(v, delta)
	elif state == "attend":
		rotation.y = lerp_angle(rotation.y, face, 1.0 - exp(-delta * 2.5))
		global_position.y = WD.h(global_position.x, global_position.z)
		drive(0.0, delta)

## vitesse au sol (m/s) : à l'arrêt elle respire et bouge la tête, au pas elle marche, plus vite elle galope
func drive(v: float, _delta: float) -> void:
	speed = v
	if ap == null: return
	var voulu := "Idle" if v < 0.25 else ("Walk" if v < 3.8 else "Run")
	if force_anim != "": voulu = force_anim; v = GALOP
	if not ap.has_animation(voulu): return
	if anim != voulu or not ap.is_playing():
		anim = voulu
		ap.play(voulu, 0.3)
	match voulu:
		"Idle": ap.speed_scale = 1.0
		"Walk": ap.speed_scale = clampf(v / PAS, 0.6, 1.8)
		_: ap.speed_scale = clampf(v / GALOP, 0.65, 1.7)


## Pose du cavalier : appliquée après l'animation du personnage
class RiderPose extends SkeletonModifier3D:
	var fwd := Vector3(0, 0, 1)
	var ready_axes := false

	func _axes(sk: Skeleton3D):
		var lf := sk.find_bone("LeftFoot"); var lt := sk.find_bone("LeftToes")
		if lf >= 0 and lt >= 0:
			var d := sk.get_bone_global_rest(lt).origin - sk.get_bone_global_rest(lf).origin
			d.y = 0.0
			if d.length() > 0.01: fwd = d.normalized()
		ready_axes = true

	func _rot(sk: Skeleton3D, bone: String, axis: Vector3, ang: float):
		var b := sk.find_bone(bone)
		if b < 0: return
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
		var g := pg * sk.get_bone_pose(b)
		var ng := Transform3D(Basis(axis.normalized(), ang) * g.basis, g.origin)
		var nl := pg.affine_inverse() * ng
		sk.set_bone_pose_rotation(b, nl.basis.get_rotation_quaternion())

	func _process_modification() -> void:
		_apply()

	func _process_modification_with_delta(_d: float) -> void:
		_apply()

	func _apply():
		var sk := get_skeleton()
		if sk == null: return
		if not ready_axes: _axes(sk)
		var right := fwd.cross(Vector3.UP).normalized()
		_rot(sk, "Hips", right, -0.08)
		_rot(sk, "Spine", right, 0.16)
		_rot(sk, "Head", right, -0.1)
		for side in [["Left", 1.0], ["Right", -1.0]]:
			var s: String = side[0]; var sg: float = side[1]
			_rot(sk, s + "UpperLeg", right, 0.95)          # cuisses vers l'avant…
			_rot(sk, s + "UpperLeg", fwd, 0.72 * sg)       # … bien écartées autour du dos
			_rot(sk, s + "LowerLeg", right, -1.2)          # tibias le long des flancs
			_rot(sk, s + "Foot", right, 0.3)
			_rot(sk, s + "UpperArm", right, 0.45)          # bras un peu vers l'avant
			_rot(sk, s + "LowerArm", right, 1.05)          # mains aux rênes
			_rot(sk, s + "UpperArm", Vector3.UP, -0.22 * sg)

## Geste pour siffler sa monture : main droite à la bouche, tête un peu levée
class WhistlePose extends SkeletonModifier3D:
	var fwd := Vector3(0, 0, 1)
	var ready_axes := false
	func _axes(sk: Skeleton3D):
		var lf := sk.find_bone("LeftFoot"); var lt := sk.find_bone("LeftToes")
		if lf >= 0 and lt >= 0:
			var d := sk.get_bone_global_rest(lt).origin - sk.get_bone_global_rest(lf).origin
			d.y = 0.0
			if d.length() > 0.01: fwd = d.normalized()
		ready_axes = true
	func _rot(sk: Skeleton3D, bone: String, axis: Vector3, ang: float):
		var b := sk.find_bone(bone)
		if b < 0: return
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
		var g := pg * sk.get_bone_pose(b)
		var ng := Transform3D(Basis(axis.normalized(), ang) * g.basis, g.origin)
		sk.set_bone_pose_rotation(b, (pg.affine_inverse() * ng).basis.get_rotation_quaternion())
	func _process_modification() -> void:
		_apply()
	func _process_modification_with_delta(_d: float) -> void:
		_apply()
	func _apply():
		var sk := get_skeleton()
		if sk == null: return
		if not ready_axes: _axes(sk)
		var right := fwd.cross(Vector3.UP).normalized()
		_rot(sk, "Head", right, -0.15)
		_rot(sk, "RightUpperArm", right, 0.7)
		_rot(sk, "RightUpperArm", Vector3.UP, 0.4)
		_rot(sk, "RightLowerArm", right, 2.25)
		_rot(sk, "RightLowerArm", Vector3.UP, 0.35)
