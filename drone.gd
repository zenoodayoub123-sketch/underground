extends Node3D
## Patrol drone: watches a cone ahead. Being seen too long raises the alarm.

const Prop := preload("res://prop.gd")
const Player := preload("res://player.gd")
const Scrap := preload("res://scrap.gd")
const SaveData := preload("res://save_data.gd")
const Story := preload("res://story.gd")
const Sfx := preload("res://sfx.gd")

const SPEED := 3.0
const VIEW := 5.0
const HALF_ANGLE := 0.6
const SPOT_SECONDS := 0.7
const HIDE_REACH := 0.9
## A player who stops this close to a shelter slips inside it.
const ENTER_REACH := 1.4
const DODGE_REACH := 4.5
const JAM_SECONDS := 8.0

var active := false:
	set(value):
		active = value
		_body.visible = value

var _ends: Array = []
var _player: Player
var _scrap: Scrap
var _data: SaveData
var _hides: Array[Vector3]
var _start: Vector3
var _body := Node3D.new()
var _cone := ImmediateMesh.new()
var _cone_material := StandardMaterial3D.new()
var _flash := ColorRect.new()
var _status := Label.new()
var _target := 1
var _heading := Vector3.RIGHT
var _suspicion := 0.0
var _wait := 0.0
var _alarm := 0.0
var _jammed := 0.0
var _hum := AudioStreamPlayer.new()
## One material per shelter, so only the occupied one turns see-through.
var _shelters: Array[StandardMaterial3D] = []


func setup(player: Player, scrap: Scrap, layer: CanvasLayer, data: SaveData,
		hides: Array[Vector3], ends: Array, show_hides := true) -> void:
	_ends = ends
	_player = player
	_scrap = scrap
	_data = data
	_hides = hides
	_start = player.position
	var sound: AudioStreamOggVorbis = load("res://snd_drone.ogg").duplicate()
	sound.loop = true
	_hum.stream = sound
	add_child(_hum)

	var model := Prop.make("drone", 1.4)
	# The model looks along +Z, while look_at turns -Z to the heading.
	model.rotation.y = PI
	model.position.y = -0.45
	_body.add_child(model)
	_body.position = _ends[0] + Vector3.UP * 1.8
	add_child(_body)

	_cone_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cone_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cone_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cone := MeshInstance3D.new()
	cone.mesh = _cone
	add_child(cone)

	if show_hides:
		for pos in _hides:
			_add_hide(pos)

	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 0, 0, 0)
	layer.add_child(_flash)
	_status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_status.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_status.offset_bottom = -40
	_status.add_theme_font_size_override("font_size", 36)
	_status.add_theme_constant_override("outline_size", 10)
	_status.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(_status)
	active = false


func can_jam(from: Vector3, reach: float) -> bool:
	return active and _jammed <= 0.0 and _flat(_body.position - from).length() < reach


## Blinds and stops the drone for a while.
func jam() -> void:
	_jammed = JAM_SECONDS
	_suspicion = 0.0
	_cone.clear_surfaces()


## True while the player is hidden and the drone is passing close by.
func dodged() -> bool:
	return active and _hidden() and _flat(_body.position - _player.position).length() < DODGE_REACH


func _physics_process(delta: float) -> void:
	_alarm = maxf(_alarm - delta, 0.0)
	_status.text = ""
	_flash.color.a = 0.0
	if not active:
		return
	if _jammed > 0.0:
		_jammed -= delta
		_hum.stop()
		_status.text = Story.text("jammed")
		return
	# Louder as the drone gets closer.
	var distance := _flat(_body.position - _player.position).length()
	_hum.volume_db = lerpf(-8.0, -40.0, clampf(distance / 14.0, 0.0, 1.0))
	if not _hum.playing:
		_hum.play()
	_patrol(delta)
	var seen := _alarm <= 0.0 and not _hidden() and _sees_player()
	var change := delta / SPOT_SECONDS if seen else -delta
	_suspicion = clampf(_suspicion + change, 0.0, 1.0)
	if _suspicion >= 1.0:
		_raise_alarm()
	_draw_cone()
	_flash.color.a = maxf(_suspicion * 0.25, _alarm * 0.2)
	if _alarm > 0.0:
		_status.text = Story.text("alarm")
	elif seen:
		_status.text = Story.text("spotted")
	elif _hidden():
		_status.text = Story.text("hidden")


