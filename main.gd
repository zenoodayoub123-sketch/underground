extends Node3D
## Builds the district from a text map, then spawns the player, camera and HUD.

const Player := preload("res://player.gd")
const Joystick := preload("res://joystick.gd")

const Scrap := preload("res://scrap.gd")

const Shop := preload("res://shop.gd")

const Quest := preload("res://quest.gd")

const Decor := preload("res://decor.gd")
const Drone := preload("res://drone.gd")
const Workshop := preload("res://workshop.gd")
const Menu := preload("res://menu.gd")

const SaveData := preload("res://save_data.gd")
const Story := preload("res://story.gd")

const TILE := 2.0
## Tiles per batch side. Small batches keep each one under the renderer's light limit.
const CHUNK := 4
const CAMERA_OFFSET := Vector3(0.0, 6.8, 5.2)
## '#' wall, '.' floor, 'L' floor with lamp, 'P' player start, 'S' scrap, 'T' trader, 'M' guide, 'B' strange battery, 'H' hiding spot, 'W' workbench, 'Y' Layla, 'G' generator, 'D' gate, '1'-'4' drone patrol ends, '5'-'9' recordings, 'o' barrel, 'c' crate, 'N' trapped Noah, 'n' Noah at the workshop
const MAP: Array[String] = [
	"###############################",
	"#N......S..LS.....L.8##########",
	"#...L.........#.S..S.##########",
	"########..H......#...#...L...6#",
	"########...##....#...#.S......#",
	"#..L..c#.3.........4.#...##...#",
	"#.G....#..S...#...H..#...#....#",
	"#..#..S#cS.....L....S#......B.#",
	"#......########.######........#",
	"#5.....########D######o.....S.#",
	"####.##########.########.######",
	"####...LH.#.....#..H...L...####",
	"####.1...................2.####",
	"####...#......H..L..S.#.H..####",
	"#####..#######...######..######",
	"#o..L....o####...####c...L..S.#",
	"#.S.......##...L...##.........#",
	"#.........##.S.....##....T....#",
	"#..Y.W..n........M......#..#..#",
	"#c........##...P...##........o#",
	"#.........##.......##.........#",
	"#9........##o.....c##........7#",
	"###############################",
]

var _player: Player
var _camera: Camera3D
var _trader_position := Vector3.ZERO
var _scrap_positions: Array[Vector3] = []
## Position of every marked map letter, used by story.json.
var _spots := {}
var _hide_positions: Array[Vector3] = []
var _lamps: Array[OmniLight3D] = []


func _ready() -> void:
	_build_environment()
	_build_map()
	var decor := Decor.new()
	add_child(decor)
	decor.build(MAP)
	_build_camera_and_hud()


func _process(delta: float) -> void:
	_flicker_lamps()
	var target := _player.position + CAMERA_OFFSET
	_camera.position = _camera.position.lerp(target, 1.0 - exp(-8.0 * delta))


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.36, 0.38)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.11, 0.07)
	env.fog_density = 0.012
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	# Cold, dim light leaking from above; gives walls and characters shadows.
	var sky := DirectionalLight3D.new()
	sky.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	sky.light_color = Color(0.5, 0.65, 1.0)
	sky.light_energy = 0.45
	sky.shadow_enabled = true
	sky.directional_shadow_max_distance = 30.0
	add_child(sky)


func _flicker_lamps() -> void:
	var time := Time.get_ticks_msec() / 1000.0
	for i in _lamps.size():
		var wave := sin(time * 7.0 + i * 2.1) * sin(time * 13.0 + i)
		_lamps[i].light_energy = 2.4 + wave * 0.25


