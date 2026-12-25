extends Node3D
## The trader: sells scrap for coins, buys upgrades, and saves progress.

signal sold

const Prop := preload("res://prop.gd")
const Player := preload("res://player.gd")
const Scrap := preload("res://scrap.gd")
const SaveData := preload("res://save_data.gd")
const ActionButton := preload("res://action_button.gd")
const Story := preload("res://story.gd")
const Character := preload("res://character.gd")
const Sfx := preload("res://sfx.gd")

const PRICES := {"Metal": 3, "Wire": 5, "Battery": 8}
const BOOTS_PRICE := 40
const BOOTS_SPEED := 7.0
const REACH := 2.2

var _data: SaveData
var _player: Player
var _scrap: Scrap
var _sell := ActionButton.new()
var _boots := ActionButton.new()
var _wallet := Label.new()


func setup(player: Player, scrap: Scrap, layer: CanvasLayer,
		data: SaveData) -> void:
	_data = data
	_player = player
	_scrap = scrap
	_build_trader()

	_wallet.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_wallet.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_wallet.offset_left = -24
	_wallet.offset_right = -24
	_wallet.offset_top = 64
	_wallet.add_theme_font_size_override("font_size", 30)
	_wallet.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	layer.add_child(_wallet)

	_sell.setup(Story.text("sell"), 0)
	_boots.setup(Story.text("boots") % BOOTS_PRICE, 1)
	_sell.tapped.connect(_on_sell)
	_boots.tapped.connect(_on_buy_boots)
	layer.add_child(_sell)
	layer.add_child(_boots)

	_apply()
	_scrap.changed.connect(_data.save)


func _process(_delta: float) -> void:
	var near := Vector2(position.x - _player.position.x,
			position.z - _player.position.z).length() < REACH
	_sell.visible = near
	_boots.visible = near and not _data.has_boots


func add_coins(amount: int) -> void:
	_data.coins += amount
	_apply()
	_data.save()


func _on_sell() -> void:
	var earned := _scrap.sell_all(PRICES)
	if earned > 0:
		add_coins(earned)
		sold.emit()
		Sfx.play(self, "sell")


func _on_buy_boots() -> void:
	if _data.has_boots or _data.coins < BOOTS_PRICE:
		return
	_data.coins -= BOOTS_PRICE
	_data.has_boots = true
	Sfx.play(self, "sell")
	_apply()
	_data.save()


func _apply() -> void:
	_wallet.text = Story.text("coins") % _data.coins
	if _data.has_boots:
		_player.speed = BOOTS_SPEED


func _build_trader() -> void:
	var stall := Prop.make("stall", 2.8)
	stall.position.z = -1.6
	add_child(stall)
	var solid := Prop.blocker(Vector3(2.7, 1.2, 1.4))
	solid.position.z = -1.6
	add_child(solid)
	var npc: Dictionary = Story.data()["npcs"]["trader"]
	var body := Character.new()
	body.setup(npc["look"])
	add_child(body)
	var tag := Label3D.new()
	tag.text = Story.data()["npcs"]["trader"]["name"]
	tag.position.y = body.height + 0.25
	tag.font_size = 64
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)
