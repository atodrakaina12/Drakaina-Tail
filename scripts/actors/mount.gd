class_name Monture extends Node3D
## Monture du joueur (cheval de Magnélia au départ) : galop animé, vitesse selon la monture,
## et pose du cavalier assis sur la selle (jambes écartées, genoux pliés, mains aux rênes).

const SCALE := 0.0112
const SADDLE := Vector3(0, 1.38, -0.12)
const COLORS := {
	"cheval": Color(1.0, 1.0, 1.0), "loup": Color(1.6, 1.65, 1.75), "chameau": Color(1.45, 1.2, 0.8),
	"lezard": Color(0.65, 1.1, 0.55), "licorne": Color(1.9, 1.85, 1.9), "griffon": Color(1.25, 0.95, 0.55), "destrier": Color(0.35, 0.3, 0.32),
}
const PRICES := {"loup": 18000, "chameau": 15000, "lezard": 32000, "destrier": 25000, "licorne": 60000, "griffon": 90000}
var kind := "cheval"
var model: Node3D
var ap: AnimationPlayer
var anim := ""
var speed := 0.0

func setup(k: String) -> void:
	kind = k
	model = load("res://assets/anims/Horse.glb").instantiate()
	model.scale = Vector3.ONE * SCALE
	add_child(model)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.size() > 0:
		ap = aps[0]
		var l := ap.get_animation_list()
		if l.size() > 0:
			anim = l[0]
			var a := ap.get_animation(anim); a.loop_mode = Animation.LOOP_LINEAR
	var tint: Color = COLORS.get(k, Color.WHITE)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in m.mesh.get_surface_count():
			var base := m.mesh.surface_get_material(i)
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.albedo_color = tint
			mat.roughness = 0.75
			if base is StandardMaterial3D and (base as StandardMaterial3D).albedo_texture:
				mat.albedo_texture = (base as StandardMaterial3D).albedo_texture
			m.set_surface_override_material(i, mat)
	if kind == "licorne":
		var horn := MeshInstance3D.new(); var cm := CylinderMesh.new()
		cm.top_radius = 0.0; cm.bottom_radius = 0.05; cm.height = 0.45; horn.mesh = cm
		var hm := StandardMaterial3D.new(); hm.albedo_color = Color(1.0, 0.85, 0.4); hm.metallic = 0.6; hm.roughness = 0.3
		horn.material_override = hm
		horn.position = Vector3(0, 2.12, 1.28); horn.rotation = Vector3(0.9, 0, 0)
		add_child(horn)

## vitesse au sol (m/s) : le galop accompagne le déplacement
func drive(v: float, delta: float) -> void:
	speed = v
	if ap == null or anim == "": return
	if v < 0.3:
		if ap.is_playing(): ap.pause()
	else:
		if not ap.is_playing() or ap.current_animation != anim: ap.play(anim)
		ap.speed_scale = clampf(v / 9.0, 0.35, 1.6)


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
		_rot(sk, "Spine", right, 0.12)
		for side in [["Left", 1.0], ["Right", -1.0]]:
			var s: String = side[0]; var sg: float = side[1]
			_rot(sk, s + "UpperLeg", right, 1.25)
			_rot(sk, s + "UpperLeg", fwd, 0.42 * sg)
			_rot(sk, s + "LowerLeg", right, -1.45)
			_rot(sk, s + "Foot", right, 0.25)
			_rot(sk, s + "UpperArm", right, 0.35)
			_rot(sk, s + "LowerArm", right, 0.95)
