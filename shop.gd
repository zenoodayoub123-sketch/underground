extends Node3D
## The trader: sells scrap for coins, buys upgrades, and saves progress.

const Player := preload("res://player.gd")
const Scrap := preload("res://scrap.gd")
const ActionButton := preload("res://action_button.gd")

const PRICES := {"Metal": 3, "Wire": 5, "Battery": 8}
const BOOTS_PRICE := 40
const BOOTS_SPEED := 7.0
const REACH := 2.2
const SAVE_PATH := "user://save.cfg"

var coins := 0
var has_boots := false
var _player: Player
var _scrap: Scrap
var _sell := ActionButton.new()
var _boots := ActionButton.new()
var _wallet := Label.new()


func setup(player: Player, scrap: Scrap, layer: CanvasLayer) -> void:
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

	_sell.setup("SELL ALL", 0)
	_boots.setup("BOOTS (%d)" % BOOTS_PRICE, 1)
	_sell.tapped.connect(_on_sell)
	_boots.tapped.connect(_on_buy_boots)
	layer.add_child(_sell)
	layer.add_child(_boots)

	_load()
	_scrap.changed.connect(_save)


func _process(_delta: float) -> void:
	var near := Vector2(position.x - _player.position.x,
			position.z - _player.position.z).length() < REACH
	_sell.visible = near
	_boots.visible = near and not has_boots


func add_coins(amount: int) -> void:
	coins += amount
	_apply()
	_save()


func _on_sell() -> void:
	var earned := _scrap.sell_all(PRICES)
	if earned > 0:
		coins += earned
		_apply()
		_save()


func _on_buy_boots() -> void:
	if has_boots or coins < BOOTS_PRICE:
		return
	coins -= BOOTS_PRICE
	has_boots = true
	_apply()
	_save()


func _apply() -> void:
	_wallet.text = "Coins: %d" % coins
	if has_boots:
		_player.speed = BOOTS_SPEED


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("player", "coins", coins)
	file.set_value("player", "boots", has_boots)
	file.set_value("player", "inventory", _scrap.inventory)
	var error := file.save(SAVE_PATH)
	if error != OK:
		push_warning("Save failed: %s" % error_string(error))


func _load() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		coins = file.get_value("player", "coins", 0)
		has_boots = file.get_value("player", "boots", false)
		_scrap.restore(file.get_value("player", "inventory", {}))
	_apply()


func _build_trader() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.6, 0.3, 0.7)
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.6
	mesh.material = material
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.position.y = 0.8
	add_child(body)
	var tag := Label3D.new()
	tag.text = "TRADER"
	tag.position.y = 2.2
	tag.font_size = 64
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)
