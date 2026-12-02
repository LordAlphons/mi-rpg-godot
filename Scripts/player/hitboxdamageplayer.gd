#extends Node
#class_name PlayerHitboxDamage
#
#var parentNode
#var direccion: String
#var posicion: Vector2
#var idDamage: int
#var instance
#
#var arrow = preload("res://Scenes/Items/allyitems/allyarrow.tscn")
#var slash = preload("res://Scenes/Items/allyitems/allyslash.tscn")
#
#func setup(parent, body, direct, id):
#	parentNode = parent
#	posicion = Vector2(body.global_position)
#	direccion = direct
#	idDamage = id
#
#func createDamage():
#	match idDamage: 
#		1:
#			instance = arrow.instantiate()
#			instance.timer = 2
#			instance.canMove = true
#		2:
#			instance = slash.instantiate()
#			instance.timer = 0.35
#			instance.canMove = false
#
#	instance.direccion = direccion
#	instance.position = posicion
#	parentNode.add_child(instance)

extends Node
class_name PlayerHitboxDamage

var parentNode
var markerNode  # ← Guarda el nodo, no la posición
var direccion: String
var idDamage: int
var instance

var arrow = preload("res://Scenes/Items/allyitems/allyarrow.tscn")
var slash = preload("res://Scenes/Items/allyitems/allyslash.tscn")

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
		2:
			instance = slash.instantiate()
			instance.timer = 0.1
			instance.canMove = false

	instance.direccion = direccion
	
	# ✅ OBTENER POSICIÓN ACTUAL del marker en el momento del ataque
	instance.global_position = markerNode.global_position
	
	# ✅ Añadir al escenario actual, no al parent (para evitar heredar transformaciones)
	parentNode.get_tree().current_scene.add_child(instance)
