class_name Pickup extends Node3D
## Objet à ramasser (éclat de cristal, herbe) ou à trouver (le chat Moka).

var item := ""
var key := ""
var t := 0.0
var body: Node3D
var light: OmniLight3D

func setup(kind: String, k: String, pos: Vector3):
	item = kind; key = k
	global_position = pos
	body = Node3D.new(); add_child(body)
	match kind:
		"eclat_noir":
			var m := MeshInstance3D.new()
			var pm := PrismMesh.new(); pm.size = Vector3(0.28, 0.6, 0.28); m.mesh = pm
			var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.12, 0.05, 0.2); mat.emission_enabled = true
			mat.emission = Color(0.6, 0.2, 1.0); mat.emission_energy_multiplier = 2.2; mat.metallic = 0.6; mat.roughness = 0.15
			m.material_override = mat; m.position.y = 0.6
			body.add_child(m)
			var m2 := m.duplicate() as MeshInstance3D; m2.rotation = Vector3(PI, 0, 0); m2.position.y = 0.32; m2.scale = Vector3(0.8, 0.5, 0.8)
			body.add_child(m2)
			light = OmniLight3D.new(); light.light_color = Color(0.65, 0.3, 1.0); light.omni_range = 4.0; light.light_energy = 1.6; light.position.y = 0.6
			add_child(light)
		"herbe":
			var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.35, 0.7, 0.3); mat.emission_enabled = true
			mat.emission = Color(0.5, 1.0, 0.4); mat.emission_energy_multiplier = 0.6; mat.roughness = 0.7
			for i in 7:
				var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.0; cm.bottom_radius = 0.035; cm.height = 0.45
				m.mesh = cm; m.material_override = mat
				var a := TAU * i / 7.0
				m.position = Vector3(cos(a) * 0.08, 0.22, sin(a) * 0.08); m.rotation = Vector3(sin(a) * 0.4, 0, cos(a) * 0.4)
				body.add_child(m)
			var fl := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.07; sm.height = 0.14; fl.mesh = sm
			var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.85, 0.55, 1.0); fm.emission_enabled = true; fm.emission = Color(0.8, 0.5, 1.0); fm.emission_energy_multiplier = 0.8
			fl.material_override = fm; fl.position.y = 0.48; body.add_child(fl)
			light = OmniLight3D.new(); light.light_color = Color(0.6, 1.0, 0.5); light.omni_range = 2.5; light.light_energy = 0.8; light.position.y = 0.4
			add_child(light)
		"moka":
			# un petit chat roux, roulé en boule, qui respire
			var fur := StandardMaterial3D.new(); fur.albedo_color = Color(0.85, 0.5, 0.22); fur.roughness = 0.95
			var bodym := MeshInstance3D.new(); var s1 := SphereMesh.new(); s1.radius = 0.22; s1.height = 0.34; bodym.mesh = s1
			bodym.material_override = fur; bodym.position = Vector3(0, 0.17, 0); bodym.scale = Vector3(1.3, 1, 1)
			body.add_child(bodym)
			var head := MeshInstance3D.new(); var s2 := SphereMesh.new(); s2.radius = 0.12; s2.height = 0.22; head.mesh = s2
			head.material_override = fur; head.position = Vector3(0.24, 0.24, 0.06); body.add_child(head)
			for e in [-1.0, 1.0]:
				var ear := MeshInstance3D.new(); var pr := PrismMesh.new(); pr.size = Vector3(0.07, 0.08, 0.03); ear.mesh = pr
				ear.material_override = fur; ear.position = Vector3(0.26, 0.36, 0.06 + e * 0.06); body.add_child(ear)
			var tail := MeshInstance3D.new(); var cy := CapsuleMesh.new(); cy.radius = 0.035; cy.height = 0.4; tail.mesh = cy
			tail.material_override = fur; tail.position = Vector3(-0.2, 0.08, 0.18); tail.rotation = Vector3(PI * 0.5, 0.6, 0); body.add_child(tail)

func _process(delta: float) -> void:
	t += delta
	if item == "moka":
		body.scale = Vector3.ONE * (1.0 + sin(t * 2.2) * 0.025)
	else:
		body.position.y = 0.12 + sin(t * 2.0) * 0.08
		body.rotation.y += delta * 1.2
		if light: light.light_energy = 1.2 + sin(t * 3.0) * 0.4
