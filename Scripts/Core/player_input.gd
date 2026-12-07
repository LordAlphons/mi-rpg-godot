class_name PlayerInput
extends Node

## Emitted when the gameplay attack action is pressed.
signal attack_pressed
## Emitted when the gameplay interact action is pressed.
signal interact_pressed
## Emitted when the gameplay use_item action is pressed.
signal use_item_pressed
## Emitted when the gameplay capture_gf action is pressed.
signal capture_gf_pressed

## Radial dead zone applied to the left stick.
const GAMEPAD_DEADZONE: float = 0.25

const ACTION_MOVE_LEFT: StringName = &"move_left"
const ACTION_MOVE_RIGHT: StringName = &"move_right"
const ACTION_MOVE_UP: StringName = &"move_up"
const ACTION_MOVE_DOWN: StringName = &"move_down"
const ACTION_ATTACK: StringName = &"attack"
const ACTION_INTERACT: StringName = &"interact"
const ACTION_USE_ITEM: StringName = &"use_item"
const ACTION_CAPTURE_GF: StringName = &"capture_gf"

## Index used to identify this player in local co-op.
@export var player_index: int = 0
## -1 accepts any connected gamepad (single-player). >= 0 filters a specific gamepad.
@export var device_id: int = -1
## Whether this player also listens to the keyboard. In local co-op only one player
## should have this enabled to avoid the keyboard controlling several players.
@export var use_keyboard: bool = true

## Blocks movement and action signals while true (dialogs, menus, pause).
@export var enabled: bool = true


func _ready() -> void:
	set_process_unhandled_input(true)
	_connect_dialogue_signals()


func _connect_dialogue_signals() -> void:
	var dialogue_manager := get_node_or_null("/root/DialogueManager")
	if dialogue_manager == null:
		return

	if not dialogue_manager.is_connected("dialogue_started", _on_dialogue_started):
		dialogue_manager.connect("dialogue_started", _on_dialogue_started)
	if not dialogue_manager.is_connected("dialogue_ended", _on_dialogue_ended):
		dialogue_manager.connect("dialogue_ended", _on_dialogue_ended)


func _on_dialogue_started(_resource: Resource) -> void:
	_set_group_input_enabled(false)


func _on_dialogue_ended(_resource: Resource) -> void:
	# dialogue_ended is always emitted (deferred) when the dialogue finishes.
	_set_group_input_enabled(true)


## Applies the input block to every player in local co-op.
func _set_group_input_enabled(value: bool) -> void:
	for player: Node in get_tree().get_nodes_in_group("player"):
		var input := player.get_node_or_null("PlayerInput") as PlayerInput
		if input != null:
			input.enabled = value


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if not _event_belongs_to_player(event):
		return

	if event.is_action_pressed(ACTION_ATTACK):
		attack_pressed.emit()
	elif event.is_action_pressed(ACTION_INTERACT):
		interact_pressed.emit()
	elif event.is_action_pressed(ACTION_USE_ITEM):
		use_item_pressed.emit()
	elif event.is_action_pressed(ACTION_CAPTURE_GF):
		capture_gf_pressed.emit()


## Returns the movement vector for this player, already limited to length 1.
func get_move_vector() -> Vector2:
	if not enabled:
		return Vector2.ZERO

	var move_vector := Vector2.ZERO

	if use_keyboard:
		move_vector += _get_keyboard_move_vector()

	move_vector += _get_gamepad_move_vector()

	return move_vector.limit_length(1.0)


func _event_belongs_to_player(event: InputEvent) -> bool:
	if event is InputEventKey:
		return use_keyboard

	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if device_id >= 0:
			return event.device == device_id
		return true

	return false


func _get_keyboard_move_vector() -> Vector2:
	return Vector2(
		_get_keyboard_axis(ACTION_MOVE_LEFT, ACTION_MOVE_RIGHT),
		_get_keyboard_axis(ACTION_MOVE_UP, ACTION_MOVE_DOWN)
	)


func _get_keyboard_axis(negative_action: StringName, positive_action: StringName) -> float:
	var negative: float = 1.0 if _is_key_action_pressed(negative_action) else 0.0
	var positive: float = 1.0 if _is_key_action_pressed(positive_action) else 0.0
	return positive - negative


func _is_key_action_pressed(action: StringName) -> bool:
	if not InputMap.has_action(action):
		return false

	for event: InputEvent in InputMap.action_get_events(action):
		if not (event is InputEventKey):
			continue

		var key_event := event as InputEventKey
		if key_event.physical_keycode != KEY_NONE:
			if Input.is_physical_key_pressed(key_event.physical_keycode):
				return true
		elif key_event.keycode != KEY_NONE:
			if Input.is_key_pressed(key_event.keycode):
				return true

	return false


func _get_gamepad_move_vector() -> Vector2:
	if device_id >= 0:
		return _read_gamepad_move(device_id)

	var best_vector := Vector2.ZERO
	for connected_id: int in Input.get_connected_joypads():
		var candidate := _read_gamepad_move(connected_id)
		if candidate.length_squared() > best_vector.length_squared():
			best_vector = candidate

	return best_vector


func _read_gamepad_move(joypad_id: int) -> Vector2:
	var stick := Vector2(
		Input.get_joy_axis(joypad_id, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(joypad_id, JOY_AXIS_LEFT_Y)
	)

	var stick_length := stick.length()
	if stick_length < GAMEPAD_DEADZONE:
		stick = Vector2.ZERO
	else:
		# Rescale the analog range so movement starts smoothly after the dead zone.
		var scaled_length := (stick_length - GAMEPAD_DEADZONE) / (1.0 - GAMEPAD_DEADZONE)
		stick = stick / stick_length * scaled_length

	var dpad := Vector2.ZERO
	if Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_DPAD_LEFT):
		dpad.x -= 1.0
	if Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_DPAD_RIGHT):
		dpad.x += 1.0
	if Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_DPAD_UP):
		dpad.y -= 1.0
	if Input.is_joy_button_pressed(joypad_id, JOY_BUTTON_DPAD_DOWN):
		dpad.y += 1.0

	return (stick + dpad).limit_length(1.0)
