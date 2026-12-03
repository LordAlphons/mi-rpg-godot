extends Node2D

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
	if body.name != "player":
		return

	var player_data: PlayerData = GameSession.get_player(0)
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
