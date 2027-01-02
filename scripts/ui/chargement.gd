class_name Chargement extends CanvasLayer
## L'écran de chargement du démarrage (3.3.1) : il s'affiche avant que le royaume ne se construise, et la fenêtre
## répond pendant ce temps-là.

const CONSEILS := ["Les habitués des tavernes connaissent bien des secrets…", "Siffle ta monture, puis approche-toi d'elle pour monter.", "Des lueurs entre les rochers ? Va voir de plus près.",
	"Toutes les touches se changent dans Réglages > Commandes.", "Certaines bibliothèques cachent plus que des livres.", "La carte du royaume se zoome avec la molette."]
var _barre: ProgressBar
var _texte: Label
var _fond: Control
var _note: Label

func _ready() -> void:
	layer = 120; process_mode = Node.PROCESS_MODE_ALWAYS
	_fond = ColorRect.new(); (_fond as ColorRect).color = Color(0.05, 0.04, 0.08); _fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(_fond)
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _fond.add_child(c)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 20); v.custom_minimum_size.x = 520; c.add_child(v)
	var l := TextureRect.new(); l.texture = load("res://assets/ui/logo.png"); l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; l.custom_minimum_size = Vector2(0, 220); v.add_child(l)
	var t := StyleUI.titre("Drakaina Tail", 46); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	_barre = ProgressBar.new(); _barre.show_percentage = false; _barre.custom_minimum_size.y = 10; _barre.max_value = 1.0
	var a := StyleBoxFlat.new(); a.bg_color = Color(1, 1, 1, 0.09); a.set_corner_radius_all(5); var b := StyleBoxFlat.new(); b.bg_color = StyleUI.OR; b.set_corner_radius_all(5)
	_barre.add_theme_stylebox_override("background", a); _barre.add_theme_stylebox_override("fill", b); v.add_child(_barre)
	_texte = StyleUI.etiquette("Le royaume s'éveille…", 17, StyleUI.TEXTE_DOUX); _texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(_texte)
	_note = StyleUI.etiquette("", 14, StyleUI.TEXTE_DOUX); _note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_note)
	var k := StyleUI.etiquette(CONSEILS[randi() % CONSEILS.size()], 15, StyleUI.OR_CLAIR); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(k)

func etape(x: float, t: String) -> void:
	_barre.value = maxf(_barre.value, x)
	if t != "": _texte.text = t
	if t.begins_with("Préparation"): _note.text = "La première ouverture après une mise à jour est plus longue : ne ferme pas le jeu. Les suivantes sont rapides."

func finir() -> void:
	var tw := create_tween(); tw.tween_property(_fond, "modulate:a", 0.0, 0.6); tw.tween_callback(queue_free)
