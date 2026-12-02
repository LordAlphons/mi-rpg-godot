extends Node2D

@export var objects: Array[PackedScene]
@onready var area = $ActionArea

func _ready():
	area.actionated.connect(actioned)
	
func actioned():
	for obj in objects:
		print(obj.instantiate().name)
