extends PanelContainer
## Shows lines one at a time. Tap the box to skip to the next one.

const SECONDS := 6.0

var _lines: Array = []
var _label := Label.new()
var _timer := Timer.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.18
	anchor_right = 0.82
	offset_top = 130
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.03, 0.05, 0.85)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(18)
	add_theme_stylebox_override("panel", style)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 32)
	add_child(_label)
	_timer.one_shot = true
	_timer.timeout.connect(_next)
	add_child(_timer)
	visible = false


func say(lines: Array) -> void:
	_lines = lines.duplicate()
	_next()


func _next() -> void:
	if _lines.is_empty():
		_timer.stop()
		visible = false
		return
	_label.text = _lines.pop_front()
	visible = true
	reset_size()
	_timer.start(SECONDS)


func _input(event: InputEvent) -> void:
	if visible and event is InputEventScreenTouch and event.pressed \
			and get_global_rect().has_point(event.position):
		_next()
