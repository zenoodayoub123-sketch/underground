extends CanvasLayer
## Main menu. The game is paused while it is open.

const ActionButton := preload("res://action_button.gd")
const SaveData := preload("res://save_data.gd")
const Story := preload("res://story.gd")
const Sfx := preload("res://sfx.gd")

const SETTINGS := "user://settings.cfg"

var _screen := ColorRect.new()
var _sound: ActionButton
var _reset: ActionButton
var _sound_on := true
var _confirm := false


func _ready() -> void:
	layer = 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	var settings := ConfigFile.new()
	if settings.load(SETTINGS) == OK:
		_sound_on = settings.get_value("audio", "on", true)

	_screen.color = Color(0.06, 0.03, 0.03, 0.94)
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	center.add_child(box)
	var title := Label.new()
	title.text = Story.text("title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(1.0, 0.65, 0.3))
	box.add_child(title)
	_add_button(box, Story.text("play")).tapped.connect(_close)
	_sound = _add_button(box, "")
	_sound.tapped.connect(_toggle_sound)
	_reset = _add_button(box, Story.text("reset"))
	_reset.tapped.connect(_on_reset)

	var open := ActionButton.new()
	open.setup(Story.text("menu"))
	open.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	open.add_theme_font_size_override("font_size", 26)
	open.offset_left = -316
	open.offset_right = -176
	open.offset_top = 116
	open.offset_bottom = 174
	open.visible = true
	open.process_mode = Node.PROCESS_MODE_PAUSABLE
	open.tapped.connect(_open)
	add_child(open)
	move_child(open, 0)
	_apply_sound()
	_open()


func _add_button(box: VBoxContainer, label: String) -> ActionButton:
	var button := ActionButton.new()
	button.setup(label)
	button.custom_minimum_size = Vector2(380, 90)
	button.visible = true
	box.add_child(button)
	return button


func _open() -> void:
	_confirm = false
	_reset.text = Story.text("reset")
	_screen.visible = true
	get_tree().paused = true


func _close() -> void:
	_screen.visible = false
	get_tree().paused = false
	Sfx.play(self, "click")


func _toggle_sound() -> void:
	_sound_on = not _sound_on
	_apply_sound()
	var settings := ConfigFile.new()
	settings.set_value("audio", "on", _sound_on)
	settings.save(SETTINGS)
	Sfx.play(self, "click")


func _apply_sound() -> void:
	AudioServer.set_bus_mute(0, not _sound_on)
	_sound.text = Story.text("sound_on" if _sound_on else "sound_off")


## Needs a second tap, so progress is not erased by accident.
func _on_reset() -> void:
	if not _confirm:
		_confirm = true
		_reset.text = Story.text("reset_confirm")
		return
	DirAccess.remove_absolute(SaveData.PATH)
	DirAccess.remove_absolute(SaveData.OLD_QUEST_PATH)
	get_tree().paused = false
	get_tree().reload_current_scene()
