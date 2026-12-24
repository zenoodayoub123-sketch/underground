extends Control
## Floating joystick: appears where the left half of the screen is touched.

const RADIUS := 110.0

var value := Vector2.ZERO
var _finger := -1
var _origin := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and event.position.x < size.x * 0.5:
			_finger = event.index
			_origin = event.position
			queue_redraw()
		elif not event.pressed and event.index == _finger:
			_release()
	elif event is InputEventScreenDrag and event.index == _finger:
		value = ((event.position - _origin) / RADIUS).limit_length(1.0)
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release()


func _release() -> void:
	_finger = -1
	value = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	if _finger == -1:
		return
	draw_circle(_origin, RADIUS, Color(1, 1, 1, 0.12))
	draw_circle(_origin + value * RADIUS, 45.0, Color(1, 1, 1, 0.45))
