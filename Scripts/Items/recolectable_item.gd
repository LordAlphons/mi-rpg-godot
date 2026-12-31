class_name RecolectableItem
extends Area2D

@export var item_data: ItemData
@export var value: int = 0


func _ready() -> void:
	if item_data != null and item_data.icon != null:
		$Sprite2D.texture = item_data.icon


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	if item_data == null:
		queue_free()
		return

	var player_input := body.get_node_or_null("PlayerInput") as PlayerInput
	var player_index: int = player_input.player_index if player_input != null else 0
	var player_data: PlayerData = GameSession.get_player(player_index)
	var amount: int = value if value > 0 else 1

	match item_data.id:
		&"heart_container":
			if player_data != null and player_data.add_max_health(amount):
				queue_free()
			return
		&"heart":
			if player_data != null:
				player_data.add_health(amount)
		&"coin":
			GameSession.add_coins(amount)
		&"arrow":
			if player_data != null:
				player_data.add_arrows(amount)
		&"bombs":
			if player_data != null:
				player_data.add_bombs(amount)
		&"potion_blue":
			if player_data != null:
				player_data.add_magic(amount)

	queue_free()
