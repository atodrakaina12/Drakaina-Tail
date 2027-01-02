class_name Dialogue extends Control
## La boîte de dialogue : le nom de celui qui parle, sa réplique qui s'écrit lettre après lettre,
## E (ou un clic) pour la suite. Les répliques peuvent contenir {nom} : le nom du personnage du joueur.

signal fini
signal choisi(i: int)                # la réponse choisie à la dernière réplique (E : la première, R : la seconde)
var choix: Array = []
const OR := Color(0.93, 0.76, 0.36)
var cadre: PanelContainer
var titre: Label
var texte: RichTextLabel
var aide: Label
var lignes: Array = []
var k := 0
var nom_joueur := "mage"
var _lettres := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	cadre = PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.05, 0.05, 0.08, 0.9)
	st.border_color = OR; st.set_border_width_all(2); st.set_corner_radius_all(10)
	st.content_margin_left = 22; st.content_margin_right = 22; st.content_margin_top = 14; st.content_margin_bottom = 14
	cadre.add_theme_stylebox_override("panel", st)
	cadre.anchor_left = 0.5; cadre.anchor_right = 0.5; cadre.anchor_top = 1.0; cadre.anchor_bottom = 1.0
	cadre.offset_left = -460; cadre.offset_right = 460; cadre.offset_top = -210; cadre.offset_bottom = -52
	cadre.mouse_filter = Control.MOUSE_FILTER_STOP
	cadre.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: suivant())
	add_child(cadre)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 6)
	cadre.add_child(vb)
	var bold: Font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
	var font: Font = load("res://assets/fonts/AlegreyaSans-Medium.ttf")
	titre = Label.new(); titre.add_theme_font_override("font", bold); titre.add_theme_font_size_override("font_size", 24)
	titre.add_theme_color_override("font_color", OR)
	vb.add_child(titre)
	texte = RichTextLabel.new(); texte.fit_content = true; texte.scroll_active = false
	texte.custom_minimum_size = Vector2(860, 64)
	texte.add_theme_font_override("normal_font", font); texte.add_theme_font_size_override("normal_font_size", 22)
	texte.add_theme_color_override("default_color", Color(0.96, 0.95, 0.92))
	texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(texte)
	aide = Label.new(); aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	aide.add_theme_font_override("font", font); aide.add_theme_font_size_override("font_size", 15)
	aide.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	vb.add_child(aide)

func ouvert() -> bool:
	return visible

func ouvrir(qui: String, repliques: Array, joueur := "mage", reponses: Array = []) -> void:
	nom_joueur = joueur if joueur.strip_edges() != "" else "mage"
	choix = reponses.duplicate()
	lignes = repliques.duplicate()
	if lignes.is_empty(): lignes = ["…"]
	k = 0
	titre.text = qui
	visible = true
	_afficher()

func _afficher() -> void:
	texte.text = String(lignes[k]).replace("{nom}", nom_joueur)
	texte.visible_characters = 0
	_lettres = 0.0
	aide.text = "%s : suite  (%d / %d)" % [Touches.nom("interagir"), k + 1, lignes.size()] if k < lignes.size() - 1 else Touches.nom("interagir") + " : au revoir"
	if k >= lignes.size() - 1 and choix.size() >= 2: aide.text = "%s : %s   ·   R : %s" % [Touches.nom("interagir"), String(choix[0]).to_lower(), String(choix[1]).to_lower()]

func _process(delta: float) -> void:
	if not visible: return
	if texte.visible_characters >= 0 and texte.visible_characters < texte.get_total_character_count():
		_lettres += delta * 55.0
		texte.visible_characters = int(_lettres)
	else:
		texte.visible_characters = -1

## E : d'abord toute la réplique d'un coup, puis la suivante, puis on ferme
func suivant() -> void:
	if not visible: return
	if texte.visible_characters >= 0 and texte.visible_characters < texte.get_total_character_count():
		texte.visible_characters = -1
		return
	k += 1
	if k >= lignes.size():
		if not choix.is_empty(): choisi.emit(0)
		fermer()
		return
	_afficher()

func _unhandled_input(e: InputEvent) -> void:
	if not visible or choix.size() < 2 or k < lignes.size() - 1: return
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_R:
		get_viewport().set_input_as_handled()
		choisi.emit(1)
		fermer()

func fermer() -> void:
	if not visible: return
	visible = false
	fini.emit()
