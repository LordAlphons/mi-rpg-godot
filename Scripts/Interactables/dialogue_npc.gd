extends Node2D

const DIALOGUE_PATH: String = "res://Dialogues/DialogoInicial.dialogue"
const DIALOGUE_TITLE: String = "dialogo_inicio"

@onready var action_area: ActionArea = $ActionArea


func _ready() -> void:
	action_area.actionated.connect(_on_actionated)


func _on_actionated(_interactor: Node) -> void:
	var dialogue: DialogueResource = load(DIALOGUE_PATH) as DialogueResource
	if dialogue == null:
		push_error("DialogueNPC: no se pudo cargar '%s'." % DIALOGUE_PATH)
		return

	DialogueManager.show_example_dialogue_balloon(dialogue, DIALOGUE_TITLE)
