class_name HurtboxComponent
extends Area2D

signal hit_received(damage: int, knockback: float, source: Node, from_position: Vector2)

@export var owner_node: Node


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	var hitbox := area as HitboxComponent
	if hitbox == null:
		return

	var data: Dictionary = hitbox.get_hit_data()
	var source: Node = data.get("owner_node", null) as Node

	# Solo ignorar cuando ambos lados tienen dueño y es el mismo.
	if source != null and owner_node != null and source == owner_node:
		return

	var damage: int = int(data.get("damage", 0))
	var knockback: float = float(data.get("knockback", 0.0))

	var from_position: Vector2 = global_position
	var raw_position: Variant = data.get("global_position", global_position)
	if raw_position is Vector2:
		from_position = raw_position

	hit_received.emit(damage, knockback, source, from_position)
