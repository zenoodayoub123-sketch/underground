extends Node3D
## The guide: gives the first mission, tracks it, rewards it and saves it.

const Player := preload("res://player.gd")
const Scrap := preload("res://scrap.gd")
const Shop := preload("res://shop.gd")
const SaveData := preload("res://save_data.gd")
const ActionButton := preload("res://action_button.gd")

enum State { NEW, ACTIVE, DONE }

const GOAL := 3
const REWARD := 20
const REACH := 2.2

var _data: SaveData
var _player: Player
var _shop: Shop
var _talk := ActionButton.new()
var _objective := Label.new()
var _dialog := Label.new()
var _timer := Timer.new()
var _marker := Label3D.new()


func setup(player: Player, scrap: Scrap, shop: Shop, layer: CanvasLayer,
		data: SaveData) -> void:
	_data = data
	_player = player
	_shop = shop
	_build_guide()

	_objective.position = Vector2(24, 60)
	_objective.add_theme_font_size_override("font_size", 28)
	_objective.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0))
	layer.add_child(_objective)

	_dialog.anchor_left = 0.2
	_dialog.anchor_right = 0.8
	_dialog.offset_top = 130
	_dialog.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog.add_theme_font_size_override("font_size", 32)
	_dialog.add_theme_constant_override("outline_size", 8)
	_dialog.add_theme_color_override("font_outline_color", Color.BLACK)
	_dialog.visible = false
	layer.add_child(_dialog)

	_timer.one_shot = true
	_timer.timeout.connect(_dialog.hide)
	add_child(_timer)

	_talk.setup("TALK")
	_talk.tapped.connect(_on_talk)
	layer.add_child(_talk)

	scrap.changed.connect(_on_collected)
	_refresh()


func _process(_delta: float) -> void:
	_talk.visible = Vector2(position.x - _player.position.x,
			position.z - _player.position.z).length() < REACH


func _on_talk() -> void:
	if _data.quest_state == State.NEW:
		_data.quest_state = State.ACTIVE
		_say("Sami: New here? Bring me %d pieces of scrap. Look for the glowing cubes." % GOAL)
	elif _data.quest_state == State.ACTIVE and _data.quest_progress >= GOAL:
		_data.quest_state = State.DONE
		_shop.add_coins(REWARD)
		_say("Sami: Good work. Here are %d coins. Sell your scrap to the trader and buy boots." % REWARD)
	elif _data.quest_state == State.ACTIVE:
		_say("Sami: Not enough yet. Keep searching.")
	else:
		_say("Sami: Stay safe down here.")
	_data.save()
	_refresh()


func _on_collected() -> void:
	if _data.quest_state == State.ACTIVE and _data.quest_progress < GOAL:
		_data.quest_progress += 1
		_data.save()
		_refresh()


func _say(text: String) -> void:
	_dialog.text = text
	_dialog.visible = true
	_timer.start(5.0)


func _refresh() -> void:
	match _data.quest_state:
		State.NEW:
			_objective.text = "Goal: talk to Sami"
			_marker.text = "!"
		State.ACTIVE:
			if _data.quest_progress >= GOAL:
				_objective.text = "Goal: return to Sami"
				_marker.text = "?"
			else:
				_objective.text = "Goal: collect scrap %d/%d" % [_data.quest_progress, GOAL]
				_marker.text = ""
		State.DONE:
			_objective.text = ""
			_marker.text = ""


func _build_guide() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.25, 0.65, 0.35)
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.6
	mesh.material = material
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.position.y = 0.8
	add_child(body)

	var tag := Label3D.new()
	tag.text = "SAMI"
	tag.position.y = 2.1
	tag.font_size = 64
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)

	_marker.position.y = 2.8
	_marker.font_size = 140
	_marker.modulate = Color(1.0, 0.85, 0.2)
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_marker)
