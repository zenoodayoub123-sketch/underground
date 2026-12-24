extends Node
## Scrap pieces in the world, the collect button and the inventory counter.

const KINDS: Array[String] = ["Metal", "Wire", "Battery"]
const COLORS: Array[Color] = [Color(0.7, 0.75, 0.8), Color(0.9, 0.45, 0.2), Color(0.35, 0.9, 0.4)]
const REACH := 1.6
const RESPAWN_SECONDS := 30.0

var inventory := {"Metal": 0, "Wire": 0, "Battery": 0}
var _player: Node3D
var _items: Array[MeshInstance3D] = []
var _nearest: MeshInstance3D
var _button := Button.new()
var _counter := Label.new()


func setup(player: Node3D, layer: CanvasLayer, positions: Array[Vector3]) -> void:
	_player = player
	for i in positions.size():
		_spawn(positions[i], i % KINDS.size())

	_counter.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_counter.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_counter.offset_left = -24
	_counter.offset_right = -24
	_counter.offset_top = 16
	_counter.add_theme_font_size_override("font_size", 30)
	layer.add_child(_counter)

	# Touches are handled in _input so the button works while the joystick is held.
	_button.text = "COLLECT"
	_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.add_theme_font_size_override("font_size", 36)
	_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -300
	_button.offset_top = -180
	_button.offset_right = -60
	_button.offset_bottom = -60
	_button.visible = false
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


func _input(event: InputEvent) -> void:
	if _nearest == null:
		return
	var tapped: bool = event is InputEventScreenTouch and event.pressed \
			and _button.get_global_rect().has_point(event.position)
	if tapped or event.is_action_pressed("ui_accept"):
		_collect(_nearest)


func _collect(item: MeshInstance3D) -> void:
	_nearest = null
	item.visible = false
	inventory[item.get_meta("kind")] += 1
	_refresh()
	await get_tree().create_timer(RESPAWN_SECONDS).timeout
	item.visible = true


func _spawn(pos: Vector3, kind: int) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLORS[kind]
	material.emission_enabled = true
	material.emission = COLORS[kind]
	material.emission_energy_multiplier = 0.4
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.5, 0.5, 0.5)
	mesh.material = material
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = pos + Vector3.UP * 0.5
	item.set_meta("kind", KINDS[kind])
	add_child(item)
	_items.append(item)


func _refresh() -> void:
	var parts: PackedStringArray = []
	for kind in KINDS:
		parts.append("%s: %d" % [kind, inventory[kind]])
	_counter.text = "   ".join(parts)
