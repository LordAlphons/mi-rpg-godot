extends Node2D

@onready var hitbox: HitboxComponent = $Hitbox
@onready var hurtbox: HurtboxComponent = $Hurtbox
@onready var player_owner: Node2D = $Player
@onready var enemy_owner: Node2D = $Enemy

var received: bool = false


func _ready() -> void:
	hitbox.owner_node = player_owner
	hurtbox.owner_node = enemy_owner
	hurtbox.hit_received.connect(_on_hit_received)

	await get_tree().physics_frame
	await get_tree().physics_frame

	if not received:
		push_warning("[CombatTest] No se recibió hit_received. Revisa capas y monitoring.")


func _on_hit_received(damage: int, knockback: float, source: Node, from_position: Vector2) -> void:
	received = true
	var source_name: String = source.name if source != null else "null"
	print(
		"[CombatTest] hit_received OK | damage=%d knockback=%.1f source=%s from=%s"
		% [damage, knockback, source_name, str(from_position)]
	)
