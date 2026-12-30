class_name Coiffure extends Resource
## Une coiffure qu'on peut poser sur n'importe quel personnage VRoid : les maillages des cheveux (sommets dans le
## repère de la tête du modèle d'origine), les os des mèches et leurs ressorts (la physique des cheveux).
## On la « greffe » sur la tête : les os sont ajoutés au squelette, les ressorts au nœud des ressorts du VRM,
## et le tout est mis à l'échelle du crâne du personnage.

@export var nom := ""
@export var maillages: Array[ArrayMesh] = []
@export var liaisons: Array[PackedStringArray] = []    # par maillage : l'os de chaque liaison (même ordre que les poids)
@export var os_noms := PackedStringArray()
@export var os_parents := PackedStringArray()            # "" : l'os de la tête
@export var os_repos: Array[Transform3D] = []            # repos local (racines : dans le repère de la tête)
@export var ressorts: Array[Resource] = []               # VRMSpringBone, os renommés
@export var crane := AABB()                              # crâne du modèle d'origine (repère de la tête)
@export var textures := {}                               # "maillage/surface/paramètre" -> image importée (kits extraits)

## remet les textures des kits extraits (images à côté du kit, importées par Godot)
func charger_textures() -> void:
	for cle in textures:
		var parts := String(cle).split("/")
		if parts.size() != 3: continue
		var m := int(parts[0]); var i := int(parts[1])
		if m >= maillages.size() or i >= maillages[m].get_surface_count(): continue
		var mat := maillages[m].surface_get_material(i) as ShaderMaterial
		if mat and ResourceLoader.exists(String(textures[cle])): mat.set_shader_parameter(parts[2], load(String(textures[cle])))

static func est_cheveux(nom_mat: String) -> bool:
	return nom_mat.to_upper().contains("_HAIR")

## la boîte du crâne : les sommets de peau au-dessus du cou, dans le repère de la tête
static func boite_crane(modele: Node, sk: Skeleton3D) -> AABB:
	var hb := sk.find_bone("Head")
	var hi := sk.get_bone_global_rest(hb).affine_inverse()
	var bb := AABB(); var premier := true
	for mi in modele.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null: continue
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat == null or not mat.resource_name.to_upper().contains("_SKIN"): continue
			var v: PackedVector3Array = m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for p in v:
				var q := hi * p
				if q.y < 0.03: continue
				if premier: bb = AABB(q, Vector3.ZERO); premier = false
				else: bb = bb.expand(q)
	return bb

## les os des mèches : descendants de la tête, sauf les yeux, la mâchoire et les os de réglage du visage
static func os_meches(sk: Skeleton3D) -> Array:
	var hb := sk.find_bone("Head")
	var out := []
	var file := [hb]
	while not file.is_empty():
		var b: int = file.pop_front()
		for e in sk.get_bone_children(b):
			var n := sk.get_bone_name(e)
			if n.contains("Eye") or n == "Jaw" or n.begins_with("J_Adj") or n.begins_with("J_Bip"): continue
			out.append(e); file.append(e)
	return out

