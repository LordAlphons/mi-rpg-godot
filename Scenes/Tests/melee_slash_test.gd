extends Node2D

const MELEE_SLASH_SCENE = preload("res://Resources/Effects/SwordSlash/MeleeSlash.tscn")
const DIRECTIONS := ["RIGHT", "LEFT", "UP", "DOWN"]
const DIRECTION_VECTORS := {
	"RIGHT": Vector2.RIGHT,
	"LEFT": Vector2.LEFT,
	"UP": Vector2.UP,
	"DOWN": Vector2.DOWN,
}

@onready var player: Node2D = $Player
@onready var enemy: Node2D = $Enemy
@onready var enemy_hurtbox: HurtboxComponent = $EnemyHurtbox
@onready var self_hurtbox: HurtboxComponent = $SelfHurtbox

var active_slash: MeleeSlash
var active_direction := ""
var active_origin := Vector2.ZERO

var enemy_hits: int = 0
var self_hits: int = 0
var frame_violations: int = 0
var hit_frames: Array[int] = []


func _ready() -> void:
	enemy_hurtbox.owner_node = enemy
	self_hurtbox.owner_node = player

	enemy_hurtbox.hit_received.connect(_on_enemy_hit_received)
	self_hurtbox.hit_received.connect(_on_self_hit_received)

	await get_tree().physics_frame
	await get_tree().physics_frame

	var all_ok := true
	for dir in DIRECTIONS:
		var result := await _run_direction(dir)
		print(
			"[MeleeSlashTest] %s | enemy_hits=%d frames=%s self_hits=%d frame_violations=%d -> %s"
			% [
				dir,
				result.enemy_hits,
				str(result.hit_frames),
				result.self_hits,
				result.frame_violations,
				"OK" if result.ok else "FAIL",
			]
		)
		if not result.ok:
			all_ok = false

	print("[MeleeSlashTest] RESULTADO GLOBAL: %s" % ("OK" if all_ok else "FAIL"))


func _run_direction(direccion: String) -> Dictionary:
	active_direction = direccion
	active_origin = player.global_position
	enemy_hits = 0
	self_hits = 0
	frame_violations = 0
	hit_frames = []

	var dir: Vector2 = DIRECTION_VECTORS[direccion]
	# El centro del hitbox de MeleeSlash queda a 18 px del origen (8 de offset + 10 del shape).
	var target_position := active_origin + dir * 18.0
	enemy.global_position = target_position
	enemy_hurtbox.global_position = target_position
	self_hurtbox.global_position = target_position

	var slash: MeleeSlash = MELEE_SLASH_SCENE.instantiate()
	slash.setup(direccion, player, active_origin, 1, 0.0)
	add_child(slash)
	active_slash = slash

	while is_instance_valid(slash):
		await get_tree().process_frame

	active_slash = null
	await get_tree().physics_frame
	await get_tree().physics_frame

	var ok: bool = enemy_hits == 1 and self_hits == 0 and frame_violations == 0
	return {
		"enemy_hits": enemy_hits,
		"self_hits": self_hits,
		"frame_violations": frame_violations,
		"hit_frames": hit_frames,
		"ok": ok,
	}


func _physics_process(_delta: float) -> void:
	if active_slash == null or not is_instance_valid(active_slash):
		return

	var frame: int = active_slash.sprite.frame
	var active_range: bool = frame >= active_slash.hitbox_start_frame and frame <= active_slash.hitbox_end_frame
	var monitorable_now: bool = not active_slash.hitbox_shape.disabled
	if monitorable_now and not active_range:
		frame_violations += 1
		print(
			"[MeleeSlashTest] %s | hitbox monitorable fuera de rango en frame %d"
			% [active_direction, frame]
		)


func _on_enemy_hit_received(_damage: int, _knockback: float, _source: Node, _from_position: Vector2) -> void:
	enemy_hits += 1
	var frame: int = -1
	if active_slash != null and is_instance_valid(active_slash):
		frame = active_slash.sprite.frame
		hit_frames.append(frame)
		if frame < active_slash.hitbox_start_frame or frame > active_slash.hitbox_end_frame:
			frame_violations += 1
	print("[MeleeSlashTest] %s | EnemyHurtbox hit_received frame=%d" % [active_direction, frame])


func _on_self_hit_received(_damage: int, _knockback: float, _source: Node, _from_position: Vector2) -> void:
	self_hits += 1
	print("[MeleeSlashTest] %s | SelfHurtbox recibió hit (NO debería)" % active_direction)
