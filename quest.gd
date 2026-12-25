extends Node3D
## Runs the steps in story.json: talk, collect, sell and find.

const Prop := preload("res://prop.gd")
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
const Mission := preload("res://mission.gd")

const REACH := 2.2

var _data: SaveData
var _player: Player
var _shop: Shop
var _drone: Drone
var _spots: Dictionary
var _steps := Story.steps()
var _talk := {}
## Body and name tag of each character built here.
var _bodies := {}
var _rubble := Node3D.new()
var _gate := StaticBody3D.new()
var _compass := Label.new()
## Hidden recordings: [mesh, index].
var _records: Array = []
var _listen := ActionButton.new()
var _inspect := ActionButton.new()
var _objective := Label.new()
var _dialog := Dialog.new()
var _marker := Label3D.new()
var _mission := Mission.new()
## The two answers of a "choose" step.
var _choices: Array[ActionButton] = []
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
	_compass.position = Vector2(24, 100)
	_compass.add_theme_font_size_override("font_size", 24)
	layer.add_child(_compass)
	_listen.setup(Story.text("listen"))
	_listen.tapped.connect(_on_listen)
	layer.add_child(_listen)

	var npcs: Dictionary = Story.data()["npcs"]
	for id: String in npcs:
		# The trader's buttons use the two lower slots.
		var button := ActionButton.new()
		button.setup(Story.text("talk"), 2 if id == "trader" else 0)
		button.tapped.connect(_on_talk.bind(id))
		layer.add_child(button)
		_talk[id] = button
		if id != "trader":
			_build_npc(id, npcs[id])

	_inspect.setup(Story.text("inspect"))
	_inspect.tapped.connect(_on_inspect)
	layer.add_child(_inspect)
	_build_item()
	_build_rubble()
	_build_gate()
	_build_generator()
	_build_records()

	_marker.font_size = 140
	_marker.modulate = Color(1.0, 0.85, 0.2)
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_marker)

	add_child(_mission)
	_mission.setup(player, layer, spots)
	for i in 2:
		var choice := ActionButton.new()
		choice.setup("", i)
		choice.offset_left = -520
		choice.tapped.connect(_on_choice.bind(i))
		layer.add_child(choice)
		_choices.append(choice)

	scrap.changed.connect(_on_collected)
	shop.sold.connect(_on_sold)
	_refresh()


func _process(delta: float) -> void:
	_update_compass()
	for entry: Array in _records:
		entry[0].rotate_y(delta)
	var record := _near_record()
	_listen.visible = record >= 0
	var step := _step()
	if _mission.run(step, delta):
		_complete(step)
		return
	var choosing: bool = step.get("type") == "choose" and _near(_npc_position(step["npc"]))
	for i in _choices.size():
		_choices[i].visible = choosing
		if choosing:
			_choices[i].text = step["options"][i]["label"]
	if step.get("type") == "evade" and _drone.dodged():
		_complete(step)
		return
	if step.get("type") == "craft" and _data.items.get(step["item"], 0) > 0:
		_complete(step)
		return
	for id: String in _talk:
		var wanted: bool = id != "trader" or (step.get("type") == "talk" and step.get("npc") == id)
		var here: bool = not _bodies.has(id) or _bodies[id][0].visible
		_talk[id].visible = wanted and here and not (choosing and step["npc"] == id) and _near(_npc_position(id))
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


func _on_choice(index: int) -> void:
	var step := _step()
	if step.get("type") != "choose":
		return
	var option: Dictionary = step["options"][index]
	_data.items[option["flag"]] = 1
	var result := step.duplicate()
	result["say"] = option["say"]
	result["reward"] = option.get("reward", 0)
	for choice in _choices:
		choice.visible = false
	_complete(result)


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
	_place_npcs(current)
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
	var npc: Dictionary = Story.data()["npcs"][id]
	if npc.has("home") and _data.quest_step != "":
		var done := _index(_data.quest_step)
		if done >= _index(npc["moves_after"]):
			return _spots[npc["home"]]
	return _spots[npc["spot"]]


func _near(pos: Vector3) -> bool:
	return Vector2(pos.x - _player.position.x, pos.z - _player.position.z).length() < REACH


func _build_npc(id: String, npc: Dictionary) -> void:
	var pos: Vector3 = _spots[npc["spot"]]
	var body := Character.new()
	body.setup(npc["look"], Color(npc.get("tint", "ffffff")))
	body.position = pos
	add_child(body)

	var tag := Label3D.new()
	tag.text = npc["name"]
	tag.position = pos + Vector3.UP * (body.height + 0.25)
	tag.font_size = 64
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)
	_bodies[id] = [body, tag]


