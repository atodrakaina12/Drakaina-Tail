class_name Townsfolk extends Node3D
## Habitant nommé : reste à sa place, se tourne vers toi pour parler, porte « ! » ou « ? » au-dessus de la tête.

var id := ""
var def: Dictionary
var actor: Actor
var name_lbl: Label3D
var mark: Label3D
var base_angle := 0.0
var facing := 0.0
var talk_target := Vector3.INF
var t := 0.0
var near := true

func setup(npc_id: String, d: Dictionary, g: Gen):
	id = npc_id; def = d
	actor = Actor.new(); add_child(actor)
	actor.setup(d.m)
	var look := {"tenue": Color(d.get("tenue", "#ffffff")), "accents": Color(d.get("acc", "#ffffff")), "taille": float(d.get("taille", 1.0))}
	if d.has("cheveux"): look["cheveux"] = Color(d.cheveux)
	actor.apply_look(look)
	actor.tree.active = false
	actor.ap.play("m/idle")
	actor.ap.seek(randf() * 2.0, true)
	var p: Vector2 = d.p
	global_position = Vector3(p.x, g.h(p.x, p.y), p.y)
	base_angle = float(d.a); facing = base_angle
	actor.rotation.y = facing
	var top := 2.0 * float(d.get("taille", 1.0)) + 0.1
	name_lbl = Label3D.new(); name_lbl.text = d.n
	name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; name_lbl.position = Vector3(0, top, 0)
	name_lbl.font_size = 40; name_lbl.pixel_size = 0.0038; name_lbl.outline_size = 12
	name_lbl.modulate = Color(1, 0.95, 0.8); name_lbl.visible = false
	add_child(name_lbl)
	mark = Label3D.new(); mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; mark.position = Vector3(0, top + 0.42, 0)
	mark.font_size = 120; mark.pixel_size = 0.005; mark.outline_size = 22; mark.no_depth_test = true
	mark.outline_modulate = Color(0.15, 0.08, 0.02)
	add_child(mark)

func set_marker(m: String):
	if m == "":
		mark.visible = false; return
	mark.visible = true
	mark.text = "!" if m.begins_with("!") else "?"
	mark.modulate = Color(1.0, 0.8, 0.25) if m.ends_with("main") else Color(0.85, 0.9, 1.0)

func talk_to(p: Vector3):
	talk_target = p
	actor.ap.play(["m/agree", "m/shake", "m/agree"][randi() % 3], 0.4)

func end_talk():
	talk_target = Vector3.INF
	actor.ap.play("m/idle", 0.6)

func _process(delta: float) -> void:
	t += delta
	var target := base_angle
	if talk_target != Vector3.INF:
		target = atan2(talk_target.x - global_position.x, talk_target.z - global_position.z)
	var diff := wrapf(target - facing, -PI, PI)
	facing += clampf(diff, -3.0 * delta, 3.0 * delta)
	actor.rotation.y = facing
	if mark.visible: mark.position.y = 2.0 * float(def.get("taille", 1.0)) + 0.52 + sin(t * 2.6) * 0.06
	if talk_target != Vector3.INF and not actor.ap.is_playing(): actor.ap.play("m/idle", 0.5)

func update_lod(cam: Vector3):
	var d := global_position.distance_to(cam)
	var n := d < 90.0
	if n != near:
		near = n; actor.visible = n; actor.ap.active = n
	name_lbl.visible = d < 16.0
	if actor.secondary: actor.secondary.process_mode = Node.PROCESS_MODE_INHERIT if d < 25.0 else Node.PROCESS_MODE_DISABLED
