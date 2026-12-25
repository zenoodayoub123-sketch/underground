extends PanelContainer
## Types lines out one at a time. Tap once to finish a line, again for the next.

const LETTERS_PER_SECOND := 28.0
const PAUSE := 4.0

var _lines: Array = []
var _name := Label.new()
var _label := Label.new()
var _face := TextureRect.new()
var _timer := Timer.new()
var _typing: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.18
	anchor_right = 0.82
	offset_top = 190
	offset_bottom = 190
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.06, 0.92)
	style.border_color = Color(1.0, 0.65, 0.3, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(20)
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 16
	style.content_margin_bottom = 22
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	row.add_child(box)
	# The speaker's portrait sits on the right, where Arabic reading starts.
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.custom_minimum_size = Vector2(150, 150)
	_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_face)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 26)
	_name.add_theme_color_override("font_color", Color(1.0, 0.72, 0.35))
	box.add_child(_name)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Keeps Arabic letters joined while the text is revealed.
	_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 34)
	box.add_child(_label)

	_timer.one_shot = true
	_timer.timeout.connect(_next)
	add_child(_timer)
	visible = false


func say(lines: Array, speaker: String = "", look: String = "") -> void:
	_face.visible = not look.is_empty()
	if _face.visible:
		_face.texture = load("res://face_%s.png" % look)
	_lines = lines.duplicate()
	_name.text = speaker
	_name.visible = not speaker.is_empty()
	_next()


func _next() -> void:
	_timer.stop()
	if _typing:
		_typing.kill()
	if _lines.is_empty():
		visible = false
		return
	_label.text = _lines.pop_front()
	_label.visible_ratio = 0.0
	visible = true
	# Shrink to fit; the panel grows back to what the new line needs.
	offset_bottom = offset_top
	var seconds := _label.text.length() / LETTERS_PER_SECOND
	_typing = create_tween()
	_typing.tween_property(_label, "visible_ratio", 1.0, seconds)
	_typing.tween_callback(_timer.start.bind(PAUSE))


func _input(event: InputEvent) -> void:
	if not (visible and event is InputEventScreenTouch and event.pressed
			and get_global_rect().has_point(event.position)):
		return
	if _label.visible_ratio < 1.0:
		_typing.kill()
		_label.visible_ratio = 1.0
		_timer.start(PAUSE)
	else:
		_next()
