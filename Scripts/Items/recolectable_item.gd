extends Area2D

@export var idItem: int = 0
@export var value: int = 0


func _ready() -> void:
	match idItem:
		1:
			$Sprite2D.texture = preload("res://Resources/Items/heart.png")
		2:
			$Sprite2D.texture = preload("res://Resources/Items/coin.png")
		3:
			$Sprite2D.texture = preload("res://Resources/Items/arrow.png")
		4:
			$Sprite2D.texture = preload("res://Resources/Items/bombs.png")
		5:
			$Sprite2D.texture = preload("res://Resources/Items/potionBlue.png")


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	var player_input := body.get_node_or_null("PlayerInput") as PlayerInput
	var player_index: int = player_input.player_index if player_input != null else 0
	var player_data: PlayerData = GameSession.get_player(player_index)
	var amount: int = value if value > 0 else 1

	match idItem:
		1:
			if player_data != null:
				player_data.add_health(amount)
		2:
			GameSession.add_coins(amount)
		3:
			if player_data != null:
				player_data.add_arrows(amount)
		4:
			if player_data != null:
				player_data.add_bombs(amount)
		5:
			if player_data != null:
				player_data.add_magic(amount)

	queue_free()
