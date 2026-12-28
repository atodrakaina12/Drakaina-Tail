extends Node
func _ready():
	WD.load_all()
	var cl := CanvasLayer.new(); add_child(cl)
	var bm := Maps.BigMap.new(); bm.visible = false; cl.add_child(bm)
	await get_tree().process_frame
	bm.open_at(Vector3(-1280, 0, 0), 0.5, Vector3(-1140, 0, -50))
	print("taille ", bm.size, " visible ", bm.visible, " zoom ", bm.zoom)
	for k in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/t_map.png")
	var mm := Maps.MiniMap.new(); cl.add_child(mm); mm.position = Vector2(20, 20)
	bm.visible = false
	await get_tree().process_frame
	mm.set_state(Vector3(-1280, 0, 0), 0.5, 0.3, Vector3(-1140, 0, -50))
	for k in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/t_mini.png")
	get_tree().quit()
