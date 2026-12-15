extends Node
class_name PlayerHitboxDamage

var parentNode
var markerNode  # ← Guarda el nodo, no la posición
var direccion: String
var idDamage: int
var instance

var arrow = preload("res://Scenes/Items/allyitems/allyarrow.tscn")

func setup(parent, body, direct, id):
	parentNode = parent
	markerNode = body  # ← Guarda la referencia al nodo
	direccion = direct
	idDamage = id

func createDamage():
	match idDamage:
		1:
			instance = arrow.instantiate()
			instance.timer = 2
			instance.canMove = true

	instance.direccion = direccion
	
	# ✅ OBTENER POSICIÓN ACTUAL del marker en el momento del ataque
	instance.global_position = markerNode.global_position
	
	# ✅ Añadir al escenario actual, no al parent (para evitar heredar transformaciones)
	parentNode.get_tree().current_scene.add_child(instance)