## extrait la coiffure d'un modèle VRoid ; prefixe : pour renommer les os des mèches ; sans : surfaces à laisser
static func extraire(modele: Node, nom_: String, prefixe: String, sans := PackedStringArray()) -> Coiffure:
	var sk: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	var hb := sk.find_bone("Head")
	var hi := sk.get_bone_global_rest(hb).affine_inverse()
	var c := Coiffure.new(); c.nom = nom_
	c.crane = boite_crane(modele, sk)
	var meches := os_meches(sk)
	var renomme := {}
	for b in meches: renomme[sk.get_bone_name(b)] = prefixe + sk.get_bone_name(b)
	for b in meches:
		c.os_noms.append(renomme[sk.get_bone_name(b)])
		var p := sk.get_bone_parent(b)
		c.os_parents.append("" if p == hb else String(renomme.get(sk.get_bone_name(p), "")))
		c.os_repos.append(sk.get_bone_rest(b))
	for mi in modele.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.skin == null or m.mesh == null: continue
		var am := ArrayMesh.new()
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat == null or not est_cheveux(mat.resource_name): continue
			var exclu := false
			for s in sans:
				if mat.resource_name.contains(s): exclu = true
			if exclu: continue
			var arr := m.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for k in v.size(): v[k] = hi * v[k]
			arr[Mesh.ARRAY_VERTEX] = v
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(am.get_surface_count() - 1, mat)
			am.surface_set_name(am.get_surface_count() - 1, String(mat.resource_name))
		if am.get_surface_count() == 0: continue
		var noms := PackedStringArray()
		for b in m.skin.get_bind_count():
			var bn := String(m.skin.get_bind_name(b))
			if bn == "" and m.skin.get_bind_bone(b) >= 0: bn = sk.get_bone_name(m.skin.get_bind_bone(b))
			noms.append(String(renomme.get(bn, bn)))
		c.maillages.append(am); c.liaisons.append(noms)
	var sec = modele.find_child("secondary", true, false)
	if sec:
		for sb in sec.spring_bones:
			if sb == null or sb.joint_nodes.is_empty() or not renomme.has(String(sb.joint_nodes[0])): continue
			var d = sb.duplicate()
			var j := PackedStringArray()
			for n in sb.joint_nodes: j.append(String(renomme.get(String(n), String(n))) if String(n) != "" else "")
			d.joint_nodes = j
			if String(d.center_bone) != "": d.center_bone = String(renomme.get(String(d.center_bone), String(d.center_bone)))
			c.ressorts.append(d)
	return c

## hauteur de chaque os des mèches au repos (repère de la tête du modèle d'origine)
func hauteurs_os() -> Dictionary:
	var g := {}
	var out := {}
	for k in os_noms.size():
		var r: Transform3D = os_repos[k]
		var p: Transform3D = Transform3D.IDENTITY if os_parents[k] == "" else g.get(os_parents[k], Transform3D.IDENTITY)
		g[os_noms[k]] = p * r
		out[os_noms[k]] = (g[os_noms[k]] as Transform3D).origin.y
	return out

## une version coupée : sous la hauteur « coupe » (repère de la tête), les mèches sont relevées et ne flottent plus
func coupee(coupe: float) -> Coiffure:
	var c := Coiffure.new()
	c.nom = nom; c.liaisons = liaisons; c.os_noms = os_noms; c.os_parents = os_parents; c.os_repos = os_repos; c.crane = crane
	for am in maillages:
		var nm := ArrayMesh.new()
		for i in am.get_surface_count():
			var arr := am.surface_get_arrays(i)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for k in v.size():
				var p := v[k]
				if p.y < coupe:
					# relevées jusqu'à la coupe, un peu resserrées vers la nuque
					var t := clampf((coupe - p.y) / 0.5, 0.0, 1.0)
					p.y = coupe - (coupe - p.y) * 0.1
					p.x *= 1.0 - 0.25 * t
					p.z = lerpf(p.z, minf(p.z, -0.02), 0.3 * t)
					v[k] = p
			arr[Mesh.ARRAY_VERTEX] = v
			nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			nm.surface_set_material(i, am.surface_get_material(i))
			nm.surface_set_name(i, am.surface_get_name(i))
		c.maillages.append(nm)
	# les ressorts ne gardent que les os au-dessus de la coupe
	var hy := hauteurs_os()
	for sb in ressorts:
		var j := PackedStringArray()
		for n in sb.joint_nodes:
			if String(n) == "" or float(hy.get(String(n), 0.0)) >= coupe - 0.03: j.append(n)
			else: break
		if j.size() < 2: continue
		var d = sb.duplicate()
		d.joint_nodes = j
		c.ressorts.append(d)
	return c
