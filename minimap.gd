extends Control
## Small map in the corner: buildings, the player and the current goal.

const CELL := 3.6

var _map: Array[String]
var _tile := 2.0
var _player: Node3D
var _quest: Node


func setup(map: Array[String], tile: float, player: Node3D, quest: Node) -> void:
	_map = map
	_tile = tile
	_player = player
	_quest = quest
	position = Vector2(24, 140)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var dots := Control.new()
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(_draw_dots.bind(dots))
	add_child(dots)
	get_tree().process_frame.connect(dots.queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(_map[0].length(), _map.size()) * CELL),
			Color(0, 0, 0, 0.55))
	for z in _map.size():
		for x in _map[z].length():
			if _map[z][x] == "#":
				draw_rect(Rect2(Vector2(x, z) * CELL, Vector2.ONE * CELL),
						Color(0.55, 0.4, 0.3, 0.8))


func _draw_dots(dots: Control) -> void:
	var goal: Vector3 = _quest.goal()
	if goal != Vector3.INF:
		dots.draw_circle(_dot(goal), 5.0, Color(1.0, 0.85, 0.2))
	dots.draw_circle(_dot(_player.position), 4.0, Color(0.3, 0.9, 1.0))


func _dot(pos: Vector3) -> Vector2:
	return (Vector2(pos.x, pos.z) / _tile + Vector2(0.5, 0.5)) * CELL
