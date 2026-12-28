extends Node3D
const RT = preload("res://scripts/anim/retarget.gd")
## Test : personnage VRM avec marche recible, captures à plusieurs instants.
var model: Node3D
var ap: AnimationPlayer
var shots := []
var frame := 0
var clip := "walk"
var src_path := "res://assets/anims/Xbot.glb"
var who := "fille"
func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clip="): clip = a.substr(7)
		if a.begins_with("--src="): src_path = a.substr(6)
		if a.begins_with("--who="): who = a.substr(6)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.65, 0.75); env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 35, 0); l.shadow_enabled = true; add_child(l)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(10, 10); g.mesh = pm; add_child(g)
	model = load("res://assets/chars/%s.vrm" % who).instantiate()
	add_child(model)
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	var src = RT.load_source(src_path)
	var root: Node = ap.get_node(ap.root_node)
	var t0 := Time.get_ticks_msec()
	var an: Animation = RT.bake(src, clip, sk, String(root.get_path_to(sk)))
	print("bake ms ", Time.get_ticks_msec() - t0, " len ", an.length, " tracks ", an.get_track_count())
	var lib := AnimationLibrary.new(); lib.add_animation("loco", an)
	ap.add_animation_library("m", lib)
	ap.play("m/loco"); ap.pause()
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(3.2, 1.0, 0.6); cam.look_at(Vector3(0, 0.85, 0))
	cam.fov = 35
func _process(_d):
	frame += 1
	if frame < 40: print("f", frame, " t=", Time.get_ticks_msec())
	if frame == 2: _run()

func _run():
	var n := 6
	for k in 8: await RenderingServer.frame_post_draw
	print("cam current: ", get_viewport().get_camera_3d())
	for i in n:
		ap.seek(ap.current_animation_length * float(i) / n, true)
		for k in 3: await RenderingServer.frame_post_draw
		shots.append(get_viewport().get_texture().get_image())
	var w: int = shots[0].get_width(); var h: int = shots[0].get_height()
	var out := Image.create(w * 3, h * 2, false, shots[0].get_format())
	for k in shots.size():
		out.blit_rect(shots[k], Rect2i(0, 0, w, h), Vector2i((k % 3) * w, (k / 3) * h))
	out.save_png("/tmp/anim_%s_%s.png" % [who, clip])
	get_tree().quit()