func _process(delta: float) -> void:
	for i in _shelters.size():
		var away := _flat(_hides[i] - _player.position)
		var still := _player.velocity.length() < 0.1
		if still and away.length() < ENTER_REACH:
			_player.position += away * minf(delta * 8.0, 1.0)
		var inside := away.length() < HIDE_REACH
		var skin := _shelters[i]
		skin.transparency = (BaseMaterial3D.TRANSPARENCY_ALPHA if inside
				else BaseMaterial3D.TRANSPARENCY_DISABLED)
		skin.albedo_color.a = 0.35 if inside else 1.0


func _patrol(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		return
	var goal: Vector3 = _ends[_target] + Vector3.UP * 1.8
	_heading = _flat(goal - _body.position).normalized()
	_body.position = _body.position.move_toward(goal, SPEED * delta)
	_body.look_at(_body.position + _heading)
	if _body.position.is_equal_approx(goal):
		_target = 1 - _target
		_wait = 1.2


## How far the drone can see in this direction before a wall.
func _reach(direction: Vector3) -> float:
	var from := Vector3(_body.position.x, 0.8, _body.position.z)
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * VIEW)
	query.exclude = [_player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return VIEW if hit.is_empty() else from.distance_to(hit["position"])


func _sees_player() -> bool:
	var to := _flat(_player.position - _body.position)
	if to.length() > VIEW or _heading.angle_to(to) > HALF_ANGLE:
		return false
	return _reach(to.normalized()) >= to.length()


func _draw_cone() -> void:
	_cone_material.albedo_color = Color(1.0, 0.8 * (1.0 - _suspicion), 0.1, 0.28)
	var origin := Vector3(_body.position.x, 0.06, _body.position.z)
	var points: Array[Vector3] = []
	for i in 13:
		var direction := _heading.rotated(Vector3.UP, lerpf(-HALF_ANGLE, HALF_ANGLE, i / 12.0))
		points.append(origin + direction * _reach(direction))
	_cone.clear_surfaces()
	_cone.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _cone_material)
	for i in 12:
		_cone.surface_add_vertex(origin)
		_cone.surface_add_vertex(points[i])
		_cone.surface_add_vertex(points[i + 1])
	_cone.surface_end()


## Caught: the guards take all scrap and throw the player back to the start.
func _raise_alarm() -> void:
	_suspicion = 0.0
	_alarm = 3.0
	Sfx.play(self, "alarm", 4.0)
	_scrap.confiscate()
	_data.save()
	_player.position = _start


func _hidden() -> bool:
	for pos in _hides:
		if _flat(pos - _player.position).length() < HIDE_REACH:
			return true
	return false


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Hiding places are always shown, so the player can learn where they are.
func _add_hide(pos: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.1, 0.5, 0.45)
	material.emission_enabled = true
	material.emission = Color(0.1, 0.5, 0.45)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.2, 0.04, 1.0)
	mesh.material = material
	var pad := MeshInstance3D.new()
	pad.mesh = mesh
	pad.position = pos + Vector3.UP * 0.03
	add_child(pad)
	var shelter := Prop.make("shelter", 2.2)
	shelter.position = pos + Vector3(0.0, 0.0, -0.2)
	add_child(shelter)
	var mesh_node := shelter.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var skin := mesh_node.get_active_material(0).duplicate() as StandardMaterial3D
	mesh_node.material_override = skin
	_shelters.append(skin)
	var tag := Label3D.new()
	tag.text = Story.text("hide_spot")
	tag.position = pos + Vector3.UP * 2.5
	tag.font_size = 48
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)
