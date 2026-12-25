extends Node3D
## Runs the steps in story.json: talk, collect, sell and find.

const Player := preload("res://player.gd")
const Scrap := preload("res://scrap.gd")
const Shop := preload("res://shop.gd")
const Drone := preload("res://drone.gd")
const SaveData := preload("res://save_data.gd")
const ActionButton := preload("res://action_button.gd")
const Dialog := preload("res://dialog.gd")
const Story := preload("res://story.gd")
const Character := preload("res://character.gd")
const Sfx := preload("res://sfx.gd")

const REACH := 2.2

var _data: SaveData
var _player: Player
var _shop: Shop
var _drone: Drone
var _spots: Dictionary
var _steps := Story.steps()
var _talk := {}
var _inspect := ActionButton.new()
var _objective := Label.new()
var _dialog := Dialog.new()
var _marker := Label3D.new()
var _item := MeshInstance3D.new()


func setup(player: Player, scrap: Scrap, shop: Shop, layer: CanvasLayer,
		data: SaveData, spots: Dictionary,
		drone: Drone) -> void:
	_drone = drone
	_data = data
	_player = player
	_shop = shop
	_spots = spots

	_objective.position = Vector2(24, 60)
	_objective.add_theme_font_size_override("font_size", 28)
	_objective.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0))
	layer.add_child(_objective)
	layer.add_child(_dialog)

	var npcs: Dictionary = Story.data()["npcs"]
	for id: String in npcs:
		# The trader's buttons use the two lower slots.
		var button := ActionButton.new()
		button.setup(Story.text("talk"), 2 if id == "trader" else 0)
		button.tapped.connect(_on_talk.bind(id))
		layer.add_child(button)
		_talk[id] = button
		if id != "trader":
			_build_npc(npcs[id])

	_inspect.setup(Story.text("inspect"))
	_inspect.tapped.connect(_on_inspect)
	layer.add_child(_inspect)
	_build_item()

	_marker.font_size = 140
	_marker.modulate = Color(1.0, 0.85, 0.2)
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_marker)

	scrap.changed.connect(_on_collected)
	shop.sold.connect(_on_sold)
	_refresh()


func _process(delta: float) -> void:
	var step := _step()
	if step.get("type") == "evade" and _drone.dodged():
		_complete(step)
		return
	if step.get("type") == "craft" and _data.items.get(step["item"], 0) > 0:
		_complete(step)
		return
	for id: String in _talk:
		var wanted: bool = id != "trader" or (step.get("type") == "talk" and step.get("npc") == id)
		_talk[id].visible = wanted and _near(_npc_position(id))
	_item.rotate_y(delta * 2.0)
	_inspect.visible = _item.visible and _near(_item.position)


## The first step after the last completed one. Empty when the story is finished.
func _step() -> Dictionary:
	var next := 0
	for i in _steps.size():
		if _steps[i]["id"] == _data.quest_step:
			next = i + 1
	return _steps[next] if next < _steps.size() else {}


func _complete(step: Dictionary) -> void:
	Sfx.play(self, "done", -4.0)
	_data.quest_step = step["id"]
	_data.quest_progress = 0
	if step.has("uses"):
		var item: String = step["uses"]
		_data.items[item] = maxi(_data.items.get(item, 0) - 1, 0)
	if step.has("reward"):
		_shop.add_coins(int(step["reward"]))
	if step.has("say"):
		var speaker: String = Story.data()["npcs"].get(step.get("npc", ""), {}).get("name", "")
		_dialog.say(step["say"], speaker,
				Story.data()["npcs"].get(step.get("npc", ""), {}).get("look", ""))
	_data.save()
	_refresh()


func _on_talk(id: String) -> void:
	var step := _step()
	var npc: Dictionary = Story.data()["npcs"][id]
	var mine: bool = step.get("npc") == id
	if mine and step["type"] == "talk":
		_complete(step)
		return
	var line: String = step.get("nag", "") if mine else ""
	if line.is_empty():
		line = npc.get("idle", "")
	if not line.is_empty():
		_dialog.say([line], npc["name"], npc["look"])


func _on_collected() -> void:
	var step := _step()
	if step.get("type") != "collect":
		return
	_data.quest_progress += 1
	if _data.quest_progress >= int(step["count"]):
		_complete(step)
	else:
		_data.save()
		_refresh()


func _on_sold() -> void:
	if _step().get("type") == "sell":
		_complete(_step())


func _on_inspect() -> void:
	if _step().get("type") == "find":
		_complete(_step())


func _refresh() -> void:
	var step := _step()
	# The drone patrols from its mission onwards, also in older finished saves.
	var current := _steps.find(step) if not step.is_empty() else _steps.size()
	for i in _steps.size():
		if _steps[i]["type"] == "evade" and i <= current:
			_drone.active = true
	_item.visible = step.get("type") == "find"
	if _item.visible:
		_item.position = _spots[step["spot"]] + Vector3.UP * 0.6
	_marker.visible = step.has("npc") and step.get("type") != "collect"
	if _marker.visible:
		_marker.text = "!"
		_marker.position = _npc_position(step["npc"]) + Vector3.UP * 4.3

	if step.is_empty():
		_objective.text = Story.text("finished")
		return
	var goal: String = step["objective"].format({
		"progress": _data.quest_progress, "count": int(step.get("count", 0))})
	_objective.text = Story.text("goal") % goal


func _npc_position(id: String) -> Vector3:
	return _spots[Story.data()["npcs"][id]["spot"]]


func _near(pos: Vector3) -> bool:
	return Vector2(pos.x - _player.position.x, pos.z - _player.position.z).length() < REACH


func _build_npc(npc: Dictionary) -> void:
	var pos: Vector3 = _spots[npc["spot"]]
	var body := Character.new()
	body.setup(npc["look"])
	body.position = pos
	add_child(body)

	var tag := Label3D.new()
	tag.text = npc["name"]
	tag.position = pos + Vector3.UP * (body.height + 0.25)
	tag.font_size = 64
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)


func _build_item() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.8, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.3, 0.8, 1.0)
	material.emission_energy_multiplier = 3.0
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.2
	mesh.bottom_radius = 0.2
	mesh.height = 0.6
	mesh.material = material
	_item.mesh = mesh
	add_child(_item)
