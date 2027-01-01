extends CharacterBody2D

const DEATH_ANIMATION: StringName = &"death"
const DEATH_LAST_FRAME: int = 265

@export var speed: int = 75
@export var equipped_weapon: WeaponData
@export var hit_invulnerability_time: float = 0.6
@export var hit_blink_interval: float = 0.1
@export var knockback_decay: float = 250.0
@export var death_fallback_time: float = 0.8
@export var death_reload_delay: float = 1.0

@onready var animation = $AnimationPlayer
@onready var sprite = $Sprite2D
@onready var marker = $Marker2D
@onready var actionArea = $Marker2D/Area2D
@onready var animationTree = $AnimationTree
@onready var playerInput: PlayerInput = $PlayerInput
@onready var hurtbox: HurtboxComponent = get_node_or_null("HurtboxComponent") as HurtboxComponent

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

var player_data: PlayerData
var _is_dead: bool = false
var _invulnerability_timer: float = 0.0
var _blink_timer: float = 0.0
var _blink_visible: bool = true
var _knockback_velocity: Vector2 = Vector2.ZERO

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
	var dialogue_manager := get_node_or_null("/root/DialogueManager")
	if dialogue_manager != null and not dialogue_manager.is_connected("dialogue_started", _on_dialogue_started):
		dialogue_manager.connect("dialogue_started", _on_dialogue_started)
	if hurtbox != null:
		hurtbox.owner_node = self
		if not hurtbox.hit_received.is_connected(_on_hurtbox_hit_received):
			hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	player_data = GameSession.get_player(playerInput.player_index)
	if equipped_weapon != null and playerInput != null and player_data != null:
		player_data.equipped_item = equipped_weapon

func _on_dialogue_started(_resource: Resource) -> void:
	moveDirection = Vector2.ZERO
	velocity = Vector2.ZERO
	_knockback_velocity = Vector2.ZERO
	_cancel_attack()

func _is_input_blocked() -> bool:
	return _is_dead or not playerInput.enabled

func _on_hurtbox_hit_received(damage: int, knockback: float, source: Node, from_position: Vector2) -> void:
	_apply_hit(damage, knockback, source, from_position)

func _apply_hit(damage: int, knockback: float, source: Node, from_position: Vector2) -> void:
	if _is_dead or damage <= 0:
		return
	if player_data == null or not playerInput.enabled:
		return
	player_data.take_damage(damage)
	if player_data.health <= 0:
		_die()
		return
	_apply_knockback(knockback, source, from_position)
	_start_invulnerability()

func _apply_knockback(knockback: float, source: Node, from_position: Vector2) -> void:
	if knockback <= 0.0:
		return
	var push_direction: Vector2 = global_position - from_position
	if push_direction.length_squared() <= 0.0001 and source is Node2D:
		push_direction = global_position - (source as Node2D).global_position
	if push_direction.length_squared() <= 0.0001:
		return
	_knockback_velocity = push_direction.normalized() * knockback

func _start_invulnerability() -> void:
	_invulnerability_timer = hit_invulnerability_time
	_blink_timer = 0.0
	_blink_visible = false
	if sprite != null:
		sprite.modulate.a = 0.35

func _update_hit_feedback(delta: float) -> void:
	if _is_dead or _invulnerability_timer <= 0.0:
		return
	_invulnerability_timer = maxf(0.0, _invulnerability_timer - delta)
	_blink_timer += delta
	var interval: float = maxf(hit_blink_interval, 0.01)
	if _blink_timer >= interval:
		_blink_timer -= interval
		_blink_visible = not _blink_visible
		if sprite != null:
			sprite.modulate.a = 1.0 if _blink_visible else 0.35
	if _invulnerability_timer <= 0.0:
		_end_invulnerability()

func _end_invulnerability() -> void:
	if _is_dead:
		return
	_invulnerability_timer = 0.0
	_blink_timer = 0.0
	_blink_visible = true
	if sprite != null:
		sprite.modulate.a = 1.0
	_check_sustained_contact()

func _check_sustained_contact() -> void:
	if _is_dead:
		return
	if hurtbox == null or not playerInput.enabled:
		return
	for area: Area2D in hurtbox.get_overlapping_areas():
		var hitbox := area as HitboxComponent
		if hitbox == null:
			continue
		var data: Dictionary = hitbox.get_hit_data()
		var source: Node = data.get("owner_node", null) as Node
		if source != null and source == self:
			continue
		var damage: int = int(data.get("damage", 0))
		if damage <= 0:
			continue
		var knockback: float = float(data.get("knockback", 0.0))
		var from_position: Vector2 = hitbox.global_position
		_apply_hit(damage, knockback, source, from_position)
		return

func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	playerInput.enabled = false
	moveDirection = Vector2.ZERO
	velocity = Vector2.ZERO
	_knockback_velocity = Vector2.ZERO
	_cancel_attack()
	_invulnerability_timer = 0.0
	_blink_timer = 0.0
	_blink_visible = true
	if sprite != null:
		sprite.modulate.a = 1.0
	if hurtbox != null:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	if animationTree != null:
		animationTree.active = false
	if animation != null and animation.has_animation(DEATH_ANIMATION):
		animation.play(DEATH_ANIMATION)
	elif sprite != null:
		sprite.frame = DEATH_LAST_FRAME
	_reset_scene_after_death()

func _reset_scene_after_death() -> void:
	await get_tree().create_timer(death_fallback_time).timeout
	if not is_inside_tree():
		return
	if sprite != null:
		var animation_finished: bool = false
		if animation == null:
			animation_finished = true
		elif not animation.is_playing() and animation.current_animation == DEATH_ANIMATION:
			animation_finished = true
		var reached_last_frame: bool = sprite.frame == DEATH_LAST_FRAME
		if not animation_finished and not reached_last_frame:
			if animation != null:
				animation.stop()
			sprite.frame = DEATH_LAST_FRAME
	await get_tree().create_timer(maxf(death_reload_delay - death_fallback_time, 0.0)).timeout
	if not is_inside_tree():
		return
	if player_data != null:
		player_data.health = player_data.max_health
	get_tree().reload_current_scene()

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

func animateMovement(update_facing: bool = true):
	# SIEMPRE usar la última dirección válida para los blend positions
	# Si nos movemos, actualizar la última dirección (bloqueado durante el ataque)
	if velocity.length() > 0 and not is_attacking and update_facing:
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
	if _is_dead:
		return

	_update_hit_feedback(delta)

	# Manejar timer de ataque
	if is_attacking:
		attack_timer -= delta
		if attack_timer <= 0:
			is_attacking = false
			animationTree["parameters/conditions/Attacking"] = false

	if _knockback_velocity.length_squared() > 0.01:
		velocity = _knockback_velocity
		_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
		animateMovement(false)
		move_and_slide()
		return

	validateInput()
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
