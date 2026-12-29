extends CharacterBody2D

@export var speed: int = 75
@export var equipped_weapon: WeaponData

@onready var animation = $AnimationPlayer
@onready var sprite = $Sprite2D
@onready var marker = $Marker2D
@onready var actionArea = $Marker2D/Area2D
@onready var animationTree = $AnimationTree
@onready var playerInput: PlayerInput = $PlayerInput

var moveDirection = Vector2.ZERO
var nearestActionable: ActionArea
var nearbyActionables: Array[ActionArea] = []

# NUEVO: Guardar última dirección válida
var lastMoveDirection: Vector2 = Vector2.DOWN  # Empezar mirando abajo por defecto
var lastDireccionHitDamage: String = "DOWN"

var is_attacking: bool = false
var attack_timer: float = 0.0
var attack_direction: String = "DOWN"
var attack_hitbox_timer: Timer
var is_in_dialogue: bool = false

func _ready():
	add_to_group("player")
	add_to_group("players")
	animationTree.active = true
	playerInput.attack_pressed.connect(_on_attack_pressed)
	playerInput.interact_pressed.connect(_on_interact_pressed)
	actionArea.area_entered.connect(_on_action_area_entered)
	actionArea.area_exited.connect(_on_action_area_exited)
	attack_hitbox_timer = Timer.new()
	attack_hitbox_timer.one_shot = true
	attack_hitbox_timer.wait_time = 0.1
	attack_hitbox_timer.timeout.connect(_on_attack_hitbox_timer_timeout)
	add_child(attack_hitbox_timer)
	_connect_dialogue_signals()
	if equipped_weapon != null and playerInput != null:
		var player_data: PlayerData = GameSession.get_player(playerInput.player_index)
		if player_data != null:
			player_data.equipped_item = equipped_weapon

func _connect_dialogue_signals() -> void:
	if not Engine.has_singleton("DialogueManager"):
		return
	var dialogue_manager: Object = Engine.get_singleton("DialogueManager")
	if not dialogue_manager.is_connected("dialogue_started", _on_dialogue_started):
		dialogue_manager.connect("dialogue_started", _on_dialogue_started)
	if not dialogue_manager.is_connected("dialogue_ended", _on_dialogue_ended):
		dialogue_manager.connect("dialogue_ended", _on_dialogue_ended)

func _on_dialogue_started(_resource: Resource) -> void:
	is_in_dialogue = true
	moveDirection = Vector2.ZERO
	velocity = Vector2.ZERO
	_cancel_attack()

func _on_dialogue_ended(_resource: Resource) -> void:
	is_in_dialogue = false

func _is_input_blocked() -> bool:
	return is_in_dialogue or not playerInput.enabled

func _cancel_attack() -> void:
	if attack_hitbox_timer != null:
		attack_hitbox_timer.stop()
	if is_attacking:
		is_attacking = false
		animationTree["parameters/conditions/Attacking"] = false

func validateInput():
	if _is_input_blocked():
		moveDirection = Vector2.ZERO
		velocity = Vector2.ZERO
		return

	moveDirection = playerInput.get_move_vector()
	velocity = moveDirection * speed

func animateMovement():
	# SIEMPRE usar la última dirección válida para los blend positions
	# Si nos movemos, actualizar la última dirección (bloqueado durante el ataque)
	if velocity.length() > 0 and not is_attacking:
		lastMoveDirection = moveDirection
		update_direction()  # Actualizar dirección del hitbox solo cuando caminamos

	# Usar lastMoveDirection para las animaciones (nunca (0,0))
	animationTree["parameters/idle/blend_position"] = lastMoveDirection
	animationTree["parameters/walk/blend_position"] = lastMoveDirection
	if is_attacking:
		animationTree["parameters/attack/blend_position"] = _direction_to_vector(attack_direction)
	else:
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
	if is_attacking:
		return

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

func _direction_to_vector(direction: String) -> Vector2:
	match direction:
		"UP":
			return Vector2.UP
		"DOWN":
			return Vector2.DOWN
		"LEFT":
			return Vector2.LEFT
		"RIGHT":
			return Vector2.RIGHT
	return Vector2.DOWN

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

func _on_attack_pressed() -> void:
	if _is_input_blocked():
		return
	if not is_attacking:
		start_attack()

func _on_interact_pressed() -> void:
	if _is_input_blocked():
		return
	var action_area := _find_nearest_actionable()
	nearestActionable = action_area
	if nearestActionable != null:
		nearestActionable.actionated.emit(self)

func start_attack():
	if _is_input_blocked():
		return
	if equipped_weapon == null or equipped_weapon.attack_scene == null:
		return
	is_attacking = true
	attack_timer = equipped_weapon.cooldown

	# Guardar la dirección al iniciar el ataque y usarla durante todo el golpe
	attack_direction = lastDireccionHitDamage

	animationTree["parameters/conditions/Attacking"] = true
	animationTree["parameters/conditions/Idleling"] = false
	animationTree["parameters/conditions/Walking"] = false

	attack_hitbox_timer.start()

func _on_attack_hitbox_timer_timeout() -> void:
	if is_attacking and not _is_input_blocked():
		create_hitbox()

func create_hitbox():
	if equipped_weapon == null or equipped_weapon.attack_scene == null:
		return

	var attack_instance := equipped_weapon.attack_scene.instantiate()
	var slash := attack_instance as MeleeSlash
	if slash == null:
		attack_instance.free()
		return

	slash.setup(
		attack_direction,
		self,
		marker.global_position,
		equipped_weapon.damage,
		equipped_weapon.knockback
	)
	get_tree().current_scene.add_child(slash)

func _on_action_area_entered(area: Area2D) -> void:
	if not (area is ActionArea):
		return
	var action_area := area as ActionArea
	if action_area == null:
		return
	if not nearbyActionables.has(action_area):
		nearbyActionables.append(action_area)
	_update_nearest_actionable()

func _on_action_area_exited(area: Area2D) -> void:
	if not (area is ActionArea):
		return
	var action_area := area as ActionArea
	if action_area == null:
		return
	nearbyActionables.erase(action_area)
	_update_nearest_actionable()

func _update_nearest_actionable() -> void:
	var valid_areas: Array[ActionArea] = []
	for action_area in nearbyActionables:
		if is_instance_valid(action_area):
			valid_areas.append(action_area)
	nearbyActionables = valid_areas
	nearestActionable = _find_nearest_actionable()

func _find_nearest_actionable() -> ActionArea:
	var nextActionable: ActionArea = null
	var shortDistance: float = INF
	for action_area in nearbyActionables:
		if not is_instance_valid(action_area):
			continue
		var distance: float = action_area.global_position.distance_to(global_position)
		if distance < shortDistance:
			shortDistance = distance
			nextActionable = action_area
	return nextActionable