## Fallen rocks around the trapped boy, until he is rescued.
func _build_rubble() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.24, 0.2)
	# x, z, size. Kept low in front so the boy stays visible.
	for rock: Array in [[-0.75, 0.35, 0.55], [-0.35, 0.75, 0.4], [0.3, 0.8, 0.5],
			[0.75, 0.2, 0.7], [-0.7, -0.55, 0.8], [0.1, -0.75, 0.65]]:
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * rock[2]
		mesh.material = material
		var stone := MeshInstance3D.new()
		stone.mesh = mesh
		stone.position = Vector3(rock[0], rock[2] * 0.4, rock[1])
		stone.rotation = Vector3(rock[0], rock[1] * 2.0, rock[2])
		_rubble.add_child(stone)
	_rubble.position = _spots[Story.data()["npcs"]["noah"]["spot"]]
	add_child(_rubble)


## Some characters appear later in the story and then move home.
func _place_npcs(current: int) -> void:
	for id: String in _bodies:
		var npc: Dictionary = Story.data()["npcs"][id]
		var shown: bool = not npc.has("from") or current >= _index(npc["from"])
		if npc.has("until") and current > _index(npc["until"]):
			shown = false
		var pos := _npc_position(id)
		var body: Character = _bodies[id][0]
		var tag: Label3D = _bodies[id][1]
		body.visible = shown
		tag.visible = shown
		body.position = pos
		tag.position = pos + Vector3.UP * (body.height + 0.25)
	_rubble.visible = current <= _index("rescue_noah")
	var open := current > _index("fix_generator")
	_gate.visible = not open
	_gate.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT


func _index(id: String) -> int:
	for i in _steps.size():
		if _steps[i]["id"] == id:
			return i
	return -1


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


func _build_gate() -> void:
	var door := Prop.make("gate", 2.4)
	door.position.y = -1.0
	_gate.add_child(door)
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 2.0, 0.4)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	_gate.add_child(collision)
	_gate.position = _spots["D"] + Vector3.UP
	add_child(_gate)


func _build_records() -> void:
	var records: Array = Story.data()["records"]
	# A purple patch under each recorder so it can be spotted from far away.
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.8, 0.4, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.8, 0.4, 1.0)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.45
	disc.bottom_radius = 0.45
	disc.height = 0.04
	disc.material = glow
	var recorder := Prop.mesh_of("recorder")
	for i in records.size():
		if _data.items.get("record%d" % i, 0) > 0:
			continue
		var item := MeshInstance3D.new()
		item.mesh = recorder
		item.scale = Vector3.ONE * 0.9
		item.position = _spots[records[i]["spot"]] + Vector3.UP * 0.2
		var patch := MeshInstance3D.new()
		patch.mesh = disc
		patch.position.y = -0.18
		item.add_child(patch)
		add_child(item)
		_records.append([item, i])


## Position in _records of the recording within reach, or -1.
func _near_record() -> int:
	for i in _records.size():
		if _near(_records[i][0].position):
			return i
	return -1


func _on_listen() -> void:
	var found := _near_record()
	if found < 0:
		return
	var entry: Array = _records.pop_at(found)
	entry[0].queue_free()
	var records: Array = Story.data()["records"]
	_data.items["record%d" % entry[1]] = 1
	_shop.add_coins(15)
	_data.save()
	Sfx.play(self, "done", -4.0)
	_dialog.say([records[entry[1]]["text"],
			Story.text("record_count") % [records.size() - _records.size(), records.size()]])


## Where the current goal is, or Vector3.INF when there is none.
func goal() -> Vector3:
	if _mission.goal() != Vector3.INF:
		return _mission.goal()
	var step := _step()
	if _item.visible:
		return _item.position
	if step.has("npc") and step.get("type") != "collect":
		return _npc_position(step["npc"])
	return Vector3.INF


## Says which way the current goal is, since the district is large.
func _update_compass() -> void:
	var target := goal()
	if target == Vector3.INF:
		_compass.text = ""
		return
	var away := target - _player.position
	var parts: PackedStringArray = []
	if absf(away.z) > 3.0:
		parts.append("شمال" if away.z < 0.0 else "جنوب")
	if absf(away.x) > 3.0:
		parts.append("شرق" if away.x > 0.0 else "غرب")
	_compass.text = "" if parts.is_empty() else "الاتجاه: %s" % " ".join(parts)


func _build_generator() -> void:
	# Behind the spot, so the player stands in front of it.
	var spot: Vector3 = _spots["G"] + Vector3(0.0, 0.0, -1.0)
	var model := Prop.make("generator", 2.6)
	model.position = spot
	add_child(model)
	var solid := Prop.blocker(Vector3(2.4, 1.4, 1.3))
	solid.position = spot
	add_child(solid)
