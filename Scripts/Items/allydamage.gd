extends CharacterBody2D

@export var speed: int = 160
var direccion
var moveDirection
var timer
var canMove
var oneTime = true

func _ready():
	print("Dirección: ", direccion)
	print("AllyDamage posición inicial: ", position)
	print("AllyDamage creado en: ", position, " | Dirección: ", direccion)
	get_tree().create_timer(timer).timeout.connect(expireTime)

func _process(delta):
	match direccion:
		"DOWN":
			rotation = deg_to_rad(180)
			moveDirection = Vector2.DOWN
			if oneTime == true:
				oneTime = false
				position.y = position.y + 5
		"UP":
			rotation = deg_to_rad(0)
			moveDirection = Vector2.UP
			if oneTime == true:
				oneTime = false
				position.y = position.y - 5
		"RIGHT":
			rotation = deg_to_rad(90)
			moveDirection = Vector2.RIGHT
			if oneTime == true:
				oneTime = false
				position.x = position.x + 5
		"LEFT":
			rotation = deg_to_rad(-90)
			moveDirection = Vector2.LEFT
			if oneTime == true:
				oneTime = false
				position.x = position.x - 5
	#if canMove == true:
	velocity = moveDirection * speed
	move_and_slide()

func expireTime():
	queue_free()
