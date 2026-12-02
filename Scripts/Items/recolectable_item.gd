extends Node2D

@export var idItem: int = 0
@export var value: int = 0

func _ready():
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
func _on_body_entered(body:Node2D):
	var dataNode = get_node("/root/MainRoom/DataController")
	if(body.name == "player"):
		match idItem:
			1:
				dataNode.health = value
			2:
				dataNode.coins = value
			3:
				dataNode.arrows = value
			4:
				dataNode.bombs = value
			5:
				dataNode.magic = value
		queue_free()
