class_name MeleeSlash
extends Node2D

@export var hitbox_start_frame := 1
@export var hitbox_end_frame := 4
@export var offset_distance := 8.0
@export var counterclockwise := true

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var hitbox_shape: CollisionShape2D = $HitboxComponent/CollisionShape2D

var _direccion := "RIGHT"
var _source: Node
var _origin := Vector2.ZERO
var _damage := 1
var _knockback := 0.0


func setup(direccion: String, source: Node, origin: Vector2, damage: int = 1, knockback: float = 0.0) -> void:
	_direccion = direccion
	_source = source
	_origin = origin
	_damage = damage
	_knockback = knockback


func _ready() -> void:
	hitbox.owner_node = _source
	hitbox.damage = _damage
	hitbox.knockback = _knockback

	var ccw := counterclockwise

	match _direccion:
		"DOWN":
			rotation = deg_to_rad(90)
		"LEFT":
			rotation = deg_to_rad(180)
			ccw = not counterclockwise
		"UP":
			rotation = deg_to_rad(-90)
			ccw = not counterclockwise

	if ccw:
		sprite.rotation = deg_to_rad(-90)
		sprite.scale = Vector2(0.5, -0.5)
	else:
		sprite.rotation = deg_to_rad(90)
		sprite.scale = Vector2(0.5, 0.5)

	global_position = _origin + Vector2.from_angle(rotation) * offset_distance

	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(queue_free)
	sprite.play("slash-arc")


func _on_frame_changed() -> void:
	var active := sprite.frame >= hitbox_start_frame and sprite.frame <= hitbox_end_frame
	hitbox_shape.set_deferred("disabled", not active)
