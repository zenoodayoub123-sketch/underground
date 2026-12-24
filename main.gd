extends Node3D
## Builds the district from a text map, then spawns the player, camera and HUD.

const Player := preload("res://player.gd")
const Joystick := preload("res://joystick.gd")

const Scrap := preload("res://scrap.gd")

const Shop := preload("res://shop.gd")

const TILE := 2.0
const CAMERA_OFFSET := Vector3(0.0, 9.0, 7.0)
## '#' wall, '.' floor, 'L' floor with lamp, 'P' player start, 'S' scrap, 'T' trader
const MAP: Array[String] = [
	"###############",
	"#L.S..#.....L.#",
	"#.....#.....S.#",
	"#..##....###..#",
	"#..##....###..#",
	"#.S....L...S..#",
	"####.#####S####",
	"#....#.T.#...S#",
	"#.L.......#.L.#",
	"#S...#.P.#....#",
	"#..S.#...#.S..#",
	"###############",
]

var _player: Player
var _camera: Camera3D
var _trader_position := Vector3.ZERO
var _scrap_positions: Array[Vector3] = []


func _ready() -> void:
	_build_environment()
	_build_map()
	_build_camera_and_hud()


func _process(delta: float) -> void:
	var target := _player.position + CAMERA_OFFSET
	_camera.position = _camera.position.lerp(target, 1.0 - exp(-8.0 * delta))


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.5, 0.65)
	env.ambient_light_energy = 0.7
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)


func _build_map() -> void:
	var floor_mesh := _box_mesh(Vector3(TILE, 0.2, TILE), Color(0.22, 0.21, 0.2))
	var wall_mesh := _box_mesh(Vector3(TILE, 2.0, TILE), Color(0.35, 0.24, 0.18))
	var wall_shape := BoxShape3D.new()
	wall_shape.size = wall_mesh.size

	for z in MAP.size():
		for x in MAP[z].length():
			var cell: String = MAP[z][x]
			var pos := Vector3(x * TILE, 0.0, z * TILE)
			_add_mesh(floor_mesh, pos + Vector3.DOWN * 0.1)
			match cell:
				"S":
					_scrap_positions.append(pos)
				"T":
					_trader_position = pos
				"#":
					_add_wall(wall_mesh, wall_shape, pos + Vector3.UP)
				"L":
					_add_lamp(pos + Vector3.UP * 2.2)
				"P":
					_player = Player.new()
					_player.position = pos
					add_child(_player)


func _box_mesh(size: Vector3, color: Color) -> BoxMesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return mesh


func _add_mesh(mesh: Mesh, pos: Vector3) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	add_child(instance)


func _add_wall(mesh: Mesh, shape: Shape3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	body.add_child(instance)
	add_child(body)


func _add_lamp(pos: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = Color(1.0, 0.7, 0.35)
	lamp.light_energy = 2.0
	lamp.omni_range = 8.0
	add_child(lamp)


func _build_camera_and_hud() -> void:
	_camera = Camera3D.new()
	_camera.fov = 60.0
	_camera.position = _player.position + CAMERA_OFFSET
	add_child(_camera)
	_camera.look_at(_player.position)

	var layer := CanvasLayer.new()
	add_child(layer)
	var joystick := Joystick.new()
	joystick.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(joystick)
	_player.joystick = joystick

	var title := Label.new()
	title.text = "THE UNDERGROUND v0.3"
	title.position = Vector2(24, 16)
	title.add_theme_font_size_override("font_size", 28)
	layer.add_child(title)
	var scrap := Scrap.new()
	add_child(scrap)
	scrap.setup(_player, layer, _scrap_positions)
	var shop := Shop.new()
	shop.position = _trader_position
	add_child(shop)
	shop.setup(_player, scrap, layer)
	_add_rotate_notice(layer)


## iOS Safari cannot lock orientation, so cover the game while in portrait.
func _add_rotate_notice(layer: CanvasLayer) -> void:
	var notice := ColorRect.new()
	notice.color = Color(0.03, 0.03, 0.05)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.set_anchors_preset(Control.PRESET_FULL_RECT)
	var text := Label.new()
	text.text = "Rotate your phone"
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 80)
	notice.add_child(text)
	layer.add_child(notice)

	var update := func() -> void:
		var view := get_viewport().get_visible_rect().size
		notice.visible = view.y > view.x
	get_viewport().size_changed.connect(update)
	update.call()
