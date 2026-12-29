extends Control

@export var player_index: int = 0
@export var player_data: PlayerData

@onready var lbcoin: Label = $UIStats/Panel/Label
@onready var lbbomb: Label = $UIStats/Panel2/Label
@onready var lbarrow: Label = $UIStats/Panel3/Label
@onready var manaBar: TextureProgressBar = $UIManaBar/TextureProgressBar
@onready var lifeFull: TextureRect = $UIHealthContainer/lifefull
@onready var lifeVacia: TextureRect = $UIHealthContainer/lifeVacia
@onready var actualObjectSprite: Sprite2D = $UIActualObject/Sprite2D2


func setup(data: PlayerData) -> void:
	player_data = data


func _ready() -> void:
	if player_data == null:
		player_data = GameSession.get_player(player_index)
	GameSession.coins_changed.connect(_on_coins_changed)

	lbcoin.text = str(GameSession.coins)
	if player_data == null:
		return

	player_data.health_changed.connect(_on_health_changed)
	player_data.mana_changed.connect(_on_mana_changed)
	player_data.stats_changed.connect(_on_stats_changed)
	player_data.equipped_changed.connect(_on_equipped_changed)

	_on_health_changed(player_data.health, player_data.max_health)
	_on_mana_changed(player_data.magic, player_data.max_magic)
	_on_stats_changed(player_data.bombs, player_data.max_bombs, player_data.arrows, player_data.max_arrows)
	_on_equipped_changed(player_data.equipped_item)


func _on_coins_changed(new_coins: int) -> void:
	lbcoin.text = str(new_coins)


func _on_health_changed(current: int, maximum: int) -> void:
	lifeFull.size.x = float(current * 16)
	lifeVacia.size.x = float(maximum * 16)


func _on_mana_changed(current: int, maximum: int) -> void:
	manaBar.max_value = float(maximum)
	manaBar.value = float(current)


func _on_stats_changed(bombs: int, _max_bombs: int, arrows: int, _max_arrows: int) -> void:
	lbbomb.text = str(bombs)
	lbarrow.text = str(arrows)


func _on_equipped_changed(item: ItemData) -> void:
	if item == null or item.icon == null:
		actualObjectSprite.texture = null
		actualObjectSprite.visible = false
		return
	actualObjectSprite.texture = item.icon
	actualObjectSprite.visible = true
