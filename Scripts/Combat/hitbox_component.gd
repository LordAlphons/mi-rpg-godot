class_name HitboxComponent
extends Area2D

@export var damage: int = 1
@export var knockback: float = 0.0
@export var owner_node: Node


func _ready() -> void:
	monitoring = false


func get_hit_data() -> Dictionary:
	return {
		"damage": damage,
		"knockback": knockback,
		"owner_node": owner_node,
		"global_position": global_position,
	}
