extends Node3D
## The bag screen, crafting at the workbench and using the jammer.

const Player := preload("res://player.gd")
const Scrap := preload("res://scrap.gd")
const SaveData := preload("res://save_data.gd")
const Drone := preload("res://drone.gd")
const ActionButton := preload("res://action_button.gd")
const Story := preload("res://story.gd")
const Sfx := preload("res://sfx.gd")

const REACH := 2.4
const JAM_REACH := 8.0

var _player: Player
var _scrap: Scrap
var _data: SaveData
var _drone: Drone
## The second patrol, set before setup.
var deep: Drone
var _bag := ActionButton.new()
var _jam := ActionButton.new()
var _panel := PanelContainer.new()
var _list := Label.new()
var _crafts := {}


func setup(player: Player, scrap: Scrap, drone: Drone, layer: CanvasLayer,
		data: SaveData, pos: Vector3) -> void:
	_player = player
	_scrap = scrap
	_drone = drone
	_data = data
	position = pos
	_build_bench()

	_panel.anchor_left = 0.2
	_panel.anchor_right = 0.8
	_panel.offset_top = 184
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.06, 0.96)
	style.set_corner_radius_all(20)
	style.set_content_margin_all(24)
	_panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_panel.add_child(box)
	_list.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_theme_font_size_override("font_size", 30)
	box.add_child(_list)
	var recipes: Dictionary = Story.data()["recipes"]
	for id: String in recipes:
		var button := ActionButton.new()
		var parts: PackedStringArray = []
		for kind: String in recipes[id]["needs"]:
			parts.append("%s %d" % [Story.text(kind), int(recipes[id]["needs"][kind])])
		button.setup("%s: %s" % [recipes[id]["name"], " + ".join(parts)])
		button.custom_minimum_size = Vector2(0, 90)
		button.visible = true
		button.tapped.connect(_craft.bind(id))
		box.add_child(button)
		_crafts[id] = button
	_panel.visible = false

	_bag.setup(Story.text("bag"))
	_bag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_bag.add_theme_font_size_override("font_size", 26)
	_bag.offset_left = -164
	_bag.offset_right = -24
	_bag.offset_top = 116
	_bag.offset_bottom = 174
	_bag.visible = true
	_bag.tapped.connect(_toggle)

	_jam.setup(Story.text("jam"))
	_jam.offset_left = -720
	_jam.offset_right = -420
	_jam.tapped.connect(_use_jammer)

	layer.add_child(_jam)
	layer.add_child(_panel)
	layer.add_child(_bag)


func _process(_delta: float) -> void:
	_jam.visible = not _panel.visible and _data.items.get("jammer", 0) > 0 \
			and (_drone.can_jam(_player.position, JAM_REACH)
			or deep.can_jam(_player.position, JAM_REACH))


## The game waits while the bag is open.
func _toggle() -> void:
	_panel.visible = not _panel.visible
	_player.stop()
	Sfx.play(self, "click")
	_player.set_physics_process(not _panel.visible)
	_drone.set_physics_process(not _panel.visible)
	deep.set_physics_process(not _panel.visible)
	_bag.text = Story.text("close" if _panel.visible else "bag")
	_refresh()


func _near_bench() -> bool:
	return Vector2(position.x - _player.position.x, position.z - _player.position.z).length() < REACH


func _can_craft(id: String) -> bool:
	var needs: Dictionary = Story.data()["recipes"][id]["needs"]
	for kind: String in needs:
		if _scrap.inventory.get(kind, 0) < int(needs[kind]):
			return false
	return _near_bench()


func _craft(id: String) -> void:
	if not _can_craft(id):
		return
	_scrap.spend(Story.data()["recipes"][id]["needs"])
	_data.items[id] = _data.items.get(id, 0) + 1
	Sfx.play(self, "craft")
	_data.save()
	_refresh()


func _use_jammer() -> void:
	_data.items["jammer"] -= 1
	for drone: Drone in [_drone, deep]:
		if drone.can_jam(_player.position, JAM_REACH):
			drone.jam()
	Sfx.play(self, "jam")
	_data.save()


func _refresh() -> void:
	var lines: PackedStringArray = []
	var recipes: Dictionary = Story.data()["recipes"]
	for id: String in recipes:
		lines.append("%s: %d" % [recipes[id]["name"], _data.items.get(id, 0)])
		_crafts[id].modulate.a = 1.0 if _can_craft(id) else 0.4
	if not _near_bench():
		lines.append(Story.text("need_bench"))
	_list.text = "\n".join(lines)


func _build_bench() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.5, 0.35, 0.2)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.4, 0.7, 0.8)
	mesh.material = material
	var bench := MeshInstance3D.new()
	bench.mesh = mesh
	bench.position.y = 0.35
	add_child(bench)
	var tag := Label3D.new()
	tag.text = Story.text("workshop")
	tag.position.y = 1.6
	tag.font_size = 64
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)
