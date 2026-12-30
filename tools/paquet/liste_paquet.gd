extends SceneTree
## liste tous les fichiers du paquet (res://) dans un fichier texte
var sortie: FileAccess
func _parcourir(d: String) -> void:
	var da := DirAccess.open(d)
	if da == null: return
	da.include_hidden = true
	for f in da.get_files(): sortie.store_line(d.path_join(f))
	for s in da.get_directories(): _parcourir(d.path_join(s))
func _init():
	var out := "/tmp/diag/pck/contenu.txt"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sortie="): out = a.substr(9)
	sortie = FileAccess.open(out, FileAccess.WRITE)
	_parcourir("res://")
	sortie.close()
	quit()
