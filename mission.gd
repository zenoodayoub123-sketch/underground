extends Node3D
## Missions with moving people: tail a spy ("follow") and stop intruders ("defend").

const Player := preload("res://player.gd")
const ActionButton := preload("res://action_button.gd")
const Story := preload("res://story.gd")
const Character := preload("res://character.gd")
const Sfx := preload("res://sfx.gd")

const SPY_SPEED := 2.6
const TOO_CLOSE := 3.0
const TOO_FAR := 11.0
const INTRUDER_SPEED := 1.3
## The defence begins when the player is this close to the workshop.
const DEFEND_START := 12.0
const STOP_REACH := 2.2
const TINT := Color(0.35, 0.3, 0.5)

var _player: Player
var _spots: Dictionary
var _status := Label.new()
var _stop := ActionButton.new()
var _actors: Array[Character] = []
## Id of the step the actors belong to.
var _current := ""
var _started := false
var _point := 1
var _message := ""
var _message_time := 0.0


func setup(player: Player, layer: CanvasLayer, spots: Dictionary) -> void:
	_player = player
	_spots = spots
	_status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_status.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_status.offset_bottom = -110
	_status.add_theme_font_size_override("font_size", 32)
	_status.add_theme_constant_override("outline_size", 10)
	_status.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(_status)
	_stop.setup(Story.text("stop"), 2)
	_stop.tapped.connect(_on_stop)
	layer.add_child(_stop)


## Advances the current step. True once it has been won.
func run(step: Dictionary, delta: float) -> bool:
	var type: String = step.get("type", "")
	if type != "follow" and type != "defend":
		if _current != "":
			_clear()
		return false
	if _current != step["id"]:
		_clear()
		_current = step["id"]
		_spawn(step)
	_message_time -= delta
	# The open bag stops the player, so the mission waits too.
	if not _player.is_physics_processing():
		return false
	if type == "follow":
		return _follow(step, delta)
	return _defend(step, delta)


## Where the player should head, or Vector3.INF when no mission is running.
func goal() -> Vector3:
	var best := Vector3.INF
	for actor in _actors:
		if actor.visible and (best == Vector3.INF
				or _distance(actor.position) < _distance(best)):
			best = actor.position
	if _current != "" and not _started and best != Vector3.INF and _actors.size() > 1:
		return _spots["W"]
	return best


func _follow(step: Dictionary, delta: float) -> bool:
	var spy := _actors[0]
	var path: Array = step["path"]
	var distance := _distance(spy.position)
	if not _started:
		spy.play("idle")
		_show("follow_hint")
		if distance > TOO_CLOSE + 1.0 and distance < TOO_FAR - 1.0:
			_started = true
		return false
	if distance < TOO_CLOSE or distance > TOO_FAR:
		_message = Story.text("too_close" if distance < TOO_CLOSE else "lost")
		_message_time = 3.0
		_reset_follow(path)
		return false
	_show("following")
	var target: Vector3 = _spots[path[_point]]
	_walk(spy, target, SPY_SPEED * delta)
	if spy.position.is_equal_approx(target):
		_point += 1
		if _point >= path.size():
			_clear()
			return true
	return false


func _defend(step: Dictionary, delta: float) -> bool:
	var bench: Vector3 = _spots["W"]
	if not _started:
		_show("defend_hint")
		if _distance(bench) < DEFEND_START:
			_started = true
			Sfx.play(self, "alarm")
		return false
	var left := 0
	var near := false
	for actor in _actors:
		if not actor.visible:
			continue
		left += 1
		_walk(actor, bench, INTRUDER_SPEED * delta)
		near = near or _distance(actor.position) < STOP_REACH
		if actor.position.distance_to(bench) < 1.5:
			_message = Story.text("broke_in")
			_message_time = 3.0
			_clear()
			return false
	_stop.visible = near
	_status.text = Story.text("intruders") % left
	if left == 0:
		_clear()
		return true
	return false


func _on_stop() -> void:
	var best: Character = null
	for actor in _actors:
		if actor.visible and _distance(actor.position) < STOP_REACH and (best == null
				or _distance(actor.position) < _distance(best.position)):
			best = actor
	if best:
		best.visible = false
		Sfx.play(self, "jam")


func _spawn(step: Dictionary) -> void:
	var starts: Array = [step["path"][0]] if step["type"] == "follow" else step["from"]
	for spot: String in starts:
		var actor := Character.new()
		actor.setup("hero", TINT)
		actor.position = _spots[spot]
		add_child(actor)
		var tag := Label3D.new()
		tag.text = step["who"]
		tag.position.y = actor.height + 0.25
		tag.font_size = 64
		tag.modulate = Color(1.0, 0.4, 0.4)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		actor.add_child(tag)
		_actors.append(actor)


func _reset_follow(path: Array) -> void:
	_started = false
	_point = 1
	_actors[0].position = _spots[path[0]]


func _walk(actor: Character, target: Vector3, amount: float) -> void:
	var away := target - actor.position
	actor.face(Vector2(away.x, away.z))
	actor.play("run")
	actor.position = actor.position.move_toward(target, amount)


func _show(key: String) -> void:
	_status.text = _message if _message_time > 0.0 else Story.text(key)


func _clear() -> void:
	for actor in _actors:
		actor.queue_free()
	_actors.clear()
	_current = ""
	_started = false
	_point = 1
	_stop.visible = false
	_status.text = ""


func _distance(pos: Vector3) -> float:
	return Vector2(pos.x - _player.position.x, pos.z - _player.position.z).length()
