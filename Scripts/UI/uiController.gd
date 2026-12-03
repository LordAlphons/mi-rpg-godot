extends Control

@export var player_index: int = 0

var player_data: PlayerData

@onready var lbcoin: Label = $UIStats/Panel/Label
@onready var lbbomb: Label = $UIStats/Panel2/Label
@onready var lbarrow: Label = $UIStats/Panel3/Label
@onready var manaBar: TextureProgressBar = $UIManaBar/TextureProgressBar
@onready var health: TextureRect = $UIHealthContainer/lifefull


func _ready() -> void:
	player_data = GameSession.get_player(player_index)
	GameSession.coins_changed.connect(_on_coins_changed)

	if player_data != null:
		player_data.health_changed.connect(_on_health_changed)
		player_data.max_health_changed.connect(_on_max_health_changed)
		player_data.magic_changed.connect(_on_magic_changed)
		player_data.max_magic_changed.connect(_on_max_magic_changed)
		player_data.bombs_changed.connect(_on_bombs_changed)
		player_data.arrows_changed.connect(_on_arrows_changed)

	updateData()


func updateData() -> void:
	handleActualObject()
	handleHealthContainers()
	handleMana()
	handleStats()


func handleActualObject() -> void:
	pass


func handleHealthContainers() -> void:
	if player_data == null:
		return
	health.size.x = float(player_data.health * 16)


func handleMana() -> void:
	if player_data == null:
		return
	manaBar.max_value = float(player_data.max_magic)
	manaBar.value = float(player_data.magic)


func handleStats() -> void:
	lbcoin.text = str(GameSession.coins)
	if player_data == null:
		return
	lbbomb.text = str(player_data.bombs)
	lbarrow.text = str(player_data.arrows)


func _on_coins_changed(new_coins: int) -> void:
	lbcoin.text = str(new_coins)


func _on_health_changed(_new_value: int, _max_value: int) -> void:
	handleHealthContainers()


func _on_max_health_changed(_new_max: int) -> void:
	handleHealthContainers()


func _on_magic_changed(_new_value: int, _max_value: int) -> void:
	handleMana()


func _on_max_magic_changed(_new_max: int) -> void:
	handleMana()


func _on_bombs_changed(new_value: int, _max_value: int) -> void:
	lbbomb.text = str(new_value)


func _on_arrows_changed(new_value: int, _max_value: int) -> void:
	lbarrow.text = str(new_value)
