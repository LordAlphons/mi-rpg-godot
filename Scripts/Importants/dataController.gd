extends Node

signal dataChange

func _ready():
	loadGame()

var coins: int = 0:
	get:
		return coins
	set(value):
		coins += clamp(value, 1, max_coins)
		if(coins >= max_coins):
			coins = max_coins
		dataChange.emit()
		saveGame()
		
var max_coins: int = 99:
	get:
		return max_coins
	set(value):
		max_coins = max(value, max_coins)
		dataChange.emit()
		
var health: int = 1:
	get:
		return health
	set(value):
		health += clamp(value, 1, max_health)
		if(health >= max_health):
			health = max_health
		dataChange.emit()
		
var max_health: int = 3:
	get:
		return max_health
	set(value):
		max_health = max(value, max_health)
		dataChange.emit()
		
var magic: int = 25:
	get:
		return magic
	set(value):
		magic += clamp(value, 1, max_magic)
		if(magic >= max_magic):
			magic = max_magic
		dataChange.emit()
		
var max_magic: int = 100:
	get:
		return max_magic
	set(value):
		max_magic = max(value, max_magic)
		dataChange.emit()

var bombs: int = 1:
	get:
		return bombs
	set(value):
		bombs += clamp(value, 1, max_bombs)
		if(bombs >= max_bombs):
			bombs = max_bombs
		dataChange.emit()
		
var max_bombs: int = 3:
	get:
		return max_bombs
	set(value):
		max_bombs = max(value, max_bombs)
		dataChange.emit()

var arrows: int = 3:
	get:
		return arrows
	set(value):
		arrows += clamp(value, 1, max_arrows)
		if(arrows >= max_arrows):
			arrows = max_arrows
		dataChange.emit()
		
var max_arrows: int = 10:
	get:
		return max_arrows
	set(value):
		max_arrows = max(value, max_arrows)
		dataChange.emit()

func saveGame():
	var file = FileAccess.open("user://dataGame.json", FileAccess.WRITE)

	var data = {}
	data["coins"] = coins
	
	var json = JSON.stringify(data)
	file.store_string(json)
	file.close()

func loadGame():
		var file = FileAccess.open("user://dataGame.json", FileAccess.READ)
		if(file == null):
			return
			
		var json = file.get_as_text()
		var data = JSON.parse_string(json)
	
		coins = data["coins"]
		file.close()
