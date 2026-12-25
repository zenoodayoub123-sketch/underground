extends Node
## Scrap pieces in the world, the collect button and the inventory counter.

signal changed

const Prop := preload("res://prop.gd")
const ActionButton := preload("res://action_button.gd")
const Story := preload("res://story.gd")
const Sfx := preload("res://sfx.gd")

const KINDS: Array[String] = ["Metal", "Wire", "Battery"]
## Model size for each kind, in the same order.
const SIZES: Array[float] = [0.9, 0.9, 0.7]
const REACH := 1.6
const RESPAWN_SECONDS := 30.0

var inventory: Dictionary
var _player: Node3D
var _items: Array[MeshInstance3D] = []
var _nearest: MeshInstance3D
var _button := ActionButton.new()
var _counter := Label.new()


func setup(player: Node3D, layer: CanvasLayer, positions: Array[Vector3],
		saved: Dictionary) -> void:
	_player = player
	# Shared with the save data, so changes here are what gets saved.
	inventory = saved
	for kind in KINDS:
		inventory[kind] = inventory.get(kind, 0)
	for i in positions.size():
		_spawn(positions[i], i % KINDS.size())

	_counter.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_counter.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_counter.offset_left = -24
	_counter.offset_right = -24
	_counter.offset_top = 16
	_counter.add_theme_font_size_override("font_size", 30)
	layer.add_child(_counter)

	_button.setup(Story.text("collect"))
	_button.tapped.connect(_on_tapped)
	layer.add_child(_button)
	_refresh()


func _process(delta: float) -> void:
	_nearest = null
	var best := REACH
	for item in _items:
		item.rotate_y(delta * 1.5)
		var distance := Vector2(item.position.x - _player.position.x,
				item.position.z - _player.position.z).length()
		if item.visible and distance < best:
			best = distance
			_nearest = item
	_button.visible = _nearest != null


func _on_tapped() -> void:
	if _nearest:
		_collect(_nearest)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_on_tapped()


## Uses up scrap for a recipe.
func spend(needs: Dictionary) -> void:
	for kind: String in needs:
		inventory[kind] -= int(needs[kind])
	_refresh()


## Takes all scrap without paying, when the player is caught.
func confiscate() -> void:
	for kind in KINDS:
		inventory[kind] = 0
	_refresh()


## Empties the inventory and returns what it is worth.
func sell_all(prices: Dictionary) -> int:
	var total := 0
	for kind in KINDS:
		total += inventory[kind] * prices[kind]
		inventory[kind] = 0
	_refresh()
	return total


func _collect(item: MeshInstance3D) -> void:
	_nearest = null
	item.visible = false
	Sfx.play(self, "collect")
	inventory[item.get_meta("kind")] += 1
	_refresh()
	changed.emit()
	await get_tree().create_timer(RESPAWN_SECONDS).timeout
	item.visible = true


func _spawn(pos: Vector3, kind: int) -> void:
	var item := MeshInstance3D.new()
	item.mesh = Prop.mesh_of(KINDS[kind].to_lower())
	item.scale = Vector3.ONE * SIZES[kind]
	item.position = pos + Vector3.UP * 0.15
	item.set_meta("kind", KINDS[kind])
	add_child(item)
	_items.append(item)


func _refresh() -> void:
	var parts: PackedStringArray = []
	for kind in KINDS:
		parts.append("%s: %d" % [Story.text(kind), inventory[kind]])
	_counter.text = "   ".join(parts)