func _build_map() -> void:
	var floor_mesh := _box_mesh(Vector3(TILE, 0.2, TILE), Color(0.34, 0.27, 0.22))
	_add_grime(floor_mesh.material)
	var wall_mesh := _box_mesh(Vector3(TILE, 2.0, TILE), Color(0.55, 0.33, 0.21))
	_add_grime(wall_mesh.material)
	var floors := {}
	var walls := {}
	var wall_body := StaticBody3D.new()
	add_child(wall_body)
	var wall_shape := BoxShape3D.new()
	wall_shape.size = wall_mesh.size

	for z in MAP.size():
		for x in MAP[z].length():
			var cell: String = MAP[z][x]
			var pos := Vector3(x * TILE, 0.0, z * TILE)
			var chunk := Vector2i(x / CHUNK, z / CHUNK)
			_queue(floors, chunk, pos + Vector3.DOWN * 0.1)
			if cell != "#" and cell != ".":
				_spots[cell] = pos
			match cell:
				"H":
					_hide_positions.append(pos)
				"S":
					_scrap_positions.append(pos)
				"T":
					_trader_position = pos
				"#":
					_queue(walls, chunk, pos + Vector3.UP)
					_add_collision(wall_body, wall_shape, pos + Vector3.UP)
				"L":
					_add_lamp(pos + Vector3.UP * 2.2)
				"P":
					_player = Player.new()
					_player.position = pos
					add_child(_player)
	_add_batches(floor_mesh, floors)
	_add_batches(wall_mesh, walls)


## Procedural stains so floors and walls are not flat colours.
func _add_grime(material: StandardMaterial3D) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	noise.fractal_octaves = 4
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.55, 0.45, 0.4))
	ramp.set_color(1, Color(1.15, 1.05, 0.95))
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.color_ramp = ramp
	texture.seamless = true
	material.albedo_texture = texture
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.25


func _box_mesh(size: Vector3, color: Color) -> BoxMesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return mesh


func _queue(batches: Dictionary, chunk: Vector2i, pos: Vector3) -> void:
	if not batches.has(chunk):
		batches[chunk] = []
	batches[chunk].append(pos)


## One draw call per chunk instead of one per tile.
func _add_batches(mesh: Mesh, batches: Dictionary) -> void:
	for positions: Array in batches.values():
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = positions.size()
		for i in positions.size():
			multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		add_child(instance)


func _add_collision(body: StaticBody3D, shape: Shape3D, pos: Vector3) -> void:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = pos
	body.add_child(collision)


func _add_lamp(pos: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = Color(1.0, 0.7, 0.35)
	lamp.light_energy = 2.0
	lamp.omni_range = 7.0
	lamp.omni_attenuation = 1.3
	add_child(lamp)
	_lamps.append(lamp)

	var bulb_material := StandardMaterial3D.new()
	bulb_material.albedo_color = Color(1.0, 0.75, 0.4)
	bulb_material.emission_enabled = true
	bulb_material.emission = Color(1.0, 0.65, 0.3)
	bulb_material.emission_energy_multiplier = 3.0
	var bulb := SphereMesh.new()
	bulb.radius = 0.18
	bulb.height = 0.36
	bulb.material = bulb_material
	var instance := MeshInstance3D.new()
	instance.mesh = bulb
	instance.position = pos
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _build_camera_and_hud() -> void:
	var data := SaveData.new()
	data.load_game()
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
	title.text = "THE UNDERGROUND v0.17"
	title.position = Vector2(24, 16)
	title.add_theme_font_size_override("font_size", 28)
	layer.add_child(title)
	var scrap := Scrap.new()
	add_child(scrap)
	scrap.setup(_player, layer, _scrap_positions, data.inventory)
	var shop := Shop.new()
	shop.position = _trader_position
	add_child(shop)
	shop.setup(_player, scrap, layer, data)
	var drone := Drone.new()
	add_child(drone)
	drone.setup(_player, scrap, layer, data, _hide_positions, [_spots["1"], _spots["2"]])
	# The deep tunnels behind the gate have their own patrol.
	var deep := Drone.new()
	add_child(deep)
	deep.setup(_player, scrap, layer, data, _hide_positions, [_spots["3"], _spots["4"]], false)
	deep.active = true
	var quest := Quest.new()
	add_child(quest)
	quest.setup(_player, scrap, shop, layer, data, _spots, drone)
	var workshop := Workshop.new()
	add_child(workshop)
	workshop.deep = deep
	workshop.setup(_player, scrap, drone, layer, data, _spots["W"])
	add_child(Menu.new())
	# Above the menu, so portrait always shows the notice.
	var top := CanvasLayer.new()
	top.layer = 2
	add_child(top)
	_add_rotate_notice(top)


## iOS Safari cannot lock orientation, so cover the game while in portrait.
func _add_rotate_notice(layer: CanvasLayer) -> void:
	var notice := ColorRect.new()
	notice.color = Color(0.03, 0.03, 0.05)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.set_anchors_preset(Control.PRESET_FULL_RECT)
	var text := Label.new()
	text.text = Story.text("rotate")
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
