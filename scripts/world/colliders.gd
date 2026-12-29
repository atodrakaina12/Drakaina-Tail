class_name Colliders extends Node3D
## Obstacles (arbres, rochers, maisons) : pour l'instant le nouveau royaume n'en a pas encore.
## Même interface que dans la 2.2 pour que le joueur et la monture fonctionnent sans changement.

func setup_group() -> void:
	add_to_group("obstacles")

func is_free(_x: float, _z: float, _r: float) -> bool:
	return true

func add_circle(_x: float, _z: float, _r: float, _h := 7.0) -> void:
	pass
