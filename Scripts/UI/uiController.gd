extends Control

var dataNode

@onready var lbcoin = $UIStats/Panel/Label
@onready var lbbomb = $UIStats/Panel2/Label
@onready var lbarrow = $UIStats/Panel3/Label
@onready var manaBar = $UIManaBar/TextureProgressBar
@onready var health = $UIHealthContainer/lifefull

func _ready():
	dataNode = get_node("/root/MainRoom/DataController")
	dataNode.dataChange.connect(updateData)
	updateData()

func updateData():
	handleActualObject()
	handleHealthContainers()
	handleMana()
	handleStats()
	
func handleActualObject():
	pass

func handleHealthContainers():
	health.size.x = (dataNode.health * 16)
	
func handleMana():
	manaBar.value = dataNode.magic

func handleStats():
	lbcoin.text = str(dataNode.coins)
	lbbomb.text = str(dataNode.bombs)
	lbarrow.text = str(dataNode.arrows)
