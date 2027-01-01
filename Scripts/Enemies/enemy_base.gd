class_name EnemyBase
extends CharacterBody2D

const RECOLECTABLE_ITEM_SCENE: PackedScene = preload("res://Scenes/Items/recolectable_item.tscn")
const BASE_TINT: Color = Color(1, 0.45, 0.45, 1)
const HIT_TINT: Color = Color(1, 1, 1, 1)

# Enemy hitbox 16x24 at (0,0) and player hurtbox 14x23 at (0,2.5).
const ENEMY_HITBOX_HALF_WIDTH: float = 8.0
const ENEMY_HITBOX_HALF_HEIGHT: float = 12.0
const PLAYER_HURTBOX_HALF_WIDTH: float = 7.0
const PLAYER_HURTBOX_HALF_HEIGHT: float = 11.5
const PLAYER_HURTBOX_CENTER_Y: float = 2.5
# Extra margin so the attack starts outside contact and closes it while active.
const ATTACK_TRIGGER_MARGIN: float = 3.0
# Trigger box around the enemy root, in player-root-relative offsets.
const ATTACK_TRIGGER_HALF_WIDTH: float = (
	ENEMY_HITBOX_HALF_WIDTH + PLAYER_HURTBOX_HALF_WIDTH + ATTACK_TRIGGER_MARGIN
)
const ATTACK_TRIGGER_MIN_DY: float = (
	-(ENEMY_HITBOX_HALF_HEIGHT + PLAYER_HURTBOX_HALF_HEIGHT + PLAYER_HURTBOX_CENTER_Y)
	- ATTACK_TRIGGER_MARGIN
)
const ATTACK_TRIGGER_MAX_DY: float = (
	ENEMY_HITBOX_HALF_HEIGHT + PLAYER_HURTBOX_HALF_HEIGHT - PLAYER_HURTBOX_CENTER_Y
	+ ATTACK_TRIGGER_MARGIN
)

@export var max_health: int = 3
@export var patrol_speed: float = 20.0
@export var chase_speed: float = 40.0
@export var patrol_radius: float = 20.0
@export var detection_radius: float = 40.0
@export var attack_cooldown: float = 0.9
@export var attack_active_time: float = 0.2
@export var attack_damage: int = 1
@export var attack_knockback: float = 90.0
@export var knockback_decay: float = 250.0
@export var drop_item: ItemData
@export var drop_value: int = 1
@export_range(0.0, 1.0, 0.05) var drop_chance: float = 1.0
@export var respawn_time: float = 0.0
@export var drop_on_respawn: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var hitbox_shape: CollisionShape2D = $HitboxComponent/CollisionShape2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D

var _current_health: int = 0
var _spawn_position: Vector2 = Vector2.ZERO
var _patrol_direction: float = 1.0
var _knockback_velocity: Vector2 = Vector2.ZERO
var _attack_cooldown_timer: float = 0.0
var _attack_active_timer: float = 0.0
var _is_dead: bool = false
var _flash_tween: Tween
var _respawn_timer: float = 0.0
var _death_count: int = 0


func _ready() -> void:
	_current_health = max_health
	_spawn_position = global_position
	hurtbox.owner_node = self
	hurtbox.hit_received.connect(_on_hit_received)
	hitbox.owner_node = self
	hitbox.damage = attack_damage
	hitbox.knockback = attack_knockback
	_set_attack_hitbox_active(false)


func _physics_process(delta: float) -> void:
	if _is_dead:
		_update_respawn(delta)
		return

	_update_timers(delta)

	if _knockback_velocity.length_squared() > 0.01:
		velocity = _knockback_velocity
		_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)
		move_and_slide()
		return

	var target: Node2D = _find_target()
	if target != null:
		_chase(target)
	else:
		_patrol()


func _update_respawn(delta: float) -> void:
	if respawn_time <= 0.0:
		return
	_respawn_timer = maxf(0.0, _respawn_timer - delta)
	if _respawn_timer <= 0.0:
		_respawn()


func _update_timers(delta: float) -> void:
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)

	if _attack_active_timer > 0.0:
		_attack_active_timer = maxf(0.0, _attack_active_timer - delta)
		if _attack_active_timer <= 0.0:
			_set_attack_hitbox_active(false)


