extends Resource
class_name PlayerData

signal health_changed(current: int, maximum: int)
signal mana_changed(current: int, maximum: int)
signal stats_changed(bombs: int, max_bombs: int, arrows: int, max_arrows: int)
signal equipped_changed(item: ItemData)

@export var player_id: int = 0
@export var max_health_cap: int = 10

@export var max_health: int = 3:
	set(value):
		var clamped_max: int = maxi(value, 1)
		if max_health == clamped_max:
			return
		var previous_health: int = health
		max_health = clamped_max
		if health > max_health:
			health = max_health
		if health == previous_health:
			health_changed.emit(health, max_health)

@export var health: int = 3:
	set(value):
		var clamped: int = clampi(value, 0, max_health)
		if health == clamped:
			return
		health = clamped
		health_changed.emit(health, max_health)

@export var max_magic: int = 100:
	set(value):
		var clamped_max: int = maxi(value, 0)
		if max_magic == clamped_max:
			return
		var previous_magic: int = magic
		max_magic = clamped_max
		if magic > max_magic:
			magic = max_magic
		if magic == previous_magic:
			mana_changed.emit(magic, max_magic)

@export var magic: int = 25:
	set(value):
		var clamped: int = clampi(value, 0, max_magic)
		if magic == clamped:
			return
		magic = clamped
		mana_changed.emit(magic, max_magic)

@export var max_bombs: int = 3:
	set(value):
		var clamped_max: int = maxi(value, 0)
		if max_bombs == clamped_max:
			return
		var previous_bombs: int = bombs
		max_bombs = clamped_max
		if bombs > max_bombs:
			bombs = max_bombs
		if bombs == previous_bombs:
			stats_changed.emit(bombs, max_bombs, arrows, max_arrows)

@export var bombs: int = 1:
	set(value):
		var clamped: int = clampi(value, 0, max_bombs)
		if bombs == clamped:
			return
		bombs = clamped
		stats_changed.emit(bombs, max_bombs, arrows, max_arrows)

@export var max_arrows: int = 10:
	set(value):
		var clamped_max: int = maxi(value, 0)
		if max_arrows == clamped_max:
			return
		var previous_arrows: int = arrows
		max_arrows = clamped_max
		if arrows > max_arrows:
			arrows = max_arrows
		if arrows == previous_arrows:
			stats_changed.emit(bombs, max_bombs, arrows, max_arrows)

@export var arrows: int = 3:
	set(value):
		var clamped: int = clampi(value, 0, max_arrows)
		if arrows == clamped:
			return
		arrows = clamped
		stats_changed.emit(bombs, max_bombs, arrows, max_arrows)

var equipped_item: ItemData:
	set(value):
		if equipped_item == value:
			return
		equipped_item = value
		equipped_changed.emit(equipped_item)

@export var level: int = 1
@export var experience: int = 0
@export var linked_gf_ids: Array[String] = []


func _init(p_id: int = 0) -> void:
	player_id = p_id
	health = max_health


func add_health(amount: int) -> void:
	health += amount


func add_max_health(amount: int = 1) -> bool:
	if amount <= 0:
		return false
	var cap: int = maxi(max_health_cap, 1)
	if max_health >= cap:
		return false
	max_health = mini(max_health + amount, cap)
	health = max_health
	return true


func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	health -= amount


func add_magic(amount: int) -> void:
	magic += amount


func spend_magic(amount: int) -> bool:
	if amount < 0 or magic < amount:
		return false
	magic -= amount
	return true


func add_bombs(amount: int) -> void:
	bombs += amount


func spend_bombs(amount: int = 1) -> bool:
	if amount < 0 or bombs < amount:
		return false
	bombs -= amount
	return true


func add_arrows(amount: int) -> void:
	arrows += amount


func spend_arrows(amount: int = 1) -> bool:
	if amount < 0 or arrows < amount:
		return false
	arrows -= amount
	return true


func to_dict() -> Dictionary:
	return {
		"player_id": player_id,
		"health": health,
		"max_health": max_health,
		"magic": magic,
		"max_magic": max_magic,
		"bombs": bombs,
		"max_bombs": max_bombs,
		"arrows": arrows,
		"max_arrows": max_arrows,
		"level": level,
		"experience": experience,
		"linked_gf_ids": linked_gf_ids.duplicate(),
	}


func from_dict(data: Dictionary) -> void:
	player_id = int(data.get("player_id", player_id))
	max_health = int(data.get("max_health", max_health))
	health = int(data.get("health", max_health))
	max_magic = int(data.get("max_magic", max_magic))
	magic = int(data.get("magic", magic))
	max_bombs = int(data.get("max_bombs", max_bombs))
	bombs = int(data.get("bombs", bombs))
	max_arrows = int(data.get("max_arrows", max_arrows))
	arrows = int(data.get("arrows", arrows))
	level = maxi(1, int(data.get("level", level)))
	var raw_experience: Variant = data.get("experience", data.get("exp", experience))
	experience = maxi(0, int(raw_experience))

	var raw_gfs: Variant = data.get("linked_gf_ids", [])
	linked_gf_ids.clear()
	if raw_gfs is Array:
		for gf_id: Variant in raw_gfs:
			linked_gf_ids.append(str(gf_id))
