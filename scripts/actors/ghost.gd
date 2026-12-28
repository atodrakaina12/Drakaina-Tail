class_name Ghost extends Node3D
## Un ami vu dans le monde (même protocole que la 1.5) : il suit les positions reçues,
## avec son nom, son niveau et ses messages en bulle au-dessus de la tête.

var id := ""
var actor: Actor
var label: Label3D
var bubble: Label3D
var look_key := "?"
var spd := 0.0

func _ready():
	label = Label3D.new(); label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; label.no_depth_test = false
	label.font = T15.font("bold"); label.font_size = 40; label.pixel_size = 0.006; label.outline_size = 10
	label.modulate = Color(1.0, 0.95, 0.82); label.outline_modulate = Color(0.1, 0.03, 0.16, 0.9)
	label.position = Vector3(0, 2.25, 0)
	add_child(label)
	bubble = Label3D.new(); bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.font = T15.font("bold"); bubble.font_size = 36; bubble.pixel_size = 0.0055; bubble.outline_size = 12
	bubble.modulate = Color(0.16, 0.1, 0.04); bubble.outline_modulate = Color(1.0, 0.99, 0.94)
	bubble.width = 900.0; bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.position = Vector3(0, 2.7, 0); bubble.visible = false
	add_child(bubble)

static func look_from(d: Dictionary) -> Dictionary:
	var lk := {}
	for k in d:
		var v = d[k]
		lk[k] = Color.html(v) if v is String and k != "model" and (v as String).is_valid_html_color() else v
	return lk

func _build(look: Dictionary) -> void:
	var key := JSON.stringify(look)
	if key == look_key and actor != null: return
	look_key = key
	if actor: actor.queue_free()
	actor = Actor.new(); add_child(actor)
	var m := str(look.get("model", "fille"))
	if not Actor.MODELS.has(m): m = "fille"
	actor.setup(m)
	if look.has("tenue") or look.has("cheveux"): actor.apply_look(look_from(look))

func tick(delta: float, g: Dictionary, nm: String) -> void:
	_build(g.get("look", {}) if g.get("look", {}) is Dictionary else {})
	var tgt := Vector3(float(g.x), float(g.y), float(g.z))
	var k := 1.0 - exp(-delta * 10.0)
	var before := global_position
	if before.distance_to(tgt) > 25.0: global_position = tgt
	else: global_position = before.lerp(tgt, k)
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length() / maxf(delta, 0.001)
	spd = lerpf(spd, moved if g.get("m", false) or moved > 0.3 else 0.0, 1.0 - exp(-delta * 8.0))
	if actor:
		actor.rotation.y = lerp_angle(actor.rotation.y, float(g.r), k)
		actor.drive(delta, spd, 0.0, 0.0, false)
	label.text = "%s  · niv. %d" % [nm, int(g.get("lv", 1))]
	var now := Time.get_unix_time_from_system()
	var show := g.has("bub") and now - float(g.get("bub_t", 0.0)) < 7.0
	bubble.visible = show
	if show: bubble.text = str(g.bub)
