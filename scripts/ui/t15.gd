class_name T15
## Style de l'interface de la 1.4 / 1.5 : polices Cinzel (titres) et Alegreya Sans (texte),
## panneaux bleu nuit translucides, liserés dorés, boutons dorés, pastilles et puces.

const GOLD := Color(0.98, 0.84, 0.45)
const GOLD_D := Color(0.86, 0.62, 0.22)
const INK := Color(0.96, 0.94, 0.9)
const DIM := Color(0.78, 0.78, 0.84)
const NAVY := Color(0.035, 0.05, 0.12, 0.93)
const CARD := Color(0.06, 0.08, 0.17, 0.78)
const LINE := Color(1, 1, 1, 0.13)
const PURPLE := Color(0.12, 0.04, 0.16, 0.96)
const RED := Color(0.9, 0.26, 0.26)
const BLUE := Color(0.32, 0.62, 0.98)
const ICONS := {"potion": "🧪", "hipot": "⚗️", "ether": "🔷", "hiether": "💠", "plume": "🪶", "pain": "🍞", "pomme": "🍎",
	"brochette": "🍢", "poisson": "🐟", "onigiri": "🍙", "ragout": "🍲", "gateau": "🍰", "eau": "💧", "jus": "🧃", "lait": "🥛",
	"the": "🍵", "limonade": "🍋", "soupe": "🥣", "eclat_noir": "🔮", "herbe": "🌿", "colis": "📦", "appat": "🪱"}

static var _fonts := {}
static var theme: Theme

static func icon(id: String) -> String:
	return ICONS.get(id, "✦")

static func _emoji() -> SystemFont:
	var e := SystemFont.new()
	e.font_names = PackedStringArray(["Segoe UI Emoji", "Noto Color Emoji", "Apple Color Emoji", "Segoe UI Symbol", "Noto Sans Symbols 2"])
	return e

static func font(kind: String) -> Font:
	if _fonts.has(kind): return _fonts[kind]
	var path: String = {"body": "AlegreyaSans-Medium", "bold": "AlegreyaSans-Bold", "caps": "Cinzel", "title": "CinzelDecorative-Bold", "black": "CinzelDecorative-Black"}.get(kind, "AlegreyaSans-Medium")
	var f := FontVariation.new()
	var base: FontFile = load("res://assets/fonts/%s.ttf" % path)
	f.base_font = base
	f.fallbacks = [_emoji()]
	if kind == "caps": f.variation_opentype = {"wght": 700}
	_fonts[kind] = f
	return f

static func make_theme() -> Theme:
	if theme: return theme
	theme = Theme.new()
	theme.default_font = font("body")
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.7))
	theme.set_stylebox("normal", "LineEdit", box(Color(0, 0, 0, 0.35), Color(1, 1, 1, 0.22), 10, 1, 12))
	theme.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0.45), GOLD, 10, 1, 12))
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", Color(1, 1, 1, 0.4))
	theme.set_color("caret_color", "LineEdit", GOLD)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(1, 1, 1, 0.18); sb.set_corner_radius_all(4)
	theme.set_stylebox("grabber", "VScrollBar", sb)
	theme.set_stylebox("grabber_highlight", "VScrollBar", sb)
	var sc := StyleBoxFlat.new(); sc.bg_color = Color(0, 0, 0, 0.15); sc.set_corner_radius_all(4); sc.content_margin_left = 4; sc.content_margin_right = 4
	theme.set_stylebox("scroll", "VScrollBar", sc)
	theme.set_color("font_color", "CheckBox", INK)
	return theme

static func box(bg: Color, border := Color(0, 0, 0, 0), radius := 14, bw := 1, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border; s.set_border_width_all(bw if border.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad; s.content_margin_right = pad; s.content_margin_top = pad * 0.7; s.content_margin_bottom = pad * 0.7
	s.anti_aliasing = true
	return s

static func label(text: String, size := 18, kind := "body", col := INK, outline := 0) -> Label:
	var l := Label.new(); l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); l.add_theme_constant_override("outline_size", outline)
	return l

## petit titre en capitales (« LIEU », « MÉTÉO »…)
static func caps(text: String, size := 13, col := Color(0.75, 0.78, 0.9)) -> Label:
	var l := label(text.to_upper(), size, "caps", col)
	return l

static func wrap(text: String, size := 16, col := DIM, kind := "body") -> Label:
	var l := label(text, size, kind, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func card(bg := CARD, border := LINE, radius := 12, pad := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, border, radius, 1, pad))
	return p

static func _btn_styles(b: Button, n: StyleBoxFlat, h: StyleBoxFlat, fc: Color, fh: Color) -> void:
	var d := n.duplicate(); d.bg_color = Color(n.bg_color, 0.35); d.border_color = Color(1, 1, 1, 0.1)
	b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h); b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("disabled", d)
	b.add_theme_color_override("font_color", fc); b.add_theme_color_override("font_hover_color", fh)
	b.add_theme_color_override("font_pressed_color", fh); b.add_theme_color_override("font_focus_color", fh)
	b.add_theme_color_override("font_disabled_color", Color(fc, 0.4))

