extends Node

signal coins_changed(new_coins: int)
signal keys_changed(new_keys: int)
signal chest_opened(chest_id: String)

const MAX_PLAYERS: int = 4

var max_coins: int = 99:
	set(value):
		max_coins = maxi(value, 0)
		if coins > max_coins:
			coins = max_coins

var coins: int = 0:
	set(value):
		var clamped: int = clampi(value, 0, max_coins)
		if coins == clamped:
			return
		coins = clamped
		coins_changed.emit(coins)

var keys: int = 0:
	set(value):
		var clamped: int = maxi(value, 0)
		if keys == clamped:
			return
		keys = clamped
		keys_changed.emit(keys)

var opened_chests: Dictionary = {}
var players: Array[PlayerData] = []


func _ready() -> void:
	ensure_player_count(1)


func ensure_player_count(count: int) -> void:
	var target_count: int = clampi(count, 1, MAX_PLAYERS)
	while players.size() < target_count:
		var new_index: int = players.size()
		players.append(PlayerData.new(new_index))


func get_player(index: int) -> PlayerData:
	if index < 0 or index >= MAX_PLAYERS:
		push_error("GameSession: índice de jugador fuera de rango: %d" % index)
		return null
	if index >= players.size():
		ensure_player_count(index + 1)
	return players[index]


func add_coins(amount: int) -> void:
	coins += amount


func spend_coins(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	return true


func add_keys(amount: int) -> void:
	keys += amount


func spend_key() -> bool:
	if keys < 1:
		return false
	keys -= 1
	return true


func is_chest_opened(chest_id: String) -> bool:
	return bool(opened_chests.get(chest_id, false))


func mark_chest_opened(chest_id: String) -> void:
	if chest_id.is_empty() or is_chest_opened(chest_id):
		return
	opened_chests[chest_id] = true
	chest_opened.emit(chest_id)


func build_save_data() -> Dictionary:
	var serialized_players: Array[Dictionary] = []
	for p: PlayerData in players:
		serialized_players.append(p.to_dict())

	return {
		"coins": coins,
		"max_coins": max_coins,
		"keys": keys,
		"opened_chests": opened_chests.duplicate(),
		"players": serialized_players,
	}


func save_session(path: String = SaveManager.DEFAULT_SAVE_PATH) -> Error:
	return SaveManager.save_game(build_save_data(), path)


func load_session(path: String = SaveManager.DEFAULT_SAVE_PATH) -> void:
	var defaults: Dictionary = build_save_data()
	var data: Dictionary = SaveManager.load_game(path, defaults)

	max_coins = int(data.get("max_coins", max_coins))
	coins = int(data.get("coins", 0))
	keys = int(data.get("keys", 0))

	var raw_chests: Variant = data.get("opened_chests", {})
	opened_chests.clear()
	if raw_chests is Dictionary:
		for chest_key: Variant in raw_chests.keys():
			if bool(raw_chests[chest_key]):
				opened_chests[str(chest_key)] = true

	var raw_players: Variant = data.get("players", [])
	if raw_players is Array and not raw_players.is_empty():
		var count: int = clampi(raw_players.size(), 1, MAX_PLAYERS)
		ensure_player_count(count)
		for i: int in range(count):
			var entry: Variant = raw_players[i]
			if entry is Dictionary:
				players[i].from_dict(entry)
