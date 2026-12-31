extends Camera2D

## Target followed by the camera. Tarea 15 (coop) will extend this into a target list.
@export var target: Node2D


func _ready() -> void:
	if target == null and get_parent() != null:
		target = get_parent().get_node_or_null("player") as Node2D
	if target == null:
		push_warning("GameCamera: objetivo no asignado en '%s'." % str(get_path()))
		return
	global_position = target.global_position


func _physics_process(_delta: float) -> void:
	if target == null:
		return
	global_position = _get_follow_position()


## Returns the world position the camera should follow.
## Tarea 15 (coop): compute the framing/centroid from a target list here.
func _get_follow_position() -> Vector2:
	return target.global_position