## bouton doré (action principale)
static func gold_btn(text: String, cb: Callable, size := 17) -> Button:
	var b := Button.new(); b.text = text
	b.add_theme_font_override("font", font("caps")); b.add_theme_font_size_override("font_size", size)
	var n := box(GOLD_D.lerp(GOLD, 0.55), Color(1, 0.93, 0.7, 0.9), 9, 1, 14)
	var h := box(GOLD, Color(1, 1, 1, 0.95), 9, 1, 14)
	_btn_styles(b, n, h, Color(0.17, 0.08, 0.02), Color(0.1, 0.04, 0.0))
	b.pressed.connect(cb)
	return b

## bouton sombre (secondaire)
static func dark_btn(text: String, cb: Callable, size := 16, kind := "caps") -> Button:
	var b := Button.new(); b.text = text
	b.add_theme_font_override("font", font(kind)); b.add_theme_font_size_override("font_size", size)
	var n := box(Color(0.05, 0.06, 0.13, 0.85), Color(1, 1, 1, 0.22), 9, 1, 12)
	var h := box(Color(0.12, 0.13, 0.26, 0.95), Color(GOLD, 0.8), 9, 1, 12)
	_btn_styles(b, n, h, INK, GOLD)
	b.pressed.connect(cb)
	return b

static func red_btn(text: String, cb: Callable, size := 17) -> Button:
	var b := Button.new(); b.text = text
	b.add_theme_font_override("font", font("caps")); b.add_theme_font_size_override("font_size", size)
	var n := box(Color(0.3, 0.05, 0.07, 0.92), Color(0.9, 0.4, 0.35, 0.6), 9, 1, 14)
	var h := box(Color(0.45, 0.08, 0.1, 0.98), Color(1, 0.6, 0.5, 0.9), 9, 1, 14)
	_btn_styles(b, n, h, Color(1, 0.88, 0.84), Color(1, 1, 1))
	b.pressed.connect(cb)
	return b

## pastille arrondie (onglets, filtres) : dorée quand elle est active
static func chip(text: String, on: bool, cb: Callable, size := 16, kind := "bold") -> Button:
	var b := Button.new(); b.text = text; b.toggle_mode = false
	b.add_theme_font_override("font", font(kind)); b.add_theme_font_size_override("font_size", size)
	var n := box(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.16), 999, 1, 14) if not on else box(GOLD, Color(1, 0.95, 0.75), 999, 1, 14)
	var h := box(Color(1, 1, 1, 0.16), Color(GOLD, 0.7), 999, 1, 14) if not on else n
	_btn_styles(b, n, h, Color(0.18, 0.08, 0.02) if on else INK, Color(0.12, 0.05, 0.0) if on else GOLD)
	b.pressed.connect(cb)
	return b

## onglet rectangulaire (Objets / Montures / …)
static func tab(text: String, on: bool, cb: Callable, size := 15) -> Button:
	var b := Button.new(); b.text = text.to_upper()
	b.add_theme_font_override("font", font("caps")); b.add_theme_font_size_override("font_size", size)
	var n := box(GOLD_D.lerp(GOLD, 0.5), Color(1, 0.93, 0.7), 8, 1, 14) if on else box(Color(0.05, 0.06, 0.14, 0.88), Color(1, 1, 1, 0.2), 8, 1, 14)
	var h := n if on else box(Color(0.1, 0.11, 0.22, 0.95), Color(GOLD, 0.7), 8, 1, 14)
	_btn_styles(b, n, h, Color(0.16, 0.07, 0.02) if on else INK, Color(0.12, 0.05, 0.0) if on else GOLD)
	b.pressed.connect(cb)
	return b

static func bar(col: Color, w: float, h: float, back := Color(0, 0, 0, 0.5)) -> ProgressBar:
	var b := ProgressBar.new(); b.custom_minimum_size = Vector2(w, h); b.show_percentage = false
	var fb := StyleBoxFlat.new(); fb.bg_color = col; fb.set_corner_radius_all(int(h * 0.5)); fb.anti_aliasing = true
	var bb := StyleBoxFlat.new(); bb.bg_color = back; bb.set_corner_radius_all(int(h * 0.5)); bb.anti_aliasing = true
	b.add_theme_stylebox_override("fill", fb); b.add_theme_stylebox_override("background", bb)
	return b

## avatar rond avec l'initiale (couleur tirée de l'identifiant, comme la 1.5)
static func avatar(name_: String, id: String, d := 34.0) -> Control:
	var h := 0
	for ch in id: h = (h * 31 + ch.unicode_at(0)) & 0x7fffffff
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(d, d)
	var s := StyleBoxFlat.new(); s.bg_color = Color.from_hsv(float(h % 360) / 360.0, 0.62, 0.62); s.set_corner_radius_all(int(d * 0.5)); s.anti_aliasing = true
	p.add_theme_stylebox_override("panel", s)
	var l := label(name_.substr(0, 1).to_upper() if name_ != "" else "?", int(d * 0.45), "bold", Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p

static func hsep() -> HSeparator:
	var s := HSeparator.new()
	var st := StyleBoxLine.new(); st.color = Color(1, 1, 1, 0.14); st.thickness = 1
	s.add_theme_stylebox_override("separator", st)
	return s

## titre de section « ÉQUIPE ———— »
static func section(text: String) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12)
	var l := caps(text, 15, Color(0.82, 0.84, 0.95))
	h.add_child(l)
	var s := hsep(); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	return h
