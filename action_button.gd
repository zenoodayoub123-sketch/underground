extends Button
## Multitouch-safe action button: works while another finger holds the joystick.

signal tapped


func setup(label: String, slot: int = 0) -> void:
	text = label
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 34)
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -380
	offset_right = -60
	offset_top = -180 - slot * 140
	offset_bottom = -60 - slot * 140
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.85, 0.45, 0.15, 0.9)
	style.set_corner_radius_all(28)
	add_theme_stylebox_override("normal", style)
	visible = false


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch and event.pressed \
			and get_global_rect().has_point(event.position):
		tapped.emit()
