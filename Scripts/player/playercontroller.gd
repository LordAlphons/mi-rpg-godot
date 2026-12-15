extends CharacterBody2D

const MELEE_SLASH_SCENE = preload("res://Resources/Effects/SwordSlash/MeleeSlash.tscn")

@export var speed: int = 75
@export var typeDamage = 2

@onready var animation = $AnimationPlayer
@onready var sprite = $Sprite2D
@onready var marker = $Marker2D
@onready var actionArea = $Marker2D/Area2D
@onready var animationTree = $AnimationTree
@onready var playerInput: PlayerInput = $PlayerInput

var moveDirection = Vector2.ZERO
var nearestActionable: ActionArea
var direccionHitDamage = "DOWN"
var hitboxDamageScript: PlayerHitboxDamage = PlayerHitboxDamage.new()

# NUEVO: Guardar última dirección válida
var lastMoveDirection: Vector2 = Vector2.DOWN  # Empezar mirando abajo por defecto
var lastDireccionHitDamage: String = "DOWN"

var is_attacking: bool = false
var attack_timer: float = 0.0

func _ready():
	add_to_group("player")
	animationTree.active = true
	playerInput.attack_pressed.connect(_on_attack_pressed)
	playerInput.interact_pressed.connect(_on_interact_pressed)

func validateInput():
	if not playerInput.enabled:
		moveDirection = Vector2.ZERO
		velocity = Vector2.ZERO
		return

	moveDirection = playerInput.get_move_vector()
	velocity = moveDirection * speed

func animateMovement():
	# SIEMPRE usar la última dirección válida para los blend positions
	# Si nos movemos, actualizar la última dirección
	if velocity.length() > 0:
		lastMoveDirection = moveDirection
		update_direction()  # Actualizar dirección del hitbox solo cuando caminamos
	
	# Usar lastMoveDirection para las animaciones (nunca (0,0))
	animationTree["parameters/idle/blend_position"] = lastMoveDirection
	animationTree["parameters/walk/blend_position"] = lastMoveDirection
	animationTree["parameters/attack/blend_position"] = lastMoveDirection
	
	# Solo cambiar entre idle/walk si NO estamos atacando
	if not is_attacking:
		if velocity.length() == 0:
			animationTree["parameters/conditions/Idleling"] = true
			animationTree["parameters/conditions/Walking"] = false
		else:
			animationTree["parameters/conditions/Idleling"] = false
			animationTree["parameters/conditions/Walking"] = true

func update_direction():
	# Actualizar dirección del hitbox basado en el movimiento ACTUAL
	if abs(velocity.x) > abs(velocity.y):
		if velocity.x < 0:
			lastDireccionHitDamage = "LEFT"
			marker.rotation = deg_to_rad(-90)
		else:
			lastDireccionHitDamage = "RIGHT"
			marker.rotation = deg_to_rad(90)
	else:
		if velocity.y < 0:
			lastDireccionHitDamage = "UP"
			marker.rotation = deg_to_rad(0)
		else:
			lastDireccionHitDamage = "DOWN"
			marker.rotation = deg_to_rad(180)

func _physics_process(delta):
	validateInput()
	
	# Manejar timer de ataque
	if is_attacking:
		attack_timer -= delta
		if attack_timer <= 0:
			is_attacking = false
			animationTree["parameters/conditions/Attacking"] = false
	
	animateMovement()
	move_and_slide()
	check_actionables()

func _on_attack_pressed() -> void:
	if not is_attacking:
		start_attack()

func _on_interact_pressed() -> void:
	if nearestActionable != null and is_instance_valid(nearestActionable):
		nearestActionable.actionated.emit(self)

func start_attack():
	is_attacking = true
	attack_timer = 0.30
	
	# Usar la última dirección conocida para el ataque
	direccionHitDamage = lastDireccionHitDamage
	
	animationTree["parameters/conditions/Attacking"] = true
	animationTree["parameters/conditions/Idleling"] = false
	animationTree["parameters/conditions/Walking"] = false
	
	await get_tree().create_timer(0.1).timeout
	if is_attacking:
		create_hitbox()

func create_hitbox():
	if typeDamage == 2:
		var slash: MeleeSlash = MELEE_SLASH_SCENE.instantiate()
		slash.setup(lastDireccionHitDamage, self, marker.global_position, 1, 0.0)
		get_tree().current_scene.add_child(slash)
		return

	# Usar lastDireccionHitDamage para asegurar dirección correcta
	hitboxDamageScript.setup(self.get_parent(), marker, lastDireccionHitDamage, typeDamage)
	hitboxDamageScript.createDamage()

func check_actionables() -> void:
	var areas: Array[Area2D] = actionArea.get_overlapping_areas()
	var shortDistance: float = INF
	var nextActionable: ActionArea = null
	for area in areas:
		var action_area := area as ActionArea
		if action_area == null:
			continue
		var distance: float = action_area.global_position.distance_to(global_position)
		if distance < shortDistance:
			shortDistance = distance
			nextActionable = action_area
			
	if nextActionable != null:
		if nextActionable != nearestActionable or not is_instance_valid(nextActionable):
			nearestActionable = nextActionable
			print(nearestActionable)
	else:
		nearestActionable = null
