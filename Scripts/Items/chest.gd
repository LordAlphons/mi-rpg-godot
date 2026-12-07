extends Node2D

@export var chest_id: String = ""
@export var objects: Array[PackedScene] = []
@export var drop_distance: float = 12.0
@export var item_separation: float = 10.0

@onready var area: ActionArea = $ActionArea
@onready var sprite: Sprite2D = $Sprite2D

var is_opened: bool = false


func _ready() -> void:
	add_to_group("chests")

	if chest_id.is_empty():
		chest_id = "chest_%s" % str(get_path()).replace("/", "_")
		push_warning("Chest: chest_id vacío en '%s'. Usando '%s'." % [str(get_path()), chest_id])

	area.actionated.connect(_on_actionated)
	_apply_opened_state(GameSession.is_chest_opened(chest_id))
	call_deferred("_warn_duplicate_chest_ids")


func _on_actionated(_interactor: Node) -> void:
	if is_opened:
		return
	_open_chest()


func _open_chest() -> void:
	if is_opened:
		return

	is_opened = true
	GameSession.mark_chest_opened(chest_id)
	_spawn_items()
	_apply_opened_state(true)


func _spawn_items() -> void:
	if objects.is_empty():
		return

	var spawn_parent: Node = get_parent()
	if spawn_parent == null:
		return

	var count: int = objects.size()
	var first_x: float = -float(count - 1) * item_separation * 0.5

	for i: int in range(count):
		var packed: PackedScene = objects[i]
		if packed == null:
			continue

		var item := packed.instantiate() as Node2D
		if item == null:
			continue

		# Keep the item local to the chest's parent so it stays on the floor.
		item.position = position + Vector2(first_x + float(i) * item_separation, drop_distance)
		spawn_parent.call_deferred("add_child", item)


func _apply_opened_state(opened: bool) -> void:
	is_opened = opened
	if not opened:
		return

	sprite.modulate = Color(0.55, 0.55, 0.55, 1.0)

	# The player polls ActionArea nodes from its own Area2D, so "monitorable"
	# must be disabled to make this chest stop being an interaction target.
	area.set_deferred("monitoring", false)
	area.set_deferred("monitorable", false)
	area.set_deferred("collision_layer", 0)


func _warn_duplicate_chest_ids() -> void:
	var chests: Array[Node] = get_tree().get_nodes_in_group("chests")
	for other: Node in chests:
		if other == self:
			continue
		if str(other.get("chest_id")) == chest_id:
			push_warning(
				"Chest: chest_id duplicado '%s' en '%s' y '%s'."
				% [chest_id, str(get_path()), str(other.get_path())]
			)