func _find_target() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance: float = detection_radius
	for candidate: Node in get_tree().get_nodes_in_group("players"):
		var player := candidate as Node2D
		if player == null or not is_instance_valid(player):
			continue
		var player_input := player.get_node_or_null("PlayerInput") as PlayerInput
		if player_input != null and not player_input.enabled:
			continue
		var distance: float = global_position.distance_to(player.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest = player
	return nearest


func _patrol() -> void:
	var left_limit: float = _spawn_position.x - patrol_radius
	var right_limit: float = _spawn_position.x + patrol_radius

	if global_position.x >= right_limit:
		_patrol_direction = -1.0
	elif global_position.x <= left_limit:
		_patrol_direction = 1.0

	if is_on_wall():
		_patrol_direction *= -1.0

	velocity = Vector2(_patrol_direction * patrol_speed, 0.0)
	move_and_slide()


func _chase(target: Node2D) -> void:
	var to_target: Vector2 = target.global_position - global_position
	var in_trigger: bool = _is_within_attack_trigger(to_target)
	if in_trigger and _attack_cooldown_timer <= 0.0:
		_start_attack()

	# Advance during the active attack window, or chase if outside the trigger box.
	# During cooldown inside the trigger box the enemy stays still.
	var should_advance: bool = _attack_active_timer > 0.0 or not in_trigger
	if should_advance and to_target.length_squared() > 0.0001:
		velocity = to_target.normalized() * chase_speed
	else:
		velocity = Vector2.ZERO
	move_and_slide()


func _is_within_attack_trigger(to_target: Vector2) -> bool:
	if absf(to_target.x) > ATTACK_TRIGGER_HALF_WIDTH:
		return false
	return to_target.y >= ATTACK_TRIGGER_MIN_DY and to_target.y <= ATTACK_TRIGGER_MAX_DY


func _start_attack() -> void:
	_attack_cooldown_timer = attack_cooldown
	_attack_active_timer = attack_active_time
	_set_attack_hitbox_active(true)


func _set_attack_hitbox_active(active: bool) -> void:
	if hitbox_shape == null:
		return
	hitbox_shape.set_deferred("disabled", not active)


func _on_hit_received(damage: int, knockback: float, source: Node, from_position: Vector2) -> void:
	if _is_dead or damage <= 0:
		return

	_current_health -= damage
	_flash_hit()

	var push_direction: Vector2 = global_position - from_position
	if push_direction.length_squared() <= 0.0001 and source is Node2D:
		push_direction = global_position - (source as Node2D).global_position
	if push_direction.length_squared() > 0.0001 and knockback > 0.0:
		_knockback_velocity = push_direction.normalized() * knockback

	if _current_health <= 0:
		_die()


func _flash_hit() -> void:
	if sprite == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	sprite.modulate = HIT_TINT
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", BASE_TINT, 0.12)


func _die() -> void:
	if _is_dead:
		return

	_is_dead = true
	velocity = Vector2.ZERO
	_knockback_velocity = Vector2.ZERO
	visible = false
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null
	hitbox_shape.set_deferred("disabled", true)
	hitbox.set_deferred("monitorable", false)
	hurtbox.set_deferred("monitorable", false)
	hurtbox.set_deferred("monitoring", false)
	body_collision.set_deferred("disabled", true)

	if _death_count == 0 or drop_on_respawn:
		_drop_item()
	_death_count += 1

	if respawn_time <= 0.0:
		queue_free()
		return
	_respawn_timer = respawn_time


func _respawn() -> void:
	global_position = _spawn_position
	velocity = Vector2.ZERO
	_knockback_velocity = Vector2.ZERO
	_current_health = max_health
	_patrol_direction = 1.0
	_attack_cooldown_timer = 0.0
	_attack_active_timer = 0.0
	_respawn_timer = 0.0
	_is_dead = false

	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null
	if sprite != null:
		sprite.modulate = BASE_TINT
	visible = true

	body_collision.set_deferred("disabled", false)
	hurtbox.set_deferred("monitorable", true)
	hurtbox.set_deferred("monitoring", true)
	hitbox.set_deferred("monitorable", true)
	hitbox_shape.set_deferred("disabled", true)


func _drop_item() -> void:
	if drop_item == null:
		return
	if drop_chance < 1.0 and randf() > drop_chance:
		return

	var parent: Node = get_parent()
	if parent == null:
		return

	var drop := RECOLECTABLE_ITEM_SCENE.instantiate() as RecolectableItem
	if drop == null:
		return

	drop.item_data = drop_item
	drop.value = drop_value
	drop.position = position
	parent.call_deferred("add_child", drop)
